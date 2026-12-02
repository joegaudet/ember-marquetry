import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { compileSpec, defineCatalog, type Spec } from '@ember-marquetry/core'
import { describe, expect, it } from 'vitest'
import { z } from 'zod'
import { chatDefinitions } from '../../joinery/src/catalog/chat.ts'
import { displayDefinitions } from '../../joinery/src/catalog/display.ts'
import { inputsDefinitions } from '../../joinery/src/catalog/inputs.ts'
import { layoutDefinitions } from '../../joinery/src/catalog/layout.ts'
import { menusDefinitions } from '../../joinery/src/catalog/menus.ts'
import { overlaysDefinitions } from '../../joinery/src/catalog/overlays.ts'
import { catalogContext } from '../../joinery/src/options.ts'
import { formwrightCatalog } from '../src/catalog.ts'

const context = catalogContext()
// The catalog of the demo: Joinery, the forms and the actions of the demo app.
const catalog = defineCatalog({
  components: {
    ...layoutDefinitions(context),
    ...displayDefinitions(context),
    ...inputsDefinitions(context),
    ...overlaysDefinitions(context),
    ...menusDefinitions(context),
    ...chatDefinitions(context),
    ...formwrightCatalog.components,
  },
  actions: {
    createAccount: {
      description: 'Creates the account.',
      params: z.strictObject({ name: z.string(), email: z.string(), plan: z.string() }),
    },
  },
})

const FORM_TYPES = new Set(Object.keys(formwrightCatalog.components))
const dir = join(import.meta.dirname, '../../../recordings')

/** The spec of each recording that uses a form element. */
const recordings = readdirSync(dir)
  .filter(file => file.endsWith('.json'))
  .map(file => {
    const recording = JSON.parse(readFileSync(join(dir, file), 'utf8')) as {
      source: string
      chunks: { text: string }[]
    }
    return { file, recording, ...compileSpec(recording.chunks.map(chunk => chunk.text).join('')) }
  })
  .filter(({ spec }) => usesForms(spec))

function usesForms(spec: Spec): boolean {
  return Object.values(spec.elements).some(element => FORM_TYPES.has(String(element.type)))
}

describe('the recordings with a form', () => {
  it('include signup-form.json', () => {
    expect(recordings.map(({ file }) => file)).toContain('signup-form.json')
  })

  for (const { file, recording, spec, errors } of recordings) {
    it(`${file} fits the Joinery and the form catalogs`, () => {
      expect(['model', 'scripted']).toContain(recording.source)
      expect(errors).toEqual([])
      expect(catalog.validate(spec)).toEqual([])
    })
  }
})
