import type { RtcEngine } from '../manager/RtcTypes';
import { CallEndReason } from '../bean/CallEndReason';
import { CallInfo } from '../bean/CallInfo';
import { CallType } from '../bean/CallType';
import { CallErrorType } from '../CallKitClient';

export interface CallKitListener {
  onEndCallWithReason?(reason: CallEndReason, callInfo: CallInfo | null): void;
  onCallError?(errorType: CallErrorType, errorCode: number, description?: string | null): void;
  onReceivedCall?(userId: string, callType: CallType, ext: object | null): void;
  onRemoteUserJoined?(userId: string, callType: CallType, channelName: string): void;
  onRemoteUserLeft?(userId: string, callType: CallType, channelName: string): void;
  onRtcEngineCreated?(engine: RtcEngine): void;
}
