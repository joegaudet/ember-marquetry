// Writes the Components section of the guide: one page for each catalog component of
// @ember-marquetry/joinery, and the section's meta.json. Each page holds only
// `<CatalogComponent @name="…" />`, which reads the description, the props (from
// `catalog.jsonSchema()`), the events and the slots from the catalog in the browser, and renders
// the example spec of app/catalog-examples.json. The guide's tests check that the examples have
// each component of the catalogs, and no other name.
//
// The pages are build output: .gitignore lists them, and vite.config.mjs writes them again on
// each build, test run and dev server start.

import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
export const EXAMPLES_FILE = join(here, 'app', 'catalog-examples.json')
export const SECTION_DIR = join(here, 'app', 'templates', 'components')

/** `InputOTP` → `input-otp`, `DashboardPage` → `dashboard-page`. */
export function pageName(component) {
  return component
    .replace(/([a-z0-9])([A-Z])/g, '$1-$2')
    .replace(/([A-Z]+)([A-Z][a-z])/g, '$1-$2')
    .toLowerCase()
}

/** The page of one component. */
export function pageFor(component) {
  return `<CatalogComponent @name="${component}" />\n`
}

/** Writes a file only when its text changes, so the watcher of a dev server stays quiet. */
function write(path, text) {
  if (existsSync(path) && readFileSync(path, 'utf8') === text) return
  writeFileSync(path, text)
}

export function writeCatalogPages({ examplesFile = EXAMPLES_FILE, dir = SECTION_DIR } = {}) {
  const examples = JSON.parse(readFileSync(examplesFile, 'utf8'))
  const names = Object.keys(examples)
  mkdirSync(dir, { recursive: true })
  const pages = new Map(names.map(name => [`${pageName(name)}.md`, name]))
  // A page of a component that left the catalog goes too. The overview (index.md) stays.
  for (const file of readdirSync(dir)) {
    if (file.endsWith('.md') && file !== 'index.md' && !pages.has(file)) rmSync(join(dir, file))
  }
  for (const [file, name] of pages) write(join(dir, file), pageFor(name))
  const order = [...pages.keys()].map(file => file.slice(0, -'.md'.length)).sort()
  write(join(dir, 'meta.json'), `${JSON.stringify({ order }, null, 2)}\n`)
}
