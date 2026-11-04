import { ApiCatalog, ApiItem } from '../common/ApiCatalog';
import { OneBotService } from '../service/OneBotService';
import { Compat } from '../common/Compat';

/**
 * API console: the whole NapCat action catalog, searchable, with a JSON parameter
 * box and the raw response. Any endpoint the running NapCat exposes can be called
 * here, including ones without a dedicated watch screen.
 */
@Entry
@Component
struct Api {
  @State keyword: string = '';
  @State selectedAction: string = '';
  @State selectedTitle: string = '';
  @State paramsText: string = '{}';
  @State responseText: string = '';
  @State calling: boolean = false;

  build() {
    Stack() {
      Column() {
        this.header()
        if (this.selectedAction.length === 0) {
          this.searchBar()
          this.catalogList()
        } else {
          this.detail()
        }
      }
      .width('76%')
      .height('76%')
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
          if (this.selectedAction.length > 0) {
            this.selectedAction = '';
            this.responseText = '';
          } else {
            Compat.back();
          }
        })
      Text(this.selectedAction.length === 0 ? '接口调试' : '参数')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.qq_text'))
        .layoutWeight(1)
        .margin({ left: 8 })
      Text(this.selectedAction.length === 0 ? `${this.filtered().length}` : '/')
        .fontSize(10)
        .fontColor($r('app.color.qq_text_tertiary'))
    }
    .width('100%')
    .height(32)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  searchBar() {
    Row() {
      Text('⌕')
        .fontSize(15)
        .fontColor($r('app.color.qq_text_tertiary'))
        .margin({ left: 11, right: 5 })
      TextInput({ placeholder: '搜索接口', text: this.keyword })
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
  catalogList() {
    List({ space: 1 }) {
      ForEach(this.filtered(), (item: ApiItem) => {
        ListItem() {
          Row() {
            Text(item.action)
              .fontSize(10)
              .fontColor($r('app.color.qq_accent'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Text(item.title)
              .fontSize(9)
              .fontColor($r('app.color.qq_text_tertiary'))
              .maxLines(1)
              .margin({ left: 6 })
          }
          .width('100%')
          .height(34)
          .padding({ left: 6, right: 6 })
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            this.select(item);
          })
        }
      }, (item: ApiItem) => item.action)
    }
    .layoutWeight(1)
    .width('100%')
    .margin({ top: 4 })
    .scrollBar(BarState.Off)
  }

  @Builder
  detail() {
    Column() {
      Row() {
        Text(this.selectedAction)
          .fontSize(11)
          .fontColor($r('app.color.qq_accent'))
          .maxLines(1)
          .layoutWeight(1)
        Text(this.selectedTitle)
          .fontSize(9)
          .fontColor($r('app.color.qq_text_tertiary'))
          .margin({ left: 6 })
      }
      .width('100%')
      .height(24)
      .alignItems(VerticalAlign.Center)

      Text('参数 JSON')
        .fontSize(9)
        .fontColor($r('app.color.qq_text_tertiary'))
        .width('100%')
      TextArea({ placeholder: '{"group_id": 0}', text: this.paramsText })
        .width('100%')
        .height(74)
        .fontSize(10)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor($r('app.color.qq_surface'))
        .borderRadius(10)
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .padding(8)
        .margin({ top: 2 })
        .onChange((value: string) => {
          this.paramsText = value;
        })

      Row() {
        Button(this.calling ? '调用中…' : '调用')
          .fontSize(11)
          .height(30)
          .layoutWeight(1)
          .borderRadius(10)
          .backgroundColor($r('app.color.qq_accent'))
          .fontColor(Color.White)
          .enabled(!this.calling)
          .onClick(() => {
            this.call().catch((error: Error) => {
              console.error(`[qq-watch] calling the action failed: ${error}`);
            });
          })
        Text('复制结果')
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .height(30)
          .padding({ left: 10, right: 10 })
          .textAlign(TextAlign.Center)
          .onClick(() => {
            Compat.copy(this.responseText);
          })
      }
      .width('100%')
      .height(34)
      .margin({ top: 4 })
      .alignItems(VerticalAlign.Center)

      Text('返回')
        .fontSize(9)
        .fontColor($r('app.color.qq_text_tertiary'))
        .width('100%')
        .margin({ top: 4 })
      Scroll() {
        Text(this.responseText.length === 0 ? '（还没有调用结果）' : this.responseText)
          .fontSize(9)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .margin({ top: 2 })
      .padding(6)
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(10)
      .border({ width: 0.5, color: $r('app.color.qq_stroke') })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding({ top: 2 })
  }

  private filtered(): ApiItem[] {
    const key = this.keyword.trim().toLowerCase();
    const all = ApiCatalog.all();
    if (key.length === 0) {
      return all;
    }
    return all.filter((item: ApiItem) =>
      item.action.toLowerCase().indexOf(key) >= 0 || item.title.toLowerCase().indexOf(key) >= 0);
  }

  private select(item: ApiItem): void {
    this.selectedAction = item.action;
    this.selectedTitle = item.title;
    this.paramsText = item.params;
    this.responseText = '';
  }

  private async call(): Promise<void> {
    if (this.calling) {
      return;
    }
    this.calling = true;
    this.responseText = '调用中…';
    const result = await OneBotService.shared().callAction(this.selectedAction, this.paramsText);
    this.responseText = result;
    this.calling = false;
  }
}
