import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AccountProfile } from '../model/Models';

/** Connection settings derived from one account profile. */
export class OneBotSettings {
  wsUrl: string = '';
  httpUrl: string = '';
  token: string = '';
  vibrate: boolean = true;

  /** True once both endpoints are filled in. */
  isConfigured(): boolean {
    return this.wsUrl.trim().length > 0 && this.httpUrl.trim().length > 0;
  }
}

/** Everything the settings page and the ability need to restore state. */
export class SettingsSnapshot {
  profiles: AccountProfile[] = [];
  activeId: string = '';
  vibrate: boolean = true;

  /** The currently selected profile, if any. */
  active(): AccountProfile | undefined {
    return this.profiles.find((profile: AccountProfile) => profile.id === this.activeId);
  }
}

const STORE_NAME: string = 'qq_watch_settings';
const KEY_PROFILES: string = 'profiles';
const KEY_ACTIVE: string = 'activeProfile';
const KEY_VIBRATE: string = 'vibrate';
const KEY_WS: string = 'wsUrl';
const KEY_HTTP: string = 'httpUrl';
const KEY_TOKEN: string = 'token';

/** Persists account profiles, the selected account, and the vibration preference. */
export class SettingsStore {
  private static prefs: preferences.Preferences | undefined = undefined;

  /** Creates a profile with a stable id. */
  static createProfile(name: string): AccountProfile {
    return new AccountProfile(`${Date.now()}_${Math.floor(Math.random() * 100000)}`, name);
  }

  /** Maps one profile to the runtime settings the client uses. */
  static toSettings(profile: AccountProfile, vibrate: boolean): OneBotSettings {
    const settings = new OneBotSettings();
    settings.wsUrl = profile.wsUrl;
    settings.httpUrl = profile.httpUrl;
    settings.token = profile.token;
    settings.vibrate = vibrate;
    return settings;
  }

  /** Reads all profiles; a legacy single-endpoint setup becomes the first profile. */
  static async load(context: common.Context): Promise<SettingsSnapshot> {
    const snapshot = new SettingsSnapshot();
    try {
      const prefs = await SettingsStore.store(context);
      if (prefs === undefined) {
        return snapshot;
      }
      const profilesRaw = await prefs.get(KEY_PROFILES, '[]');
      const activeRaw = await prefs.get(KEY_ACTIVE, '');
      const vibrateRaw = await prefs.get(KEY_VIBRATE, true);
      snapshot.profiles = JSON.parse(profilesRaw as string) as AccountProfile[];
      snapshot.activeId = activeRaw as string;
      snapshot.vibrate = vibrateRaw as boolean;
      if (snapshot.profiles.length === 0) {
        const legacy = SettingsStore.createProfile('默认账号');
        legacy.wsUrl = (await prefs.get(KEY_WS, '')) as string;
        legacy.httpUrl = (await prefs.get(KEY_HTTP, '')) as string;
        legacy.token = (await prefs.get(KEY_TOKEN, '')) as string;
        snapshot.profiles = [legacy];
        snapshot.activeId = legacy.id;
      }
      if (snapshot.active() === undefined) {
        snapshot.activeId = snapshot.profiles[0].id;
      }
    } catch (error) {
      console.error(`[qq-watch] reading settings failed: ${error}`);
      const fallback = SettingsStore.createProfile('默认账号');
      snapshot.profiles = [fallback];
      snapshot.activeId = fallback.id;
    }
    return snapshot;
  }

  /** Writes the profile list, the selected profile, and the vibration switch. */
  static async save(context: common.Context, snapshot: SettingsSnapshot): Promise<void> {
    try {
      const prefs = await SettingsStore.store(context);
      if (prefs === undefined) {
        return;
      }
      await prefs.put(KEY_PROFILES, JSON.stringify(snapshot.profiles));
      await prefs.put(KEY_ACTIVE, snapshot.activeId);
      await prefs.put(KEY_VIBRATE, snapshot.vibrate);
      await prefs.flush();
    } catch (error) {
      console.error(`[qq-watch] saving settings failed: ${error}`);
    }
  }

  /** Writes only the vibration switch. */
  static async saveVibrate(context: common.Context, vibrate: boolean): Promise<void> {
    try {
      const prefs = await SettingsStore.store(context);
      if (prefs === undefined) {
        return;
      }
      await prefs.put(KEY_VIBRATE, vibrate);
      await prefs.flush();
    } catch (error) {
      console.error(`[qq-watch] saving the vibration switch failed: ${error}`);
    }
  }

  private static async store(context: common.Context): Promise<preferences.Preferences | undefined> {
    try {
      let prefs = SettingsStore.prefs;
      if (prefs === undefined) {
        prefs = await preferences.getPreferences(context, STORE_NAME);
        SettingsStore.prefs = prefs;
      }
      return prefs;
    } catch (error) {
      console.error(`[qq-watch] opening settings storage failed: ${error}`);
      return undefined;
    }
  }
}
