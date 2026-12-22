import { window } from '@kit.ArkUI';
import { ChatLog } from '@easemob/chatsdk';

export class CallKitWindow {
  static updateForCall(context: Context, isVideoCall: boolean): void {
    window.getLastWindow(context).then((currentWindow) => {
      currentWindow.setWindowSystemBarProperties({
        statusBarColor: isVideoCall ? '#FF000000' : '#66000000',
        navigationBarColor: isVideoCall ? '#FF000000' : '#66000000',
        statusBarContentColor: isVideoCall ? '#FFFFFFFF' : '#FF000000',
        navigationBarContentColor: isVideoCall ? '#FFFFFFFF' : '#FF000000'
      });
    }).catch((error: Object) => {
      ChatLog.e(`CallKit set system bars error: ${JSON.stringify(error)}`);
    });
  }

  static reset(context: Context): void {
    CallKitWindow.updateForCall(context, false);
  }
}
