import { mergeCatalogs, type JsonSchema, type Spec } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import { chartCatalog, chartRegistry } from '@ember-marquetry/joinery/chart'
import { codeBlockCatalog, codeBlockRegistry } from '@ember-marquetry/joinery/code-block'
import { dataTableCatalog, dataTableRegistry } from '@ember-marquetry/joinery/data-table'
import examples from './catalog-examples.json'

/**
 * The components that the Components section documents: the Joinery catalog and its chart, data
 * table and code block add-ons. The A2UI catalog has the same names, so its page is
 * adapters/a2ui.md.
 */
export const guideCatalog = mergeCatalogs(catalog, chartCatalog, dataTableCatalog, codeBlockCatalog)
export const guideRegistry = mergeRegistries(
  registry,
  chartRegistry,
  dataTableRegistry,
  codeBlockRegistry,
)

/** The groups of the README of @ember-marquetry/joinery, in its order. */
export const GROUPS = [
  'Layout',
  'Display',
  'Inputs',
  'Overlays',
  'Menus',
  'Chat',
  'Charts',
  'Data table',
  'Code block',
] as const

export interface CatalogExample {
  group: (typeof GROUPS)[number]
  spec: Spec
}

/** One example spec for each component: catalog-examples.json. */
export const catalogExamples = examples as unknown as Record<string, CatalogExample>

/** One prop of a component, as the props table shows it. */
export interface PropRow {
  name: string
  type: string
  required: boolean
  description: string
}

/** A short text for a JSON Schema type: `string`, `"sm" | "lg"`, `{ value, label }[]`. */
export function typeOf(schema: JsonSchema | undefined): string {
  if (!schema) return 'unknown'
  if ('const' in schema) return JSON.stringify(schema['const'])
  if (Array.isArray(schema['enum'])) {
    return (schema['enum'] as unknown[]).map(value => JSON.stringify(value)).join(' | ')
  }
  const union = (schema['anyOf'] ?? schema['oneOf']) as JsonSchema[] | undefined
  if (Array.isArray(union)) return [...new Set(union.map(typeOf))].join(' | ')
  const type = schema['type']
  if (Array.isArray(type)) return type.join(' | ')
  if (type === 'array') {
    const items = schema['items'] as JsonSchema | undefined
    const item = typeOf(items)
    return item.includes(' | ') ? `(${item})[]` : `${item}[]`
  }
  if (type === 'object') {
    const properties = schema['properties'] as Record<string, JsonSchema> | undefined
    if (properties && Object.keys(properties).length) {
      return `{ ${Object.keys(properties).join(', ')} }`
    }
    const values = schema['additionalProperties'] as JsonSchema | boolean | undefined
    return typeof values === 'object' ? `Record<string, ${typeOf(values)}>` : 'object'
  }
  if (type === 'integer') return 'number'
  return typeof type === 'string' ? type : 'unknown'
}

/**
 * The props of one component, from `catalog.jsonSchema()`: the schema of a spec has one variant
 * for each component in `properties.elements.additionalProperties.anyOf`.
 */
export function propsOf(spec: JsonSchema, name: string): PropRow[] {
  const elements = (spec['properties'] as Record<string, JsonSchema>)['elements']!
  const variants = (elements['additionalProperties'] as JsonSchema)['anyOf'] as JsonSchema[]
  const variant = variants.find(
    candidate =>
      (candidate['properties'] as Record<string, JsonSchema>)['type']?.['const'] === name,
  )
  const props = (variant?.['properties'] as Record<string, JsonSchema> | undefined)?.['props']
  const properties = (props?.['properties'] ?? {}) as Record<string, JsonSchema>
  const required = new Set((props?.['required'] ?? []) as string[])
  return Object.entries(properties).map(([prop, schema]) => ({
    name: prop,
    type: typeOf(schema),
    required: required.has(prop),
    description: typeof schema['description'] === 'string' ? schema['description'] : '',
  }))
}
