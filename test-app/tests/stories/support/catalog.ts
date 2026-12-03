// The catalog of the stories, and one example spec for each catalog component. The examples are
// the ones of the guide's Components pages (docs-app/app/catalog-examples.json), so the guide and
// the stories show the same specs.
import { mergeCatalogs, type Spec } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'
import { chartCatalog, chartRegistry } from '@ember-marquetry/joinery/chart'
import { codeBlockCatalog, codeBlockRegistry } from '@ember-marquetry/joinery/code-block'
import { dataTableCatalog, dataTableRegistry } from '@ember-marquetry/joinery/data-table'
import examples from '../../../../docs-app/app/catalog-examples.json'

export const catalog = mergeCatalogs(joinery, chartCatalog, dataTableCatalog, codeBlockCatalog)
export const registry = mergeRegistries(
  joineryRegistry,
  chartRegistry,
  dataTableRegistry,
  codeBlockRegistry,
)

const all = examples as unknown as Record<string, { group: string; spec: Spec }>

/** The names of the components of one group of the catalog, in the order of the guide. */
export const namesIn = (group: string): string[] =>
  Object.keys(all).filter(name => all[name]!.group === group)

/** The example spec of a component. */
export const exampleOf = (name: string): Spec => all[name]!.spec

/** Each action of an example only shows that it ran: the stories have no app behind them. */
export const actions = Object.fromEntries(
  Object.keys(catalog.actions).map(name => [name, () => name]),
)
