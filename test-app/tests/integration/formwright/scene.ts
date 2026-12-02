import type { SpecElement } from '@ember-marquetry/core'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { createFormwrightCatalog, formwrightRegistry } from '@ember-marquetry/formwright'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'
import { z } from 'zod'
import { renderSpec, type SceneOptions } from '../../helpers/joinery.gts'

/** The validator of the app that a spec names `signup`. */
export const signup = z.object({
  email: z.string().refine(email => email !== 'taken@example.com', 'This email has an account'),
})

/** Joinery, the forms with the `signup` validator, and an action that reads the state. */
export const catalog = mergeCatalogs(
  joinery,
  createFormwrightCatalog({ validators: { signup } }),
  defineCatalog({
    components: {},
    actions: {
      createAccount: {
        description: 'Creates the account.',
        params: z.strictObject({ email: z.string() }),
      },
    },
  }),
)

export const registry = mergeRegistries(joineryRegistry, formwrightRegistry)

/** Renders form elements with the Joinery and the form catalogs. */
export function renderForm(elements: Record<string, SpecElement>, options: SceneOptions = {}) {
  return renderSpec(elements, { catalog, registry, ...options })
}
