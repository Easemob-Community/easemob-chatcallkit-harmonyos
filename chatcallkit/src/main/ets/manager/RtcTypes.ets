export interface AudioVolumeInfo {
  uid: number;
  volume: number;
  vad: number;
  voicePitch: number;
}

export interface RtcStats {
}

export interface IRtcEngineEventHandler {
  onUserJoined?: (uid: number, elapse: number) => void;
  onUserOffline?: (uid: number, reason: number) => void;
  onJoinChannelSuccess?: (channel: string, uid: number, elapsed: number) => void;
  onLeaveChannel?: (stats: RtcStats) => void;
  onNetworkQuality?: (uid: number, txQuality: number, rxQuality: number) => void;
  onRemoteAudioStateChanged?: (uid: number, state: number, reason: number, elapsed: number) => void;
  onRemoteVideoStateChanged?: (uid: number, state: number, reason: number, elapsed: number) => void;
  onAudioVolumeIndication?: (speakers: AudioVolumeInfo[], totalVolume: number) => void;
  onError?: (err: number, message: string) => void;
  onTokenPrivilegeWillExpire?: (token: string) => void;
  onUserMuteAudio?: (uid: number, muted: boolean) => void;
  onUserMuteVideo?: (uid: number, muted: boolean) => void;
  onRequestToken?: () => void;
}

export interface RtcEngineConfig {
  mContext: Context;
  mAppId: string;
  mEventHandler: Object;
}

export interface ChannelMediaOptions {
  publishCameraTrack?: boolean;
  publishMicrophoneTrack?: boolean;
  autoSubscribeAudio?: boolean;
  autoSubscribeVideo?: boolean;
  clientRoleType?: number;
  channelProfile?: number;
}

export interface VideoCanvas {
  xcomponentId: string | undefined;
  uid: number;
  renderMode: number;
  mirrorMode: number;
  sourceType: number;
}

export interface VideoCanvasFactory {
  create(componentId: string): VideoCanvas;
}

export interface VideoDimensions {
  width: number;
  height: number;
}

export interface VideoEncoderConfiguration {
  dimensions: VideoDimensions;
  frameRate: number;
  bitrate: number;
  minBitrate: number;
  orientationMode: number;
}

export interface RtcEngine {
  setParameters(parameters: string): number;
  joinChannel(key: string | null, channel: string, p5: string, uid: number): number;
  joinChannelWithOptions(token: string, channelId: string, uid: number, options: ChannelMediaOptions): number;
  muteLocalVideoStream(muted: boolean): number;
  updateChannelMediaOptions(options: ChannelMediaOptions): number;
  setupRemoteVideo(canvas: VideoCanvas): number;
  setupLocalVideo(canvas: VideoCanvas): number;
  enableLocalVideo(enabled: boolean): number;
  setVideoEncoderConfiguration(configuration: VideoEncoderConfiguration): number;
  setChannelProfile(profile: number): number;
  switchCamera(): number;
  enableVideo(): number;
  setRemoteVideoStreamType(uid: number, streamType: number): number;
  enableAudioVolumeIndication(interval: number, smooth: number, reportVad: boolean): number;
  setEnableSpeakerphone(enabled: boolean): number;
  enableLocalAudio(enabled: boolean): number;
  muteLocalAudioStream(muted: boolean): number;
  muteAllRemoteAudioStreams(muted: boolean): number;
  adjustRecordingSignalVolume(volume: number): number;
  leaveChannel(): number;
  renewToken(token: string): number;
  setClientRole(role: number): number;
  enableInEarMonitoring(enabled: boolean): number;
  startPreview(): number;
  stopPreview(): number;
  setDualStreamMode(mode: number): number;
  setLocalAccessPoint(config: Object): number;
}
