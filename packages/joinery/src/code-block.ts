import { defineCatalog } from '@ember-marquetry/core'
import { defineRegistry } from '@ember-marquetry/ember'
import { codeBlockDefinitions } from './add-ons/code-block/catalog.ts'
import { codeBlockComponents } from './add-ons/code-block/registry.ts'

/**
 * The code block add-on. It needs `@ember-joinery/code-block`. Merge it into your catalog and
 * your registry:
 *
 *   mergeCatalogs(catalog, codeBlockCatalog)
 *   mergeRegistries(registry, codeBlockRegistry)
 */
export const codeBlockCatalog = defineCatalog({ components: codeBlockDefinitions() })

/** A Glimmer component for each component of `codeBlockCatalog`. */
export const codeBlockRegistry = defineRegistry(codeBlockCatalog, codeBlockComponents)

export {
  CODE_LANGUAGES,
  codeBlockDefinitions,
  type CodeBlockDefinitions,
} from './add-ons/code-block/catalog.ts'
