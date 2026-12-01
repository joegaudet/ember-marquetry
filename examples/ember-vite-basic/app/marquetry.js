import { z } from 'zod'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { createFormwrightCatalog, formwrightRegistry } from '@ember-marquetry/formwright'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'

// The Joinery catalog, the forms, and the action that the sign-up form starts. The live server
// (`examples/server-node`, script `live`) sends the prompt of this same catalog to the model.
export const catalog = mergeCatalogs(
  joinery,
  createFormwrightCatalog(),
  defineCatalog({
    components: {},
    actions: {
      createAccount: {
        description: 'Creates the account.',
        params: z.strictObject({ name: z.string(), email: z.string(), plan: z.string() }),
      },
    },
  }),
)
export const registry = mergeRegistries(joineryRegistry, formwrightRegistry)
// An example app has no server for actions, so the action only returns the account that it got.
export const actions = { createAccount: params => params }
