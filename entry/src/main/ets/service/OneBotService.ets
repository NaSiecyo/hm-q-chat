import { webSocket } from '@kit.NetworkKit';
import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ChatMessage,
  ChatSummary,
  ChatType,
  ConnState,
  OneBotFriend,
  OneBotForwardResult,
  OneBotGroup,
  OneBotGroupFile,
  OneBotGroupFilesResult,
  OneBotGroupMember,
  OneBotGroupNotice,
  OneBotHistoryItem,
  OneBotHistoryWrapper,
  OneBotLoginInfo,
  OneBotMessageEvent,
  OneBotResponse,
  OneBotSegment,
  OneBotSegmentData,
  OneBotSendResult,
  OneBotSender,
  StoreKeys
} from '../model/Models';
import { ChatStore } from './ChatStore';
import { OneBotSettings } from './SettingsStore';
import { Compat } from '../common/Compat';

const RECONNECT_DELAY_MS: number = 3000;
const HISTORY_COUNT: number = 30;

/** Body of send_private_msg. */
class SendPrivateBody {
  user_id: number;
  message: OneBotSegment[];
  auto_escape: boolean = false;

  constructor(userId: number, message: OneBotSegment[]) {
    this.user_id = userId;
    this.message = message;
  }
}

/** Body of send_group_msg. */
class SendGroupBody {
  group_id: number;
  message: OneBotSegment[];
  auto_escape: boolean = false;

  constructor(groupId: number, message: OneBotSegment[]) {
    this.group_id = groupId;
    this.message = message;
  }
}

/** Body of delete_msg. */
class DeleteBody {
  message_id: number;

  constructor(messageId: number) {
    this.message_id = messageId;
  }
}

/** Body of send_poke for a private conversation. */
class PokePrivateBody {
  user_id: number;

  constructor(userId: number) {
    this.user_id = userId;
  }
}

/** Body of send_poke inside a group. */
class PokeGroupBody {
  group_id: number;
  user_id: number;

  constructor(groupId: number, userId: number) {
    this.group_id = groupId;
    this.user_id = userId;
  }
}

/** Body of get_friend_msg_history. */
class HistoryPrivateBody {
  user_id: number;
  count: number;

  constructor(userId: number, count: number) {
    this.user_id = userId;
    this.count = count;
  }
}

/** Body of get_group_msg_history. */
class HistoryGroupBody {
  group_id: number;
  count: number;

  constructor(groupId: number, count: number) {
    this.group_id = groupId;
    this.count = count;
  }
}

/** Body of get_group_member_list. */
class GroupMembersBody {
  group_id: number;

  constructor(groupId: number) {
    this.group_id = groupId;
  }
}

/** One node of a merged-forward message. */
class ForwardNodeData {
  name: string;
  uin: string;
  content: OneBotSegment[];

  constructor(name: string, uin: string, content: OneBotSegment[]) {
    this.name = name;
    this.uin = uin;
    this.content = content;
  }
}

/** Node wrapper of a merged-forward message. */
class ForwardNode {
  type: string = 'node';
  data: ForwardNodeData;

  constructor(data: ForwardNodeData) {
    this.data = data;
  }
}

/** Body of send_private_forward_msg. */
class PrivateForwardBody {
  user_id: number;
  messages: ForwardNode[];

  constructor(userId: number, messages: ForwardNode[]) {
    this.user_id = userId;
    this.messages = messages;
  }
}

/** Body of send_group_forward_msg. */
class GroupForwardBody {
  group_id: number;
  messages: ForwardNode[];

  constructor(groupId: number, messages: ForwardNode[]) {
    this.group_id = groupId;
    this.messages = messages;
  }
}

/** Body of get_forward_msg. */
class ForwardContentBody {
  id: string;
  message_id: string;

  constructor(id: string) {
    this.id = id;
    this.message_id = id;
  }
}

/** Body of get_group_notice. */
class GroupNoticeBody {
  group_id: number;

  constructor(groupId: number) {
    this.group_id = groupId;
  }
}

/** Body of send_like. */
class LikeBody {
  user_id: number;
  times: number;

  constructor(userId: number, times: number) {
    this.user_id = userId;
    this.times = times;
  }
}

/** Body of set_msg_emoji_like. */
class EmojiLikeBody {
  message_id: number;
  emoji_id: string;

  constructor(messageId: number, emojiId: string) {
    this.message_id = messageId;
    this.emoji_id = emojiId;
  }
}

/** Body of get_group_file_url. */
class FileUrlBody {
  group_id: number;
  file_id: string;
  busid: number;

  constructor(groupId: number, fileId: string, busid: number) {
    this.group_id = groupId;
    this.file_id = fileId;
    this.busid = busid;
  }
}

/** Body of _send_group_notice. */
class SendNoticeBody {
  group_id: number;
  content: string;

  constructor(groupId: number, content: string) {
    this.group_id = groupId;
    this.content = content;
  }
}

/** Body of mark_private_msg_as_read. */
class MarkPrivateBody {
  user_id: number;

  constructor(userId: number) {
    this.user_id = userId;
  }
}

/** Body of mark_group_msg_as_read. */
class MarkGroupBody {
  group_id: number;

  constructor(groupId: number) {
    this.group_id = groupId;
  }
}

/** Answer of get_group_file_url. */
interface FileUrlResult {
  url?: string;
}

/**
 * The OneBot 11 client: one forward WebSocket for pushed events and one HTTP
 * endpoint for calls, both pointing at the same NapCat instance.
 */
export class OneBotService {
  private static instance: OneBotService = new OneBotService();

  /** Process-wide client shared by the pages and the ability. */
  static shared(): OneBotService {
    return OneBotService.instance;
  }

  private settings: OneBotSettings = new OneBotSettings();
  private socket: webSocket.WebSocket | undefined = undefined;
  private reconnectTimer: number = -1;
  private manuallyClosed: boolean = false;
  private selfId: number = 0;
  private selfName: string = '';

  /** Stores the endpoints the next connection and calls use. */
  applySettings(settings: OneBotSettings): void {
    this.settings = settings;
  }

  /** Updates the notification preference without touching the connection. */
  setVibrate(on: boolean): void {
    this.settings.vibrate = on;
  }

  /** Nickname the account reports through get_login_info, once connected. */
  selfNickname(): string {
    return this.selfName;
  }

  /** Opens the forward WebSocket, replacing any earlier socket. */
  connect(): void {
    this.manuallyClosed = false;
    this.clearReconnect();
    this.closeSocket();
    const base = this.settings.wsUrl.trim();
    if (base.length === 0) {
      AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Unconfigured);
      return;
    }
    AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Connecting);
    const socket = webSocket.createWebSocket();
    this.socket = socket;
    socket.on('open', (err: BusinessError, value: Object) => {
      AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Online);
      this.bootstrapSession().catch((error: Error) => {
        console.error(`[qq-watch] session bootstrap failed: ${error}`);
      });
    });
    socket.on('message', (err: BusinessError, value: string | ArrayBuffer) => {
      if (typeof value === 'string') {
        this.handleEvent(value);
      }
    });
    socket.on('close', (err: BusinessError, value: webSocket.CloseResult) => {
      AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Offline);
      this.scheduleReconnect();
    });
    socket.on('error', (err: BusinessError) => {
      AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Offline);
      this.scheduleReconnect();
    });
    socket.connect(this.withToken(base), (err: BusinessError) => {
      if (err) {
        AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Offline);
        this.scheduleReconnect();
      }
    });
  }

  /** Stops reconnecting and closes the socket. */
  disconnect(): void {
    this.manuallyClosed = true;
    this.clearReconnect();
    this.closeSocket();
    AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Offline);
  }

  /** Sends plain text. */
  async sendText(chat: ChatSummary, text: string): Promise<boolean> {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return false;
    }
    const segments: OneBotSegment[] = [OneBotService.textSegment(trimmed)];
    return this.sendSegments(chat, segments, trimmed, '');
  }

  /** Sends one base64 voice clip as a record segment. */
  async sendRecord(chat: ChatSummary, base64: string): Promise<boolean> {
    if (base64.length === 0) {
      return false;
    }
    const data: OneBotSegmentData = { file: `base64://${base64}` };
    const segment: OneBotSegment = { type: 'record', data: data };
    return this.sendSegments(chat, [segment], '[语音]', '');
  }

  /**
   * Sends one message built from segments (text, reply quote, ...), then echoes it locally.
   * @param replyPreview - quoted line kept on the local echo, empty when not a reply.
   */
  async sendSegments(chat: ChatSummary, segments: OneBotSegment[], echoText: string, replyPreview: string): Promise<boolean> {
    if (segments.length === 0 || echoText.length === 0) {
      return false;
    }
    const isGroup = chat.type === ChatType.Group;
    const numericId = parseInt(isGroup ? chat.id.substring(6) : chat.id.substring(8), 10);
    if (Number.isNaN(numericId)) {
      return false;
    }
    const body = isGroup
      ? JSON.stringify(new SendGroupBody(numericId, segments))
      : JSON.stringify(new SendPrivateBody(numericId, segments));
    const response = await this.request(isGroup ? '/send_group_msg' : '/send_private_msg', body);
    if (response === undefined || response.status !== 'ok') {
      return false;
    }
    let messageId = 0;
    const sent = response.data;
    if (sent !== undefined) {
      messageId = (sent as OneBotSendResult).message_id ?? 0;
    }
    const now = Math.floor(Date.now() / 1000);
    const message = new ChatMessage(chat.id, messageId, this.selfId, this.selfName, echoText, now, true, '', '', false, replyPreview);
    ChatStore.appendMessage(message);
    ChatStore.touch(chat.id, echoText, now, 0);
    return true;
  }

  /** Recalls one of the account's own messages within the server window. */
  async recall(messageId: number): Promise<boolean> {
    if (messageId === 0) {
      return false;
    }
    const body = JSON.stringify(new DeleteBody(messageId));
    const response = await this.request('/delete_msg', body);
    if (response === undefined || response.status !== 'ok') {
      return false;
    }
    ChatStore.markRecalled(messageId);
    return true;
  }

  /** Pokes one user in a private chat or inside a group. */
  async poke(chat: ChatSummary, userId: number): Promise<boolean> {
    if (userId === 0) {
      return false;
    }
    const isGroup = chat.type === ChatType.Group;
    let body = '';
    if (isGroup) {
      const groupId = parseInt(chat.id.substring(6), 10);
      if (Number.isNaN(groupId)) {
        return false;
      }
      body = JSON.stringify(new PokeGroupBody(groupId, userId));
    } else {
      body = JSON.stringify(new PokePrivateBody(userId));
    }
    const response = await this.request('/send_poke', body);
    return response !== undefined && response.status === 'ok';
  }

  /** Loads the latest rows of one conversation and replaces the cached page. */
  async loadHistory(chat: ChatSummary): Promise<void> {
    try {
      const rows = await this.fetchHistory(chat);
      const list: ChatMessage[] = [];
      for (const row of rows) {
        const text = OneBotService.segmentsToText(row.message);
        if (text.length === 0) {
          continue;
        }
        const userId = row.user_id ?? 0;
        const sender = this.senderName(row.sender, userId);
        const imageUrl = OneBotService.firstImageUrl(row.message);
        const voiceUrl = OneBotService.firstVoiceUrl(row.message);
        const forwardId = OneBotService.firstForwardId(row.message);
        list.push(new ChatMessage(chat.id, row.message_id ?? 0, userId, sender, text, row.time ?? 0,
          userId === this.selfId, imageUrl, voiceUrl, false, '', forwardId));
      }
      if (list.length === 0) {
        return;
      }
      list.sort((a: ChatMessage, b: ChatMessage) => a.time - b.time);
      ChatStore.replaceMessages(chat.id, list);
      const last = list[list.length - 1];
      ChatStore.touch(chat.id, last.text, last.time, 0);
    } catch (error) {
      console.error(`[qq-watch] loading history failed: ${error}`);
    }
  }

  /** Fills the conversation list with the account's friends and groups. */
  async syncContacts(): Promise<void> {
    const entries: ChatSummary[] = [];
    try {
      const friends = await this.call<OneBotFriend[]>('/get_friend_list', undefined);
      if (friends !== undefined) {
        for (const friend of friends) {
          const name = friend.remark !== undefined && friend.remark.length > 0 ? friend.remark : friend.nickname;
          entries.push(new ChatSummary(`private_${friend.user_id}`, ChatType.Private, name));
        }
      }
      const groups = await this.call<OneBotGroup[]>('/get_group_list', undefined);
      if (groups !== undefined) {
        for (const group of groups) {
          entries.push(new ChatSummary(`group_${group.group_id}`, ChatType.Group, group.group_name));
        }
      }
      if (entries.length > 0) {
        ChatStore.ensureChats(entries);
      }
    } catch (error) {
      console.error(`[qq-watch] syncing contacts failed: ${error}`);
    }
  }

  /** Group member list used by the @ picker and the members page. */
  async groupMembers(groupId: number): Promise<OneBotGroupMember[]> {
    if (groupId === 0 || Number.isNaN(groupId)) {
      return [];
    }
    const body = JSON.stringify(new GroupMembersBody(groupId));
    const members = await this.call<OneBotGroupMember[]>('/get_group_member_list', body);
    return members === undefined ? [] : members;
  }

  /** Group notices; NapCat exposes `_get_group_notice`, older builds `get_group_notice`. */
  async groupNotices(groupId: number): Promise<OneBotGroupNotice[]> {
    if (groupId === 0 || Number.isNaN(groupId)) {
      return [];
    }
    const body = JSON.stringify(new GroupNoticeBody(groupId));
    let response = await this.request('/_get_group_notice', body);
    if (response === undefined || response.status !== 'ok') {
      response = await this.request('/get_group_notice', body);
    }
    if (response === undefined || response.data === undefined) {
      return [];
    }
    return response.data as OneBotGroupNotice[];
  }

  /** Publishes one group notice. */
  async sendGroupNotice(groupId: number, content: string): Promise<boolean> {
    if (groupId === 0 || content.trim().length === 0) {
      return false;
    }
    const body = JSON.stringify(new SendNoticeBody(groupId, content.trim()));
    const response = await this.request('/_send_group_notice', body);
    return response !== undefined && response.status === 'ok';
  }

  /** Likes a friend's profile the requested number of times. */
  async sendLike(userId: number, times: number): Promise<boolean> {
    if (userId === 0) {
      return false;
    }
    const body = JSON.stringify(new LikeBody(userId, times));
    const response = await this.request('/send_like', body);
    return response !== undefined && response.status === 'ok';
  }

  /** Adds an emoji reaction to one message. */
  async setEmojiLike(messageId: number, emojiId: string): Promise<boolean> {
    if (messageId === 0) {
      return false;
    }
    const body = JSON.stringify(new EmojiLikeBody(messageId, emojiId));
    const response = await this.request('/set_msg_emoji_like', body);
    return response !== undefined && response.status === 'ok';
  }

  /** Lists the root files of a group. */
  async groupRootFiles(groupId: number): Promise<OneBotGroupFile[]> {
    if (groupId === 0 || Number.isNaN(groupId)) {
      return [];
    }
    const body = JSON.stringify(new GroupNoticeBody(groupId));
    const response = await this.request('/get_group_root_files', body);
    if (response === undefined || response.data === undefined) {
      return [];
    }
    const result = response.data as OneBotGroupFilesResult;
    return result.files === undefined ? [] : result.files;
  }

  /** Resolves the download URL of one group file. */
  async groupFileUrl(groupId: number, fileId: string, busid: number): Promise<string> {
    const body = JSON.stringify(new FileUrlBody(groupId, fileId, busid));
    const response = await this.request('/get_group_file_url', body);
    if (response === undefined || response.data === undefined) {
      return '';
    }
    const result = response.data as FileUrlResult;
    return result.url === undefined ? '' : result.url;
  }

  /** Reports the conversation as read to the server (phone side stays in sync). */
  async markChatRead(chat: ChatSummary): Promise<void> {
    const isGroup = chat.type === ChatType.Group;
    const id = parseInt(isGroup ? chat.id.substring(6) : chat.id.substring(8), 10);
    if (Number.isNaN(id)) {
      return;
    }
    const body = isGroup ? JSON.stringify(new MarkGroupBody(id)) : JSON.stringify(new MarkPrivateBody(id));
    await this.request(isGroup ? '/mark_group_msg_as_read' : '/mark_private_msg_as_read', body);
  }

  /** Generic runner used by the API console: any action, raw JSON both ways. */
  async callAction(action: string, paramsText: string): Promise<string> {
    const name = action.trim().replace(/^\//, '');
    if (name.length === 0) {
      return '{"error":"action is empty"}';
    }
    let body = paramsText.trim();
    if (body.length === 0) {
      body = '{}';
    }
    try {
      JSON.parse(body);
    } catch (error) {
      return '{"error":"params is not valid JSON"}';
    }
    const response = await this.request(`/${name}`, body);
    if (response === undefined) {
      return '{"error":"request failed, check the HTTP endpoint"}';
    }
    return JSON.stringify(response);
  }

  /** Sends one text message as a merged-forward card. */
  async sendMergedForward(chat: ChatSummary, text: string): Promise<boolean> {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return false;
    }
    const isGroup = chat.type === ChatType.Group;
    const numericId = parseInt(isGroup ? chat.id.substring(6) : chat.id.substring(8), 10);
    if (Number.isNaN(numericId)) {
      return false;
    }
    const content: OneBotSegment[] = [OneBotService.textSegment(trimmed)];
    const node = new ForwardNode(new ForwardNodeData(this.selfName, `${this.selfId}`, content));
    const body = isGroup
      ? JSON.stringify(new GroupForwardBody(numericId, [node]))
      : JSON.stringify(new PrivateForwardBody(numericId, [node]));
    const response = await this.request(isGroup ? '/send_group_forward_msg' : '/send_private_forward_msg', body);
    if (response === undefined || response.status !== 'ok') {
      return false;
    }
    const now = Math.floor(Date.now() / 1000);
    ChatStore.appendMessage(new ChatMessage(chat.id, 0, this.selfId, this.selfName, '[聊天记录]', now, true));
    ChatStore.touch(chat.id, '[聊天记录]', now, 0);
    return true;
  }

  /** Reads the lines of one received merged-forward card. */
  async forwardLines(id: string): Promise<string[]> {
    const lines: string[] = [];
    if (id.length === 0) {
      return lines;
    }
    const body = JSON.stringify(new ForwardContentBody(id));
    const response = await this.request('/get_forward_msg', body);
    if (response === undefined || response.data === undefined) {
      return lines;
    }
    const result = response.data as OneBotForwardResult;
    const rows = result.messages;
    if (rows === undefined) {
      return lines;
    }
    for (const row of rows) {
      const text = OneBotService.segmentsToText(row.message);
      if (text.length > 0) {
        const sender = this.senderName(row.sender, row.user_id ?? 0);
        lines.push(`${sender}: ${text}`);
      }
    }
    return lines;
  }

  /** Reads the account identity used to mark own messages. */
  private async refreshIdentity(): Promise<void> {
    const login = await this.call<OneBotLoginInfo>('/get_login_info', undefined);
    if (login !== undefined) {
      this.selfId = login.user_id;
      this.selfName = login.nickname;
    }
  }

  /** Runs the identity read and the contact sync once the socket is open. */
  private async bootstrapSession(): Promise<void> {
    await this.refreshIdentity();
    await this.syncContacts();
  }

  /** Parses one pushed event: messages go to the cache, recall notices mark rows. */
  private handleEvent(raw: string): void {
    let event: OneBotMessageEvent;
    try {
      event = JSON.parse(raw) as OneBotMessageEvent;
    } catch (error) {
      return;
    }
    if (event.post_type === 'notice') {
      this.handleNotice(event);
      return;
    }
    if (event.post_type !== 'message') {
      return;
    }
    const isGroup = event.message_type === 'group';
    const userId = event.user_id ?? 0;
    const groupId = event.group_id ?? 0;
    const chatId = isGroup ? `group_${groupId}` : `private_${userId}`;
    const sender = this.senderName(event.sender, userId);
    const text = OneBotService.segmentsToText(event.message);
    const imageUrl = OneBotService.firstImageUrl(event.message);
    const voiceUrl = OneBotService.firstVoiceUrl(event.message);
    const forwardId = OneBotService.firstForwardId(event.message);
    if (text.length === 0 && imageUrl.length === 0 && voiceUrl.length === 0 && forwardId.length === 0) {
      return;
    }
    const time = event.time ?? Math.floor(Date.now() / 1000);
    const self = userId === this.selfId;
    const active = AppStorage.get<string>(StoreKeys.ActiveChatId);
    const viewing = active !== undefined && active === chatId;
    const chat = ChatStore.ensureChat(chatId, isGroup ? ChatType.Group : ChatType.Private,
      isGroup ? `群 ${groupId}` : sender);
    ChatStore.appendMessage(new ChatMessage(chatId, event.message_id ?? 0, userId, sender, text, time, self, imageUrl, voiceUrl, false, '', forwardId));
    ChatStore.touch(chatId, text, time, self || viewing ? 0 : 1);
    if (!self && !viewing && this.settings.vibrate && !chat.muted) {
      Compat.tap();
    }
  }

  /** Handles friend/group recall notices. */
  private handleNotice(event: OneBotMessageEvent): void {
    const type = event.notice_type ?? '';
    if (type !== 'friend_recall' && type !== 'group_recall') {
      return;
    }
    ChatStore.markRecalled(event.message_id ?? 0);
  }

  /** Reads one history page, accepting both the array and `{ messages }` shapes. */
  private async fetchHistory(chat: ChatSummary): Promise<OneBotHistoryItem[]> {
    const isGroup = chat.type === ChatType.Group;
    const numericId = parseInt(isGroup ? chat.id.substring(6) : chat.id.substring(8), 10);
    if (Number.isNaN(numericId)) {
      return [];
    }
    const body = isGroup
      ? JSON.stringify(new HistoryGroupBody(numericId, HISTORY_COUNT))
      : JSON.stringify(new HistoryPrivateBody(numericId, HISTORY_COUNT));
    const response = await this.request(isGroup ? '/get_group_msg_history' : '/get_friend_msg_history', body);
    if (response === undefined || response.data === undefined) {
      return [];
    }
    const data = response.data;
    if (Array.isArray(data)) {
      return data as OneBotHistoryItem[];
    }
    const wrapper = data as OneBotHistoryWrapper;
    return wrapper.messages === undefined ? [] : wrapper.messages;
  }

  /** One OneBot call, unwrapping the `data` field of the envelope. */
  private async call<T>(path: string, body: string | undefined): Promise<T | undefined> {
    const response = await this.request(path, body);
    if (response === undefined || response.status !== 'ok' || response.data === undefined) {
      return undefined;
    }
    return response.data as T;
  }

  /** One raw HTTP round trip against the NapCat HTTP endpoint. */
  private async request(path: string, body: string | undefined): Promise<OneBotResponse | undefined> {
    const base = this.settings.httpUrl.trim().replace(/\/+$/, '');
    if (base.length === 0) {
      return undefined;
    }
    const request = http.createHttp();
    try {
      const headers: Record<string, string> = {
        'Content-Type': 'application/json'
      };
      const token = this.settings.token.trim();
      if (token.length > 0) {
        headers['Authorization'] = `Bearer ${token}`;
      }
      const options: http.HttpRequestOptions = {
        method: body === undefined ? http.RequestMethod.GET : http.RequestMethod.POST,
        header: headers,
        connectTimeout: 8000,
        readTimeout: 8000
      };
      if (body !== undefined) {
        options.extraData = body;
      }
      const response = await request.request(`${base}${path}`, options);
      const text = response.result as string;
      return JSON.parse(text) as OneBotResponse;
    } catch (error) {
      console.error(`[qq-watch] ${path} failed: ${error}`);
      return undefined;
    } finally {
      request.destroy();
    }
  }

  /** Appends the access token as the query parameter OneBot 11 defines. */
  private withToken(url: string): string {
    const token = this.settings.token.trim();
    if (token.length === 0) {
      return url;
    }
    const separator = url.indexOf('?') >= 0 ? '&' : '?';
    return `${url}${separator}access_token=${encodeURIComponent(token)}`;
  }

  /** Preferred display name of a sender: group card, nickname, then user id. */
  private senderName(sender: OneBotSender | undefined, fallbackId: number): string {
    if (sender === undefined) {
      return `${fallbackId}`;
    }
    const card = sender.card;
    if (card !== undefined && card.length > 0) {
      return card;
    }
    if (sender.nickname !== undefined && sender.nickname.length > 0) {
      return sender.nickname;
    }
    return `${fallbackId}`;
  }

  /** Flattens a OneBot message array into the single line the watch renders. */
  static segmentsToText(message: OneBotSegment[] | undefined): string {
    if (message === undefined) {
      return '';
    }
    let text = '';
    for (const segment of message) {
      if (segment.type === 'text') {
        text += segment.data.text ?? '';
      } else if (segment.type === 'face') {
        text += '[表情]';
      } else if (segment.type === 'image') {
        text += '[图片]';
      } else if (segment.type === 'record') {
        text += '[语音]';
      } else if (segment.type === 'video') {
        text += '[视频]';
      } else if (segment.type === 'file') {
        text += '[文件]';
      } else if (segment.type === 'at') {
        text += `@${segment.data.qq ?? '某人'} `;
      } else if (segment.type === 'forward') {
        text += '[聊天记录]';
      }
    }
    return text.trim();
  }

  /** First remote image address of a message, empty when it has none. */
  static firstImageUrl(message: OneBotSegment[] | undefined): string {
    if (message === undefined) {
      return '';
    }
    for (const segment of message) {
      if (segment.type === 'image') {
        const url = segment.data.url;
        if (url !== undefined && url.length > 0) {
          return url;
        }
      }
    }
    return '';
  }

  /** First remote voice address of a message, empty when it has none. */
  static firstVoiceUrl(message: OneBotSegment[] | undefined): string {
    if (message === undefined) {
      return '';
    }
    for (const segment of message) {
      if (segment.type === 'record') {
        const url = segment.data.url;
        if (url !== undefined && url.length > 0) {
          return url;
        }
      }
    }
    return '';
  }

  /** Merged-forward id of a message, empty when it is not a chat record. */
  static firstForwardId(message: OneBotSegment[] | undefined): string {
    if (message === undefined) {
      return '';
    }
    for (const segment of message) {
      if (segment.type === 'forward') {
        const id = segment.data.id;
        if (id !== undefined && id.length > 0) {
          return id;
        }
      }
    }
    return '';
  }

  /** Builds one plain-text segment. */
  static textSegment(text: string): OneBotSegment {
    const data: OneBotSegmentData = { text: text };
    const segment: OneBotSegment = { type: 'text', data: data };
    return segment;
  }

  /** Builds one mention segment; a negative id means @all. */
  static atSegment(qq: number): OneBotSegment {
    const data: OneBotSegmentData = { qq: qq < 0 ? 'all' : `${qq}` };
    const segment: OneBotSegment = { type: 'at', data: data };
    return segment;
  }

  /** Builds one reply segment quoting a server-side message id. */
  static replySegment(messageId: number): OneBotSegment {
    const data: OneBotSegmentData = { id: `${messageId}` };
    const segment: OneBotSegment = { type: 'reply', data: data };
    return segment;
  }

  private scheduleReconnect(): void {
    if (this.manuallyClosed) {
      return;
    }
    this.clearReconnect();
    this.reconnectTimer = setTimeout(() => {
      this.reconnectTimer = -1;
      this.connect();
    }, RECONNECT_DELAY_MS);
  }

  private clearReconnect(): void {
    if (this.reconnectTimer !== -1) {
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = -1;
    }
  }

  private closeSocket(): void {
    const socket = this.socket;
    this.socket = undefined;
    if (socket === undefined) {
      return;
    }
    try {
      socket.off('open');
      socket.off('message');
      socket.off('close');
      socket.off('error');
      socket.close({ code: 1000, reason: 'client closing' }).catch(() => {
      });
    } catch (error) {
      console.error(`[qq-watch] closing the socket failed: ${error}`);
    }
  }
}
