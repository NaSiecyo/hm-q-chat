import { deviceInfo, pasteboard } from '@kit.BasicServicesKit';
import { promptAction, router } from '@kit.ArkUI';
import { vibrator } from '@kit.SensorServiceKit';

/**
 * The single seam for APIs that differ across HarmonyOS 5, 6 and 7.
 *
 * The app is built against the newest SDK but every call used at runtime exists
 * since API 12, so one HAP installs on HarmonyOS 5.0 through 7.x. Deprecated
 * surfaces (global promptAction, @ohos.router) are kept here only, so a future
 * migration to UIContext.getPromptAction()/Navigation touches this file alone.
 */
export class Compat {
  /** Lowest system API the HAP installs on: HarmonyOS 5.0.0. */
  static readonly MinApi: number = 12;
  /** Newest system API the compatibility pass was written against: HarmonyOS 7.0. */
  static readonly MaxTestedApi: number = 26;

  private static cachedApi: number = -1;

  /** Running system API level (`deviceInfo.sdkApiVersion`), cached for the process. */
  static apiLevel(): number {
    if (Compat.cachedApi < 0) {
      try {
        Compat.cachedApi = deviceInfo.sdkApiVersion;
      } catch (error) {
        console.error(`[qq-watch] reading the system API level failed: ${error}`);
        Compat.cachedApi = Compat.MinApi;
      }
    }
    return Compat.cachedApi;
  }

  /** Marketing family for an API level, used by the settings page. */
  static familyName(api: number): string {
    if (api >= 26) {
      return 'HarmonyOS 7';
    }
    if (api >= 20) {
      return 'HarmonyOS 6';
    }
    if (api >= 18) {
      return 'HarmonyOS 5.1';
    }
    if (api >= 12) {
      return 'HarmonyOS 5.0';
    }
    return '更早版本';
  }

  /** One line for the settings footer: `系统 API 26 · HarmonyOS 7`. */
  static versionLine(): string {
    const api = Compat.apiLevel();
    return `系统 API ${api} · ${Compat.familyName(api)}`;
  }

  /** Toast through the API-9 global promptAction, guarded on newer systems. */
  static toast(message: string): void {
    try {
      promptAction.showToast({ message: message, duration: 2000 });
    } catch (error) {
      console.error(`[qq-watch] toast failed: ${error}`);
    }
  }

  /** Copies text to the system clipboard. */
  static copy(text: string): void {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        Compat.toast('已复制');
      }).catch((error: Error) => {
        console.error(`[qq-watch] copying text failed: ${error}`);
        Compat.toast('复制失败');
      });
    } catch (error) {
      console.error(`[qq-watch] copying text failed: ${error}`);
    }
  }

  /** Short vibration for a new message; failures are silent. */
  static tap(): void {
    try {
      vibrator.startVibration({ type: 'time', duration: 60 }, { id: 0, usage: 'notification' }).catch((error: Error) => {
        console.error(`[qq-watch] vibration failed: ${error}`);
      });
    } catch (error) {
      console.error(`[qq-watch] vibration failed: ${error}`);
    }
  }

  /** Page navigation kept on @ohos.router, which still works on HarmonyOS 5–7. */
  static openPage(url: string): void {
    router.pushUrl({ url: url }).catch((error: Error) => {
      console.error(`[qq-watch] opening ${url} failed: ${error}`);
    });
  }

  /** Back navigation with the same guard. */
  static back(): void {
    try {
      router.back();
    } catch (error) {
      console.error(`[qq-watch] going back failed: ${error}`);
    }
  }
}
