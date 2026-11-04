import { ChatSummary, ConnState } from '../model/Models';
import { ChatStore } from '../service/ChatStore';
import { Compat } from '../common/Compat';
import { Format } from '../common/Format';
import { Ui } from '../common/Ui';

/**
 * Watch home: a compact brand header, a pill search field, and conversation rows
 * with colored avatars. Long-pressing a row opens pin / mute / delete actions.
 */
@Entry
@Component
struct Index {
  @StorageLink('chats') chats: ChatSummary[] = [];
  @StorageLink('connState') connState: string = ConnState.Offline;
  @State keyword: string = '';
  @State sheetVisible: boolean = false;
  @State sheetChatId: string = '';
  @State sheetTitle: string = '';
  @State sheetPinned: boolean = false;
  @State sheetMuted: boolean = false;

  private suppressTap: boolean = false;

  aboutToAppear(): void {
    ChatStore.republish();
  }

  build() {
    Stack() {
      Column() {
        this.header()
        this.searchBar()
        if (this.visibleChats().length === 0) {
          this.emptyState()
        } else {
          this.conversationList()
        }
      }
      .width('72%')
      .height('72%')

      if (this.sheetVisible) {
        this.chatSheet()
      }
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
    .linearGradient({ angle: 180, colors: [['#0B0E16', 0.0], ['#05060A', 1.0]] })
  }

  @Builder
  header() {
    Row() {
      Row()
        .width(7)
        .height(7)
        .borderRadius(4)
        .backgroundColor(this.statusColor())
        .shadow({ radius: 6, color: this.statusColor(), offsetX: 0, offsetY: 0 })
      Text('QQ')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.qq_text'))
        .letterSpacing(0.4)
        .margin({ left: 7 })
      if (this.unreadTotal() > 0) {
        Text(`${this.unreadTotal()}`)
          .fontSize(9)
          .fontColor(Color.White)
          .textAlign(TextAlign.Center)
          .height(16)
          .constraintSize({ minWidth: 16 })
          .padding({ left: 4, right: 4 })
          .borderRadius(8)
          .linearGradient({ angle: 135, colors: [['#2AA8FF', 0.0], ['#6C5CE7', 1.0]] })
          .margin({ left: 6 })
      }
      Blank()
      Text('⚙')
        .fontSize(14)
        .fontColor($r('app.color.qq_text_secondary'))
        .width(28)
        .height(28)
        .textAlign(TextAlign.Center)
        .borderRadius(14)
        .backgroundColor($r('app.color.qq_surface'))
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .onClick(() => {
          Compat.openPage('pages/Settings');
        })
    }
    .width('100%')
    .height(34)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  searchBar() {
    Row() {
      Text('⌕')
        .fontSize(15)
        .fontColor($r('app.color.qq_text_tertiary'))
        .margin({ left: 11, right: 5 })
      TextInput({ placeholder: '搜索会话', text: this.keyword })
        .layoutWeight(1)
        .height(30)
        .fontSize(11)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor(Color.Transparent)
        .padding({ right: 10 })
        .onChange((value: string) => {
          this.keyword = value;
        })
    }
    .width('100%')
    .height(32)
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(16)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
    .margin({ top: 2 })
  }

  @Builder
  conversationList() {
    List({ space: 2 }) {
      ForEach(this.visibleChats(), (chat: ChatSummary) => {
        ListItem() {
          this.chatRow(chat)
        }
      }, (chat: ChatSummary) => `${chat.id}_${chat.lastTime}_${chat.unread}_${chat.pinned}_${chat.muted}_${chat.name}`)
    }
    .layoutWeight(1)
    .width('100%')
    .margin({ top: 4 })
    .scrollBar(BarState.Off)
    .divider({ strokeWidth: 0.5, color: $r('app.color.qq_divider'), startMargin: 58, endMargin: 4 })
  }

  @Builder
  chatRow(chat: ChatSummary) {
    Row() {
      if (chat.pinned) {
        Column()
          .width(2)
          .height(20)
          .borderRadius(1)
          .backgroundColor($r('app.color.qq_accent'))
          .margin({ right: 6 })
      }
      Stack() {
        Row()
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor(Ui.avatarColor(chat.name))
          .opacity(chat.muted ? 0.65 : 1)
        Text(Ui.initial(chat.name))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .opacity(chat.muted ? 0.8 : 1)
      }
      Column() {
        Row() {
          Text(chat.name)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.qq_text'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (chat.muted) {
            Text('静')
              .fontSize(8)
              .fontColor($r('app.color.qq_text_tertiary'))
              .borderRadius(4)
              .backgroundColor($r('app.color.qq_surface_high'))
              .padding({ left: 3, right: 3 })
              .margin({ left: 3 })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(chat.lastText.length > 0 ? Format.preview(chat.lastText) : '暂无消息')
          .fontSize(11)
          .fontColor($r('app.color.qq_text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 9 })

      if (chat.unread > 0) {
        Text(`${chat.unread}`)
          .fontSize(9)
          .fontColor(Color.White)
          .textAlign(TextAlign.Center)
          .height(16)
          .constraintSize({ minWidth: 16 })
          .padding({ left: 4, right: 4 })
          .borderRadius(8)
          .linearGradient({ angle: 135, colors: [['#2AA8FF', 0.0], ['#6C5CE7', 1.0]] })
          .margin({ left: 4 })
      } else {
        Text(Format.time(chat.lastTime))
          .fontSize(9)
          .fontColor($r('app.color.qq_text_tertiary'))
          .margin({ left: 4 })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 4, right: 4 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.openChat(chat);
    })
    .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction((event: GestureEvent) => {
      this.openChatSheet(chat);
    }))
  }

  @Builder
  emptyState() {
    Column() {
      Stack() {
        Row()
          .width(68)
          .height(68)
          .borderRadius(34)
          .backgroundColor($r('app.color.qq_surface'))
          .border({ width: 0.8, color: $r('app.color.qq_stroke') })
        Text('QQ')
          .fontSize(21)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.qq_accent'))
      }
      Text(this.emptyTitle())
        .fontSize(13)
        .fontColor($r('app.color.qq_text'))
        .textAlign(TextAlign.Center)
        .margin({ top: 12 })
      Text(this.emptyHint())
        .fontSize(11)
        .fontColor($r('app.color.qq_text_secondary'))
        .textAlign(TextAlign.Center)
        .margin({ top: 4 })
      if (this.keyword.length === 0) {
        Button('连接设置')
          .fontSize(12)
          .height(30)
          .backgroundColor($r('app.color.qq_surface_high'))
          .fontColor($r('app.color.qq_text'))
          .borderRadius(15)
          .border({ width: 0.5, color: $r('app.color.qq_stroke') })
          .margin({ top: 14 })
          .onClick(() => {
            Compat.openPage('pages/Settings');
          })
      }
    }
    .layoutWeight(1)
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  chatSheet() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.sheetVisible = false;
        })
      Column() {
        Column()
          .width(32)
          .height(3)
          .borderRadius(2)
          .backgroundColor($r('app.color.qq_handle'))
          .margin({ top: 6, bottom: 4 })
        Text(this.sheetTitle)
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .textAlign(TextAlign.Center)
          .margin({ bottom: 2 })
        ForEach(this.chatSheetActions(), (label: string) => {
          Text(label)
            .fontSize(13)
            .fontColor($r('app.color.qq_text'))
            .width('100%')
            .height(36)
            .textAlign(TextAlign.Center)
            .borderRadius(10)
            .onClick(() => {
              this.runChatSheetAction(label);
            })
        }, (label: string) => label)
        Text('取消')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(34)
          .textAlign(TextAlign.Center)
          .borderRadius(10)
          .onClick(() => {
            this.sheetVisible = false;
          })
      }
      .width('76%')
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(22)
      .border({ width: 0.5, color: $r('app.color.qq_stroke') })
      .shadow({ radius: 24, color: '#B3000000', offsetX: 0, offsetY: 8 })
      .padding({ left: 8, right: 8, top: 2, bottom: 8 })
    }
    .width('100%')
    .height('100%')
  }

  private visibleChats(): ChatSummary[] {
    const key = this.keyword.trim().toLowerCase();
    if (key.length === 0) {
      return this.chats;
    }
    return this.chats.filter((chat: ChatSummary) => chat.name.toLowerCase().indexOf(key) >= 0);
  }

  private unreadTotal(): number {
    let total = 0;
    for (const chat of this.chats) {
      total += chat.unread;
    }
    return total;
  }

  private chatSheetActions(): string[] {
    const actions: string[] = [];
    actions.push(this.sheetPinned ? '取消置顶' : '置顶会话');
    actions.push(this.sheetMuted ? '取消免打扰' : '消息免打扰');
    actions.push('标记已读');
    actions.push('删除会话');
    return actions;
  }

  private runChatSheetAction(label: string): void {
    const chatId = this.sheetChatId;
    this.sheetVisible = false;
    if (label === '置顶会话' || label === '取消置顶') {
      ChatStore.togglePin(chatId);
    } else if (label === '消息免打扰' || label === '取消免打扰') {
      ChatStore.toggleMute(chatId);
    } else if (label === '标记已读') {
      ChatStore.markRead(chatId);
    } else if (label === '删除会话') {
      ChatStore.deleteChat(chatId);
    }
  }

  private openChatSheet(chat: ChatSummary): void {
    this.sheetChatId = chat.id;
    this.sheetTitle = chat.name;
    this.sheetPinned = chat.pinned;
    this.sheetMuted = chat.muted;
    this.sheetVisible = true;
    this.suppressTap = true;
    setTimeout(() => {
      this.suppressTap = false;
    }, 600);
  }

  private emptyTitle(): string {
    if (this.keyword.trim().length > 0) {
      return '没有匹配的会话';
    }
    if (this.connState === ConnState.Unconfigured) {
      return '还没有连接 NapCat';
    }
    if (this.connState === ConnState.Online) {
      return '暂无会话';
    }
    return '正在连接…';
  }

  private emptyHint(): string {
    if (this.keyword.trim().length > 0) {
      return '换个名字试试';
    }
    if (this.connState === ConnState.Unconfigured) {
      return '填写 WebSocket 与 HTTP 地址';
    }
    if (this.connState === ConnState.Online) {
      return '收到消息后会出现在这里';
    }
    return '检查地址与令牌，或轻点设置';
  }

  private statusColor(): ResourceColor {
    if (this.connState === ConnState.Online) {
      return $r('app.color.qq_online');
    }
    if (this.connState === ConnState.Connecting) {
      return $r('app.color.qq_accent');
    }
    return $r('app.color.qq_offline');
  }

  private openChat(chat: ChatSummary): void {
    if (this.suppressTap) {
      this.suppressTap = false;
      return;
    }
    AppStorage.setOrCreate<string>('activeChatId', chat.id);
    ChatStore.markRead(chat.id);
    Compat.openPage('pages/Chat');
  }
}
