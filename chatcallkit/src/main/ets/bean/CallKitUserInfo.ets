import { NetworkQuality } from './NetworkQuality';

export class CallKitUserInfo {
  userId: string;
  nickName: string | null;
  avatar: string | null;
  uid: number;
  isVideoEnabled: boolean;
  isMicEnabled: boolean;
  isSpeaking: boolean;
  networkQuality: NetworkQuality;
  connected: boolean;

  constructor(userId: string, nickName: string | null = null, avatar: string | null = null,
    uid: number = -1, isVideoEnabled: boolean = true, isMicEnabled: boolean = true,
    isSpeaking: boolean = false, networkQuality: NetworkQuality = NetworkQuality.GOOD,
    connected: boolean = false) {
    this.userId = userId;
    this.nickName = nickName;
    this.avatar = avatar;
    this.uid = uid;
    this.isVideoEnabled = isVideoEnabled;
    this.isMicEnabled = isMicEnabled;
    this.isSpeaking = isSpeaking;
    this.networkQuality = networkQuality;
    this.connected = connected;
  }

  getName(): string {
    return this.nickName && this.nickName.length > 0 ? this.nickName : this.userId;
  }

  copy(): CallKitUserInfo {
    return new CallKitUserInfo(this.userId, this.nickName, this.avatar, this.uid,
      this.isVideoEnabled, this.isMicEnabled, this.isSpeaking, this.networkQuality, this.connected);
  }
}
