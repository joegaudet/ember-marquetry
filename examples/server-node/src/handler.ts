import type { IncomingMessage, ServerResponse } from 'node:http'
import type { Catalog, Spec } from '@ember-marquetry/core'

import { ModelRefusedError, streamSpec, type Effort, type UiClient } from './stream-spec.ts'

export type { UiClient, UiRequestBody, UiStreamEvent } from './stream-spec.ts'

export interface UiHandlerOptions {
  catalog: Catalog
  client: UiClient
  /** Default: `claude-opus-5-5`. */
  model?: string
  /** Default: `medium`. */
  effort?: Effort
  /** More rules for the model, added to the catalog prompt. */
  rules?: readonly string[]
  /** The largest request body, in bytes. Default: 256 KB. */
  maxBodyBytes?: number
}

class RequestError extends Error {
  // A plain field, not a parameter property: Node's type stripping does not support those.
  readonly status: number

  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

async function readJson(request: IncomingMessage, limit: number): Promise<unknown> {
  const chunks: Buffer[] = []
  let size = 0
  for await (const chunk of request) {
    size += (chunk as Buffer).length
    if (size > limit) throw new RequestError(413, 'The request body is too large')
    chunks.push(chunk as Buffer)
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8'))
  } catch {
    throw new RequestError(400, 'The request body is not JSON')
  }
}

function sendJson(response: ServerResponse, status: number, body: unknown, headers = {}) {
  response.writeHead(status, { 'content-type': 'application/json', ...headers })
  response.end(JSON.stringify(body))
}

/**
 * Makes a Node request handler. It accepts `POST { prompt, spec? }`, asks Claude for a spec
 * with the catalog prompt, and streams the JSONL patches of the model as the response body.
 * The client reads the body with `streamFrom` from `@ember-marquetry/sse`.
 */
export function createUiHandler(options: UiHandlerOptions) {
  const { catalog, client, model = 'claude-opus-5-5', effort = 'medium' } = options
  const maxBodyBytes = options.maxBodyBytes ?? 256 * 1024

  return async function handle(request: IncomingMessage, response: ServerResponse): Promise<void> {
    if (request.method !== 'POST') {
      sendJson(response, 405, { error: 'Use POST' }, { allow: 'POST' })
      return
    }
    // A browser sends JSON from another site only after a preflight, which the CORS check answers.
    // A form or a no-cors fetch can send text/plain with no preflight, so refuse it.
    const type = request.headers['content-type'] ?? ''
    if (!/^application\/json\s*(;|$)/i.test(type)) {
      sendJson(
        response,
        415,
        { error: 'Send the body as application/json' },
        { connection: 'close' },
      )
      return
    }

    let prompt: string
    let spec: Spec | undefined
    try {
      const body = (await readJson(request, maxBodyBytes)) as { prompt?: unknown; spec?: Spec }
      if (typeof body?.prompt !== 'string' || body.prompt.trim() === '') {
        throw new RequestError(400, 'The request needs a prompt')
      }
      prompt = body.prompt
      spec = body.spec
    } catch (error) {
      const status = error instanceof RequestError ? error.status : 400
      // A body that is too large stays unread, so the connection must close.
      sendJson(response, status, { error: (error as Error).message }, { connection: 'close' })
      return
    }

    // The model call stops when the client goes away.
    const controller = new AbortController()
    response.on('close', () => {
      if (!response.writableEnded) controller.abort()
    })

    let started = false
    try {
      for await (const text of streamSpec({
        client,
        catalog,
        prompt,
        spec,
        model,
        effort,
        rules: options.rules,
        signal: controller.signal,
      })) {
        if (!started) {
          started = true
          response.writeHead(200, {
            'content-type': 'application/jsonl; charset=utf-8',
            'cache-control': 'no-store',
          })
        }
        response.write(text)
      }
      response.end()
    } catch (error) {
      if (controller.signal.aborted) return
      if (error instanceof ModelRefusedError) {
        sendJson(response, 422, { error: 'The model refused the request' })
        return
      }
      // The error stays in the server log. The client gets no detail from the API.
      console.error('The model request failed:', error)
      if (started) response.destroy()
      else sendJson(response, 502, { error: 'The model request failed' })
    }
  }
}
