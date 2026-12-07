import { Machine, State, transition } from '@switchyard-ts/core'

/** The states of an MCP App host. Their values are the `AppHostState` strings. */
export class HostState extends State {
  declare private readonly brand: never
  /** The host waits for the sandbox proxy. */
  static Waiting = HostState.of('waiting')
  /** The app sent `ui/initialize`. */
  static Loading = HostState.of('loading')
  /** The app sent `ui/notifications/initialized`. The host sends the queued notifications. */
  static Ready = HostState.of('ready')
  /** The host stopped. It ignores each message after this state. */
  static Closed = HostState.of('closed', { final: true })
}

/** The statechart of an MCP App host. `createAppHost` sends its events. */
export class HostMachine extends Machine<HostState> {
  @transition({ from: HostState.Waiting, to: HostState.Loading })
  initialize() {}

  // The spec lets an app send `initialized` without `ui/initialize` first.
  @transition({ from: [HostState.Waiting, HostState.Loading], to: HostState.Ready })
  initialized() {}

  @transition({
    from: [HostState.Waiting, HostState.Loading, HostState.Ready],
    to: HostState.Closed,
  })
  close() {}
}
