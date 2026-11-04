/**
 * Data model shared by the OneBot 11 protocol layer and the watch UI.
 * OneBot payload interfaces mirror the fields this client reads; unknown fields are ignored.
 */

/** Conversation kinds this client can open. */
export enum ChatType {
  Private = 'private',
  Group = 'group'
}

/** Connection states rendered by the UI. */
export class ConnState {
  static readonly Unconfigured: string = 'unconfigured';
  static readonly Connecting: string = 'connecting';
  static readonly Online: string = 'online';
  static readonly Offline: string = 'offline';
}

/** AppStorage keys used across pages. */
export class StoreKeys {
  static readonly Chats: string = 'chats';
  static readonly Messages: string = 'messages';
  static readonly ConnState: string = 'connState';
  static readonly ActiveChatId: string = 'activeChatId';
  static readonly MentionQq: string = 'mentionQq';
  static readonly MentionName: string = 'mentionName';
}

/** One segment payload of a OneBot 11 message array. */
export interface OneBotSegmentData {
  text?: string;
  qq?: string;
  id?: string;
  file?: string;
  url?: string;
}

/** One segment of a OneBot 11 message array. */
export interface OneBotSegment {
  type: string;
  data: OneBotSegmentData;
}

/** Sender block carried by message and history payloads. */
export interface OneBotSender {
  user_id: number;
  nickname: string;
  card?: string;
}

/** A message event or a recall notice pushed over the forward WebSocket. */
export interface OneBotMessageEvent {
  post_type: string;
  message_type?: string;
  notice_type?: string;
  sub_type?: string;
  time?: number;
  self_id?: number;
  message_id?: number;
  user_id?: number;
  group_id?: number;
  operator_id?: number;
  target_id?: number;
  message?: OneBotSegment[];
  raw_message?: string;
  sender?: OneBotSender;
}

/** One row returned by get_friend_msg_history / get_group_msg_history. */
export interface OneBotHistoryItem {
  message_id?: number;
  time?: number;
  user_id?: number;
  group_id?: number;
  message?: OneBotSegment[];
  sender?: OneBotSender;
}

/** Envelope of every OneBot 11 HTTP API answer. */
export interface OneBotResponse {
  status: string;
  retcode: number;
  data?: Object;
  message?: string;
}

/** Some OneBot servers wrap history rows as `data: { messages: [...] }`. */
export interface OneBotHistoryWrapper {
  messages?: OneBotHistoryItem[];
}

/** Answer of get_login_info. */
export interface OneBotLoginInfo {
  user_id: number;
  nickname: string;
}

/** Answer of send_private_msg / send_group_msg. */
export interface OneBotSendResult {
  message_id?: number;
}

/** One row of get_friend_list. */
export interface OneBotFriend {
  user_id: number;
  nickname: string;
  remark?: string;
}

/** One row of get_group_list. */
export interface OneBotGroup {
  group_id: number;
  group_name: string;
}

/** One row of get_group_member_list. */
export interface OneBotGroupMember {
  user_id: number;
  nickname: string;
  card?: string;
  role?: string;
}

/** Message body of a group notice. */
export interface OneBotNoticeBody {
  text?: string;
  images?: Object[];
}

/** One row of get_group_notice. */
export interface OneBotGroupNotice {
  notice_id?: string;
  sender_id?: number;
  publish_time?: number;
  message?: OneBotNoticeBody;
}

/** One node inside a merged-forward message. */
export interface OneBotForwardNodeData {
  name?: string;
  uin?: string;
  content?: OneBotSegment[];
}

/** Answer of get_forward_msg. */
export interface OneBotForwardResult {
  messages?: OneBotHistoryItem[];
}

/** One file row of get_group_root_files. */
export interface OneBotGroupFile {
  file_id?: string;
  file_name?: string;
  file_size?: number;
  busid?: number;
  upload_time?: number;
  uploader_name?: string;
}

/** Answer of get_group_root_files / get_group_files_by_folder. */
export interface OneBotGroupFilesResult {
  files?: OneBotGroupFile[];
  folders?: Object[];
}

/** One NapCat account the watch can switch between. */
export class AccountProfile {
  id: string;
  name: string;
  wsUrl: string;
  httpUrl: string;
  token: string;

  constructor(id: string, name: string) {
    this.id = id;
    this.name = name;
    this.wsUrl = '';
    this.httpUrl = '';
    this.token = '';
  }
}

/** A conversation row on the watch. */
export class ChatSummary {
  id: string;
  type: ChatType;
  name: string;
  lastText: string;
  lastTime: number;
  unread: number;
  pinned: boolean;
  muted: boolean;

  constructor(id: string, type: ChatType, name: string) {
    this.id = id;
    this.type = type;
    this.name = name;
    this.lastText = '';
    this.lastTime = 0;
    this.unread = 0;
    this.pinned = false;
    this.muted = false;
  }
}

/** One rendered message bubble. */
export class ChatMessage {
  chatId: string;
  messageId: number;
  senderId: number;
  sender: string;
  text: string;
  time: number;
  self: boolean;
  imageUrl: string;
  voiceUrl: string;
  recalled: boolean;
  replyTo: string;
  forwardId: string;

  constructor(chatId: string, messageId: number, senderId: number, sender: string, text: string, time: number,
    self: boolean, imageUrl: string = '', voiceUrl: string = '', recalled: boolean = false, replyTo: string = '',
    forwardId: string = '') {
    this.chatId = chatId;
    this.messageId = messageId;
    this.senderId = senderId;
    this.sender = sender;
    this.text = text;
    this.time = time;
    this.self = self;
    this.imageUrl = imageUrl;
    this.voiceUrl = voiceUrl;
    this.recalled = recalled;
    this.replyTo = replyTo;
    this.forwardId = forwardId;
  }
}
