import { afterEach, describe, expect, it } from 'vitest'
import { SpanStatusCode } from '@opentelemetry/api'
import {
  injectTraceContext,
  startRunSpan,
  traceAgentRun,
  traceToolCall,
  TRACER_NAME,
  type AgentEvent,
} from '../src/index'
import { recordSpans, spanText, stopRecording } from './support/otel'

async function* eventsOf(events: AgentEvent[], fail?: unknown): AsyncGenerator<AgentEvent> {
  yield* events
  if (fail !== undefined) throw fail
}

async function collect<T>(source: AsyncIterable<T>): Promise<T[]> {
  const out: T[] = []
  for await (const item of source) out.push(item)
  return out
}

const add = { op: 'add' as const, path: '/root', value: 'main' }

/** A run with a tool that ends, a tool that fails and a tool that waits for the user. */
const RUN: AgentEvent[] = [
  { type: 'run-start', runId: 'run-1' },
  { type: 'text', messageId: 'm1', delta: 'Hello' },
  { type: 'spec', surfaceId: 'main', op: add },
  { type: 'tool-call-start', toolCallId: 'call-1', toolName: 'get_weather' },
  { type: 'tool-call-delta', toolCallId: 'call-1', delta: '{"city":' },
  { type: 'tool-call', toolCallId: 'call-1', toolName: 'get_weather', input: { city: 'Paris' } },
  { type: 'tool-result', toolCallId: 'call-1', output: { degrees: 21 } },
  { type: 'tool-call', toolCallId: 'call-2', toolName: 'get_weather', input: { city: 'Oslo' } },
  { type: 'tool-result', toolCallId: 'call-2', error: 'No such city' },
  { type: 'tool-call', toolCallId: 'call-3', toolName: 'send_mail', input: { to: 'a@b.c' } },
  { type: 'tool-approval-request', toolCallId: 'call-3', approvalId: 'approval-1' },
  { type: 'finish' },
]

afterEach(stopRecording)

describe('TRACER_NAME', () => {
  it('is the name of the package, and each span comes from this tracer', async () => {
    const recorder = recordSpans()
    await collect(traceAgentRun(eventsOf(RUN)))
    expect(TRACER_NAME).toBe('@ember-marquetry/core')
    expect(recorder.spans().length).toBeGreaterThan(0)
    for (const span of recorder.spans()) expect(span.instrumentationScope.name).toBe(TRACER_NAME)
  })
})

describe('traceAgentRun', () => {
  it('gives each event unchanged, and makes one run span with counts', async () => {
    const recorder = recordSpans()
    expect(await collect(traceAgentRun(eventsOf(RUN)))).toEqual(RUN)
    const run = recorder.named('marquetry.run')
    expect(run.attributes).toEqual({
      'marquetry.run.kind': 'chat',
      'marquetry.run.outcome': 'done',
      'marquetry.run.event_count': 12,
      'marquetry.run.tool_call_count': 3,
      'marquetry.run.patch_count': 1,
    })
    expect(run.status.code).toBe(SpanStatusCode.UNSET)
  })

  it('makes one child span for each tool call, with the name of a registered tool', async () => {
    const recorder = recordSpans()
    await collect(traceAgentRun(eventsOf(RUN), undefined, { toolNames: ['get_weather'] }))
    const run = recorder.named('marquetry.run')
    const tools = recorder.spans().filter(span => span !== run)
    expect(tools.map(span => span.name)).toEqual([
      'execute_tool get_weather',
      'execute_tool get_weather',
      'execute_tool',
    ])
    for (const tool of tools) {
      expect(tool.spanContext().traceId).toBe(run.spanContext().traceId)
      expect(tool.parentSpanContext?.spanId).toBe(run.spanContext().spanId)
    }
    const [ended, failed, waits] = tools
    expect(ended!.attributes).toEqual({
      'gen_ai.operation.name': 'execute_tool',
      'gen_ai.tool.name': 'get_weather',
      'gen_ai.tool.call.id': 'call-1',
      'marquetry.tool.status': 'output-available',
    })
    expect(ended!.status.code).toBe(SpanStatusCode.UNSET)
    expect(failed!.attributes).toEqual({
      'gen_ai.operation.name': 'execute_tool',
      'gen_ai.tool.name': 'get_weather',
      'gen_ai.tool.call.id': 'call-2',
      'marquetry.tool.status': 'output-error',
      'error.type': 'tool_error',
    })
    expect(failed!.status).toEqual({ code: SpanStatusCode.ERROR })
    // The name of a tool that the app did not register is not in the span.
    expect(waits!.attributes).toEqual({
      'gen_ai.operation.name': 'execute_tool',
      'gen_ai.tool.call.id': 'call-3',
      'marquetry.tool.status': 'approval-requested',
    })
  })

  it('ends the run span with the type of an error that the stream throws', async () => {
    const recorder = recordSpans()
    const failure = new TypeError('The secret prompt was bad')
    await expect(collect(traceAgentRun(eventsOf([{ type: 'run-start' }], failure)))).rejects.toBe(
      failure,
    )
    const run = recorder.named('marquetry.run')
    expect(run.attributes).toMatchObject({
      'marquetry.run.outcome': 'error',
      'error.type': 'TypeError',
    })
    expect(run.status).toEqual({ code: SpanStatusCode.ERROR })
    expect(run.events).toEqual([])
  })

  it('ends the run span as an error after an error event', async () => {
    const recorder = recordSpans()
    await collect(
      traceAgentRun(eventsOf([{ type: 'run-start' }, { type: 'error', message: 'Overloaded' }])),
    )
    const run = recorder.named('marquetry.run')
    expect(run.attributes).toMatchObject({
      'marquetry.run.outcome': 'error',
      'error.type': 'agent_error',
    })
    expect(run.status).toEqual({ code: SpanStatusCode.ERROR })
  })

  it('ends the run span as aborted: an aborted finish, an aborted signal, a reader that stops', async () => {
    const recorder = recordSpans()
    await collect(
      traceAgentRun(eventsOf([{ type: 'run-start' }, { type: 'finish', aborted: true }])),
    )

    const controller = new AbortController()
    controller.abort()
    await expect(
      collect(
        traceAgentRun(eventsOf([{ type: 'run-start' }], new Error('aborted')), controller.signal),
      ),
    ).rejects.toThrow('aborted')

    let returned = false
    const source: AsyncIterable<AgentEvent> = {
      [Symbol.asyncIterator]: () => ({
        next: async () => ({ done: false, value: { type: 'run-start' } as AgentEvent }),
        return: async () => {
          returned = true
          return { done: true, value: undefined }
        },
      }),
    }
    for await (const _event of traceAgentRun(source)) break
    expect(returned).toBe(true)

    const runs = recorder.spans()
    expect(runs.map(span => span.attributes['marquetry.run.outcome'])).toEqual([
      'aborted',
      'aborted',
      'aborted',
    ])
    for (const run of runs) {
      expect(run.status.code).toBe(SpanStatusCode.UNSET)
      expect(run.attributes).not.toHaveProperty('error.type')
    }
  })

  it('records no content: no text, spec, tool input, tool output or error message', async () => {
    const recorder = recordSpans()
    const secret = (name: string) => `SECRET-${name}`
    const events: AgentEvent[] = [
      { type: 'run-start', runId: secret('run'), threadId: secret('thread'), messageId: 'm1' },
      { type: 'text', messageId: 'm1', delta: secret('text') },
      { type: 'reasoning', messageId: 'm1', delta: secret('reasoning') },
      { type: 'spec', surfaceId: secret('surface'), op: { ...add, value: secret('spec') } },
      { type: 'tool-call-start', toolCallId: 'call-1', toolName: 'known' },
      { type: 'tool-call-delta', toolCallId: 'call-1', delta: secret('delta') },
      { type: 'tool-call', toolCallId: 'call-1', toolName: 'known', input: { q: secret('input') } },
      { type: 'tool-result', toolCallId: 'call-1', output: secret('output') },
      // A tool name that the app did not register can be text of the model.
      { type: 'tool-call', toolCallId: 'call-2', toolName: secret('tool-name'), input: {} },
      { type: 'tool-result', toolCallId: 'call-2', error: secret('tool-error') },
      { type: 'tool-call', toolCallId: 'call-3', toolName: 'known', input: {} },
      {
        type: 'tool-approval-request',
        toolCallId: 'call-3',
        approvalId: secret('approval'),
        reason: secret('reason'),
      },
      { type: 'data', name: secret('data-name'), data: secret('data') },
      { type: 'state', snapshot: { value: secret('state') } },
      { type: 'state-patch', ops: [{ ...add, value: secret('state-patch') }] },
      { type: 'error', message: secret('error-message'), code: secret('error-code') },
    ]
    await collect(traceAgentRun(eventsOf(events), undefined, { toolNames: ['known'] }))
    await expect(
      collect(traceAgentRun(eventsOf([], new Error(secret('thrown'))))),
    ).rejects.toThrow()
    await traceToolCall('known', async () => secret('result'))
    await traceToolCall('known', () => Promise.reject(new Error(secret('rejected')))).catch(
      () => {},
    )
    const run = startRunSpan('generation')
    run.end('error', new Error(secret('generation')))

    expect(recorder.spans()).toHaveLength(8)
    expect(spanText(recorder.spans())).not.toContain('SECRET')
  })

  it('does nothing with no provider: the events and the errors are the same', async () => {
    expect(await collect(traceAgentRun(eventsOf(RUN)))).toEqual(RUN)
    const failure = new Error('failed')
    await expect(collect(traceAgentRun(eventsOf(RUN, failure)))).rejects.toBe(failure)
  })
})

describe('startRunSpan', () => {
  it('makes a run span for a generation, with the counts of the caller', () => {
    const recorder = recordSpans()
    const run = startRunSpan('generation')
    run.count('patch', 2)
    run.count('patch')
    run.count('stream_error')
    run.end('done')
    run.end('error', new Error('late'))
    expect(recorder.named('marquetry.run').attributes).toEqual({
      'marquetry.run.kind': 'generation',
      'marquetry.run.outcome': 'done',
      'marquetry.run.patch_count': 3,
      'marquetry.run.stream_error_count': 1,
    })
  })

  it('does nothing with no provider', () => {
    const run = startRunSpan('generation')
    run.count('patch')
    run.observe({ type: 'tool-call', toolCallId: 'call-1', toolName: 'known', input: {} })
    expect(run.active(() => 'value')).toBe('value')
    expect(() => run.end('error', new Error('failed'))).not.toThrow()
  })
})

describe('traceToolCall', () => {
  it('makes an execute_tool span around a call that the browser runs', async () => {
    const recorder = recordSpans()
    const result = { content: [] }
    const promise = Promise.resolve(result)
    expect(traceToolCall('get_weather', () => promise)).toBe(promise)
    await promise
    const span = recorder.named('execute_tool get_weather')
    expect(span.attributes).toEqual({
      'gen_ai.operation.name': 'execute_tool',
      'gen_ai.tool.name': 'get_weather',
      'marquetry.tool.status': 'output-available',
    })
  })

  it('ends the span with the type of the error, and gives the same rejection', async () => {
    const recorder = recordSpans()
    const failure = new RangeError('The city is not known')
    await expect(traceToolCall('get_weather', () => Promise.reject(failure))).rejects.toBe(failure)
    expect(() =>
      traceToolCall('send_mail', () => {
        throw failure
      }),
    ).toThrow(failure)
    for (const name of ['execute_tool get_weather', 'execute_tool send_mail']) {
      const span = recorder.named(name)
      expect(span.attributes).toMatchObject({
        'marquetry.tool.status': 'output-error',
        'error.type': 'RangeError',
      })
      expect(span.status).toEqual({ code: SpanStatusCode.ERROR })
    }
  })

  it('does nothing with no provider', async () => {
    const promise = Promise.resolve(1)
    expect(traceToolCall('get_weather', () => promise)).toBe(promise)
  })
})

describe('injectTraceContext', () => {
  it('adds traceparent of the active run span, and keeps the headers of the caller', () => {
    const recorder = recordSpans()
    const run = startRunSpan('generation')
    const given = { 'content-type': 'application/json' }
    const headers = new Headers(run.active(() => injectTraceContext(given)))
    run.end('done')
    const { traceId, spanId } = recorder.named('marquetry.run').spanContext()
    expect(headers.get('traceparent')).toBe(`00-${traceId}-${spanId}-01`)
    expect(headers.get('content-type')).toBe('application/json')
    expect(given).toEqual({ 'content-type': 'application/json' })
  })

  it('keeps a traceparent that the caller set', () => {
    recordSpans()
    const run = startRunSpan('generation')
    const mine = '00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01'
    const headers = new Headers(run.active(() => injectTraceContext({ traceparent: mine })))
    run.end('done')
    expect(headers.get('traceparent')).toBe(mine)
  })

  it('gives the same headers when there is no active span, or no provider', () => {
    const given = { accept: 'text/event-stream' }
    expect(injectTraceContext(given)).toBe(given)
    expect(injectTraceContext(undefined)).toBeUndefined()
    recordSpans()
    expect(injectTraceContext(given)).toBe(given)
    expect(injectTraceContext(undefined)).toBeUndefined()
  })

  it('gives traceparent to a request that an agent run starts in a later step', async () => {
    const recorder = recordSpans()
    const seen: (HeadersInit | undefined)[] = []
    async function* transport(): AsyncGenerator<AgentEvent> {
      yield { type: 'run-start' }
      seen.push(injectTraceContext(undefined))
      yield { type: 'finish' }
    }
    await collect(traceAgentRun(transport()))
    const { traceId, spanId } = recorder.named('marquetry.run').spanContext()
    expect(new Headers(seen[0]).get('traceparent')).toBe(`00-${traceId}-${spanId}-01`)
  })
})
