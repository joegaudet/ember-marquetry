import { describe, expect, it } from 'vitest'
import { applyPatch, isStateAction, resolveAction, stateActionPatches } from '../src/index'

const scope = { state: { count: 1, open: false, list: ['a', 'b'], user: { name: 'Ada' } } }
const run = (action: string, params: Record<string, unknown>) =>
  stateActionPatches({ action, params }, scope).reduce(
    (doc, op) => applyPatch(doc, op) as typeof scope.state,
    scope.state,
  )

describe('state actions', () => {
  it('knows the state actions', () => {
    expect(isStateAction('state.set')).toBe(true)
    expect(isStateAction('saveUser')).toBe(false)
  })

  it('sets a value', () => {
    expect(run('state.set', { path: '/count', value: 5 }).count).toBe(5)
    expect(run('state.set', { path: '/user/email', value: 'a@b.c' }).user).toEqual({
      name: 'Ada',
      email: 'a@b.c',
    })
  })

  it('resolves the value before the write', () => {
    expect(run('state.set', { path: '/count', value: { $state: '/user/name' } }).count).toBe('Ada')
  })

  it('toggles a boolean', () => {
    expect(run('state.toggle', { path: '/open' }).open).toBe(true)
  })

  it('pushes to a list, and creates the list when it does not exist', () => {
    expect(run('state.push', { path: '/list', value: 'c' }).list).toEqual(['a', 'b', 'c'])
    expect((run('state.push', { path: '/tags', value: 'x' }) as { tags?: string[] }).tags).toEqual([
      'x',
    ])
  })

  it('removes a value', () => {
    expect(run('state.remove', { path: '/list/0' }).list).toEqual(['b'])
    expect(run('state.remove', { path: '/none' })).toEqual(scope.state)
  })

  it('fails on a path that is not a pointer', () => {
    expect(() => run('state.set', { path: 'count', value: 1 })).toThrow(/path/)
    expect(() => run('state.set', { value: 1 })).toThrow(/path/)
  })
})

describe('resolveAction', () => {
  it('resolves the params of a call against the scope', () => {
    const call = { action: 'saveUser', params: { name: { $state: '/user/name' }, n: 1 } }
    expect(resolveAction(call, scope)).toEqual({
      action: 'saveUser',
      params: { name: 'Ada', n: 1 },
    })
  })

  it('gives empty params when the call has none', () => {
    expect(resolveAction({ action: 'refresh' }, scope)).toEqual({ action: 'refresh', params: {} })
  })
})
