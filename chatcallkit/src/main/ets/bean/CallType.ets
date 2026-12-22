export enum CallType {
  SINGLE_VOICE_CALL = 0,
  SINGLE_VIDEO_CALL = 1,
  GROUP_CALL = 2
}

export function callTypeFrom(code: number): CallType {
  switch (code) {
    case 0:
      return CallType.SINGLE_VOICE_CALL;
    case 2:
      return CallType.GROUP_CALL;
    default:
      return CallType.SINGLE_VIDEO_CALL;
  }
}
