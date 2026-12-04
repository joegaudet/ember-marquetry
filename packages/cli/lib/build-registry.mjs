#!/usr/bin/env node
// Builds the registry that the CLI copies from: each registry component of
// @ember-marquetry/joinery (src/components/**/*.gts), the files that it imports, and
// manifest.json, which says what each component needs. The `build` and `prepack` scripts of
// the package run it, so the package holds the source of its own version. The registry is
// build output, and git ignores it.
//
//   node lib/build-registry.mjs   from packages/cli: reads ../joinery, writes ./registry
//
// The engine @ember-workbench/copy writes the registry (format 2) and checks it: its README has
// the format. Paths are relative to src/, and a copy keeps that layout, so relative imports stay
// valid.
import { readFileSync } from 'node:fs'
import { dirname, join, posix, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import { buildRegistry as build } from '@ember-workbench/copy'

export { checkRegistry, imports } from '@ember-workbench/copy'

const pkg = resolve(dirname(fileURLToPath(import.meta.url)), '..')

/** The source of the copies: the components of @ember-marquetry/joinery, at any depth. */
export const sources = [
  {
    name: 'joinery',
    dir: join(pkg, '../joinery'),
    items: [{ glob: 'components/**/*.gts', kind: 'component' }],
  },
]

/** The packages that only the tests of a copy use. A copy does not install them. */
export const provided = ['@ember-marquetry/test-support']

/** The public exports of @ember-marquetry/joinery that are no component. */
export const notCopyable = [
  'grid-check.ts',
  'icons.ts',
  'messages.ts',
  'options.ts',
  'responsive.ts',
  'tracks.ts',
  'url.ts',
]

/** The item name of a component file: its file name with no extension. */
export const itemName = file => posix.basename(file, '.gts')

/** Writes the registry to `outDir`. `joineryDir` is the package folder of the source. */
export function buildRegistry({ joineryDir = sources[0].dir, outDir, version }) {
  return build({
    tool: 'marquetry',
    version,
    outDir,
    sources: sources.map(source => ({ ...source, dir: joineryDir })),
    provided,
    notCopyable,
  })
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const { version } = JSON.parse(readFileSync(join(pkg, 'package.json'), 'utf8'))
  buildRegistry({ outDir: join(pkg, 'registry'), version })
}
