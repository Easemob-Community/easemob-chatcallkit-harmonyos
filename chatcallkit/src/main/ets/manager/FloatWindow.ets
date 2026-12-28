import { ComponentContent, promptAction } from '@kit.ArkUI';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient, CALL_BUSINESS_ERROR, CallErrorType } from '../CallKitClient';
import { FloatWindowBuilder } from '../components/FloatingViews';
import { CallKitEvents } from '../utils/CallKitEvents';

export class FloatWindow {
  private showing = false;
  private content: ComponentContent<Object> | null = null;

  init(context: Context): void {
  }

  isGlobalWindow(): boolean {
    return false;
  }

  async showFloatWindow(): Promise<boolean> {
    if (this.showing) {
      return true;
    }
    const uiContext = CallKitClient.getUIContext();
    if (!uiContext) {
      CallKitClient.callKitListener?.onCallError?.(CallErrorType.BUSINESS_ERROR,
        CALL_BUSINESS_ERROR.CALL_PARAM_ERROR, 'CallKit UIContext is not set');
      return false;
    }
    try {
      this.content = new ComponentContent(uiContext, wrapBuilder(FloatWindowBuilder));
      const options: promptAction.BaseDialogOptions = {
        alignment: DialogAlignment.TopStart,
        offset: { dx: 0, dy: 0 },
        autoCancel: false,
        isModal: false,
        maskColor: Color.Transparent,
        onWillDismiss: (): void => {
          // 拦截返回键/点遮罩关闭,悬浮窗仅通过 hideFloatWindow 显式关闭
        }
      };
      uiContext.getPromptAction().openCustomDialog(this.content, options);
      this.showing = true;
      CallKitEvents.notify();
      return true;
    } catch (error) {
      ChatLog.e(`CallKit show float window error: ${JSON.stringify(error)}`);
      this.content = null;
      return false;
    }
  }

  moveTo(xVp: number, yVp: number): void {
  }

  hideFloatWindow(): void {
    if (this.content) {
      const uiContext = CallKitClient.getUIContext();
      uiContext?.getPromptAction().closeCustomDialog(this.content);
      this.content.dispose();
      this.content = null;
    }
    this.showing = false;
    CallKitEvents.notify();
  }

  isFloatWindowShowing(): boolean {
    return this.showing;
  }

  returnToCall(): void {
    this.hideFloatWindow();
    CallKitClient.startCallActivity();
  }

  exitCall(): void {
    this.hideFloatWindow();
  }
}
