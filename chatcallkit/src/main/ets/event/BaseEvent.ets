import { CallAction } from '../bean/CallAction';

export class BaseEvent {
  callAction: CallAction;
  callerDevId: string | null = null;
  calleeDevId: string | null = null;
  timeStramp: number = 0;
  callId: string | null = null;
  msgType: string | null = null;
  userId: string | null = null;

  constructor(callAction: CallAction) {
    this.callAction = callAction;
  }
}

export class AlertEvent extends BaseEvent {
  constructor() {
    super(CallAction.CALL_ALERT);
  }
}

export class AnswerEvent extends BaseEvent {
  result: string | null = null;
  transVoice: boolean = false;

  constructor() {
    super(CallAction.CALL_ANSWER);
  }
}

export class CallCancelEvent extends BaseEvent {
  cancel: boolean = true;
  remoteTimeout: boolean = false;

  constructor() {
    super(CallAction.CALL_CANCEL);
  }
}

export class ConfirmRingEvent extends BaseEvent {
  valid: boolean = false;

  constructor() {
    super(CallAction.CALL_CONFIRM_RING);
  }
}

export class ConfirmCallEvent extends BaseEvent {
  result: string | null = null;

  constructor() {
    super(CallAction.CALL_CONFIRM_CALLEE);
  }
}

export class LeaveEvent extends BaseEvent {
  constructor() {
    super(CallAction.CALL_END);
  }
}
