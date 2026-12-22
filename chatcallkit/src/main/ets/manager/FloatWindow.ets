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

  showFloatWindow(): boolean {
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
        maskColor: Color.Transparent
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

  exitCall(): void {
    this.hideFloatWindow();
  }
}
