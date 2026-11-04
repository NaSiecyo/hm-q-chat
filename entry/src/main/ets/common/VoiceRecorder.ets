import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';
import { util } from '@kit.ArkTS';

const MAX_RECORD_SECONDS_SHOWN: number = 30;

/**
 * Best-effort voice recorder: captures AAC in an m4a container into the app cache
 * and returns it as base64, which is the only channel a watch app can hand audio to
 * a NapCat instance running on another machine. NapCat support for base64 records
 * varies by version, so the caller must treat a failed send as expected.
 */
export class VoiceRecorder {
  private static instance: VoiceRecorder = new VoiceRecorder();

  /** Process-wide recorder shared by the chat page. */
  static shared(): VoiceRecorder {
    return VoiceRecorder.instance;
  }

  /** Longest clip the UI allows, in seconds. */
  static readonly maxSeconds: number = MAX_RECORD_SECONDS_SHOWN;

  private recorder: media.AVRecorder | undefined = undefined;
  private path: string = '';
  private writeFd: number = -1;
  private recording: boolean = false;

  /** True while a clip is being captured. */
  isRecording(): boolean {
    return this.recording;
  }

  /** Asks for the microphone, then starts a new clip. */
  async start(context: common.Context): Promise<boolean> {
    if (this.recording) {
      return true;
    }
    const granted = await VoiceRecorder.ensureMicrophone(context);
    if (!granted) {
      return false;
    }
    try {
      this.path = `${context.cacheDir}/voice_${Date.now()}.m4a`;
      const file = fs.openSync(this.path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      this.writeFd = file.fd;
      const recorder = await media.createAVRecorder();
      const profile: media.AVRecorderProfile = {
        audioBitrate: 48000,
        audioChannels: 1,
        audioCodec: media.CodecMimeType.AUDIO_AAC,
        audioSampleRate: 16000,
        fileFormat: media.ContainerFormatType.CFT_MPEG_4A
      };
      const config: media.AVRecorderConfig = {
        audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
        profile: profile,
        url: `fd://${this.writeFd}`
      };
      await recorder.prepare(config);
      await recorder.start();
      this.recorder = recorder;
      this.recording = true;
      return true;
    } catch (error) {
      console.error(`[qq-watch] starting the recorder failed: ${error}`);
      await this.cancel();
      return false;
    }
  }

  /** Stops the clip and returns its base64 payload, empty on failure. */
  async stop(): Promise<string> {
    const recorder = this.recorder;
    const path = this.path;
    this.recorder = undefined;
    this.recording = false;
    this.path = '';
    if (recorder !== undefined) {
      try {
        await recorder.stop();
        await recorder.release();
      } catch (error) {
        console.error(`[qq-watch] stopping the recorder failed: ${error}`);
      }
    }
    VoiceRecorder.closeFd(this.writeFd);
    this.writeFd = -1;
    return VoiceRecorder.readBase64(path);
  }

  /** Drops the current clip. */
  async cancel(): Promise<void> {
    const recorder = this.recorder;
    this.recorder = undefined;
    this.recording = false;
    this.path = '';
    if (recorder !== undefined) {
      try {
        await recorder.stop();
        await recorder.release();
      } catch (error) {
        console.error(`[qq-watch] cancelling the recorder failed: ${error}`);
      }
    }
    VoiceRecorder.closeFd(this.writeFd);
    this.writeFd = -1;
  }

  private static async ensureMicrophone(context: common.Context): Promise<boolean> {
    try {
      const manager = abilityAccessCtrl.createAtManager();
      const permissions: Permissions[] = ['ohos.permission.MICROPHONE'];
      const result = await manager.requestPermissionsFromUser(context, permissions);
      return result.authResults.length > 0 && result.authResults[0] === 0;
    } catch (error) {
      console.error(`[qq-watch] requesting the microphone failed: ${error}`);
      return false;
    }
  }

  private static closeFd(fd: number): void {
    if (fd < 0) {
      return;
    }
    try {
      fs.closeSync(fd);
    } catch (error) {
      console.error(`[qq-watch] closing the recording file failed: ${error}`);
    }
  }

  private static readBase64(path: string): string {
    if (path.length === 0) {
      return '';
    }
    try {
      const stat = fs.statSync(path);
      if (stat.size <= 0) {
        return '';
      }
      const buffer = new ArrayBuffer(stat.size);
      const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file.fd);
      return new util.Base64Helper().encodeToStringSync(new Uint8Array(buffer));
    } catch (error) {
      console.error(`[qq-watch] reading the recording failed: ${error}`);
      return '';
    }
  }
}
