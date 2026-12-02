import { toA2uiAction } from '@ember-marquetry/a2ui'
import { defineCatalog } from '@ember-marquetry/core'
import { defineRegistry, type ActionHandler } from '@ember-marquetry/ember'
import { a2uiActions, a2uiDefinitions, a2uiEventParams } from './add-ons/a2ui/catalog.ts'
import { a2uiComponents } from './add-ons/a2ui/registry.ts'
import { catalogContext, type JoineryCatalogOptions } from './options.ts'

/**
 * Makes the catalog of the A2UI basic catalog, for the specs of `@ember-marquetry/a2ui`, with
 * the limits for each URL. It has the `a2ui.event` and `a2ui.openUrl` actions. Use it as it is:
 * do not merge it with the Joinery catalog, because the two catalogs have the same names.
 */
export function createA2uiCatalog(options: Pick<JoineryCatalogOptions, 'urls'> = {}) {
  const context = catalogContext(options)
  return defineCatalog({ components: a2uiDefinitions(context), actions: a2uiActions(context) })
}

/** The A2UI basic catalog with the safe defaults. */
export const a2uiCatalog = createA2uiCatalog()

/** A Glimmer component on Joinery for each component of `a2uiCatalog`. */
export const a2uiRegistry = defineRegistry(a2uiCatalog, a2uiComponents)

/** The A2UI client message for one event: the output of `toA2uiAction`. */
export type A2uiClientAction = ReturnType<typeof toA2uiAction>

/**
 * A handler for `a2ui.event`. It makes the A2UI client message with `toA2uiAction` and gives it
 * to `send`. The result of `send` is the result of the action.
 *
 *   actions = { 'a2ui.event': a2uiEventHandler(message => agent.send(message)) }
 */
export function a2uiEventHandler(
  send: (message: A2uiClientAction) => unknown,
  now: () => Date = () => new Date(),
): ActionHandler {
  return params => send(toA2uiAction(a2uiEventParams.parse(params), now()))
}

export {
  a2uiActions,
  a2uiDefinitions,
  BASIC_CATALOG,
  type A2uiDefinitions,
} from './add-ons/a2ui/catalog.ts'
export { A2UI_ICONS, type A2uiIconName } from './add-ons/a2ui/icons.ts'
