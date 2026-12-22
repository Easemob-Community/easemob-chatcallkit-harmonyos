import type { RtcEngine, RtcEngineConfig, VideoCanvasFactory } from '../manager/RtcTypes';

export interface RtcEngineStatic {
  create(config: RtcEngineConfig): RtcEngine;
  createEngine(context: Context, appID: string, handler: Object): RtcEngine;
  destroy(): Promise<void>;
}

export interface AgoraRuntime {
  RtcEngine: RtcEngineStatic;
  VideoCanvas: VideoCanvasFactory;
}

export interface RtcRuntimeProvider {
  getRuntime(): AgoraRuntime;
}
