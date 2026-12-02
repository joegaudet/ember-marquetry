import { isPlainObject, joinPointer, parsePointer, safeGetAt } from './pointer'

/** What an expression reads: the state, and the item of the nearest repeat. */
export interface Scope {
  state: unknown
  item?: unknown
  index?: number
  /** The state pointer of the item, so that a control can bind to a field of the item. */
  itemPath?: string
}

export type Condition =
  | boolean
  | { eq: [unknown, unknown] }
  | { neq: [unknown, unknown] }
  | { gt: [unknown, unknown] }
  | { gte: [unknown, unknown] }
  | { lt: [unknown, unknown] }
  | { lte: [unknown, unknown] }
  | { and: Condition[] }
  | { or: Condition[] }
  | { not: Condition }
  | Record<string, unknown>

const EXPRESSION_KEYS = ['$state', '$bind', '$item', '$bindItem', '$index', '$cond', '$template']

/** True for an object that the renderer resolves, and not a literal. */
export function isExpression(value: unknown): value is Record<string, unknown> {
  return isPlainObject(value) && EXPRESSION_KEYS.some(key => Object.hasOwn(value, key))
}

/** True when a value is an expression or has one inside it. */
export function containsExpression(value: unknown): boolean {
  if (isExpression(value)) return true
  if (Array.isArray(value)) return value.some(containsExpression)
  if (isPlainObject(value)) return Object.values(value).some(containsExpression)
  return false
}

function templateText(value: unknown): string {
  if (value === undefined || value === null) return ''
  if (typeof value === 'object') return JSON.stringify(value)
  return String(value)
}

function fillTemplate(template: string, scope: Scope): string {
  // A backslash before "${" makes the token literal text.
  return template.replace(/(\\?)\$\{([^}]*)\}/g, (match: string, escape: string, token: string) => {
    if (escape) return match.slice(1)
    const name = token.trim()
    if (name === '$index') return templateText(scope.index)
    if (name.startsWith('$item')) return templateText(safeGetAt(scope.item, name.slice(5)))
    return templateText(safeGetAt(scope.state, name))
  })
}

/**
 * Resolves a value from a spec against a scope. Expressions are data: this function reads the
 * state and never runs code from the model.
 */
export function resolve(value: unknown, scope: Scope): unknown {
  if (Array.isArray(value)) return value.map(item => resolve(item, scope))
  if (!isPlainObject(value)) return value

  if (Object.hasOwn(value, '$state')) return safeGetAt(scope.state, value.$state)
  if (Object.hasOwn(value, '$bind')) return safeGetAt(scope.state, value.$bind)
  if (Object.hasOwn(value, '$item')) return safeGetAt(scope.item, value.$item)
  if (Object.hasOwn(value, '$bindItem')) return safeGetAt(scope.item, value.$bindItem)
  if (Object.hasOwn(value, '$index')) return scope.index
  if (Object.hasOwn(value, '$cond')) {
    const branch = evaluate(value.$cond as Condition, scope) ? value.$then : value.$else
    return resolve(branch, scope)
  }
  if (Object.hasOwn(value, '$template')) {
    return typeof value.$template === 'string' ? fillTemplate(value.$template, scope) : undefined
  }

  const out: Record<string, unknown> = {}
  for (const [key, item] of Object.entries(value)) out[key] = resolve(item, scope)
  return out
}

/** The state pointer that a `$bind` or `$bindItem` expression writes to. */
export function bindingPath(value: unknown, scope: Scope): string | undefined {
  if (!isPlainObject(value)) return undefined
  try {
    if (typeof value.$bind === 'string') {
      return joinPointer(parsePointer(value.$bind))
    }
    if (typeof value.$bindItem === 'string' && scope.itemPath !== undefined) {
      return scope.itemPath + joinPointer(parsePointer(value.$bindItem))
    }
  } catch {
    return undefined
  }
  return undefined
}

/** Resolves the props of an element, and lists the props that bind to the state. */
export function resolveProps(
  props: Record<string, unknown> | undefined,
  scope: Scope,
): { props: Record<string, unknown>; bindings: Record<string, string> } {
  const resolved: Record<string, unknown> = {}
  const bindings: Record<string, string> = {}
  if (!isPlainObject(props)) return { props: resolved, bindings }
  for (const [name, value] of Object.entries(props)) {
    resolved[name] = resolve(value, scope)
    const path = bindingPath(value, scope)
    if (path !== undefined) bindings[name] = path
  }
  return { props: resolved, bindings }
}

function ordered(pair: unknown, scope: Scope, test: (a: never, b: never) => boolean): boolean {
  if (!Array.isArray(pair)) return false
  const a = resolve(pair[0], scope)
  const b = resolve(pair[1], scope)
  const comparable =
    (typeof a === 'number' && typeof b === 'number') ||
    (typeof a === 'string' && typeof b === 'string')
  return comparable && test(a as never, b as never)
}

function equal(pair: unknown, scope: Scope): boolean {
  if (!Array.isArray(pair)) return false
  return resolve(pair[0], scope) === resolve(pair[1], scope)
}

/** Evaluates a condition. A condition that does not exist is true. */
export function evaluate(condition: Condition | undefined, scope: Scope): boolean {
  if (condition === undefined) return true
  if (!isPlainObject(condition)) return Boolean(condition)
  const c: Record<string, unknown> = condition

  if (Object.hasOwn(c, 'eq')) return equal(c.eq, scope)
  if (Object.hasOwn(c, 'neq')) return !equal(c.neq, scope)
  if (Object.hasOwn(c, 'gt')) return ordered(c.gt, scope, (a, b) => a > b)
  if (Object.hasOwn(c, 'gte')) return ordered(c.gte, scope, (a, b) => a >= b)
  if (Object.hasOwn(c, 'lt')) return ordered(c.lt, scope, (a, b) => a < b)
  if (Object.hasOwn(c, 'lte')) return ordered(c.lte, scope, (a, b) => a <= b)
  if (Array.isArray(c.and)) {
    return c.and.every(item => evaluate(item as Condition, scope))
  }
  if (Array.isArray(c.or)) {
    return c.or.some(item => evaluate(item as Condition, scope))
  }
  if (Object.hasOwn(c, 'not')) return !evaluate(c.not as Condition, scope)
  return Boolean(resolve(c, scope))
}
