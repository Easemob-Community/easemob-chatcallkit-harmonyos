import { audio } from '@kit.AudioKit';
import { media } from '@kit.MediaKit';
import { vibrator } from '@kit.SensorServiceKit';
import { fileIo } from '@kit.CoreFileKit';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';
import { CallState } from '../bean/CallState';
import { CallKitConfig } from '../CallKitConfig';

export enum RingType {
  OUTGOING,
  INCOMING,
  DING
}

export class AudioController {
  private player: media.AVPlayer | null = null;
  private rawFileName: string | null = null;
  private ringFile: fileIo.File | null = null;
  private context: Context | null = null;
  private config: CallKitConfig = new CallKitConfig();
  private playing = false;
  private currentRingType: RingType | null = null;
  private ringRequestId = 0;
  private vibrating = false;
  private audioManager: audio.AudioManager = audio.getAudioManager();
  private sessionManager: audio.AudioSessionManager = this.audioManager.getSessionManager();
  private readonly interrupt: audio.AudioInterrupt = {
    streamUsage: audio.StreamUsage.STREAM_USAGE_VOICE_COMMUNICATION,
    contentType: audio.ContentType.CONTENT_TYPE_SPEECH,
    pauseWhenDucked: false
  };
  private readonly interruptCallback = (event: audio.InterruptAction): void => {
    ChatLog.d(`CallKit audio interrupt: action=${event.actionType}`);
    if (event.actionType === audio.InterruptActionType.TYPE_ACTIVATED) {
      CallKitClient.rtcManager.setAudioInterrupted(false);
    } else if (event.actionType === audio.InterruptActionType.TYPE_INTERRUPT) {
      CallKitClient.rtcManager.setAudioInterrupted(true);
    }
  };

  init(context: Context, config: CallKitConfig): void {
    this.context = context;
    this.config = config;
    try {
      this.audioManager.on('interrupt', this.interrupt, this.interruptCallback);
    } catch (error) {
      ChatLog.e(`CallKit register audio interrupt error: ${JSON.stringify(error)}`);
    }
  }

  async prepareForCall(): Promise<void> {
    if (this.sessionManager.isAudioSessionActivated()) {
      return;
    }
    try {
      await this.sessionManager.activateAudioSession({
        concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_PAUSE_OTHERS
      });
      ChatLog.d('CallKit audio session activated');
      if (CallKitClient.callState === CallState.CALL_IDLE && this.sessionManager.isAudioSessionActivated()) {
        await this.sessionManager.deactivateAudioSession();
      }
    } catch (error) {
      ChatLog.e(`CallKit activate audio session error: ${JSON.stringify(error)}`);
    }
  }

  async setSpeakerphone(enabled: boolean): Promise<void> {
    try {
      await this.audioManager.setDeviceActive(audio.ActiveDeviceType.SPEAKER, enabled);
      ChatLog.d(`CallKit speaker changed: ${enabled}`);
    } catch (error) {
      ChatLog.e(`CallKit set speaker error: ${JSON.stringify(error)}`);
    }
  }

  async setBluetoothEnabled(enabled: boolean): Promise<void> {
    try {
      if (await this.audioManager.isDeviceActive(audio.ActiveDeviceType.BLUETOOTH_SCO) === enabled) {
        return;
      }
      await this.audioManager.setDeviceActive(audio.ActiveDeviceType.BLUETOOTH_SCO, enabled);
    } catch (error) {
      ChatLog.e(`CallKit set bluetooth error: ${JSON.stringify(error)}`);
    }
  }

  async playRing(type: RingType): Promise<void> {
    this.stopPlayRing();
    const requestId = this.ringRequestId;
    this.currentRingType = type;
    ChatLog.d(`CallKit play ring: type=${type}`);
    if (type !== RingType.DING) {
      await this.prepareForCall();
    }
    if (requestId !== this.ringRequestId || !this.context) {
      return;
    }
    let ringMode = audio.AudioRingMode.RINGER_MODE_NORMAL;
    try {
      ringMode = await this.audioManager.getRingerMode();
    } catch (error) {
      ChatLog.e(`CallKit get ringer mode error: ${JSON.stringify(error)}`);
    }
    if (requestId !== this.ringRequestId) {
      return;
    }
    if (type === RingType.INCOMING && ringMode === audio.AudioRingMode.RINGER_MODE_SILENT) {
      return;
    }
    if (type === RingType.INCOMING) {
      await this.startVibration();
    }
    if (type === RingType.INCOMING && ringMode === audio.AudioRingMode.RINGER_MODE_VIBRATE) {
      return;
    }
    const defaultPath = type === RingType.INCOMING ? 'rawfile://callkit_incoming.mp3' :
      type === RingType.OUTGOING ? 'rawfile://callkit_outgoing.mp3' : 'rawfile://callkit_ding.mp3';
    const path = (type === RingType.INCOMING ? this.config.incomingRingFile :
      type === RingType.OUTGOING ? this.config.outgoingRingFile : this.config.dingRingFile) ?? defaultPath;
    let stage = 'create';
    let pendingFile: fileIo.File | null = null;
    try {
      const player = await media.createAVPlayer();
      if (requestId !== this.ringRequestId) {
        await player.release();
        return;
      }
      this.player = player;
      player.on('stateChange', (state: string) => {
        if (state === 'completed' && this.player === player) {
          this.stopPlayRing();
        }
      });
      player.on('error', (error: BusinessError) => {
        ChatLog.e(`CallKit ring player event error: ${JSON.stringify(error)}`);
        if (this.player === player) {
          this.stopPlayRing();
        }
      });
      stage = 'source';
      if (path.startsWith('rawfile://')) {
        const fileName = path.substring(10);
        const descriptor = this.context.resourceManager.getRawFdSync(fileName);
        this.rawFileName = fileName;
        const prepared = this.preparePlayer(player);
        player.fdSrc = { fd: descriptor.fd, offset: descriptor.offset, length: descriptor.length };
        stage = 'prepare';
        await prepared;
        player.loop = type !== RingType.DING;
      } else {
        pendingFile = await fileIo.open(path, fileIo.OpenMode.READ_ONLY);
        if (requestId !== this.ringRequestId) {
          return;
        }
        const size: number = (await fileIo.stat(pendingFile.fd)).size;
        if (requestId !== this.ringRequestId) {
          return;
        }
        this.ringFile = pendingFile;
        pendingFile = null;
        const prepared = this.preparePlayer(player);
        player.fdSrc = { fd: this.ringFile.fd, offset: 0, length: size };
        stage = 'prepare';
        await prepared;
        player.loop = type !== RingType.DING;
      }
      if (requestId !== this.ringRequestId) {
        await player.release();
        return;
      }
      stage = 'play';
      await player.play();
      this.playing = true;
      ChatLog.d(`CallKit ring playing: type=${type}`);
    } catch (error) {
      ChatLog.e(`CallKit play ring error at ${stage}: ${JSON.stringify(error)}`);
      if (requestId === this.ringRequestId) {
        this.stopPlayRing();
      }
    } finally {
      if (pendingFile) {
        await this.closeRingFile(null, pendingFile);
      }
    }
  }

  private preparePlayer(player: media.AVPlayer): Promise<void> {
    return new Promise((resolve, reject) => {
      const onState = (state: string): void => {
        if (state === 'initialized') {
          player.off('stateChange', onState);
          player.off('error', onError);
          player.prepare().then(() => resolve()).catch((error: BusinessError) => reject(error));
        }
      };
      const onError = (error: BusinessError): void => {
        player.off('stateChange', onState);
        player.off('error', onError);
        reject(error);
      };
      player.on('stateChange', onState);
      player.on('error', onError);
    });
  }

  private async startVibration(): Promise<void> {
    if (this.vibrating) {
      return;
    }
    this.vibrating = true;
    try {
      await vibrator.startVibration({ type: 'time', duration: 1800000 }, { usage: 'ring' });
    } catch (error) {
      this.vibrating = false;
      ChatLog.e(`CallKit vibration error: ${JSON.stringify(error)}`);
    }
  }

  private stopVibration(): void {
    if (!this.vibrating) {
      return;
    }
    this.vibrating = false;
    vibrator.stopVibration(vibrator.VibratorStopMode.VIBRATOR_STOP_MODE_TIME).catch((error: Object) => {
      ChatLog.e(`CallKit stop vibration error: ${JSON.stringify(error)}`);
    });
  }

  stopPlayRing(): void {
    this.ringRequestId += 1;
    this.playing = false;
    this.currentRingType = null;
    this.stopVibration();
    const player = this.player;
    const rawFileName = this.rawFileName;
    const ringFile = this.ringFile;
    this.player = null;
    this.rawFileName = null;
    this.ringFile = null;
    if (player) {
      this.releasePlayer(player, rawFileName, ringFile);
    } else {
      this.closeRingFile(rawFileName, ringFile);
    }
  }

  private async releasePlayer(player: media.AVPlayer, rawFileName: string | null,
    ringFile: fileIo.File | null): Promise<void> {
    try {
      const state = player.state;
      if (state === 'prepared' || state === 'playing' || state === 'paused' || state === 'completed') {
        await player.stop();
      }
    } catch (error) {
      ChatLog.e(`CallKit stop ring error: ${JSON.stringify(error)}`);
    }
    try {
      await player.release();
    } catch (error) {
      ChatLog.e(`CallKit release ring error: ${JSON.stringify(error)}`);
    } finally {
      await this.closeRingFile(rawFileName, ringFile);
    }
  }

  private async closeRingFile(rawFileName: string | null, ringFile: fileIo.File | null): Promise<void> {
    try {
      if (rawFileName && this.context) {
        this.context.resourceManager.closeRawFdSync(rawFileName);
      }
      if (ringFile) {
        await fileIo.close(ringFile);
      }
    } catch (error) {
      ChatLog.e(`CallKit close ring file error: ${JSON.stringify(error)}`);
    }
  }

  stopPlayRingAndPlayDing(): void {
    this.stopPlayRing();
    this.playRing(RingType.DING);
  }

  stopPlayRingForAnswer(): void {
    this.stopPlayRing();
  }

  exitCall(): void {
    ChatLog.d('CallKit audio exit call');
    const ding = this.currentRingType === RingType.DING;
    if (!ding) {
      this.stopPlayRing();
    } else {
      this.stopVibration();
    }
    CallKitClient.rtcManager.setAudioInterrupted(false);
    this.setSpeakerphone(false);
    this.setBluetoothEnabled(false);
    if (this.sessionManager.isAudioSessionActivated()) {
      this.sessionManager.deactivateAudioSession().catch((error: Object) => {
        ChatLog.e(`CallKit deactivate audio session error: ${JSON.stringify(error)}`);
      });
    }
  }

  cleanUp(): void {
    this.stopPlayRing();
    try {
      this.audioManager.off('interrupt', this.interrupt, this.interruptCallback);
    } catch (error) {
      ChatLog.e(`CallKit unregister audio interrupt error: ${JSON.stringify(error)}`);
    }
  }

  isPlaying(): boolean {
    return this.playing;
  }
}
