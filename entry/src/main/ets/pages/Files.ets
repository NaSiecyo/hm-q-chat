import { OneBotGroupFile } from '../model/Models';
import { ChatStore } from '../service/ChatStore';
import { OneBotService } from '../service/OneBotService';
import { Compat } from '../common/Compat';

/**
 * Group files in the current conversation's root folder. Tapping a file resolves
 * its download URL and copies it to the clipboard.
 */
@Entry
@Component
struct Files {
  @StorageLink('activeChatId') activeChatId: string = '';
  @State files: OneBotGroupFile[] = [];
  @State loading: boolean = true;
  @State groupId: number = 0;

  aboutToAppear(): void {
    this.load().catch((error: Error) => {
      console.error(`[qq-watch] loading group files failed: ${error}`);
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
        } else if (this.files.length === 0) {
          Text('群文件是空的，或该 NapCat 未开启文件接口')
            .fontSize(10)
            .fontColor($r('app.color.qq_text_secondary'))
            .layoutWeight(1)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ left: 12, right: 12 })
        } else {
          List({ space: 2 }) {
            ForEach(this.files, (file: OneBotGroupFile) => {
              ListItem() {
                this.fileRow(file)
              }
            }, (file: OneBotGroupFile) => `${file.file_id}_${file.busid}`)
          }
          .layoutWeight(1)
          .width('100%')
          .margin({ top: 4 })
          .scrollBar(BarState.Off)
        }
      }
      .width('76%')
      .height('72%')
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
      Text('群文件')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.qq_text'))
        .layoutWeight(1)
        .margin({ left: 8 })
      Text(`${this.files.length}`)
        .fontSize(10)
        .fontColor($r('app.color.qq_text_tertiary'))
        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        .backgroundColor($r('app.color.qq_surface'))
        .borderRadius(9)
    }
    .width('100%')
    .height(32)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  fileRow(file: OneBotGroupFile) {
    Row() {
      Stack() {
        Row()
          .width(30)
          .height(30)
          .borderRadius(9)
          .backgroundColor($r('app.color.qq_surface_high'))
        Text('档')
          .fontSize(12)
          .fontColor($r('app.color.qq_accent'))
      }
      Column() {
        Text(file.file_name === undefined ? '未命名文件' : file.file_name)
          .fontSize(11)
          .fontColor($r('app.color.qq_text'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${this.sizeText(file.file_size)} · ${file.uploader_name === undefined ? '未知' : file.uploader_name}`)
          .fontSize(9)
          .fontColor($r('app.color.qq_text_tertiary'))
          .maxLines(1)
          .margin({ top: 1 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 8 })
      Text('↧')
        .fontSize(14)
        .fontColor($r('app.color.qq_accent'))
    }
    .width('100%')
    .height(48)
    .padding({ left: 4, right: 6 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.copyUrl(file);
    })
  }

  private sizeText(bytes: number | undefined): string {
    if (bytes === undefined || bytes <= 0) {
      return '未知大小';
    }
    if (bytes < 1024) {
      return `${bytes} B`;
    }
    if (bytes < 1024 * 1024) {
      return `${Math.round(bytes / 1024)} KB`;
    }
    return `${Math.round(bytes / 1024 / 1024)} MB`;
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
    this.groupId = groupId;
    this.files = await OneBotService.shared().groupRootFiles(groupId);
    this.loading = false;
  }

  private async copyUrl(file: OneBotGroupFile): Promise<void> {
    const fileId = file.file_id === undefined ? '' : file.file_id;
    if (fileId.length === 0) {
      Compat.toast('这个文件没有 file_id');
      return;
    }
    const url = await OneBotService.shared().groupFileUrl(this.groupId, fileId, file.busid === undefined ? 0 : file.busid);
    if (url.length === 0) {
      Compat.toast('获取下载链接失败');
      return;
    }
    Compat.copy(url);
  }
}
