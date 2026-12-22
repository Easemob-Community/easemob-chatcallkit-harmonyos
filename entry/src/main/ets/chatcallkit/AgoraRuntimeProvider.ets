import { RtcEngine, VideoCanvas } from '@shengwang/rtc-full';
import {
  AgoraRuntime,
  RtcEngineStatic,
  RtcRuntimeProvider,
  VideoCanvasFactory
} from '@easemob/chatcallkit';

class AgoraVideoCanvasFactory implements VideoCanvasFactory {
  create(componentId: string): VideoCanvas {
    return new VideoCanvas(componentId);
  }
}

class DemoAgoraRuntime implements AgoraRuntime {
  RtcEngine: RtcEngineStatic = RtcEngine as RtcEngineStatic;
  VideoCanvas: VideoCanvasFactory = new AgoraVideoCanvasFactory();
}

export class AgoraRuntimeProvider implements RtcRuntimeProvider {
  getRuntime(): AgoraRuntime {
    return new DemoAgoraRuntime();
  }
}
