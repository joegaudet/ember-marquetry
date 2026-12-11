// OpenTelemetry for the browser. Marquetry makes its spans with `@opentelemetry/api` only: with
// no SDK in the page, each call here does nothing. Marquetry makes no model call, so it makes no
// `chat` span: the server of the host makes that span.
//
// - `marquetry.run`: one run, from the start of the stream to its end, its error or its abort.
// - `execute_tool <tool>`: one tool call that a run shows, or that the browser runs for an MCP
//   App. The names follow the GenAI semantic conventions:
//   https://opentelemetry.io/docs/specs/semconv/gen-ai/gen-ai-spans/#execute-tool-span
//
// A span holds names, counts and an outcome. It never holds a prompt, text of the model, a
// spec, the input or the output of a tool, or the message of an error.
import { context, propagation, SpanStatusCode, trace } from '@opentelemetry/api'
import type { Attributes, Context, Span } from '@opentelemetry/api'
import type { AgentEvent } from './agent-events'

/** The name of the tracer of Marquetry. */
export const TRACER_NAME = '@ember-marquetry/core'

/** What makes a run: a `<Chat>` reply, or a `Generation`. */
export type RunKind = 'chat' | 'generation'

/** How a run ends. */
export type RunOutcome = 'done' | 'error' | 'aborted'

/** What a run counts. Each count is the attribute `marquetry.run.<name>_count`. */
export type RunCounter = 'event' | 'tool_call' | 'patch' | 'stream_error'

export interface RunSpanOptions {
  /**
   * The tool names that the app registers. Only these names go into a span, because a name
   * from the stream can be text of the model.
   */
  toolNames?: Iterable<string>
}

/** The span of one run. */
export interface RunSpan {
  /**
   * Calls `fn` with the span as the active span. A request that `fn` starts in the same call
   * stack gets the trace context of the run from `injectTraceContext`.
   */
  active<T>(fn: () => T): T
  /** Counts an event of an agent, and starts or ends the span of a tool call. */
  observe(event: AgentEvent): void
  /** Adds to a count. */
  count(counter: RunCounter, by?: number): void
  /** Ends the span, and each tool span that is open. A second call does nothing. */
  end(outcome: RunOutcome, error?: unknown): void
}

type ToolStatus =
  'input-streaming' | 'input-available' | 'approval-requested' | 'output-available' | 'output-error'

/** The class name of an error. The message of an error can hold content. */
function errorType(error: unknown): string {
  return error instanceof Error && error.name !== '' ? error.name : '_OTHER'
}

function endTool(span: Span, status: ToolStatus, type?: string): void {
  span.setAttribute('marquetry.tool.status', status)
  if (type !== undefined) {
    span.setAttribute('error.type', type)
    span.setStatus({ code: SpanStatusCode.ERROR })
  }
  span.end()
}

function toolSpan(toolName: string | undefined, toolCallId: string | undefined, parent: Context) {
  const attributes: Attributes = { 'gen_ai.operation.name': 'execute_tool' }
  if (toolName !== undefined) attributes['gen_ai.tool.name'] = toolName
  if (toolCallId !== undefined) attributes['gen_ai.tool.call.id'] = toolCallId
  return trace
    .getTracer(TRACER_NAME)
    .startSpan(
      toolName === undefined ? 'execute_tool' : `execute_tool ${toolName}`,
      { attributes },
      parent,
    )
}

class Run implements RunSpan {
  readonly #span: Span
  readonly #context: Context
  readonly #toolNames: Set<string>
  readonly #counts = new Map<RunCounter, number>()
  /** The tool calls of this run that have no result yet. */
  readonly #tools = new Map<string, { span: Span; status: ToolStatus }>()
  readonly #seen = new Set<string>()
  #ended = false

  constructor(kind: RunKind, options: RunSpanOptions) {
    this.#span = trace
      .getTracer(TRACER_NAME)
      .startSpan('marquetry.run', { attributes: { 'marquetry.run.kind': kind } })
    this.#context = trace.setSpan(context.active(), this.#span)
    this.#toolNames = new Set(options.toolNames)
    if (kind === 'chat')
      for (const name of ['event', 'tool_call', 'patch'] as const) this.count(name, 0)
    else for (const name of ['patch', 'stream_error'] as const) this.count(name, 0)
  }

  active<T>(fn: () => T): T {
    return context.with(this.#context, fn)
  }

  count(counter: RunCounter, by = 1): void {
    this.#counts.set(counter, (this.#counts.get(counter) ?? 0) + by)
  }

  observe(event: AgentEvent): void {
    this.count('event')
    switch (event.type) {
      case 'spec':
        this.count('patch')
        return
      case 'tool-call-start':
      case 'tool-call': {
        const status = event.type === 'tool-call' ? 'input-available' : 'input-streaming'
        const tool = this.#tools.get(event.toolCallId)
        if (tool) {
          tool.status = status
        } else if (!this.#seen.has(event.toolCallId)) {
          this.#seen.add(event.toolCallId)
          this.count('tool_call')
          const name = this.#toolNames.has(event.toolName) ? event.toolName : undefined
          const span = toolSpan(name, event.toolCallId, this.#context)
          this.#tools.set(event.toolCallId, { span, status })
        }
        return
      }
      case 'tool-approval-request': {
        const tool = this.#tools.get(event.toolCallId)
        if (tool) tool.status = 'approval-requested'
        return
      }
      case 'tool-result': {
        // A result for a call of an earlier run has no span in this run.
        const tool = this.#tools.get(event.toolCallId)
        if (!tool) return
        this.#tools.delete(event.toolCallId)
        if (event.error === undefined) endTool(tool.span, 'output-available')
        else endTool(tool.span, 'output-error', 'tool_error')
        return
      }
      default:
    }
  }

  end(outcome: RunOutcome, error?: unknown): void {
    this.endWith(outcome, outcome === 'error' ? errorType(error) : undefined)
  }

  /** Ends the span with an error type that is not the class name of an error. */
  endWith(outcome: RunOutcome, type: string | undefined): void {
    if (this.#ended) return
    this.#ended = true
    // A tool with no result waits for the user or for the app, or the run stopped first.
    for (const tool of this.#tools.values()) endTool(tool.span, tool.status)
    this.#tools.clear()
    this.#span.setAttribute('marquetry.run.outcome', outcome)
    for (const [counter, value] of this.#counts) {
      this.#span.setAttribute(`marquetry.run.${counter}_count`, value)
    }
    if (type !== undefined) {
      this.#span.setAttribute('error.type', type)
      this.#span.setStatus({ code: SpanStatusCode.ERROR })
    }
    this.#span.end()
  }
}

/**
 * Starts the span of a run: `marquetry.run`. The caller counts what the run reads, and ends
 * the span with the outcome. With no OpenTelemetry SDK in the page, it does nothing.
 */
export function startRunSpan(kind: RunKind, options: RunSpanOptions = {}): RunSpan {
  return new Run(kind, options)
}

/**
 * Gives the events of an agent run unchanged, and makes the span of the run and one
 * `execute_tool` span for each tool call of the run. Each step of the stream runs with the run
 * span as the active span.
 */
export async function* traceAgentRun(
  events: AsyncIterable<AgentEvent>,
  signal?: AbortSignal,
  options: RunSpanOptions = {},
): AsyncGenerator<AgentEvent> {
  const run = new Run('chat', options)
  const iterator = run.active(() => events[Symbol.asyncIterator]())
  let outcome: RunOutcome | undefined
  let type: string | undefined
  try {
    for (;;) {
      const step = await run.active(() => iterator.next())
      if (step.done) break
      const event = step.value
      run.observe(event)
      if (event.type === 'error') {
        outcome = 'error'
        type = 'agent_error'
      } else if (event.type === 'finish' && event.aborted) {
        outcome = 'aborted'
        type = undefined
      }
      yield event
    }
    outcome ??= signal?.aborted ? 'aborted' : 'done'
  } catch (error) {
    // An error after an abort is the result of the abort.
    outcome = signal?.aborted ? 'aborted' : 'error'
    type = outcome === 'error' ? errorType(error) : undefined
    throw error
  } finally {
    // No outcome: the reader stopped before the end of the stream.
    if (outcome === undefined) await iterator.return?.()
    run.endWith(outcome ?? 'aborted', type)
  }
}

/**
 * Makes an `execute_tool <tool>` span around a tool call that the browser runs. Give only a
 * tool name from the tool list of the app: the name goes into the span. The result is the
 * result of `call`, unchanged.
 */
export function traceToolCall<T>(toolName: string, call: () => Promise<T>): Promise<T> {
  const span = toolSpan(toolName, undefined, context.active())
  let result: Promise<T>
  try {
    result = context.with(trace.setSpan(context.active(), span), call)
  } catch (error) {
    endTool(span, 'output-error', errorType(error))
    throw error
  }
  Promise.resolve(result).then(
    () => endTool(span, 'output-available'),
    error => endTool(span, 'output-error', errorType(error)),
  )
  return result
}

/**
 * Adds the W3C trace context (`traceparent`, `tracestate`) of the active span to the headers
 * of a request. It keeps a header that the caller set. With no active span or no propagator,
 * it gives the same headers back.
 */
export function injectTraceContext(headers: HeadersInit | undefined): HeadersInit | undefined {
  const carrier: Record<string, string> = {}
  propagation.inject(context.active(), carrier)
  const entries = Object.entries(carrier)
  if (entries.length === 0) return headers
  const next = new Headers(headers)
  for (const [name, value] of entries) if (!next.has(name)) next.set(name, value)
  return next
}
