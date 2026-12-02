import { z } from 'zod'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { createFormwrightCatalog, formwrightRegistry } from '@ember-marquetry/formwright'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'
import { chartCatalog, chartRegistry } from '@ember-marquetry/joinery/chart'
import { codeBlockCatalog, codeBlockRegistry } from '@ember-marquetry/joinery/code-block'
import { dataTableCatalog, dataTableRegistry } from '@ember-marquetry/joinery/data-table'

/**
 * The catalog of the demo: Joinery, its chart, data table and code block add-ons, the forms,
 * and the one action that the sign-up recordings start. The same catalog writes the system
 * prompt for a model and renders the spec that comes back.
 */
export const catalog = mergeCatalogs(
  joinery,
  chartCatalog,
  dataTableCatalog,
  codeBlockCatalog,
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

export const registry = mergeRegistries(
  joineryRegistry,
  chartRegistry,
  dataTableRegistry,
  codeBlockRegistry,
  formwrightRegistry,
)

/** The demo has no server, so the action only returns what it got. */
export const actions = {
  createAccount: (params: Record<string, unknown>) =>
    `The demo made no account. It got: ${JSON.stringify(params)}`,
}
