import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http'

export interface ServeOptions {
  handler: (request: IncomingMessage, response: ServerResponse) => void | Promise<void>
  /** Default: 8787. Give 0 for a free port. */
  port?: number
  /** Default: 127.0.0.1, so other hosts on the network cannot use the key of the server. */
  host?: string
  /** The origin of the Ember app that can call the endpoint. */
  origin: string
  /** Default: `/api/ui`. */
  path?: string
}

/**
 * Starts the example server. It answers the CORS preflight, refuses a request from another
 * origin before the handler runs, and gives 404 for another path.
 */
export function startServer(options: ServeOptions): Promise<Server> {
  const { handler, port = 8787, host = '127.0.0.1', origin, path = '/api/ui' } = options
  const server = createServer((request, response) => {
    response.setHeader('access-control-allow-origin', origin)
    response.setHeader('access-control-allow-headers', 'content-type')
    response.setHeader('access-control-allow-methods', 'POST')
    response.setHeader('vary', 'origin')
    const from = request.headers.origin
    if (from !== undefined && from !== origin) {
      response.writeHead(403, { 'content-type': 'application/json' })
      response.end('{"error":"This origin cannot call the endpoint"}')
      return
    }
    if (new URL(request.url ?? '/', 'http://localhost').pathname !== path) {
      response.writeHead(404, { 'content-type': 'application/json' }).end('{"error":"Not found"}')
      return
    }
    if (request.method === 'OPTIONS') {
      response.writeHead(204).end()
      return
    }
    void handler(request, response)
  })
  return new Promise((resolve, reject) => {
    server.once('error', reject)
    server.listen(port, host, () => resolve(server))
  })
}
