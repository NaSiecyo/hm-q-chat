import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * Plays one received voice message at a time through AVPlayer.
 * The caller supplies the URL taken from the OneBot `record` segment and an
 * end callback so the bubble can drop its "playing" state.
 */
export class VoicePlayer {
  private static instance: VoicePlayer = new VoicePlayer();

  /** Process-wide player shared by every chat page. */
  static shared(): VoicePlayer {
    return VoicePlayer.instance;
  }

  private player: media.AVPlayer | undefined = undefined;
  private currentUrl: string = '';
  private endCallback: (() => void) | undefined = undefined;

  /** URL currently loaded, empty when idle. */
  playingUrl(): string {
    return this.currentUrl;
  }

  /** Starts playback, replacing any earlier clip. */
  async play(url: string, onEnd: () => void): Promise<boolean> {
    if (url.length === 0) {
      return false;
    }
    await this.stop();
    try {
      const player = await media.createAVPlayer();
      this.player = player;
      this.currentUrl = url;
      this.endCallback = onEnd;
      player.on('stateChange', (state: media.AVPlayerState, reason: media.StateChangeReason) => {
        if (state === 'initialized') {
          player.prepare().catch((error: Error) => {
            console.error(`[qq-watch] preparing voice failed: ${error}`);
            this.finish();
          });
        } else if (state === 'prepared') {
          player.play().catch((error: Error) => {
            console.error(`[qq-watch] starting voice failed: ${error}`);
            this.finish();
          });
        } else if (state === 'completed') {
          this.finish();
        }
      });
      player.on('error', (error: BusinessError) => {
        console.error(`[qq-watch] voice playback error: ${error.message}`);
        this.finish();
      });
      player.url = url;
      return true;
    } catch (error) {
      console.error(`[qq-watch] creating the voice player failed: ${error}`);
      this.player = undefined;
      this.currentUrl = '';
      this.endCallback = undefined;
      return false;
    }
  }

  /** Releases the player and clears the playing state. */
  async stop(): Promise<void> {
    const player = this.player;
    this.player = undefined;
    this.currentUrl = '';
    this.endCallback = undefined;
    if (player === undefined) {
      return;
    }
    try {
      await player.release();
    } catch (error) {
      console.error(`[qq-watch] releasing the voice player failed: ${error}`);
    }
  }

  private finish(): void {
    const callback = this.endCallback;
    const player = this.player;
    this.player = undefined;
    this.currentUrl = '';
    this.endCallback = undefined;
    if (player !== undefined) {
      player.release().catch((error: Error) => {
        console.error(`[qq-watch] releasing the voice player failed: ${error}`);
      });
    }
    if (callback !== undefined) {
      callback();
    }
  }
}
