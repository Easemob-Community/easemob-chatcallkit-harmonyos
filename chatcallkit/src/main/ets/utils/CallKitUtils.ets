import { CallEndReason } from '../bean/CallEndReason';

export class CallKitUtils {
  static getRandomString(length: number): string {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    let result = '';
    for (let index = 0; index < length; index++) {
      result += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    return result;
  }

  static timeFormat(seconds: number): string {
    const value = Math.max(0, Math.floor(seconds));
    const hours = Math.floor(value / 3600);
    const minutes = Math.floor((value % 3600) / 60);
    const remaining = value % 60;
    const minuteText = minutes.toString().padStart(2, '0');
    const secondText = remaining.toString().padStart(2, '0');
    return `${hours.toString().padStart(2, '0')}:${minuteText}:${secondText}`;
  }

  static endReasonText(reason: CallEndReason, duration: number = 0): string {
    switch (reason) {
      case CallEndReason.CallEndReasonHangup:
        return `通话时长 ${CallKitUtils.timeFormat(duration)}`;
      case CallEndReason.CallEndReasonCancel:
        return '已取消';
      case CallEndReason.CallEndReasonRemoteCancel:
        return '对方已取消';
      case CallEndReason.CallEndReasonRefuse:
        return '已拒绝';
      case CallEndReason.CallEndReasonRemoteRefuse:
        return '对方拒绝接听';
      case CallEndReason.CallEndReasonBusy:
        return '对方忙线中';
      case CallEndReason.CallEndReasonNoResponse:
        return '未接听';
      case CallEndReason.CallEndReasonRemoteNoResponse:
        return '对方无响应';
      case CallEndReason.CallEndReasonHandleOnOtherDevice:
        return '已在其他设备处理';
      case CallEndReason.CallEndReasonRemoteDrop:
        return '通话中断';
    }
  }
}
