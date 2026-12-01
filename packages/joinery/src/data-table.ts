import { defineCatalog } from '@ember-marquetry/core'
import { defineRegistry } from '@ember-marquetry/ember'
import { dataTableDefinitions } from './add-ons/data-table/catalog.ts'
import { dataTableComponents } from './add-ons/data-table/registry.ts'

/**
 * The data table add-on. It needs `@ember-joinery/data-table`. Merge it into your catalog and
 * your registry:
 *
 *   mergeCatalogs(catalog, dataTableCatalog)
 *   mergeRegistries(registry, dataTableRegistry)
 */
export const dataTableCatalog = defineCatalog({ components: dataTableDefinitions() })

/** A Glimmer component for each component of `dataTableCatalog`. */
export const dataTableRegistry = defineRegistry(dataTableCatalog, dataTableComponents)

export {
  CELL_FORMATS,
  dataTableDefinitions,
  type CellFormat,
  type DataTableDefinitions,
} from './add-ons/data-table/catalog.ts'
export { formatCell, type FormatOptions } from './add-ons/data-table/format.ts'
