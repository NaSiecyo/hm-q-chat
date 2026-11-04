import { OneBotGroupNotice } from '../model/Models';
import { ChatStore } from '../service/ChatStore';
import { OneBotService } from '../service/OneBotService';
import { Compat } from '../common/Compat';
import { Format } from '../common/Format';

/**
 * Group notices for the conversation in AppStorage, newest first.
 */
@Entry
@Component
struct Notices {
  @StorageLink('activeChatId') activeChatId: string = '';
  @State notices: OneBotGroupNotice[] = [];
  @State loading: boolean = true;
  @State draft: string = '';

  aboutToAppear(): void {
    this.load().catch((error: Error) => {
      console.error(`[qq-watch] loading group notices failed: ${error}`);
      this.loading = false;
    });
  }

  build() {
    Stack() {
      Column() {
        this.header()
        if (this.loading) {
          Text('读取中…')
            .fontSize(11)
            .fontColor($r('app.color.qq_text_secondary'))
            .layoutWeight(1)
            .width('100%')
            .textAlign(TextAlign.Center)
        } else if (this.notices.length === 0) {
          Text('暂无群公告')
            .fontSize(11)
            .fontColor($r('app.color.qq_text_secondary'))
            .layoutWeight(1)
            .width('100%')
            .textAlign(TextAlign.Center)
        } else {
          List({ space: 6 }) {
            ForEach(this.notices, (notice: OneBotGroupNotice, index: number) => {
              ListItem() {
                this.noticeCard(notice)
              }
            }, (notice: OneBotGroupNotice, index: number) => `${index}_${notice.publish_time ?? 0}`)
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .padding({ top: 4, bottom: 4 })
        }
        this.composer()
      }
      .width('72%')
      .height('72%')
    }
    .width('100%')
    .height('100%')
    .linearGradient({ angle: 180, colors: [['#0B0E16', 0.0], ['#05060A', 1.0]] })
  }

  @Builder
  composer() {
    Row() {
      TextInput({ placeholder: '发布群公告…', text: this.draft })
        .layoutWeight(1)
        .height(30)
        .fontSize(10)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor($r('app.color.qq_surface'))
        .borderRadius(15)
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .padding({ left: 11, right: 11 })
        .onChange((value: string) => {
          this.draft = value;
        })
      Button('发布')
        .fontSize(11)
        .height(28)
        .width(46)
        .borderRadius(14)
        .margin({ left: 6 })
        .backgroundColor(this.draft.trim().length > 0 ? $r('app.color.qq_accent') : $r('app.color.qq_surface_high'))
        .fontColor(this.draft.trim().length > 0 ? Color.White : $r('app.color.qq_text_tertiary'))
        .enabled(this.draft.trim().length > 0)
        .onClick(() => {
          this.publish().catch((error: Error) => {
            console.error(`[qq-watch] publishing the notice failed: ${error}`);
          });
        })
    }
    .width('100%')
    .height(36)
    .alignItems(VerticalAlign.Center)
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
      Text('群公告')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.qq_text'))
        .layoutWeight(1)
        .margin({ left: 2 })
    }
    .width('100%')
    .height(32)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  noticeCard(notice: OneBotGroupNotice) {
    Column() {
      Text(this.noticeText(notice))
        .fontSize(11)
        .lineHeight(16)
        .fontColor($r('app.color.qq_text'))
        .maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      Text(Format.time(notice.publish_time ?? 0))
        .fontSize(9)
        .fontColor($r('app.color.qq_text_tertiary'))
        .margin({ top: 4 })
    }
    .width('100%')
    .padding(10)
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(12)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
  }

  private noticeText(notice: OneBotGroupNotice): string {
    const body = notice.message;
    if (body === undefined) {
      return '（无内容）';
    }
    const text = body.text;
    if (text !== undefined && text.length > 0) {
      return text;
    }
    return '（图片公告）';
  }

  private async publish(): Promise<void> {
    const text = this.draft.trim();
    if (text.length === 0) {
      return;
    }
    const chat = ChatStore.find(this.activeChatId);
    if (chat === undefined) {
      return;
    }
    const groupId = parseInt(chat.id.substring(6), 10);
    if (Number.isNaN(groupId)) {
      return;
    }
    const ok = await OneBotService.shared().sendGroupNotice(groupId, text);
    Compat.toast(ok ? '公告已发布' : '发布失败（需要管理员权限）');
    if (ok) {
      this.draft = '';
      await this.load();
    }
  }

  private async load(): Promise<void> {
    const chat = ChatStore.find(this.activeChatId);
    if (chat === undefined) {
      this.loading = false;
      return;
    }
    const groupId = parseInt(chat.id.substring(6), 10);
    if (Number.isNaN(groupId)) {
      this.loading = false;
      return;
    }
    const list = await OneBotService.shared().groupNotices(groupId);
    list.sort((a: OneBotGroupNotice, b: OneBotGroupNotice) => (b.publish_time ?? 0) - (a.publish_time ?? 0));
    this.notices = list;
    this.loading = false;
  }
}
