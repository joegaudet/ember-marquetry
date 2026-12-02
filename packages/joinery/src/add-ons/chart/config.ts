import type { ChartConfig } from '@ember-joinery/chart'

type Row = Readonly<Record<string, string | number | null>>

interface Entry {
  readonly key: string
  readonly label: string
  readonly color: string
}

/** The CSS variable of a key, which `ChartContainer` sets from the config. */
export const fillOf = (key: string): string => `var(--color-${key})`

/** The fill of a row with no category: a colour of the theme. */
const GREY = 'var(--muted-foreground)'

/** True unless the prop is `false`: for props whose default is true. */
export const shown = (value?: boolean): boolean => value !== false

/**
 * The config of `ChartContainer`: a label and a colour for each key. The schema permits only
 * plain names as keys and only the colour enum, so no value can change the style sheet.
 */
export function chartConfig(entries: readonly Entry[]): ChartConfig {
  return Object.fromEntries(
    entries.map(entry => [entry.key, { label: entry.label, color: `var(--${entry.color})` }]),
  )
}

/**
 * Each row with only the values of `keys`. Joinery reads more values of a row as SVG
 * attributes (`fill`, `stroke`), and the schema permits no key with those names.
 */
function pick(row: Row, keys: readonly string[]): Record<string, unknown> {
  return Object.fromEntries(keys.filter(key => Object.hasOwn(row, key)).map(key => [key, row[key]]))
}

/** The rows of a chart with series: only the category and the value of each series. */
export function seriesRows(
  rows: readonly Row[],
  categoryKey: string,
  series: readonly Entry[],
): Record<string, unknown>[] {
  const keys = [categoryKey, ...series.map(each => each.key)]
  return rows.map(row => pick(row, keys))
}

/**
 * The rows of a pie or a radial chart: the name, the value and the fill of the category. The
 * colours come only from the categories. A row with no category is grey.
 */
export function categoryRows(
  rows: readonly Row[],
  nameKey: string,
  valueKey: string,
  categories: readonly Entry[],
): Record<string, unknown>[] {
  const known = new Set(categories.map(category => category.key))
  return rows.map(row => {
    const name = row[nameKey]
    const fill = typeof name === 'string' && known.has(name) ? fillOf(name) : GREY
    return { ...pick(row, [nameKey, valueKey]), fill }
  })
}
