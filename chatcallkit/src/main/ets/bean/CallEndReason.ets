export enum CallEndReason {
  CallEndReasonHangup = 0,
  CallEndReasonCancel = 1,
  CallEndReasonRemoteCancel = 2,
  CallEndReasonRefuse = 3,
  CallEndReasonRemoteRefuse = 4,
  CallEndReasonBusy = 5,
  CallEndReasonNoResponse = 6,
  CallEndReasonRemoteNoResponse = 7,
  CallEndReasonHandleOnOtherDevice = 8,
  CallEndReasonRemoteDrop = 9
}
