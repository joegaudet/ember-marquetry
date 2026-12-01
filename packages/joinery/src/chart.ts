import { defineCatalog } from '@ember-marquetry/core'
import { defineRegistry } from '@ember-marquetry/ember'
import { chartDefinitions } from './add-ons/chart/catalog.ts'
import { chartComponents } from './add-ons/chart/registry.ts'

/**
 * The chart add-on. It needs `@ember-joinery/chart`. Merge it into your catalog and your
 * registry:
 *
 *   mergeCatalogs(catalog, chartCatalog)
 *   mergeRegistries(registry, chartRegistry)
 */
export const chartCatalog = defineCatalog({ components: chartDefinitions() })

/** A Glimmer component for each component of `chartCatalog`. */
export const chartRegistry = defineRegistry(chartCatalog, chartComponents)

export { CHART_COLORS, chartDefinitions, type ChartDefinitions } from './add-ons/chart/catalog.ts'
