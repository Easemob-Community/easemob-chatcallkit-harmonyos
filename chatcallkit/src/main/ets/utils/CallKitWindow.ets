import { window } from '@kit.ArkUI';
import { ChatLog } from '@easemob/chatsdk';

export class CallKitWindow {
  private static callActive: boolean = false;

  static updateForCall(context: Context): void {
    CallKitWindow.callActive = true;
    CallKitWindow.setFullScreenSystemBars(context, '#FFFFFFFF');
  }

  static updateForLightPage(context: Context): void {
    CallKitWindow.setFullScreenSystemBars(context, '#FF000000');
  }

  static isCallActive(): boolean {
    return CallKitWindow.callActive;
  }

  static reset(context: Context): void {
    CallKitWindow.callActive = false;
    window.getLastWindow(context).then(async (currentWindow) => {
      await currentWindow.setWindowLayoutFullScreen(false);
      await currentWindow.setWindowSystemBarProperties({
        statusBarColor: '#66000000',
        navigationBarColor: '#66000000',
        statusBarContentColor: '#FFFFFFFF',
        navigationBarContentColor: '#FFFFFFFF'
      });
    }).catch((error: Object) => {
      ChatLog.e(`CallKit reset system bars error: ${JSON.stringify(error)}`);
    });
  }

  private static setFullScreenSystemBars(context: Context, contentColor: string): void {
    window.getLastWindow(context).then(async (currentWindow) => {
      await currentWindow.setWindowLayoutFullScreen(true);
      await currentWindow.setWindowSystemBarProperties({
        statusBarColor: '#00000000',
        navigationBarColor: '#00000000',
        statusBarContentColor: contentColor,
        navigationBarContentColor: contentColor
      });
    }).catch((error: Object) => {
      ChatLog.e(`CallKit set system bars error: ${JSON.stringify(error)}`);
    });
  }
}
