import { Constant } from './bean/Constant';

export class CallKitConfig {
  incomingRingFile: string | null = null;
  outgoingRingFile: string | null = null;
  dingRingFile: string | null = null;
  callTimeout: number = Constant.CALL_INVITE_INTERVAL;
  disableRTCTokenValidation: boolean = false;
  enableSystemCallUI: boolean = true;
  callAbilityName: string = 'EntryAbility';
  pushCertName: string = '';

  copyFrom(other: CallKitConfig): void {
    this.incomingRingFile = other.incomingRingFile;
    this.outgoingRingFile = other.outgoingRingFile;
    this.dingRingFile = other.dingRingFile;
    this.callTimeout = other.callTimeout;
    this.disableRTCTokenValidation = other.disableRTCTokenValidation;
    this.enableSystemCallUI = other.enableSystemCallUI;
    this.callAbilityName = other.callAbilityName;
    this.pushCertName = other.pushCertName;
  }
}
