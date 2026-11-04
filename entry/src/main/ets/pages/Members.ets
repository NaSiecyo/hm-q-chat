import { OneBotGroupMember, StoreKeys } from '../model/Models';
import { ChatStore } from '../service/ChatStore';
import { OneBotService } from '../service/OneBotService';
import { Compat } from '../common/Compat';
import { Ui } from '../common/Ui';

/**
 * Group member picker: tap a member to mention them in the open conversation.
 * The selection travels back through AppStorage because the chat page stays cached.
 */
@Entry
@Component
struct Members {
  @StorageLink('activeChatId') activeChatId: string = '';
  @State members: OneBotGroupMember[] = [];
  @State keyword: string = '';
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.load().catch((error: Error) => {
      console.error(`[qq-watch] loading group members failed: ${error}`);
      this.loading = false;
    });
  }

  build() {
    Stack() {
      Column() {
        this.header()
        this.searchBar()
        this.atAllRow()
        if (this.loading) {
          Text('读取中…')
            .fontSize(11)
            .fontColor($r('app.color.qq_text_secondary'))
            .layoutWeight(1)
            .width('100%')
            .textAlign(TextAlign.Center)
        } else if (this.visibleMembers().length === 0) {
          Text('没有可显示的成员')
            .fontSize(11)
            .fontColor($r('app.color.qq_text_secondary'))
            .layoutWeight(1)
            .width('100%')
            .textAlign(TextAlign.Center)
        } else {
          List({ space: 2 }) {
            ForEach(this.visibleMembers(), (member: OneBotGroupMember) => {
              ListItem() {
                this.memberRow(member)
              }
            }, (member: OneBotGroupMember) => `${member.user_id}`)
          }
          .layoutWeight(1)
          .width('100%')
          .margin({ top: 4 })
          .scrollBar(BarState.Off)
        }
      }
      .width('72%')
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
      Text('群成员')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.qq_text'))
        .layoutWeight(1)
        .margin({ left: 8 })
      Text(`${this.members.length}`)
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
  searchBar() {
    Row() {
      Text('⌕')
        .fontSize(15)
        .fontColor($r('app.color.qq_text_tertiary'))
        .margin({ left: 11, right: 5 })
      TextInput({ placeholder: '搜索成员', text: this.keyword })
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
  atAllRow() {
    Row() {
      Stack() {
        Row()
          .width(32)
          .height(32)
          .borderRadius(16)
          .backgroundColor($r('app.color.qq_surface_high'))
        Text('＠')
          .fontSize(14)
          .fontColor($r('app.color.qq_accent'))
      }
      Column() {
        Text('全体成员')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.qq_text'))
        Text('提醒所有人')
          .fontSize(9)
          .fontColor($r('app.color.qq_text_tertiary'))
          .margin({ top: 1 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 9 })
      Text('＠')
        .fontSize(14)
        .fontColor($r('app.color.qq_accent'))
    }
    .width('100%')
    .height(48)
    .padding({ left: 4, right: 6 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      AppStorage.setOrCreate<number>(StoreKeys.MentionQq, -1);
      AppStorage.setOrCreate<string>(StoreKeys.MentionName, '全体成员');
      Compat.back();
    })
  }

  @Builder
  memberRow(member: OneBotGroupMember) {
    Row() {
      Stack() {
        Row()
          .width(34)
          .height(34)
          .borderRadius(17)
          .backgroundColor(Ui.avatarColor(this.displayName(member)))
        Text(Ui.initial(this.displayName(member)))
          .fontSize(13)
          .fontColor(Color.White)
      }
      Text(this.displayName(member))
        .fontSize(12)
        .fontColor($r('app.color.qq_text'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .margin({ left: 9 })
      if (this.roleLabel(member).length > 0) {
        Text(this.roleLabel(member))
          .fontSize(8)
          .fontColor($r('app.color.qq_accent'))
          .padding({ left: 5, right: 5, top: 2, bottom: 2 })
          .backgroundColor($r('app.color.qq_surface'))
          .borderRadius(6)
          .border({ width: 0.5, color: $r('app.color.qq_stroke') })
      }
    }
    .width('100%')
    .height(46)
    .padding({ left: 4, right: 4 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.pick(member);
    })
  }

  private displayName(member: OneBotGroupMember): string {
    const card = member.card;
    if (card !== undefined && card.length > 0) {
      return card;
    }
    return member.nickname;
  }

  private roleLabel(member: OneBotGroupMember): string {
    if (member.role === 'owner') {
      return '群主';
    }
    if (member.role === 'admin') {
      return '管理';
    }
    return '';
  }

  private visibleMembers(): OneBotGroupMember[] {
    const key = this.keyword.trim().toLowerCase();
    if (key.length === 0) {
      return this.members;
    }
    return this.members.filter((member: OneBotGroupMember) =>
      this.displayName(member).toLowerCase().indexOf(key) >= 0);
  }

  private pick(member: OneBotGroupMember): void {
    AppStorage.setOrCreate<number>(StoreKeys.MentionQq, member.user_id);
    AppStorage.setOrCreate<string>(StoreKeys.MentionName, this.displayName(member));
    Compat.back();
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
    const list = await OneBotService.shared().groupMembers(groupId);
    this.members = list;
    this.loading = false;
  }
}
