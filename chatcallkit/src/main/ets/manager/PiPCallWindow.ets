import { PiPWindow } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';

export class CallPiPXComponentController extends XComponentController {
  private surfaceCreatedListener: ((surfaceId: string) => void) | null = null;

  setSurfaceCreatedListener(listener: ((surfaceId: string) => void) | null): void {
    this.surfaceCreatedListener = listener;
  }

  onSurfaceCreated(surfaceId: string): void {
    ChatLog.d(`CallKit PiP XComponent surface created: ${surfaceId}`);
    this.surfaceCreatedListener?.(surfaceId);
  }

  onSurfaceChanged(surfaceId: string, rect: SurfaceRect): void {
    ChatLog.d(`CallKit PiP XComponent surface changed: ${surfaceId}, ${rect.surfaceWidth}x${rect.surfaceHeight}`);
  }

  onSurfaceDestroyed(surfaceId: string): void {
    ChatLog.d(`CallKit PiP XComponent surface destroyed: ${surfaceId}`);
  }
}

export class PiPCallWindow {
  private pipController: PiPWindow.PiPController | null = null;
  private xCompController: XComponentController | null = null;
  private videoRebind: (() => void) | null = null;
  private showing = false;
  private context: Context | null = null;
  private navigationId: string = '';

  init(context: Context): void {
    this.context = context;
  }

  setNavigationId(id: string): void {
    this.navigationId = id;
  }

  isShowing(): boolean {
    return this.showing;
  }

  bindXComponentController(controller: XComponentController): void {
    this.xCompController = controller;
  }

  setVideoRebind(callback: (() => void) | null): void {
    this.videoRebind = callback;
  }

  async showVideoPiP(): Promise<boolean> {
    if (this.showing) {
      return true;
    }
    const context = this.context;
    const xCompController = this.xCompController;
    if (!context || !xCompController) {
      ChatLog.e('CallKit PiP not ready: context or XComponentController missing');
      return false;
    }
    if (!PiPWindow.isPiPEnabled()) {
      ChatLog.e('CallKit PiP is not supported on this device');
      return false;
    }
    try {
      const config: PiPWindow.PiPConfiguration = {
        context: context,
        componentController: xCompController,
        templateType: PiPWindow.PiPTemplateType.VIDEO_CALL,
        navigationId: this.navigationId.length > 0 ? this.navigationId : undefined,
      };
      const pip = await PiPWindow.create(config);
      pip.on('stateChange', (state: PiPWindow.PiPState, reason: string) => {
        ChatLog.d(`CallKit PiP state change: state=${state}, reason=${reason}`);
        if (state === PiPWindow.PiPState.STARTED) {
          this.showing = true;
          setTimeout(() => this.videoRebind?.(), 300);
        } else if (state === PiPWindow.PiPState.STOPPED) {
          this.pipController = null;
          this.showing = false;
          setTimeout(() => this.videoRebind?.(), 300);
          if (reason === 'panelActionDelete' || reason === 'dragDelete') {
            CallKitClient.endCall();
          }
        }
      });
      pip.setAutoStartEnabled(true);
      await pip.startPiP();
      this.pipController = pip;
      this.showing = true;
      ChatLog.d('CallKit PiP started');
      return true;
    } catch (error) {
      ChatLog.e(`CallKit PiP start error: ${JSON.stringify(error)}`);
      this.stopPiP();
      return false;
    }
  }

  stopPiP(): void {
    const pip = this.pipController;
    this.pipController = null;
    this.showing = false;
    if (pip) {
      pip.stopPiP().catch((error: Object) => {
        ChatLog.e(`CallKit PiP stop error: ${JSON.stringify(error)}`);
      });
    }
  }

  async moveAbilityToBackground(): Promise<void> {
    const context = this.context;
    if (!context) {
      return;
    }
    try {
      await (context as common.UIAbilityContext).moveAbilityToBackground();
    } catch (error) {
      ChatLog.e(`CallKit move ability to background error: ${JSON.stringify(error)}`);
    }
  }

  exitCall(): void {
    this.stopPiP();
  }
}
