import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { ChatMessage, ChatSummary, ChatType, StoreKeys } from '../model/Models';

const STORE_NAME: string = 'qq_watch_cache_v2';
const MESSAGE_LIMIT: number = 400;

/**
 * The watch's local conversation cache, kept per account profile:
 * summaries and message rows live in AppStorage so pages stay reactive,
 * while each profile's snapshot survives restarts under its own keys.
 */
export class ChatStore {
  private static prefs: preferences.Preferences | undefined = undefined;
  private static profileId: string = 'default';

  /** Loads the cache of one profile into AppStorage. */
  static async init(context: common.Context, profileId: string): Promise<void> {
    ChatStore.profileId = profileId;
    try {
      const prefs = await preferences.getPreferences(context, STORE_NAME);
      ChatStore.prefs = prefs;
    } catch (error) {
      console.error(`[qq-watch] opening the chat cache failed: ${error}`);
    }
    await ChatStore.reload();
  }

  /** Switches the active profile and republishes its cache. */
  static async switchProfile(profileId: string): Promise<void> {
    ChatStore.profileId = profileId;
    await ChatStore.reload();
  }

  /** Current conversation rows: pinned first, then newest activity. */
  static chats(): ChatSummary[] {
    const value = AppStorage.get<ChatSummary[]>(StoreKeys.Chats);
    return value === undefined ? [] : value;
  }

  /** Every cached message row. */
  static messages(): ChatMessage[] {
    const value = AppStorage.get<ChatMessage[]>(StoreKeys.Messages);
    return value === undefined ? [] : value;
  }

  /** Looks one conversation up by its `private_<id>` / `group_<id>` key. */
  static find(chatId: string): ChatSummary | undefined {
    return ChatStore.chats().find((chat: ChatSummary) => chat.id === chatId);
  }

  /** Rows of one conversation, oldest first. */
  static messagesOf(chatId: string): ChatMessage[] {
    return ChatStore.messages().filter((message: ChatMessage) => message.chatId === chatId);
  }

  /** Adds one conversation if it is not cached yet. */
  static ensureChat(chatId: string, type: ChatType, name: string): ChatSummary {
    const existing = ChatStore.find(chatId);
    if (existing !== undefined) {
      return existing;
    }
    const created = new ChatSummary(chatId, type, name);
    const next = ChatStore.chats().slice();
    next.push(created);
    ChatStore.setChats(next);
    return created;
  }

  /** Adds the contact list in one publish instead of one render per row. */
  static ensureChats(entries: ChatSummary[]): void {
    const map = new Map<string, ChatSummary>();
    for (const chat of ChatStore.chats()) {
      map.set(chat.id, chat);
    }
    let changed = false;
    for (const entry of entries) {
      const existing = map.get(entry.id);
      if (existing === undefined) {
        map.set(entry.id, entry);
        changed = true;
      } else if (existing.lastTime === 0 && existing.name !== entry.name) {
        existing.name = entry.name;
        changed = true;
      }
    }
    if (!changed) {
      return;
    }
    const next: ChatSummary[] = [];
    map.forEach((chat: ChatSummary) => {
      next.push(chat);
    });
    ChatStore.setChats(next);
  }

  /** Applies one new message to its conversation row. */
  static touch(chatId: string, text: string, time: number, unreadDelta: number): void {
    const chats = ChatStore.chats();
    const chat = chats.find((item: ChatSummary) => item.id === chatId);
    if (chat === undefined) {
      return;
    }
    chat.lastText = text;
    chat.lastTime = time;
    chat.unread = Math.max(0, chat.unread + unreadDelta);
    ChatStore.setChats(chats.slice());
  }

  /** Clears the unread badge of one conversation. */
  static markRead(chatId: string): void {
    const chats = ChatStore.chats();
    const chat = chats.find((item: ChatSummary) => item.id === chatId);
    if (chat === undefined || chat.unread === 0) {
      return;
    }
    chat.unread = 0;
    ChatStore.setChats(chats.slice());
  }

  /** Clears every unread badge. */
  static markAllRead(): void {
    const chats = ChatStore.chats();
    let changed = false;
    for (const chat of chats) {
      if (chat.unread > 0) {
        chat.unread = 0;
        changed = true;
      }
    }
    if (changed) {
      ChatStore.setChats(chats.slice());
    }
  }

  /** Total unread rows, shown in the home header. */
  static unreadTotal(): number {
    let total = 0;
    for (const chat of ChatStore.chats()) {
      total += chat.unread;
    }
    return total;
  }

  /** Pins or unpins a conversation; pinned rows move above the rest. */
  static togglePin(chatId: string): void {
    const chats = ChatStore.chats();
    const chat = chats.find((item: ChatSummary) => item.id === chatId);
    if (chat === undefined) {
      return;
    }
    chat.pinned = !chat.pinned;
    ChatStore.setChats(chats.slice());
  }

  /** Mutes or unmutes a conversation. */
  static toggleMute(chatId: string): void {
    const chats = ChatStore.chats();
    const chat = chats.find((item: ChatSummary) => item.id === chatId);
    if (chat === undefined) {
      return;
    }
    chat.muted = !chat.muted;
    ChatStore.setChats(chats.slice());
  }

  /** Removes a conversation together with its cached messages. */
  static deleteChat(chatId: string): void {
    const chats = ChatStore.chats().filter((chat: ChatSummary) => chat.id !== chatId);
    const messages = ChatStore.messages().filter((message: ChatMessage) => message.chatId !== chatId);
    AppStorage.setOrCreate<ChatSummary[]>(StoreKeys.Chats, chats);
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, messages);
    ChatStore.persist();
  }

  /** Drops the local rows of one conversation but keeps the conversation row. */
  static clearMessages(chatId: string): void {
    const messages = ChatStore.messages().filter((message: ChatMessage) => message.chatId !== chatId);
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, messages);
    const chats = ChatStore.chats();
    const chat = chats.find((item: ChatSummary) => item.id === chatId);
    if (chat !== undefined) {
      chat.lastText = '';
      chat.lastTime = 0;
      chat.unread = 0;
      AppStorage.setOrCreate<ChatSummary[]>(StoreKeys.Chats, chats.slice());
    }
    ChatStore.persist();
  }

  /** Drops every cached message but keeps the conversation list. */
  static clearAllMessages(): void {
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, []);
    const chats = ChatStore.chats();
    for (const chat of chats) {
      chat.lastText = '';
      chat.lastTime = 0;
      chat.unread = 0;
    }
    AppStorage.setOrCreate<ChatSummary[]>(StoreKeys.Chats, chats.slice());
    ChatStore.persist();
  }

  /** Appends one live message and trims the cache to its limit. */
  static appendMessage(message: ChatMessage): void {
    const all = ChatStore.messages().slice();
    all.push(message);
    const next = all.length > MESSAGE_LIMIT ? all.slice(all.length - MESSAGE_LIMIT) : all;
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, next);
    ChatStore.persist();
  }

  /** Replaces the cached rows of one conversation with a server history page. */
  static replaceMessages(chatId: string, list: ChatMessage[]): void {
    const kept = ChatStore.messages().filter((message: ChatMessage) => message.chatId !== chatId);
    const next = kept.concat(list);
    next.sort((a: ChatMessage, b: ChatMessage) => a.time - b.time);
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, next);
    ChatStore.persist();
  }

  /** Removes one message row, matched by conversation, id and timestamp. */
  static removeMessage(chatId: string, messageId: number, time: number): void {
    const next = ChatStore.messages().filter((message: ChatMessage) =>
      !(message.chatId === chatId && message.messageId === messageId && message.time === time));
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, next);
    ChatStore.persist();
  }

  /** Marks one message as recalled by either side. */
  static markRecalled(messageId: number): void {
    if (messageId === 0) {
      return;
    }
    const messages = ChatStore.messages();
    let changed = false;
    for (const message of messages) {
      if (message.messageId === messageId && !message.recalled) {
        message.recalled = true;
        changed = true;
      }
    }
    if (changed) {
      AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, messages.slice());
      ChatStore.persist();
    }
  }

  /** Re-sorts and publishes the current rows so a page picks up refreshed names. */
  static republish(): void {
    ChatStore.setChats(ChatStore.chats().slice());
  }

  private static async reload(): Promise<void> {
    let chats: ChatSummary[] = [];
    let messages: ChatMessage[] = [];
    const prefs = ChatStore.prefs;
    if (prefs !== undefined) {
      try {
        const chatsRaw = await prefs.get(ChatStore.chatsKey(), '[]');
        const messagesRaw = await prefs.get(ChatStore.messagesKey(), '[]');
        chats = JSON.parse(chatsRaw as string) as ChatSummary[];
        messages = JSON.parse(messagesRaw as string) as ChatMessage[];
      } catch (error) {
        console.error(`[qq-watch] reading the chat cache failed: ${error}`);
      }
    }
    AppStorage.setOrCreate<ChatSummary[]>(StoreKeys.Chats, chats);
    AppStorage.setOrCreate<ChatMessage[]>(StoreKeys.Messages, messages);
  }

  private static chatsKey(): string {
    return `chats_${ChatStore.profileId}`;
  }

  private static messagesKey(): string {
    return `messages_${ChatStore.profileId}`;
  }

  private static setChats(next: ChatSummary[]): void {
    next.sort((a: ChatSummary, b: ChatSummary) => {
      if (a.pinned !== b.pinned) {
        return a.pinned ? -1 : 1;
      }
      return b.lastTime - a.lastTime;
    });
    AppStorage.setOrCreate<ChatSummary[]>(StoreKeys.Chats, next);
    ChatStore.persist();
  }

  private static persist(): void {
    const prefs = ChatStore.prefs;
    if (prefs === undefined) {
      return;
    }
    const chats = JSON.stringify(ChatStore.chats());
    const messages = JSON.stringify(ChatStore.messages());
    prefs.put(ChatStore.chatsKey(), chats)
      .then(() => prefs.flush())
      .catch((error: Error) => {
        console.error(`[qq-watch] writing the chat cache failed: ${error}`);
      });
    prefs.put(ChatStore.messagesKey(), messages)
      .then(() => prefs.flush())
      .catch((error: Error) => {
        console.error(`[qq-watch] writing the message cache failed: ${error}`);
      });
  }
}
