import { common } from '@kit.AbilityKit';
import { ChatMessage, ChatSummary, ChatType, OneBotSegment, StoreKeys } from '../model/Models';
import { ChatStore } from '../service/ChatStore';
import { OneBotService } from '../service/OneBotService';
import { Compat } from '../common/Compat';
import { Format } from '../common/Format';
import { Ui } from '../common/Ui';
import { VoicePlayer } from '../common/VoicePlayer';
import { VoiceRecorder } from '../common/VoiceRecorder';

/**
 * One conversation: history plus live pushes, voice playback, reply quoting,
 * image previews, quick phrases, mention picking, forwarding, and a per-message
 * long-press action sheet.
 */
@Entry
@Component
struct Chat {
  @StorageLink('messages') messages: ChatMessage[] = [];
  @StorageLink('activeChatId') activeChatId: string = '';
  @State chatName: string = '会话';
  @State isGroup: boolean = false;
  @State draft: string = '';
  @State sending: boolean = false;
  @State panelOpen: boolean = false;
  @State replyMessageId: number = 0;
  @State replySender: string = '';
  @State replyPreview: string = '';
  @State previewUrl: string = '';
  @State playingUrl: string = '';
  @State mentionQq: number = 0;
  @State mentionName: string = '';
  @State msgSheetVisible: boolean = false;
  @State chatSheetVisible: boolean = false;
  @State forwardVisible: boolean = false;
  @State forwardMerged: boolean = false;
  @State forwardViewerVisible: boolean = false;
  @State forwardLines: string[] = [];
  @State searchActive: boolean = false;
  @State searchKeyword: string = '';
  @State recording: boolean = false;
  @State recordSeconds: number = 0;
  @State chatPinned: boolean = false;
  @State chatMuted: boolean = false;

  private recordTimer: number = -1;

  private actionMessage: ChatMessage | undefined = undefined;
  private forwardText: string = '';
  private chat: ChatSummary | undefined = undefined;
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const chat = ChatStore.find(this.activeChatId);
    if (chat !== undefined) {
      this.chat = chat;
      this.chatName = chat.name;
      this.isGroup = chat.type === ChatType.Group;
      this.chatPinned = chat.pinned;
      this.chatMuted = chat.muted;
    }
    ChatStore.markRead(this.activeChatId);
    this.refresh().catch((error: Error) => {
      console.error(`[qq-watch] refreshing the chat failed: ${error}`);
    });
  }

  onPageShow(): void {
    const qq = AppStorage.get<number>(StoreKeys.MentionQq);
    const name = AppStorage.get<string>(StoreKeys.MentionName);
    if (qq !== undefined && qq !== 0) {
      this.mentionQq = qq;
      this.mentionName = name === undefined ? '' : name;
      AppStorage.setOrCreate<number>(StoreKeys.MentionQq, 0);
      AppStorage.setOrCreate<string>(StoreKeys.MentionName, '');
    }
  }

  onPageHide(): void {
    this.playingUrl = '';
    VoicePlayer.shared().stop().catch((error: Error) => {
      console.error(`[qq-watch] stopping voice failed: ${error}`);
    });
    if (this.recording) {
      this.cancelRecording().catch((error: Error) => {
        console.error(`[qq-watch] cancelling the recording failed: ${error}`);
      });
    }
  }

  build() {
    Stack() {
      Column() {
        this.header()
        if (this.visibleMessages().length === 0) {
          this.emptyState()
        } else {
          this.messageList()
        }
        if (this.replyMessageId !== 0) {
          this.replyBar()
        }
        if (this.mentionQq !== 0) {
          this.mentionBar()
        }
        if (this.panelOpen) {
          this.quickPanel()
        }
        if (this.recording) {
          this.recordingBar()
        } else {
          this.composer()
        }
      }
      .width('72%')
      .height('72%')

      if (this.msgSheetVisible) {
        this.messageSheet()
      }
      if (this.chatSheetVisible) {
        this.chatSheet()
      }
      if (this.forwardVisible) {
        this.forwardPicker()
      }
      if (this.forwardViewerVisible) {
        this.forwardViewer()
      }
      if (this.previewUrl.length > 0) {
        this.preview()
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({ angle: 180, colors: [['#0B0E16', 0.0], ['#05060A', 1.0]] })
  }

  @Builder
  header() {
    Row() {
      Text('‹')
        .fontSize(20)
        .fontColor($r('app.color.qq_text'))
        .width(30)
        .height(30)
        .textAlign(TextAlign.Center)
        .borderRadius(15)
        .backgroundColor($r('app.color.qq_surface'))
        .onClick(() => {
          Compat.back();
        })
      if (this.searchActive) {
        TextInput({ placeholder: '搜索聊天记录', text: this.searchKeyword })
          .layoutWeight(1)
          .height(28)
          .fontSize(11)
          .fontColor($r('app.color.qq_text'))
          .placeholderColor($r('app.color.qq_text_tertiary'))
          .backgroundColor($r('app.color.qq_surface'))
          .borderRadius(14)
          .padding({ left: 10, right: 10 })
          .onChange((value: string) => {
            this.searchKeyword = value;
          })
        Text('取消')
          .fontSize(10)
          .fontColor($r('app.color.qq_accent'))
          .margin({ left: 6 })
          .onClick(() => {
            this.searchActive = false;
            this.searchKeyword = '';
          })
      } else {
        Text(this.chatName)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.qq_text'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: 2 })
        Text('⋯')
          .fontSize(16)
          .fontColor($r('app.color.qq_text_secondary'))
          .width(30)
          .height(30)
          .textAlign(TextAlign.Center)
          .borderRadius(15)
          .backgroundColor($r('app.color.qq_surface'))
          .onClick(() => {
            this.openChatSheet();
          })
      }
    }
    .width('100%')
    .height(32)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  messageList() {
    List({ scroller: this.scroller, space: 6 }) {
      ForEach(this.visibleMessages(), (message: ChatMessage, index: number) => {
        ListItem() {
          Column() {
            if (this.showTimeDivider(index)) {
              Text(Ui.shortTime(message.time))
                .fontSize(9)
                .fontColor($r('app.color.qq_text_tertiary'))
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .backgroundColor($r('app.color.qq_surface'))
                .borderRadius(8)
                .margin({ bottom: 4 })
            }
            this.bubble(message)
          }
          .width('100%')
        }
      }, (message: ChatMessage, index: number) => `${index}_${message.time}_${message.recalled}`)
    }
    .layoutWeight(1)
    .width('100%')
    .scrollBar(BarState.Off)
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  bubble(message: ChatMessage) {
    Column() {
      if (message.recalled) {
        Text(message.self ? '你撤回了一条消息' : '对方撤回了一条消息')
          .fontSize(9)
          .fontColor($r('app.color.qq_text_tertiary'))
      } else {
        if (this.isGroup && !message.self) {
          Text(message.sender)
            .fontSize(9)
            .fontColor($r('app.color.qq_text_secondary'))
            .margin({ bottom: 3, left: 2 })
        }
        if (message.replyTo.length > 0) {
          Text(`回复 ${Format.preview(message.replyTo)}`)
            .fontSize(9)
            .fontColor($r('app.color.qq_text_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .padding({ left: 6, right: 6, top: 3, bottom: 3 })
            .backgroundColor($r('app.color.qq_surface'))
            .borderRadius(6)
            .margin({ bottom: 3 })
        }
        if (message.imageUrl.length > 0) {
          Image(message.imageUrl)
            .width(112)
            .height(112)
            .objectFit(ImageFit.Cover)
            .borderRadius(12)
            .border({ width: 0.5, color: $r('app.color.qq_stroke') })
            .onClick(() => {
              if (!this.msgSheetVisible) {
                this.previewUrl = message.imageUrl;
              }
            })
        }
        if (message.voiceUrl.length > 0) {
          Row() {
            Text(this.playingUrl === message.voiceUrl ? '■' : '▶')
              .fontSize(11)
              .fontColor(message.self ? Color.White : $r('app.color.qq_accent'))
            Text(this.playingUrl === message.voiceUrl ? ' 播放中' : ' 语音')
              .fontSize(12)
              .fontColor(message.self ? Color.White : $r('app.color.qq_text'))
          }
          .padding({ left: 14, right: 16, top: 8, bottom: 8 })
          .backgroundColor(message.self ? $r('app.color.qq_accent') : $r('app.color.qq_surface'))
          .borderRadius(16)
          .border({ width: message.self ? 0 : 0.5, color: $r('app.color.qq_stroke') })
          .onClick(() => {
            this.toggleVoice(message);
          })
        }
        if (message.forwardId.length > 0) {
          Row() {
            Column()
              .width(2)
              .height(26)
              .borderRadius(1)
              .backgroundColor($r('app.color.qq_accent'))
              .margin({ right: 8 })
            Text('[聊天记录] 点击查看')
              .fontSize(12)
              .fontColor($r('app.color.qq_accent'))
          }
          .padding({ left: 10, right: 14, top: 9, bottom: 9 })
          .backgroundColor($r('app.color.qq_surface'))
          .borderRadius(10)
          .border({ width: 0.5, color: $r('app.color.qq_stroke') })
          .onClick(() => {
            this.openForward(message);
          })
        }
        if (message.text.length > 0 && !this.hidesText(message)) {
          Text(message.text)
            .fontSize(13)
            .lineHeight(19)
            .fontColor(message.self ? Color.White : $r('app.color.qq_text'))
            .padding({ left: 11, right: 11, top: 7, bottom: 7 })
            .borderRadius({
              topLeft: 14,
              topRight: 14,
              bottomLeft: message.self ? 14 : 4,
              bottomRight: message.self ? 4 : 14
            })
            .backgroundColor(message.self ? $r('app.color.qq_accent') : $r('app.color.qq_surface'))
            .border({ width: message.self ? 0 : 0.5, color: $r('app.color.qq_stroke') })
            .constraintSize({ maxWidth: '82%' })
            .margin({ top: message.imageUrl.length > 0 || message.voiceUrl.length > 0 ? 4 : 0 })
            .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 2 })
        }
      }
    }
    .width('100%')
    .alignItems(message.self ? HorizontalAlign.End : HorizontalAlign.Start)
    .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction((event: GestureEvent) => {
      if (!message.recalled) {
        this.openMessageSheet(message);
      }
    }))
  }

  @Builder
  emptyState() {
    Column() {
      Text('还没有消息')
        .fontSize(12)
        .fontColor($r('app.color.qq_text_secondary'))
      Text('重新进入会话可拉取最近 30 条')
        .fontSize(10)
        .fontColor($r('app.color.qq_text_tertiary'))
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  replyBar() {
    Row() {
      Text(`回复 ${this.replySender}: ${Format.preview(this.replyPreview)}`)
        .fontSize(9)
        .fontColor($r('app.color.qq_text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      Text('×')
        .fontSize(12)
        .fontColor($r('app.color.qq_text_secondary'))
        .width(20)
        .textAlign(TextAlign.Center)
        .onClick(() => {
          this.clearReply();
        })
    }
    .width('100%')
    .height(20)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  mentionBar() {
    Row() {
      Text(`＠${this.mentionName}`)
        .fontSize(9)
        .fontColor($r('app.color.qq_accent'))
        .maxLines(1)
        .layoutWeight(1)
      Text('×')
        .fontSize(12)
        .fontColor($r('app.color.qq_text_secondary'))
        .width(20)
        .textAlign(TextAlign.Center)
        .onClick(() => {
          this.clearMention();
        })
    }
    .width('100%')
    .height(20)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  quickPanel() {
    Column() {
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
        ForEach(this.quickPhrases(), (phrase: string) => {
          Text(phrase)
            .fontSize(10)
            .fontColor($r('app.color.qq_text'))
            .backgroundColor($r('app.color.qq_surface_high'))
            .borderRadius(9)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .margin(3)
            .onClick(() => {
              this.draft = phrase;
              this.panelOpen = false;
            })
        }, (phrase: string) => phrase)
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.emojis(), (emoji: string) => {
          Text(emoji)
            .fontSize(15)
            .margin(4)
            .onClick(() => {
              this.draft += emoji;
            })
        }, (emoji: string) => emoji)
      }
      .width('100%')

      Text('🎤 按住说话')
        .fontSize(11)
        .fontColor($r('app.color.qq_accent'))
        .width('100%')
        .height(26)
        .textAlign(TextAlign.Center)
        .margin({ top: 2 })
        .onClick(() => {
          this.startRecording();
        })
    }
    .width('100%')
    .padding({ left: 6, right: 6, top: 6, bottom: 6 })
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(14)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
    .margin({ bottom: 4 })
  }

  @Builder
  composer() {
    Row() {
      TextInput({ placeholder: '输入消息', text: this.draft })
        .layoutWeight(1)
        .height(36)
        .fontSize(12)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor($r('app.color.qq_surface'))
        .borderRadius(18)
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .padding({ left: 13, right: 13 })
        .onChange((value: string) => {
          this.draft = value;
        })
        .onSubmit(() => {
          this.send().catch((error: Error) => {
            console.error(`[qq-watch] sending failed: ${error}`);
          });
        })
      Text('＋')
        .fontSize(17)
        .fontColor($r('app.color.qq_text_secondary'))
        .width(30)
        .height(30)
        .textAlign(TextAlign.Center)
        .borderRadius(15)
        .backgroundColor($r('app.color.qq_surface'))
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .margin({ left: 6 })
        .onClick(() => {
          this.panelOpen = !this.panelOpen;
        })
      Button(this.sending ? '…' : '↑')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .height(36)
        .width(36)
        .borderRadius(18)
        .margin({ left: 6 })
        .backgroundColor(this.draft.trim().length > 0 ? $r('app.color.qq_accent') : $r('app.color.qq_surface_high'))
        .fontColor(this.draft.trim().length > 0 ? Color.White : $r('app.color.qq_text_tertiary'))
        .enabled(this.draft.trim().length > 0 && !this.sending)
        .onClick(() => {
          this.send().catch((error: Error) => {
            console.error(`[qq-watch] sending failed: ${error}`);
          });
        })
    }
    .width('100%')
    .height(42)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  recordingBar() {
    Row() {
      Text(`● ${this.recordSeconds}s / ${VoiceRecorder.maxSeconds}s`)
        .fontSize(11)
        .fontColor($r('app.color.qq_offline'))
      Blank()
      Text('取消')
        .fontSize(11)
        .fontColor($r('app.color.qq_text_secondary'))
        .padding({ left: 8, right: 8 })
        .onClick(() => {
          this.cancelRecording();
        })
      Button('发送')
        .fontSize(12)
        .height(30)
        .width(52)
        .backgroundColor($r('app.color.qq_accent'))
        .fontColor(Color.White)
        .onClick(() => {
          this.stopRecording();
        })
    }
    .width('100%')
    .height(40)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  messageSheet() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.msgSheetVisible = false;
        })
      Column() {
        Column()
          .width(32)
          .height(3)
          .borderRadius(2)
          .backgroundColor($r('app.color.qq_handle'))
          .margin({ top: 6, bottom: 4 })
        ForEach(this.messageActions(), (label: string) => {
          Text(label)
            .fontSize(13)
            .fontColor($r('app.color.qq_text'))
            .width('100%')
            .height(32)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.runMessageAction(label);
            })
        }, (label: string) => label)
        Text('取消')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(30)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.msgSheetVisible = false;
          })
      }
      .width('70%')
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(22)
      .border({ width: 0.5, color: $r('app.color.qq_stroke') })
      .shadow({ radius: 24, color: '#B3000000', offsetX: 0, offsetY: 8 })
      .padding({ left: 8, right: 8, top: 2, bottom: 8 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  chatSheet() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.chatSheetVisible = false;
        })
      Column() {
        Column()
          .width(32)
          .height(3)
          .borderRadius(2)
          .backgroundColor($r('app.color.qq_handle'))
          .margin({ top: 6, bottom: 4 })
        ForEach(this.chatActions(), (label: string) => {
          Text(label)
            .fontSize(13)
            .fontColor($r('app.color.qq_text'))
            .width('100%')
            .height(32)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.runChatAction(label);
            })
        }, (label: string) => label)
        Text('取消')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(30)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.chatSheetVisible = false;
          })
      }
      .width('70%')
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(22)
      .border({ width: 0.5, color: $r('app.color.qq_stroke') })
      .shadow({ radius: 24, color: '#B3000000', offsetX: 0, offsetY: 8 })
      .padding({ left: 8, right: 8, top: 2, bottom: 8 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  forwardPicker() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.forwardVisible = false;
        })
      Column() {
        Text('转发到')
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .margin({ top: 4, bottom: 4 })
        List({ space: 2 }) {
          ForEach(this.forwardTargets(), (chat: ChatSummary) => {
            ListItem() {
              Text(chat.name)
                .fontSize(12)
                .fontColor($r('app.color.qq_text'))
                .width('100%')
                .height(32)
                .textAlign(TextAlign.Center)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .onClick(() => {
                  this.forwardTo(chat);
                })
            }
          }, (chat: ChatSummary) => chat.id)
        }
        .height(150)
        .width('100%')
        .scrollBar(BarState.Off)
        Text('取消')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(30)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.forwardVisible = false;
          })
      }
      .width('76%')
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(16)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  forwardViewer() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.forwardViewerVisible = false;
        })
      Column() {
        Text('聊天记录')
          .fontSize(11)
          .fontColor($r('app.color.qq_text_secondary'))
          .margin({ top: 4, bottom: 4 })
        if (this.forwardLines.length === 0) {
          Text('读取中…')
            .fontSize(11)
            .fontColor($r('app.color.qq_text_secondary'))
            .height(80)
        } else {
          List({ space: 2 }) {
            ForEach(this.forwardLines, (line: string, index: number) => {
              ListItem() {
                Text(line)
                  .fontSize(11)
                  .fontColor($r('app.color.qq_text'))
                  .width('100%')
                  .padding({ left: 6, right: 6, top: 4, bottom: 4 })
                  .maxLines(3)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
            }, (line: string, index: number) => `${index}`)
          }
          .height(170)
          .width('100%')
          .scrollBar(BarState.Off)
        }
        Text('关闭')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(30)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.forwardViewerVisible = false;
          })
      }
      .width('80%')
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(16)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  preview() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Black)
      Image(this.previewUrl)
        .width('90%')
        .height('90%')
        .objectFit(ImageFit.Contain)
    }
    .width('100%')
    .height('100%')
    .onClick(() => {
      this.previewUrl = '';
    })
  }

  private async startRecording(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    const started = await VoiceRecorder.shared().start(context);
    if (!started) {
      Compat.toast('无法录音，请检查麦克风权限');
      return;
    }
    this.panelOpen = false;
    this.recording = true;
    this.recordSeconds = 0;
    this.recordTimer = setInterval(() => {
      this.recordSeconds += 1;
      if (this.recordSeconds >= VoiceRecorder.maxSeconds) {
        this.stopRecording().catch((error: Error) => {
          console.error(`[qq-watch] stopping the recording failed: ${error}`);
        });
      }
    }, 1000);
  }

  private async stopRecording(): Promise<void> {
    if (!this.recording) {
      return;
    }
    this.recording = false;
    this.clearRecordTimer();
    const base64 = await VoiceRecorder.shared().stop();
    if (base64.length === 0) {
      Compat.toast('录音失败');
      return;
    }
    const chat = this.chat;
    if (chat === undefined) {
      return;
    }
    const ok = await OneBotService.shared().sendRecord(chat, base64);
    Compat.toast(ok ? '语音已发送' : '该 NapCat 不接受手表录音');
  }

  private async cancelRecording(): Promise<void> {
    this.recording = false;
    this.clearRecordTimer();
    await VoiceRecorder.shared().cancel();
  }

  private clearRecordTimer(): void {
    if (this.recordTimer !== -1) {
      clearInterval(this.recordTimer);
      this.recordTimer = -1;
    }
  }

  private quickPhrases(): string[] {
    return ['收到', '好的', '稍等', '在路上', '哈哈', '晚安'];
  }

  private emojis(): string[] {
    return ['😀', '😂', '👍', '❤️', '🎉', '😭', '🙏', '👌'];
  }

  private showTimeDivider(index: number): boolean {
    const list = this.visibleMessages();
    if (index <= 0) {
      return true;
    }
    const current = list[index];
    const previous = list[index - 1];
    if (current === undefined || previous === undefined) {
      return false;
    }
    return current.time - previous.time > 300;
  }

  private visibleMessages(): ChatMessage[] {
    const key = this.searchActive ? this.searchKeyword.trim().toLowerCase() : '';
    return this.messages
      .filter((message: ChatMessage) => message.chatId === this.activeChatId)
      .filter((message: ChatMessage) => key.length === 0 || message.text.toLowerCase().indexOf(key) >= 0)
      .sort((a: ChatMessage, b: ChatMessage) => a.time - b.time);
  }

  private hidesText(message: ChatMessage): boolean {
    if (message.imageUrl.length > 0 && message.text === '[图片]') {
      return true;
    }
    if (message.voiceUrl.length > 0 && message.text === '[语音]') {
      return true;
    }
    if (message.forwardId.length > 0 && message.text === '[聊天记录]') {
      return true;
    }
    return false;
  }

  private messageActions(): string[] {
    const message = this.actionMessage;
    const actions: string[] = [];
    if (message === undefined) {
      return actions;
    }
    if (message.text.length > 0 && message.text !== '[图片]' && message.text !== '[语音]') {
      actions.push('复制');
      actions.push('转发');
      actions.push('合并转发');
    }
    if (message.messageId !== 0) {
      actions.push('回复');
    }
    if (this.isGroup && message.senderId !== 0 && !message.self) {
      actions.push('＠TA');
    }
    if (message.senderId !== 0 && !message.self) {
      actions.push('戳一戳');
    }
    if (message.messageId !== 0) {
      actions.push('👍');
    }
    if (message.self && message.messageId !== 0) {
      actions.push('撤回');
    }
    actions.push('删除');
    return actions;
  }

  private chatActions(): string[] {
    const actions: string[] = [];
    actions.push(this.chatPinned ? '取消置顶' : '置顶会话');
    actions.push(this.chatMuted ? '取消免打扰' : '消息免打扰');
    if (this.isGroup) {
      actions.push('群成员');
      actions.push('群公告');
      actions.push('群文件');
    } else {
      actions.push('点赞 TA');
    }
    actions.push('搜索聊天记录');
    actions.push('清空聊天记录');
    return actions;
  }

  private forwardTargets(): ChatSummary[] {
    return ChatStore.chats()
      .filter((chat: ChatSummary) => chat.id !== this.activeChatId)
      .slice(0, 12);
  }

  private runMessageAction(label: string): void {
    const message = this.actionMessage;
    this.msgSheetVisible = false;
    if (message === undefined) {
      return;
    }
    if (label === '复制') {
      Compat.copy(message.text);
    } else if (label === '转发') {
      this.forwardText = message.text;
      this.forwardMerged = false;
      this.forwardVisible = true;
    } else if (label === '合并转发') {
      this.forwardText = message.text;
      this.forwardMerged = true;
      this.forwardVisible = true;
    } else if (label === '回复') {
      this.replyMessageId = message.messageId;
      this.replySender = message.self ? '我' : message.sender;
      this.replyPreview = message.text;
    } else if (label === '＠TA') {
      this.mentionQq = message.senderId;
      this.mentionName = message.sender;
    } else if (label === '戳一戳') {
      this.poke(message);
    } else if (label === '👍') {
      this.emojiLike(message.messageId);
    } else if (label === '撤回') {
      this.doRecall(message.messageId);
    } else if (label === '删除') {
      ChatStore.removeMessage(message.chatId, message.messageId, message.time);
    }
  }

  private runChatAction(label: string): void {
    const chatId = this.activeChatId;
    this.chatSheetVisible = false;
    if (label === '置顶会话' || label === '取消置顶') {
      ChatStore.togglePin(chatId);
      this.syncChatState();
    } else if (label === '消息免打扰' || label === '取消免打扰') {
      ChatStore.toggleMute(chatId);
      this.syncChatState();
    } else if (label === '群成员') {
      Compat.openPage('pages/Members');
    } else if (label === '群公告') {
      Compat.openPage('pages/Notices');
    } else if (label === '群文件') {
      Compat.openPage('pages/Files');
    } else if (label === '点赞 TA') {
      this.likeChat();
    } else if (label === '搜索聊天记录') {
      this.searchActive = true;
    } else if (label === '清空聊天记录') {
      ChatStore.clearMessages(chatId);
    }
  }

  private openForward(message: ChatMessage): void {
    this.forwardLines = [];
    this.forwardViewerVisible = true;
    OneBotService.shared().forwardLines(message.forwardId).then((lines: string[]) => {
      this.forwardLines = lines.length > 0 ? lines : ['（没有可显示的文本内容）'];
    }).catch((error: Error) => {
      console.error(`[qq-watch] reading the chat record failed: ${error}`);
      Compat.toast('聊天记录读取失败');
    });
  }

  private async forwardTo(chat: ChatSummary): Promise<void> {
    this.forwardVisible = false;
    const text = this.forwardText;
    if (text.length === 0) {
      return;
    }
    const ok = this.forwardMerged
      ? await OneBotService.shared().sendMergedForward(chat, text)
      : await OneBotService.shared().sendText(chat, text);
    Compat.toast(ok ? `已转发给 ${chat.name}` : '转发失败');
  }

  private toggleVoice(message: ChatMessage): void {
    const player = VoicePlayer.shared();
    if (this.playingUrl === message.voiceUrl) {
      this.playingUrl = '';
      player.stop().catch((error: Error) => {
        console.error(`[qq-watch] stopping voice failed: ${error}`);
      });
      return;
    }
    this.playingUrl = message.voiceUrl;
    player.play(message.voiceUrl, () => {
      this.playingUrl = '';
    }).then((ok: boolean) => {
      if (!ok) {
        this.playingUrl = '';
        Compat.toast('语音播放失败');
      }
    }).catch((error: Error) => {
      this.playingUrl = '';
      console.error(`[qq-watch] playing voice failed: ${error}`);
    });
  }

  private async likeChat(): Promise<void> {
    const userId = parseInt(this.activeChatId.substring(8), 10);
    if (Number.isNaN(userId)) {
      return;
    }
    const ok = await OneBotService.shared().sendLike(userId, 10);
    Compat.toast(ok ? '已点赞 10 次' : '点赞失败');
  }

  private async emojiLike(messageId: number): Promise<void> {
    const ok = await OneBotService.shared().setEmojiLike(messageId, '128077');
    Compat.toast(ok ? '已回应 👍' : '回应失败');
  }

  private async poke(message: ChatMessage): Promise<void> {
    const chat = this.chat;
    if (chat === undefined) {
      return;
    }
    const ok = await OneBotService.shared().poke(chat, message.senderId);
    Compat.toast(ok ? '戳了戳对方' : '戳一戳失败');
  }

  private async doRecall(messageId: number): Promise<void> {
    const ok = await OneBotService.shared().recall(messageId);
    Compat.toast(ok ? '已撤回' : '撤回失败');
  }

  private syncChatState(): void {
    const chat = ChatStore.find(this.activeChatId);
    if (chat !== undefined) {
      this.chatPinned = chat.pinned;
      this.chatMuted = chat.muted;
    }
  }

  private clearReply(): void {
    this.replyMessageId = 0;
    this.replySender = '';
    this.replyPreview = '';
  }

  private clearMention(): void {
    this.mentionQq = 0;
    this.mentionName = '';
  }

  private openMessageSheet(message: ChatMessage): void {
    this.actionMessage = message;
    this.msgSheetVisible = true;
  }

  private openChatSheet(): void {
    this.syncChatState();
    this.chatSheetVisible = true;
  }

  private async refresh(): Promise<void> {
    const chat = this.chat;
    if (chat === undefined) {
      return;
    }
    await OneBotService.shared().loadHistory(chat);
    ChatStore.markRead(chat.id);
    OneBotService.shared().markChatRead(chat).catch((error: Error) => {
      console.error(`[qq-watch] reporting read state failed: ${error}`);
    });
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 80);
  }

  private async send(): Promise<void> {
    const chat = this.chat;
    const text = this.draft.trim();
    if (chat === undefined || text.length === 0 || this.sending) {
      return;
    }
    this.sending = true;
    const segments: OneBotSegment[] = [];
    if (this.replyMessageId !== 0) {
      segments.push(OneBotService.replySegment(this.replyMessageId));
    }
    if (this.mentionQq !== 0) {
      segments.push(OneBotService.atSegment(this.mentionQq));
    }
    segments.push(OneBotService.textSegment(text));
    const preview = this.replyMessageId !== 0 ? `${this.replySender}: ${this.replyPreview}` : '';
    const echo = this.mentionQq !== 0 ? `@${this.mentionName} ${text}` : text;
    const ok = await OneBotService.shared().sendSegments(chat, segments, echo, preview);
    this.sending = false;
    if (ok) {
      this.draft = '';
      this.clearReply();
      this.clearMention();
      setTimeout(() => {
        this.scroller.scrollEdge(Edge.Bottom);
      }, 60);
    } else {
      Compat.toast('发送失败，请检查连接');
    }
  }
}
