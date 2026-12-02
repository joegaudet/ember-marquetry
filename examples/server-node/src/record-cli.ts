// Records streams from Claude for the demo and the tests. It calls the API and costs money.
//
//   node --experimental-strip-types src/record-cli.ts <catalog module> <prompts.json> <out dir>
//
// The catalog module exports `catalog`. prompts.json is a list of { "name", "prompt" }. The
// script writes <out dir>/<name>.json for each prompt. The client reads ANTHROPIC_API_KEY, or
// the profile from `ant auth login`.
import { mkdir, readFile, writeFile } from 'node:fs/promises'
import { join, resolve } from 'node:path'
import { pathToFileURL } from 'node:url'
import Anthropic from '@anthropic-ai/sdk'
import { recordStream } from './record.ts'
import type { UiClient } from './stream-spec.ts'

const [catalogPath, promptsPath, outDir] = process.argv.slice(2)
if (!catalogPath || !promptsPath || !outDir) {
  console.error('Usage: record-cli.ts <catalog module> <prompts.json> <out dir>')
  process.exit(1)
}

const { catalog } = await import(pathToFileURL(resolve(catalogPath)).href)
const prompts = JSON.parse(await readFile(promptsPath, 'utf8')) as {
  name: string
  prompt: string
}[]
const client = new Anthropic() as unknown as UiClient
await mkdir(outDir, { recursive: true })

for (const { name, prompt } of prompts) {
  if (!/^[a-z0-9-]+$/.test(name))
    throw new Error(`The name "${name}" must be lowercase words and hyphens`)
  const recording = await recordStream({ client, catalog, prompt })
  const file = join(outDir, `${name}.json`)
  await writeFile(file, JSON.stringify(recording, null, 2) + '\n')
  console.log(`Wrote ${file}: ${recording.chunks.length} chunks`)
}
