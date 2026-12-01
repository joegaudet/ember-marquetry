// Starts the example server with the catalog of the `ember-vite-basic` live page: the Joinery
// catalog, the forms and the `createAccount` action. The server and the page must use the same
// catalog. Run it: pnpm --filter marquetry-example-server-node live
//
// shortcut: this imports the catalog sources of the packages, because `@ember-marquetry/joinery`
// has no entry without Ember components. Use that entry when the package has one.
import Anthropic from '@anthropic-ai/sdk'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { z } from 'zod'
import { chatDefinitions } from '../../../packages/joinery/src/catalog/chat.ts'
import { displayDefinitions } from '../../../packages/joinery/src/catalog/display.ts'
import { inputsDefinitions } from '../../../packages/joinery/src/catalog/inputs.ts'
import { layoutDefinitions } from '../../../packages/joinery/src/catalog/layout.ts'
import { menusDefinitions } from '../../../packages/joinery/src/catalog/menus.ts'
import { overlaysDefinitions } from '../../../packages/joinery/src/catalog/overlays.ts'
import { catalogContext } from '../../../packages/joinery/src/options.ts'
import { createFormwrightCatalog } from '../../../packages/formwright/src/catalog.ts'
import { createUiHandler } from '../src/handler.ts'
import { startServer } from '../src/serve.ts'

const context = catalogContext()
const catalog = mergeCatalogs(
  defineCatalog({
    components: {
      ...layoutDefinitions(context),
      ...displayDefinitions(context),
      ...inputsDefinitions(context),
      ...overlaysDefinitions(context),
      ...menusDefinitions(context),
      ...chatDefinitions(context),
    },
  }),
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

const handler = createUiHandler({ catalog, client: new Anthropic() })
const port = Number(process.env.PORT ?? 8787)
const origin = process.env.ALLOWED_ORIGIN ?? 'http://localhost:4200'

await startServer({ handler, port, origin })
console.log(`Marquetry live server: http://127.0.0.1:${port}/api/ui (origin ${origin})`)
console.log(`The catalog prompt has ${catalog.prompt().length} characters.`)
