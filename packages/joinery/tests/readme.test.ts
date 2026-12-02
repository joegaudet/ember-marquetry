import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { describe, expect, it } from 'vitest'
import { a2uiDefinitions } from '../src/add-ons/a2ui/catalog.ts'
import { chartDefinitions } from '../src/add-ons/chart/catalog.ts'
import { codeBlockDefinitions } from '../src/add-ons/code-block/catalog.ts'
import { dataTableDefinitions } from '../src/add-ons/data-table/catalog.ts'
import { chatDefinitions } from '../src/catalog/chat.ts'
import { displayDefinitions } from '../src/catalog/display.ts'
import { inputsDefinitions } from '../src/catalog/inputs.ts'
import { layoutDefinitions } from '../src/catalog/layout.ts'
import { menusDefinitions } from '../src/catalog/menus.ts'
import { overlaysDefinitions } from '../src/catalog/overlays.ts'
import { catalogContext } from '../src/options.ts'

const context = catalogContext()
const groups = {
  layout: layoutDefinitions(context),
  display: displayDefinitions(context),
  inputs: inputsDefinitions(context),
  overlays: overlaysDefinitions(context),
  menus: menusDefinitions(context),
  chat: chatDefinitions(context),
  chart: chartDefinitions(),
  'data-table': dataTableDefinitions(),
  'code-block': codeBlockDefinitions(),
  a2ui: a2uiDefinitions(context),
}

const path = join(import.meta.dirname, '../README.md')

describe('the README', () => {
  it('exists', () => {
    expect(existsSync(path)).toBe(true)
  })

  for (const [group, definitions] of Object.entries(groups)) {
    it(`lists each component of the ${group} group`, () => {
      const readme = existsSync(path) ? readFileSync(path, 'utf8') : ''
      const missing = Object.keys(definitions).filter(name => !readme.includes(`\`${name}\``))
      expect(missing).toEqual([])
    })
  }

  it('documents each subpath export of the package', () => {
    const readme = existsSync(path) ? readFileSync(path, 'utf8') : ''
    const pkg = JSON.parse(readFileSync(join(import.meta.dirname, '../package.json'), 'utf8')) as {
      exports: Record<string, unknown>
    }
    const subpaths = Object.keys(pkg.exports)
      .filter(key => key !== '.' && key !== './addon-main.js')
      .map(key => `@ember-marquetry/joinery${key.slice(1)}`)
    expect(subpaths.filter(subpath => !readme.includes(subpath))).toEqual([])
  })
})
