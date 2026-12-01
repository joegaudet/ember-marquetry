import type { ChatTransport } from '@ember-marquetry/core'
import { guardRun, streamFrom, type StreamFromOptions } from '@ember-marquetry/sse'
import { aiSdkEvents, type AiSdkReaderOptions } from './index'
import { toAiSdkRequest, type AiSdkRequestOptions } from './request'

export interface AiSdkTransportOptions
  extends AiSdkReaderOptions, AiSdkRequestOptions, Omit<StreamFromOptions, 'body' | 'format'> {}

/**
 * A transport for an AI SDK chat endpoint. It posts the body that `DefaultChatTransport` sends,
 * and reads the UI message stream.
 */
export function aiSdkTransport(input: string | URL, options: AiSdkTransportOptions): ChatTransport {
  const { specPart, surfaceId, mixed, chatId, trigger, messageId, body, headers, ...init } = options
  const reader: AiSdkReaderOptions = {}
  if (specPart !== undefined) reader.specPart = specPart
  if (surfaceId !== undefined) reader.surfaceId = surfaceId
  if (mixed !== undefined) reader.mixed = mixed
  const request: AiSdkRequestOptions = { chatId }
  if (specPart !== undefined) request.specPart = specPart
  if (trigger !== undefined) request.trigger = trigger
  if (messageId !== undefined) request.messageId = messageId
  if (body !== undefined) request.body = body

  return {
    send(thread, signal) {
      const requestHeaders = new Headers(headers)
      requestHeaders.set('content-type', 'application/json')
      const source = streamFrom(input, {
        ...init,
        method: 'POST',
        headers: requestHeaders,
        body: JSON.stringify(toAiSdkRequest(thread, request)),
        format: 'sse',
      })
      return guardRun(aiSdkEvents(source(signal), reader), signal)
    },
  }
}
