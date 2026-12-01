import type { Server } from 'node:http'
import type { AddressInfo } from 'node:net'
import { afterEach, describe, expect, it } from 'vitest'
import { startServer } from '../src/serve.ts'

let server: Server | undefined
afterEach(() => new Promise<void>(done => (server ? server.close(() => done()) : done())))

const ORIGIN = 'http://localhost:4201'

async function start() {
  const seen: string[] = []
  server = await startServer({
    handler: (request, response) => {
      seen.push(request.url ?? '')
      response.writeHead(200).end('ok')
    },
    port: 0,
    origin: ORIGIN,
  })
  const { address, port } = server.address() as AddressInfo
  return { url: `http://127.0.0.1:${port}`, address, seen }
}

describe('startServer', () => {
  it('listens on the loopback interface only', async () => {
    expect((await start()).address).toBe('127.0.0.1')
  })

  it('answers a preflight from the allowed origin with the CORS headers', async () => {
    const { url, seen } = await start()
    const response = await fetch(`${url}/api/ui`, {
      method: 'OPTIONS',
      headers: { origin: ORIGIN },
    })
    expect(response.status).toBe(204)
    expect(response.headers.get('access-control-allow-origin')).toBe(ORIGIN)
    expect(seen).toEqual([])
  })

  it('refuses a request from another origin before the handler runs', async () => {
    const { url, seen } = await start()
    const response = await fetch(`${url}/api/ui`, {
      method: 'POST',
      headers: { origin: 'https://attacker.example', 'content-type': 'application/json' },
      body: '{"prompt":"x"}',
    })
    expect(response.status).toBe(403)
    expect(seen).toEqual([])
  })

  it('passes a request from the allowed origin, or with no origin, to the handler', async () => {
    const { url, seen } = await start()
    await fetch(`${url}/api/ui`, { method: 'POST', headers: { origin: ORIGIN }, body: '{}' })
    await fetch(`${url}/api/ui`, { method: 'POST', body: '{}' })
    expect(seen).toEqual(['/api/ui', '/api/ui'])
  })

  it('gives 404 for another path', async () => {
    const { url, seen } = await start()
    expect((await fetch(`${url}/other`, { method: 'POST' })).status).toBe(404)
    expect(seen).toEqual([])
  })
})
