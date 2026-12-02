import Anthropic from '@anthropic-ai/sdk'
import { catalog } from './catalog.ts'
import { createUiHandler } from './handler.ts'
import { startServer } from './serve.ts'

// The client reads ANTHROPIC_API_KEY, or the profile from `ant auth login`.
const handler = createUiHandler({ catalog, client: new Anthropic() })
const origin = process.env.ALLOWED_ORIGIN ?? 'http://localhost:4200'
const port = Number(process.env.PORT ?? 8787)

await startServer({ handler, port, origin })
console.log(`Marquetry example server: http://127.0.0.1:${port}/api/ui (origin ${origin})`)
