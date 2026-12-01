import {
  applyPatch,
  decodeStreamItem,
  patchOpsOf,
  type AgentEvent,
  type PatchOp,
} from '@ember-marquetry/core'

/** The name of the CUSTOM event that holds spec patches. */
export const MARQUETRY_PATCH = 'marquetry.patch'

export interface AgUiReaderOptions {
  /** The `activityType` of an activity whose content is a Marquetry spec. Default: `marquetry`. */
  activityType?: string
  /** The surface for a `marquetry.patch` event with no `surfaceId`. Default: `main`. */
  surfaceId?: string
}

export interface AgUiReader {
  /** Converts one AG-UI event. */
  push(event: unknown): AgentEvent[]
}

interface ToolCall {
  toolName: string
  args: string
}

const text = (value: unknown): string => (typeof value === 'string' ? value : '')

/**
 * A problem in one event. It is not an `error`: an `error` ends the run, and the reply then
 * splits in two. AG-UI makes only a value that the schema refuses fatal.
 */
const streamError = (data: Record<string, unknown>): AgentEvent => ({
  type: 'data',
  name: 'stream-error',
  data,
})

/** A value that the reader does not convert. The adapter reports it, and does not drop it. */
const unconverted = (value: unknown): AgentEvent => ({
  type: 'data',
  name: 'unconverted',
  data: value,
})

/** The events that only mark structure. The reader needs nothing from them. */
const STRUCTURE = new Set([
  'STEP_STARTED',
  'STEP_FINISHED',
  'TEXT_MESSAGE_END',
  'REASONING_START',
  'REASONING_END',
  'REASONING_MESSAGE_END',
])

/**
 * Reads AG-UI events and gives agent events. A spec arrives as an activity with the type
 * `marquetry` (the snapshot is the spec, each delta is a list of patches to it), or as patches
 * in a `marquetry.patch` CUSTOM event.
 */
export function createAgUiReader(options: AgUiReaderOptions = {}): AgUiReader {
  const activityType = options.activityType ?? 'marquetry'
  const defaultSurface = options.surfaceId ?? 'main'
  const calls = new Map<string, ToolCall>()
  const surfaces = new Set<string>()
  /** The content of each activity of another type, so that a delta can patch it. */
  const activities = new Map<string, unknown>()
  let lastMessageId = ''
  let lastReasoningId = ''
  // The tool call that chunks with no id continue. A chunk has no end event of its own.
  let chunkCallId = ''

  function endCall(toolCallId: string): AgentEvent[] {
    const call = calls.get(toolCallId)
    if (!call) return []
    calls.delete(toolCallId)
    if (chunkCallId === toolCallId) chunkCallId = ''
    let input: unknown = {}
    if (call.args.trim() !== '') {
      try {
        input = JSON.parse(call.args)
      } catch {
        const message = `The arguments of the tool call "${call.toolName}" are not JSON`
        return [
          streamError({ message, toolCallId }),
          { type: 'tool-result', toolCallId, error: message },
        ]
      }
    }
    return [{ type: 'tool-call', toolCallId, toolName: call.toolName, input }]
  }

  function startCall(toolCallId: string, toolName: string): AgentEvent[] {
    calls.set(toolCallId, { toolName, args: '' })
    return [{ type: 'tool-call-start', toolCallId, toolName }]
  }

  function args(toolCallId: string, delta: string, event: unknown): AgentEvent[] {
    const call = calls.get(toolCallId)
    if (!call) return delta === '' ? [] : [unconverted(event)]
    if (delta === '') return []
    call.args += delta
    return [{ type: 'tool-call-delta', toolCallId, delta }]
  }

  function push(input: unknown): AgentEvent[] {
    if (typeof input !== 'object' || input === null) return [unconverted(input)]
    const event = input as Record<string, unknown>
    if (typeof event.type === 'string' && STRUCTURE.has(event.type)) return []
    const messageId = text(event.messageId)
    const toolCallId = text(event.toolCallId)

    switch (event.type) {
      case 'RUN_STARTED':
        return [{ type: 'run-start', threadId: text(event.threadId), runId: text(event.runId) }]
      case 'RUN_FINISHED':
        return [...[...calls.keys()].flatMap(endCall), { type: 'finish' }]
      case 'RUN_ERROR': {
        const error: AgentEvent = {
          type: 'error',
          message: text(event.message) || 'The run failed',
        }
        if (typeof event.code === 'string') error.code = event.code
        return [error]
      }
      case 'TEXT_MESSAGE_START':
        lastMessageId = messageId
        return []
      case 'TEXT_MESSAGE_CONTENT':
      case 'TEXT_MESSAGE_CHUNK': {
        if (messageId) lastMessageId = messageId
        const delta = text(event.delta)
        return delta === '' ? [] : [{ type: 'text', messageId: lastMessageId, delta }]
      }
      case 'REASONING_MESSAGE_START':
        lastReasoningId = messageId
        return []
      case 'REASONING_MESSAGE_CONTENT':
      case 'REASONING_MESSAGE_CHUNK': {
        if (messageId) lastReasoningId = messageId
        const delta = text(event.delta)
        return delta === '' ? [] : [{ type: 'reasoning', messageId: lastReasoningId, delta }]
      }
      case 'TOOL_CALL_START':
        return startCall(toolCallId, text(event.toolCallName))
      case 'TOOL_CALL_ARGS':
        return args(toolCallId, text(event.delta), event)
      case 'TOOL_CALL_END':
        return endCall(toolCallId)
      case 'TOOL_CALL_CHUNK': {
        const out: AgentEvent[] = []
        if (toolCallId && toolCallId !== chunkCallId) {
          out.push(...endCall(chunkCallId), ...startCall(toolCallId, text(event.toolCallName)))
          chunkCallId = toolCallId
        }
        out.push(...args(chunkCallId, text(event.delta), event))
        return out
      }
      case 'TOOL_CALL_RESULT':
        return [{ type: 'tool-result', toolCallId, output: event.content }]
      case 'STATE_SNAPSHOT':
        return [{ type: 'state', snapshot: event.snapshot }]
      case 'STATE_DELTA': {
        // AG-UI: "A structurally malformed patch is fatal".
        const ops = patchOpsOf(event.delta)
        if (!ops)
          return [{ type: 'error', message: 'A STATE_DELTA does not hold patch operations' }]
        return [{ type: 'state-patch', ops }]
      }
      case 'ACTIVITY_SNAPSHOT': {
        if (event.activityType !== activityType) {
          if (event.replace === false && activities.has(messageId)) return []
          activities.set(messageId, event.content)
          return [
            { type: 'data', name: text(event.activityType), id: messageId, data: event.content },
          ]
        }
        if (event.replace === false && surfaces.has(messageId)) return []
        surfaces.add(messageId)
        const op: PatchOp = { op: 'replace', path: '', value: event.content }
        return [{ type: 'spec', surfaceId: messageId, op }]
      }
      case 'ACTIVITY_DELTA': {
        const isSurface = event.activityType === activityType && surfaces.has(messageId)
        // AG-UI: a delta for an activity that does not exist is skipped with a warning.
        if (!isSurface && !activities.has(messageId)) return [unconverted(event)]
        const ops = patchOpsOf(event.patch)
        if (!ops)
          return [{ type: 'error', message: 'An ACTIVITY_DELTA does not hold patch operations' }]
        if (isSurface) return ops.map(op => ({ type: 'spec', surfaceId: messageId, op }))
        let content = activities.get(messageId)
        try {
          for (const op of ops) content = applyPatch(content, op)
        } catch (error) {
          // AG-UI: a patch that does not apply is skipped with a warning.
          const reason = error instanceof Error ? error.message : String(error)
          return [
            streamError({ message: `An ACTIVITY_DELTA does not apply: ${reason}`, messageId }),
          ]
        }
        activities.set(messageId, content)
        return [{ type: 'data', name: text(event.activityType), id: messageId, data: content }]
      }
      case 'CUSTOM': {
        if (event.name !== MARQUETRY_PATCH) {
          return [{ type: 'data', name: text(event.name), data: event.value }]
        }
        const ops = patchOpsOf(event.value)
        if (!ops) {
          return [
            streamError({ message: `A ${MARQUETRY_PATCH} event does not hold patch operations` }),
          ]
        }
        const surfaceId =
          text((event.value as { surfaceId?: unknown } | null)?.surfaceId) || defaultSurface
        return ops.map(op => ({ type: 'spec', surfaceId, op }))
      }
    }
    return [unconverted(event)]
  }

  return { push }
}

/**
 * Converts a stream of AG-UI events to agent events. An item is an event object, a JSON
 * string, or a Server-Sent Event from `parseSse` in `@ember-marquetry/sse`.
 */
export async function* agUiEvents(
  items: AsyncIterable<unknown>,
  options: AgUiReaderOptions = {},
): AsyncGenerator<AgentEvent> {
  const reader = createAgUiReader(options)
  for await (const item of items) {
    const decoded = decodeStreamItem(item)
    if (decoded.kind === 'done') break
    if (decoded.kind === 'error') yield streamError({ message: decoded.message })
    else yield* reader.push(decoded.value)
  }
}

export { toAgUiInput, type AgUiInputOptions, type AgUiMessage } from './request'
export { agUiTransport, type AgUiTransportOptions } from './transport'
