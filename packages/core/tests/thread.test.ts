import { describe, expect, it } from 'vitest'
import {
  addToolOutput,
  addUserMessage,
  answerToolApproval,
  setSurfaceState,
  emptyThread,
  reduceThread,
  type AgentEvent,
  type Thread,
} from '../src/index'

const run = (events: AgentEvent[], thread: Thread = emptyThread()) =>
  events.reduce(reduceThread, thread)
const add = { op: 'add' as const, path: '/root', value: 'a' }

describe('addUserMessage', () => {
  it('adds a user message with one text part', () => {
    const thread = addUserMessage(emptyThread(), 'Hello', 'u1')
    expect(thread.messages).toEqual([
      {
        id: 'u1',
        role: 'user',
        status: 'done',
        parts: [{ type: 'text', id: 'u1', text: 'Hello' }],
      },
    ])
  })

  it('makes a random id when the caller gives none, so a restored thread gets no copies', () => {
    const thread = addUserMessage(addUserMessage(emptyThread(), 'a'), 'b')
    const [first, second] = thread.messages
    expect(first!.id).not.toBe(second!.id)
    expect(first!.id).toMatch(/^user-[0-9a-f-]{36}$/)
  })
})

describe('reduceThread', () => {
  it('starts an assistant message at run-start, and ends it at finish', () => {
    const thread = run([
      { type: 'run-start', messageId: 'm1' },
      { type: 'text', messageId: 't1', delta: 'Hel' },
      { type: 'text', messageId: 't1', delta: 'lo' },
      { type: 'finish' },
    ])
    expect(thread.status).toBe('done')
    expect(thread.messages).toEqual([
      {
        id: 'm1',
        role: 'assistant',
        status: 'done',
        parts: [{ type: 'text', id: 't1', text: 'Hello' }],
      },
    ])
  })

  it('starts an assistant message for the first event when no run-start came', () => {
    const thread = run([{ type: 'text', messageId: 't1', delta: 'Hi' }])
    expect(thread.status).toBe('streaming')
    expect(thread.messages[0]).toMatchObject({ role: 'assistant', status: 'streaming' })
  })

  it('keeps one text part for each id, in the order of the first delta', () => {
    const thread = run([
      { type: 'text', messageId: 'a', delta: 'one ' },
      { type: 'reasoning', messageId: 'r', delta: 'think' },
      { type: 'text', messageId: 'b', delta: 'two' },
      { type: 'text', messageId: 'a', delta: 'more' },
    ])
    expect(thread.messages[0]!.parts).toEqual([
      { type: 'text', id: 'a', text: 'one more' },
      { type: 'reasoning', id: 'r', text: 'think' },
      { type: 'text', id: 'b', text: 'two' },
    ])
  })

  it('builds a surface from spec patches', () => {
    const thread = run([
      { type: 'spec', surfaceId: 'main', op: add },
      {
        type: 'spec',
        surfaceId: 'main',
        op: { op: 'add', path: '/elements/a', value: { type: 'Text', props: { text: 'Hi' } } },
      },
    ])
    expect(thread.messages[0]!.parts).toEqual([
      {
        type: 'surface',
        surfaceId: 'main',
        spec: { root: 'a', elements: { a: { type: 'Text', props: { text: 'Hi' } } }, state: {} },
        errors: [],
      },
    ])
  })

  it('replaces a surface with a snapshot at the empty path', () => {
    const spec = { root: 'x', elements: {}, state: { n: 1 } }
    const thread = run([
      { type: 'spec', surfaceId: 's', op: { op: 'replace', path: '', value: spec } },
    ])
    expect(thread.messages[0]!.parts[0]).toMatchObject({ spec })
  })

  it('records a patch that cannot apply, and keeps the spec', () => {
    const thread = run([
      { type: 'spec', surfaceId: 's', op: add },
      { type: 'spec', surfaceId: 's', op: { op: 'remove', path: '/elements/none' } },
      { type: 'spec', surfaceId: 's', op: { op: 'replace', path: '/elements', value: 3 } },
    ])
    const part = thread.messages[0]!.parts[0]
    expect(part).toMatchObject({ spec: { root: 'a' } })
    expect(part?.type === 'surface' && part.errors).toHaveLength(2)
  })

  it('updates a surface of an earlier message', () => {
    let thread = run([
      { type: 'run-start', messageId: 'm1' },
      { type: 'spec', surfaceId: 's', op: add },
      { type: 'finish' },
    ])
    thread = run(
      [
        { type: 'run-start', messageId: 'm2' },
        { type: 'spec', surfaceId: 's', op: { op: 'replace', path: '/root', value: 'b' } },
      ],
      thread,
    )
    expect(thread.messages[0]!.parts[0]).toMatchObject({ spec: { root: 'b' } })
    expect(thread.messages[1]!.parts).toEqual([])
  })

  it('follows a tool call from its input to its result', () => {
    const thread = run([
      { type: 'tool-call-start', toolCallId: 'c1', toolName: 'search' },
      { type: 'tool-call-delta', toolCallId: 'c1', delta: '{"q":' },
      { type: 'tool-call-delta', toolCallId: 'c1', delta: '"x"}' },
    ])
    expect(thread.messages[0]!.parts[0]).toEqual({
      type: 'tool',
      toolCallId: 'c1',
      toolName: 'search',
      status: 'input-streaming',
      inputText: '{"q":"x"}',
    })
    const done = run(
      [
        { type: 'tool-call', toolCallId: 'c1', toolName: 'search', input: { q: 'x' } },
        { type: 'tool-result', toolCallId: 'c1', output: ['r'] },
      ],
      thread,
    )
    expect(done.messages[0]!.parts[0]).toEqual({
      type: 'tool',
      toolCallId: 'c1',
      toolName: 'search',
      status: 'output-available',
      inputText: '{"q":"x"}',
      input: { q: 'x' },
      output: ['r'],
    })
  })

  it('makes a tool part for a complete call with no start', () => {
    const thread = run([{ type: 'tool-call', toolCallId: 'c', toolName: 't', input: {} }])
    expect(thread.messages[0]!.parts[0]).toMatchObject({ status: 'input-available', inputText: '' })
  })

  it('records a tool error and an approval request', () => {
    const thread = run([
      { type: 'tool-call', toolCallId: 'c1', toolName: 'a', input: {} },
      { type: 'tool-result', toolCallId: 'c1', error: 'No network' },
      { type: 'tool-call', toolCallId: 'c2', toolName: 'b', input: {} },
      { type: 'tool-approval-request', toolCallId: 'c2', approvalId: 'p1', reason: 'Deletes data' },
    ])
    expect(thread.messages[0]!.parts).toMatchObject([
      { status: 'output-error', error: 'No network' },
      { status: 'approval-requested', approvalId: 'p1', reason: 'Deletes data' },
    ])
  })

  it('puts a tool result on the call in an earlier message', () => {
    let thread = run([
      { type: 'run-start', messageId: 'm1' },
      { type: 'tool-call', toolCallId: 'c1', toolName: 'pick', input: {} },
      { type: 'finish' },
    ])
    thread = addUserMessage(thread, 'ok')
    thread = reduceThread(thread, { type: 'tool-result', toolCallId: 'c1', output: 'chosen' })
    expect(thread.messages[0]!.parts[0]).toMatchObject({
      status: 'output-available',
      output: 'chosen',
    })
    expect(thread.messages).toHaveLength(2)
  })

  it('keeps data parts, replaces a part with the same name and id, and skips transient data', () => {
    const thread = run([
      { type: 'data', name: 'weather', id: 'w', data: { t: 1 } },
      { type: 'data', name: 'weather', id: 'w', data: { t: 2 } },
      { type: 'data', name: 'weather', data: { t: 3 } },
      { type: 'data', name: 'progress', data: 50, transient: true },
    ])
    expect(thread.messages[0]!.parts).toEqual([
      { type: 'data', name: 'weather', id: 'w', data: { t: 2 } },
      { type: 'data', name: 'weather', data: { t: 3 } },
    ])
  })

  it('keeps the shared state, and applies state patches', () => {
    const thread = run([
      { type: 'state', snapshot: { n: 1 } },
      { type: 'state-patch', ops: [{ op: 'replace', path: '/n', value: 2 }] },
      { type: 'state-patch', ops: [{ op: 'remove', path: '/none' }] },
    ])
    expect(thread.state).toEqual({ n: 2 })
    expect(thread.stateErrors).toHaveLength(1)
  })

  it('records an error, and marks the message', () => {
    const thread = run([
      { type: 'text', messageId: 't', delta: 'x' },
      { type: 'error', message: 'Overloaded' },
    ])
    expect(thread.status).toBe('error')
    expect(thread.error).toBe('Overloaded')
    expect(thread.messages[0]!.status).toBe('error')
  })

  it('keeps the error status when a finish comes after the error', () => {
    const thread = run([
      { type: 'text', messageId: 't', delta: 'x' },
      { type: 'error', message: 'Overloaded' },
      { type: 'finish' },
    ])
    expect(thread.status).toBe('error')
    expect(thread.error).toBe('Overloaded')
    expect(thread.messages).toHaveLength(1)
    expect(thread.messages[0]!.status).toBe('error')
  })

  it('marks an aborted message', () => {
    const thread = run([
      { type: 'text', messageId: 't', delta: 'x' },
      { type: 'finish', aborted: true },
    ])
    expect(thread.status).toBe('aborted')
    expect(thread.messages[0]!.status).toBe('aborted')
  })

  it('gives new objects only for what changed', () => {
    const before = run([
      { type: 'run-start', messageId: 'm1' },
      { type: 'text', messageId: 'a', delta: 'x' },
      { type: 'spec', surfaceId: 's', op: add },
      { type: 'finish' },
      { type: 'run-start', messageId: 'm2' },
      { type: 'text', messageId: 'b', delta: 'y' },
    ])
    const after = reduceThread(before, { type: 'text', messageId: 'b', delta: 'z' })
    expect(after).not.toBe(before)
    expect(after.messages[0]).toBe(before.messages[0])
    expect(after.messages[1]).not.toBe(before.messages[1])
    expect(after.messages[1]!.parts[0]).toMatchObject({ text: 'yz' })
  })

  it('returns the same thread for an event that changes nothing', () => {
    const thread = run([{ type: 'text', messageId: 't', delta: 'x' }])
    expect(reduceThread(thread, { type: 'data', name: 'p', data: 1, transient: true })).toBe(thread)
    expect(reduceThread(thread, { type: 'text', messageId: 't', delta: '' })).toBe(thread)
  })
})

describe('answers from the app', () => {
  const withCall = () =>
    run([
      { type: 'run-start', messageId: 'm1' },
      { type: 'tool-call', toolCallId: 'c1', toolName: 'pick', input: { a: 1 } },
      { type: 'tool-approval-request', toolCallId: 'c1', approvalId: 'p1' },
      { type: 'finish' },
    ])

  it('answers an approval request', () => {
    const yes = answerToolApproval(withCall(), 'p1', true)
    expect(yes.messages[0]!.parts[0]).toMatchObject({
      status: 'approval-responded',
      approved: true,
    })
    const no = answerToolApproval(withCall(), 'p1', false, 'Not now')
    expect(no.messages[0]!.parts[0]).toMatchObject({
      status: 'output-denied',
      approved: false,
      reason: 'Not now',
    })
  })

  it('ignores an answer for an approval that does not wait', () => {
    const thread = withCall()
    expect(answerToolApproval(thread, 'none', true)).toBe(thread)
    const answered = answerToolApproval(thread, 'p1', true)
    expect(answerToolApproval(answered, 'p1', false)).toBe(answered)
  })

  it('adds the output of a tool that the app runs', () => {
    const thread = run([{ type: 'tool-call', toolCallId: 'c1', toolName: 'pick', input: {} }])
    expect(addToolOutput(thread, 'c1', { output: 'blue' }).messages[0]!.parts[0]).toMatchObject({
      status: 'output-available',
      output: 'blue',
    })
    expect(addToolOutput(thread, 'c1', { error: 'Failed' }).messages[0]!.parts[0]).toMatchObject({
      status: 'output-error',
      error: 'Failed',
    })
    expect(addToolOutput(thread, 'none', { output: 1 })).toBe(thread)
  })
})

describe('setSurfaceState', () => {
  it('writes the state of a surface, so the next request sends what the user changed', () => {
    const thread = run([
      { type: 'spec', surfaceId: 's', op: { op: 'add', path: '/state/name', value: '' } },
    ])
    const next = setSurfaceState(thread, 's', { name: 'Ada' })
    expect(next.messages[0]!.parts[0]).toMatchObject({ spec: { state: { name: 'Ada' } } })
    expect(thread.messages[0]!.parts[0]).toMatchObject({ spec: { state: { name: '' } } })
  })

  it('returns the same thread for a surface that does not exist, or a state that did not change', () => {
    const thread = run([
      { type: 'spec', surfaceId: 's', op: { op: 'add', path: '/state/n', value: 1 } },
    ])
    expect(setSurfaceState(thread, 'none', {})).toBe(thread)
    expect(setSurfaceState(thread, 's', { n: 1 })).toBe(thread)
  })
})
