import { ChatLog } from '@easemob/chatsdk';

export type CallKitStateListener = () => void;

export class CallKitEvents {
  private static listeners: Set<CallKitStateListener> = new Set();

  static subscribe(listener: CallKitStateListener): void {
    CallKitEvents.listeners.add(listener);
  }

  static unsubscribe(listener: CallKitStateListener): void {
    CallKitEvents.listeners.delete(listener);
  }

  static notify(): void {
    CallKitEvents.listeners.forEach((listener) => {
      try {
        listener();
      } catch (error) {
        ChatLog.e(`CallKit state listener error: ${JSON.stringify(error)}`);
      }
    });
  }
}
