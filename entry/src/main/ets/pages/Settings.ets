import { common } from '@kit.AbilityKit';
import { AccountProfile, ConnState } from '../model/Models';
import { Compat } from '../common/Compat';
import { ChatStore } from '../service/ChatStore';
import { OneBotSettings, SettingsSnapshot, SettingsStore } from '../service/SettingsStore';
import { OneBotService } from '../service/OneBotService';

/**
 * Connection settings with multiple NapCat accounts. Sections are cards so the
 * small watch screen reads as three short groups instead of one long form.
 */
@Entry
@Component
struct Settings {
  @StorageLink('connState') connState: string = ConnState.Offline;
  @State profiles: AccountProfile[] = [];
  @State activeId: string = '';
  @State profileName: string = '';
  @State wsUrl: string = '';
  @State httpUrl: string = '';
  @State token: string = '';
  @State vibrate: boolean = true;
  @State hint: string = '';
  @State confirmClear: boolean = false;
  @State accountSheetVisible: boolean = false;
  @State renameVisible: boolean = false;
  @State renameText: string = '';

  aboutToAppear(): void {
    const context = getContext(this) as common.UIAbilityContext;
    SettingsStore.load(context).then((snapshot: SettingsSnapshot) => {
      this.profiles = snapshot.profiles;
      this.activeId = snapshot.activeId;
      this.vibrate = snapshot.vibrate;
      const active = snapshot.active();
      if (active !== undefined) {
        this.profileName = active.name;
        this.wsUrl = active.wsUrl;
        this.httpUrl = active.httpUrl;
        this.token = active.token;
      }
    }).catch((error: Error) => {
      console.error(`[qq-watch] loading settings failed: ${error}`);
    });
  }

  build() {
    Stack() {
      Column() {
        this.header()
        Scroll() {
          Column() {
            this.accountCard()
            this.connectionCard()
            this.notifyCard()
            this.dataCard()
            if (this.hint.length > 0) {
              Text(this.hint)
                .fontSize(10)
                .fontColor($r('app.color.qq_accent'))
                .margin({ top: 2, bottom: 2 })
            }
            Button('保存并连接')
              .fontSize(12)
              .height(36)
              .width('100%')
              .margin({ top: 4 })
              .borderRadius(12)
              .backgroundColor($r('app.color.qq_accent'))
              .fontColor(Color.White)
              .shadow({ radius: 10, color: '#552AA8FF', offsetX: 0, offsetY: 4 })
              .onClick(() => {
                this.save().catch((error: Error) => {
                  console.error(`[qq-watch] saving the connection failed: ${error}`);
                });
              })
            Text(`${Compat.versionLine()} · 兼容 5.0–7.0`)
              .fontSize(9)
              .fontColor($r('app.color.qq_text_tertiary'))
              .width('100%')
              .textAlign(TextAlign.Center)
              .margin({ top: 10, bottom: 4 })
          }
          .width('100%')
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
      }
      .width('72%')
      .height('72%')

      if (this.accountSheetVisible) {
        this.accountSheet()
      }
      if (this.renameVisible) {
        this.renameSheet()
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
      Text('连接设置')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.qq_text'))
        .layoutWeight(1)
        .margin({ left: 8 })
    }
    .width('100%')
    .height(32)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  accountCard() {
    Column() {
      Row() {
        Text('账号')
          .fontSize(10)
          .fontColor($r('app.color.qq_text_tertiary'))
        Blank()
        Text(this.profileName.length > 0 ? this.profileName : '未命名账号')
          .fontSize(11)
          .fontColor($r('app.color.qq_text'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('切换 ›')
          .fontSize(10)
          .fontColor($r('app.color.qq_accent'))
          .margin({ left: 8 })
          .onClick(() => {
            this.accountSheetVisible = true;
          })
      }
      .width('100%')
      .height(26)
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(14)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
    .margin({ bottom: 8 })
  }

  @Builder
  connectionCard() {
    Column() {
      Text('WebSocket 地址')
        .fontSize(9)
        .fontColor($r('app.color.qq_text_tertiary'))
        .width('100%')
      TextInput({ placeholder: 'ws://192.168.1.10:3001', text: this.wsUrl })
        .height(32)
        .fontSize(12)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor($r('app.color.qq_bg_soft'))
        .borderRadius(9)
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .padding({ left: 10, right: 10 })
        .margin({ top: 4 })
        .onChange((value: string) => {
          this.wsUrl = value;
        })

      Text('HTTP 地址')
        .fontSize(9)
        .fontColor($r('app.color.qq_text_tertiary'))
        .width('100%')
        .margin({ top: 8 })
      TextInput({ placeholder: 'http://192.168.1.10:3000', text: this.httpUrl })
        .height(32)
        .fontSize(12)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor($r('app.color.qq_bg_soft'))
        .borderRadius(9)
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .padding({ left: 10, right: 10 })
        .margin({ top: 4 })
        .onChange((value: string) => {
          this.httpUrl = value;
        })

      Text('访问令牌（可留空）')
        .fontSize(9)
        .fontColor($r('app.color.qq_text_tertiary'))
        .width('100%')
        .margin({ top: 8 })
      TextInput({ placeholder: 'access token', text: this.token })
        .height(32)
        .fontSize(12)
        .fontColor($r('app.color.qq_text'))
        .placeholderColor($r('app.color.qq_text_tertiary'))
        .backgroundColor($r('app.color.qq_bg_soft'))
        .borderRadius(9)
        .border({ width: 0.5, color: $r('app.color.qq_stroke') })
        .padding({ left: 10, right: 10 })
        .margin({ top: 4 })
        .onChange((value: string) => {
          this.token = value;
        })

      Row() {
        Row()
          .width(6)
          .height(6)
          .borderRadius(3)
          .backgroundColor(this.statusColor())
        Text(this.statusText())
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .margin({ left: 6 })
        Blank()
        Text('断开')
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .onClick(() => {
            OneBotService.shared().disconnect();
          })
      }
      .width('100%')
      .height(26)
      .margin({ top: 8 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(10)
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(14)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
    .margin({ bottom: 8 })
  }

  @Builder
  notifyCard() {
    Column() {
      Row() {
        Text('新消息振动')
          .fontSize(11)
          .fontColor($r('app.color.qq_text'))
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.vibrate })
          .onChange((isOn: boolean) => {
            this.vibrate = isOn;
            this.applyVibrate(isOn);
          })
      }
      .width('100%')
      .height(34)
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(14)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
    .margin({ bottom: 8 })
  }

  @Builder
  dataCard() {
    Column() {
      Row() {
        Text('全部已读')
          .fontSize(11)
          .fontColor($r('app.color.qq_text'))
        Blank()
        Text('›')
          .fontSize(14)
          .fontColor($r('app.color.qq_text_tertiary'))
      }
      .width('100%')
      .height(32)
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        ChatStore.markAllRead();
        Compat.toast('已全部标记为已读');
      })
      Divider()
        .strokeWidth(0.5)
        .color($r('app.color.qq_divider'))
      Row() {
        Text(this.confirmClear ? '再点一次清空' : '清空本地缓存')
          .fontSize(11)
          .fontColor(this.confirmClear ? $r('app.color.qq_offline') : $r('app.color.qq_text'))
        Blank()
        Text('›')
          .fontSize(14)
          .fontColor($r('app.color.qq_text_tertiary'))
      }
      .width('100%')
      .height(32)
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        if (!this.confirmClear) {
          this.confirmClear = true;
          setTimeout(() => {
            this.confirmClear = false;
          }, 3000);
          return;
        }
        this.confirmClear = false;
        ChatStore.clearAllMessages();
        Compat.toast('本地消息已清空');
      })
      Divider()
        .strokeWidth(0.5)
        .color($r('app.color.qq_divider'))
      Row() {
        Text('接口调试')
          .fontSize(11)
          .fontColor($r('app.color.qq_text'))
        Blank()
        Text('›')
          .fontSize(14)
          .fontColor($r('app.color.qq_text_tertiary'))
      }
      .width('100%')
      .height(32)
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        Compat.openPage('pages/Api');
      })
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 2, bottom: 2 })
    .backgroundColor($r('app.color.qq_surface'))
    .borderRadius(14)
    .border({ width: 0.5, color: $r('app.color.qq_stroke') })
    .margin({ bottom: 8 })
  }

  @Builder
  accountSheet() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.accountSheetVisible = false;
        })
      Column() {
        Column()
          .width(32)
          .height(3)
          .borderRadius(2)
          .backgroundColor($r('app.color.qq_handle'))
          .margin({ top: 6, bottom: 4 })
        Text('切换账号')
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .margin({ bottom: 2 })
        List({ space: 2 }) {
          ForEach(this.profiles, (profile: AccountProfile) => {
            ListItem() {
              Text(profile.id === this.activeId ? `${profile.name} ✓` : profile.name)
                .fontSize(12)
                .fontColor(profile.id === this.activeId ? $r('app.color.qq_accent') : $r('app.color.qq_text'))
                .width('100%')
                .height(34)
                .textAlign(TextAlign.Center)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .borderRadius(10)
                .backgroundColor(profile.id === this.activeId ? $r('app.color.qq_surface_high') : Color.Transparent)
                .onClick(() => {
                  this.switchTo(profile.id).catch((error: Error) => {
                    console.error(`[qq-watch] switching accounts failed: ${error}`);
                  });
                })
            }
          }, (profile: AccountProfile) => profile.id)
        }
        .height(130)
        .width('100%')
        .scrollBar(BarState.Off)
        Text('＋ 新增账号')
          .fontSize(12)
          .fontColor($r('app.color.qq_text'))
          .width('100%')
          .height(34)
          .textAlign(TextAlign.Center)
          .borderRadius(10)
          .onClick(() => {
            this.addProfile().catch((error: Error) => {
              console.error(`[qq-watch] adding an account failed: ${error}`);
            });
          })
        Text('重命名当前账号')
          .fontSize(12)
          .fontColor($r('app.color.qq_text'))
          .width('100%')
          .height(32)
          .textAlign(TextAlign.Center)
          .borderRadius(10)
          .onClick(() => {
            this.renameText = this.profileName;
            this.accountSheetVisible = false;
            this.renameVisible = true;
          })
        if (this.profiles.length > 1) {
          Text('删除当前账号')
            .fontSize(12)
            .fontColor($r('app.color.qq_offline'))
            .width('100%')
            .height(32)
            .textAlign(TextAlign.Center)
            .borderRadius(10)
            .onClick(() => {
              this.removeProfile().catch((error: Error) => {
                console.error(`[qq-watch] removing an account failed: ${error}`);
              });
            })
        }
        Text('取消')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(34)
          .textAlign(TextAlign.Center)
          .borderRadius(10)
          .onClick(() => {
            this.accountSheetVisible = false;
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

  @Builder
  renameSheet() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.qq_scrim'))
        .onClick(() => {
          this.renameVisible = false;
        })
      Column() {
        Column()
          .width(32)
          .height(3)
          .borderRadius(2)
          .backgroundColor($r('app.color.qq_handle'))
          .margin({ top: 6, bottom: 6 })
        Text('账号名称')
          .fontSize(10)
          .fontColor($r('app.color.qq_text_secondary'))
          .margin({ bottom: 6 })
        TextInput({ placeholder: '给账号起个名字', text: this.renameText })
          .height(32)
          .fontSize(12)
          .fontColor($r('app.color.qq_text'))
          .placeholderColor($r('app.color.qq_text_tertiary'))
          .backgroundColor($r('app.color.qq_bg_soft'))
          .borderRadius(9)
          .border({ width: 0.5, color: $r('app.color.qq_stroke') })
          .padding({ left: 10, right: 10 })
          .onChange((value: string) => {
            this.renameText = value;
          })
        Text('保存')
          .fontSize(12)
          .fontColor($r('app.color.qq_accent'))
          .width('100%')
          .height(34)
          .textAlign(TextAlign.Center)
          .borderRadius(10)
          .margin({ top: 6 })
          .onClick(() => {
            this.saveName().catch((error: Error) => {
              console.error(`[qq-watch] renaming the account failed: ${error}`);
            });
          })
        Text('取消')
          .fontSize(12)
          .fontColor($r('app.color.qq_text_secondary'))
          .width('100%')
          .height(32)
          .textAlign(TextAlign.Center)
          .borderRadius(10)
          .onClick(() => {
            this.renameVisible = false;
          })
      }
      .width('76%')
      .backgroundColor($r('app.color.qq_surface'))
      .borderRadius(22)
      .border({ width: 0.5, color: $r('app.color.qq_stroke') })
      .shadow({ radius: 24, color: '#B3000000', offsetX: 0, offsetY: 8 })
      .padding({ left: 10, right: 10, top: 2, bottom: 8 })
    }
    .width('100%')
    .height('100%')
  }

  private buildSnapshot(): SettingsSnapshot {
    const snapshot = new SettingsSnapshot();
    const list: AccountProfile[] = [];
    for (const profile of this.profiles) {
      const copy = new AccountProfile(profile.id, profile.name);
      copy.wsUrl = profile.id === this.activeId ? this.wsUrl : profile.wsUrl;
      copy.httpUrl = profile.id === this.activeId ? this.httpUrl : profile.httpUrl;
      copy.token = profile.id === this.activeId ? this.token : profile.token;
      list.push(copy);
    }
    snapshot.profiles = list;
    snapshot.activeId = this.activeId;
    snapshot.vibrate = this.vibrate;
    return snapshot;
  }

  private async switchTo(id: string): Promise<void> {
    this.accountSheetVisible = false;
    if (id === this.activeId) {
      return;
    }
    const context = getContext(this) as common.UIAbilityContext;
    const snapshot = this.buildSnapshot();
    snapshot.activeId = id;
    await SettingsStore.save(context, snapshot);
    this.applySnapshot(snapshot);
    await ChatStore.switchProfile(id);
    this.reconnect(snapshot.active());
    this.hint = '已切换账号';
  }

  private async addProfile(): Promise<void> {
    this.accountSheetVisible = false;
    const context = getContext(this) as common.UIAbilityContext;
    const snapshot = this.buildSnapshot();
    const profile = SettingsStore.createProfile(`账号 ${snapshot.profiles.length + 1}`);
    snapshot.profiles.push(profile);
    snapshot.activeId = profile.id;
    await SettingsStore.save(context, snapshot);
    this.applySnapshot(snapshot);
    await ChatStore.switchProfile(profile.id);
    OneBotService.shared().disconnect();
    this.hint = '已新增账号，填写地址后保存';
  }

  private async removeProfile(): Promise<void> {
    this.accountSheetVisible = false;
    if (this.profiles.length <= 1) {
      return;
    }
    const context = getContext(this) as common.UIAbilityContext;
    const snapshot = this.buildSnapshot();
    const remaining = snapshot.profiles.filter((profile: AccountProfile) => profile.id !== snapshot.activeId);
    if (remaining.length === 0) {
      return;
    }
    snapshot.profiles = remaining;
    snapshot.activeId = remaining[0].id;
    await SettingsStore.save(context, snapshot);
    this.applySnapshot(snapshot);
    await ChatStore.switchProfile(snapshot.activeId);
    this.reconnect(snapshot.active());
    this.hint = '已删除当前账号';
  }

  private async saveName(): Promise<void> {
    const name = this.renameText.trim();
    this.renameVisible = false;
    if (name.length === 0) {
      return;
    }
    const context = getContext(this) as common.UIAbilityContext;
    const snapshot = this.buildSnapshot();
    for (const profile of snapshot.profiles) {
      if (profile.id === snapshot.activeId) {
        profile.name = name;
      }
    }
    await SettingsStore.save(context, snapshot);
    this.applySnapshot(snapshot);
    this.hint = '账号已重命名';
  }

  private applySnapshot(snapshot: SettingsSnapshot): void {
    this.profiles = snapshot.profiles;
    this.activeId = snapshot.activeId;
    this.vibrate = snapshot.vibrate;
    const active = snapshot.active();
    if (active !== undefined) {
      this.profileName = active.name;
      this.wsUrl = active.wsUrl;
      this.httpUrl = active.httpUrl;
      this.token = active.token;
    }
  }

  private reconnect(active: AccountProfile | undefined): void {
    const service = OneBotService.shared();
    if (active === undefined) {
      service.disconnect();
      return;
    }
    const settings: OneBotSettings = SettingsStore.toSettings(active, this.vibrate);
    service.applySettings(settings);
    service.disconnect();
    if (settings.isConfigured()) {
      service.connect();
    }
  }

  private applyVibrate(isOn: boolean): void {
    OneBotService.shared().setVibrate(isOn);
    const context = getContext(this) as common.UIAbilityContext;
    SettingsStore.saveVibrate(context, isOn).catch((error: Error) => {
      console.error(`[qq-watch] saving the vibration switch failed: ${error}`);
    });
  }

  private async save(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    const snapshot = this.buildSnapshot();
    const active = snapshot.active();
    if (active === undefined) {
      this.hint = '请先新增账号';
      return;
    }
    if (active.wsUrl.trim().length === 0 || active.httpUrl.trim().length === 0) {
      this.hint = '请先填写两个地址';
      return;
    }
    await SettingsStore.save(context, snapshot);
    const settings = SettingsStore.toSettings(active, this.vibrate);
    const service = OneBotService.shared();
    service.applySettings(settings);
    service.connect();
    this.hint = '已保存，正在连接…';
  }

  private statusText(): string {
    if (this.connState === ConnState.Online) {
      return '已连接 NapCat';
    }
    if (this.connState === ConnState.Connecting) {
      return '连接中…';
    }
    if (this.connState === ConnState.Unconfigured) {
      return '尚未配置';
    }
    return '未连接，会自动重试';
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
}
