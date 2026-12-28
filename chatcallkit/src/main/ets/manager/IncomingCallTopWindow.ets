import { ComponentContent, promptAction } from '@kit.ArkUI';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';
import { IncomingCallTopBuilder } from '../components/FloatingViews';
import { CallKitEvents } from '../utils/CallKitEvents';

export class IncomingCallTopWindow {
  private showing = false;
  private content: ComponentContent<Object> | null = null;

  init(context: Context): void {
  }

  showIncomingCallTopWindow(): boolean {
    if (this.showing) {
      return true;
    }
    const uiContext = CallKitClient.getUIContext();
    if (!uiContext) {
      return false;
    }
    try {
      this.content = new ComponentContent(uiContext, wrapBuilder(IncomingCallTopBuilder));
      const options: promptAction.BaseDialogOptions = {

        alignment: DialogAlignment.TopStart,
        offset: { dx: 0, dy: 0 },
        autoCancel: false,
        isModal: false,
        maskColor: Color.Transparent,
        onWillDismiss: (): void => {
          // 拦截返回键/点遮罩关闭,仅通过 hideIncomingCallTopWindow 显式关闭
        }
      };
      uiContext.getPromptAction().openCustomDialog(this.content, options);
      this.showing = true;
      CallKitEvents.notify();
      return true;
    } catch (error) {
      ChatLog.e(`CallKit show incoming top window error: ${JSON.stringify(error)}`);
      this.content = null;
      return false;
    }
  }

  hideIncomingCallTopWindow(): void {
    if (this.content) {
      const uiContext = CallKitClient.getUIContext();
      uiContext?.getPromptAction().closeCustomDialog(this.content);
      this.content.dispose();
      this.content = null;
    }
    this.showing = false;
    CallKitEvents.notify();
  }

  isTopWindowShowing(): boolean {
    return this.showing;
  }

  exitCall(): void {
    this.hideIncomingCallTopWindow();
  }
}
