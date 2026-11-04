import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { ConnState, StoreKeys } from '../model/Models';
import { ChatStore } from '../service/ChatStore';
import { SettingsSnapshot, SettingsStore } from '../service/SettingsStore';
import { OneBotService } from '../service/OneBotService';

const DOMAIN: number = 0x0000;
const TAG: string = 'QQWatch';

/** Restores the active account, its cached conversations, and starts the connection. */
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.bootstrap().catch((error: Error) => {
      hilog.error(DOMAIN, TAG, 'bootstrap failed: %{public}s', JSON.stringify(error));
    });
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      windowStage.getMainWindowSync().setWindowBackgroundColor('#000000');
    });
  }

  onDestroy(): void {
    OneBotService.shared().disconnect();
  }

  private async bootstrap(): Promise<void> {
    const snapshot: SettingsSnapshot = await SettingsStore.load(this.context);
    const active = snapshot.active();
    await ChatStore.init(this.context, active === undefined ? 'default' : active.id);
    if (active === undefined) {
      AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Unconfigured);
      return;
    }
    const settings = SettingsStore.toSettings(active, snapshot.vibrate);
    const service = OneBotService.shared();
    service.applySettings(settings);
    if (settings.isConfigured()) {
      service.connect();
    } else {
      AppStorage.setOrCreate<string>(StoreKeys.ConnState, ConnState.Unconfigured);
    }
  }
}
