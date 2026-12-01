import { z } from 'zod'

/** The breakpoints, from small to large. `base` applies from a width of zero. */
export const BREAKPOINTS = ['base', 'sm', 'md', 'lg', 'xl'] as const
export type Breakpoint = (typeof BREAKPOINTS)[number]

/** One value for each width, or a value for each breakpoint. */
export type Responsive<T> = T | Partial<Record<Breakpoint, T>>

/** A schema for a responsive value: `schema`, or `{ base, sm, md, lg, xl }` of `schema`. */
export function responsive<T extends z.ZodType>(schema: T) {
  const value = schema.optional()
  return z.union([
    schema,
    z.strictObject({ base: value, sm: value, md: value, lg: value, xl: value }),
  ])
}

function isByBreakpoint<T>(value: Responsive<T>): value is Partial<Record<Breakpoint, T>> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}

/** A value for each breakpoint. A breakpoint with no value gets the value of the smaller one. */
export function cascade<T>(value: Responsive<T> | undefined, fallback: T): Record<Breakpoint, T> {
  let current = fallback
  const out = {} as Record<Breakpoint, T>
  for (const breakpoint of BREAKPOINTS) {
    if (value !== undefined) {
      const next = isByBreakpoint(value) ? value[breakpoint] : value
      if (next !== undefined) current = next
    }
    out[breakpoint] = current
  }
  return out
}

/**
 * The CSS custom properties `--mq-<name>-<breakpoint>` for a responsive value. `toCss` gets
 * values that a schema validated, and `marquetry.css` reads the properties.
 */
export function responsiveVars<T>(
  name: string,
  value: Responsive<T> | undefined,
  fallback: T,
  toCss: (value: T) => string,
): Record<string, string> {
  const values = cascade(value, fallback)
  return Object.fromEntries(
    BREAKPOINTS.map(breakpoint => [`--mq-${name}-${breakpoint}`, toCss(values[breakpoint])]),
  )
}
