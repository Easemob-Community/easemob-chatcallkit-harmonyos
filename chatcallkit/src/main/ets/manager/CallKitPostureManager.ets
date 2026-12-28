import { sensor } from '@kit.SensorServiceKit';
import { ChatLog } from '@easemob/chatsdk';
import { CallKitClient } from '../CallKitClient';
import { CallState } from '../bean/CallState';
import { CallKitEvents, CallKitStateListener } from '../utils/CallKitEvents';

export enum GripPosition {
  TOP = 0,
  LEFT = 1,
  RIGHT = 2
}

const SAMPLE_INTERVAL_NS = 50000000;
const SAMPLE_WINDOW = 16;
const MIN_SAMPLES = 8;
// 姿态判定阈值,单位 m/s²,可按真机效果调整
const LANDSCAPE_THRESHOLD = 7;
const TILT_THRESHOLD = 3.2;

export class CallKitPostureManager {
  posture: GripPosition = GripPosition.TOP;
  private listening = false;
  private samples: number[][] = [];
  private readonly stateListener: CallKitStateListener = (): void => {
    if (CallKitClient.callState !== CallState.CALL_ALERTING) {
      this.stop();
    }
  };

  start(): void {
    if (this.listening) {
      return;
    }
    this.posture = GripPosition.TOP;
    this.samples = [];
    this.listening = true;
    CallKitEvents.subscribe(this.stateListener);
    try {
      sensor.on(sensor.SensorId.GRAVITY, (data: sensor.GravityResponse): void => {
        this.onSample(data);
      }, { interval: SAMPLE_INTERVAL_NS });
    } catch (error) {
      this.listening = false;
      this.samples = [];
      ChatLog.e(`CallKit posture sensor start error: ${JSON.stringify(error)}`);
    }
  }

  stop(): void {
    if (!this.listening) {
      return;
    }
    try {
      sensor.off(sensor.SensorId.GRAVITY);
    } catch (error) {
      ChatLog.e(`CallKit posture sensor stop error: ${JSON.stringify(error)}`);
    }
    CallKitEvents.unsubscribe(this.stateListener);
    this.listening = false;
    this.samples = [];
  }

  cleanUp(): void {
    this.stop();
  }

  private onSample(data: sensor.GravityResponse): void {
    if (!this.listening) {
      return;
    }
    this.samples.push([data.x, data.y]);
    if (this.samples.length > SAMPLE_WINDOW) {
      this.samples.shift();
    }
    if (this.samples.length < MIN_SAMPLES) {
      return;
    }
    let sumX = 0;
    let sumY = 0;
    this.samples.forEach((sample) => {
      sumX += sample[0];
      sumY += sample[1];
    });
    const posture = this.classify(sumX / this.samples.length, sumY / this.samples.length);
    if (posture !== this.posture) {
      this.posture = posture;
      CallKitEvents.notify();
    }
  }

  private classify(avgX: number, avgY: number): GripPosition {
    if (Math.abs(avgX) > LANDSCAPE_THRESHOLD) {
      return GripPosition.TOP;
    }
    if (avgX > TILT_THRESHOLD) {
      return GripPosition.LEFT;
    }
    if (avgX < -TILT_THRESHOLD) {
      return GripPosition.RIGHT;
    }
    return GripPosition.TOP;
  }
}
