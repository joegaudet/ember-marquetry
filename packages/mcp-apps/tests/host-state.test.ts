import { describe, expect, it } from 'vitest'
import { HostMachine, HostState } from '../src/host-state'

const started = () => new HostMachine().start()

describe('HostMachine', () => {
  it('starts in the waiting state', () => {
    expect(started().state).toBe(HostState.Waiting)
    expect(started().state.value).toBe('waiting')
  })

  it('goes from waiting to loading when the app initializes', () => {
    const machine = started()
    machine.initialize()
    expect(machine.state).toBe(HostState.Loading)
  })

  it('goes to ready from waiting or loading when the app is initialized', () => {
    const fromLoading = started()
    fromLoading.initialize()
    fromLoading.initialized()
    expect(fromLoading.state).toBe(HostState.Ready)

    const fromWaiting = started()
    fromWaiting.initialized()
    expect(fromWaiting.state).toBe(HostState.Ready)
  })

  it('does not initialize again after loading', () => {
    const machine = started()
    machine.initialize()
    machine.initialized()
    expect(machine.can.initialize).toBe(false)
    expect(machine.can.initialized).toBe(false)
  })

  it('goes to closed from each state, and closed is final', () => {
    for (const steps of [[], ['initialize'], ['initialize', 'initialized']] as const) {
      const machine = started()
      for (const step of steps) machine[step]()
      machine.close()
      expect(machine.state).toBe(HostState.Closed)
      expect(machine.can.initialize).toBe(false)
      expect(machine.can.initialized).toBe(false)
    }
  })
})
