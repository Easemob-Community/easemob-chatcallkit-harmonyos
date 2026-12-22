export enum CallAction {
  CALL_INVITE,
  CALL_ALERT,
  CALL_CONFIRM_RING,
  CALL_CANCEL,
  CALL_ANSWER,
  CALL_CONFIRM_CALLEE,
  CALL_VIDEO_TO_VOICE,
  CALL_END
}

const ACTION_VALUES: string[] = [
  'invite',
  'alert',
  'confirmRing',
  'cancelCall',
  'answerCall',
  'confirmCallee',
  'videoToVoice',
  'leaveCall'
];

export function callActionValue(action: CallAction): string {
  return ACTION_VALUES[action];
}

export function callActionFrom(value: string): CallAction | undefined {
  const index = ACTION_VALUES.indexOf(value);
  return index >= 0 ? index as CallAction : undefined;
}
