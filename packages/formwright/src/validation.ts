import type { JsonSchema, StandardSchema } from '@ember-marquetry/core'

/** The rule props of a `Field`. */
export interface FieldRules {
  required?: boolean | undefined
  min?: number | string | undefined
  max?: number | string | undefined
  step?: number | undefined
  minLength?: number | undefined
  maxLength?: number | undefined
  format?: string | undefined
}

/** A field of a form: the dot path of its value, and its rules. */
export interface RuledField {
  path: string
  rules: FieldRules
}

type Node = { type?: string; required?: string[]; properties?: Record<string, Node> } & Record<
  string,
  unknown
>

/** The JSON Schema keywords of the rules for one value. */
function fragment(rules: FieldRules): Record<string, unknown> {
  const out: Record<string, unknown> = {}
  // A text bound, such as the min of a date control, goes to the control only.
  if (typeof rules.min === 'number') out['minimum'] = rules.min
  if (typeof rules.max === 'number') out['maximum'] = rules.max
  if (rules.minLength !== undefined) out['minLength'] = rules.minLength
  if (rules.maxLength !== undefined) out['maxLength'] = rules.maxLength
  if (rules.format !== undefined) out['format'] = rules.format
  return out
}

/**
 * Makes one JSON Schema for the model from the rules of its fields. A dot path makes nested
 * objects, and `required` goes on the parent object. `step` goes to the control only.
 *
 * The catalog accepts only dot paths of names, so a path never names `__proto__`.
 */
export function rulesSchema(fields: readonly RuledField[]): JsonSchema {
  const root: Node = { type: 'object' }
  for (const { path, rules } of fields) {
    const keys = path.split('.')
    const last = keys.pop()!
    let parent = root
    for (const key of keys) {
      parent.properties ??= {}
      parent = parent.properties[key] ??= { type: 'object' }
    }
    parent.properties ??= {}
    parent.properties[last] = { ...parent.properties[last], ...fragment(rules) }
    if (rules.required && !parent.required?.includes(last)) {
      parent.required = [...(parent.required ?? []), last]
    }
  }
  return root
}

type Settled = Awaited<ReturnType<StandardSchema['~standard']['validate']>>
type Issue = NonNullable<Settled['issues']>[number]

/** The key of an issue path: `['address', { key: 'city' }]` is `address.city`. */
function pathKey(issue: Issue): string {
  return (issue.path ?? [])
    .map(part => String(typeof part === 'object' && part !== null ? part.key : part))
    .join('.')
}

function merge(value: unknown, results: readonly Settled[]): Settled {
  const seen = new Set<string>()
  const issues: Issue[] = []
  for (const result of results) {
    for (const issue of result.issues ?? []) {
      const key = pathKey(issue)
      if (seen.has(key)) continue
      seen.add(key)
      issues.push(issue)
    }
  }
  return issues.length === 0 ? { value } : { issues }
}

/**
 * Makes one Standard Schema from many. It runs each validator in order, and keeps the first
 * message for each path. The result is a promise when a validator gives a promise.
 */
export function combineValidators(
  validators: readonly (StandardSchema | undefined)[],
): StandardSchema {
  return {
    '~standard': {
      version: 1,
      vendor: 'marquetry-formwright',
      validate(value) {
        const results = validators.flatMap(validator =>
          validator ? [validator['~standard'].validate(value)] : [],
        )
        const sync = results.filter((result): result is Settled => !(result instanceof Promise))
        if (sync.length === results.length) return merge(value, sync)
        return Promise.all(results).then(all => merge(value, all))
      },
    },
  }
}
