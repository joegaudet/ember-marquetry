import { defineCatalog } from '@ember-marquetry/core'
import { defineRegistry } from '@ember-marquetry/ember'
import { chatDefinitions } from './catalog/chat.ts'
import { displayDefinitions } from './catalog/display.ts'
import { inputsDefinitions } from './catalog/inputs.ts'
import { layoutDefinitions } from './catalog/layout.ts'
import { menusDefinitions } from './catalog/menus.ts'
import { overlaysDefinitions } from './catalog/overlays.ts'
import { catalogContext, type JoineryCatalogOptions } from './options.ts'
import { chatComponents } from './registry/chat.ts'
import { displayComponents } from './registry/display.ts'
import { inputsComponents } from './registry/inputs.ts'
import { layoutComponents } from './registry/layout.ts'
import { menusComponents } from './registry/menus.ts'
import { overlaysComponents } from './registry/overlays.ts'

/**
 * Makes the catalog of Joinery components with options: the hosts that a URL can have, and
 * more icons. The `registry` of this package renders each catalog that this function makes.
 */
export function createJoineryCatalog(options: JoineryCatalogOptions = {}) {
  const context = catalogContext(options)
  return defineCatalog({
    components: {
      ...layoutDefinitions(context),
      ...displayDefinitions(context),
      ...inputsDefinitions(context),
      ...overlaysDefinitions(context),
      ...menusDefinitions(context),
      ...chatDefinitions(context),
    },
  })
}

/**
 * The catalog with the safe defaults: links to each host, images from relative URLs only, and the
 * curated icons.
 */
export const catalog = createJoineryCatalog()

export type JoineryCatalog = typeof catalog

/** A Glimmer component for each component of the catalog. */
export const registry = defineRegistry(catalog, {
  ...layoutComponents,
  ...displayComponents,
  ...inputsComponents,
  ...overlaysComponents,
  ...menusComponents,
  ...chatComponents,
})

export { Confirm } from './components/confirm.gts'
export { repairGridAreas, validateGridAreas, type GridAreaIssue } from './grid-check.ts'
export { iconNames, resolveIcon } from './icons.ts'
export { messages } from './messages.ts'
export type { JoineryCatalogOptions } from './options.ts'
export {
  BREAKPOINTS,
  cascade,
  responsive,
  responsiveVars,
  type Breakpoint,
  type Responsive,
} from './responsive.ts'
export { areasToCss, checkAreas, isAreaName, parseTrack } from './tracks.ts'
export { isSafeMediaUrl, isSafeUrl, type UrlOptions } from './url.ts'
