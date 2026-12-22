import { ChatMessage } from '@easemob/chatsdk';
import { CallType } from './CallType';

export class CallInfo {
  channelName: string | null;
  fromUser: string;
  isComming: boolean;
  callerDevId: string;
  callId: string;
  callKitType: CallType;
  ext: object | null;
  inviteMessage: ChatMessage | null;
  callTime: number;

  constructor(fromUser: string, callerDevId: string, callId: string, callKitType: CallType,
    channelName: string | null = null, isComming: boolean = false, ext: object | null = null,
    inviteMessage: ChatMessage | null = null, callTime: number = 0) {
    this.channelName = channelName;
    this.fromUser = fromUser;
    this.isComming = isComming;
    this.callerDevId = callerDevId;
    this.callId = callId;
    this.callKitType = callKitType;
    this.ext = ext;
    this.inviteMessage = inviteMessage;
    this.callTime = callTime;
  }
}
