// Writes the catalog prompt to config/marquetry_prompt.txt, so the Rails server can send it.
// Run it again when the catalog changes: node script/export-prompt.mjs [catalog module]
//
// The catalog module must export `catalog`. The default is the catalog of the Node example.
import { writeFile } from 'node:fs/promises'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

const here = import.meta.dirname
const source = process.argv[2] ?? resolve(here, '../../server-node/src/catalog.ts')
const { catalog } = await import(pathToFileURL(resolve(source)).href)
const target = resolve(here, '../config/marquetry_prompt.txt')

await writeFile(target, catalog.prompt())
console.log(`Wrote ${target}`)
