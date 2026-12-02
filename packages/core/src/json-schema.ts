import type { StandardSchema } from './catalog'
import { deepEqual } from './patch'

/** The messages of the validator. Each one gets the value of its keyword. */
export interface JsonSchemaMessages {
  required: () => string
  type: (type: string) => string
  minLength: (limit: number) => string
  maxLength: (limit: number) => string
  minimum: (limit: number) => string
  maximum: (limit: number) => string
  exclusiveMinimum: (limit: number) => string
  exclusiveMaximum: (limit: number) => string
  multipleOf: (step: number) => string
  enum: () => string
  minItems: (limit: number) => string
  maxItems: (limit: number) => string
  uniqueItems: () => string
  format: (format: string) => string
  additionalProperties: () => string
}

const TYPE_NAMES: Record<string, string> = {
  string: 'text',
  number: 'number',
  integer: 'whole number',
  boolean: 'yes or no value',
  object: 'group of values',
  array: 'list',
  null: 'empty value',
}

const FORMAT_NAMES: Record<string, string> = {
  email: 'email address',
  uri: 'web address',
  date: 'date',
  'date-time': 'date and time',
  time: 'time',
}

export const defaultJsonSchemaMessages: JsonSchemaMessages = {
  required: () => 'This is required',
  type: type => `Use a ${TYPE_NAMES[type] ?? type}`,
  minLength: limit => `Use at least ${limit} characters`,
  maxLength: limit => `Use ${limit} characters or fewer`,
  minimum: limit => `Use a number of ${limit} or more`,
  maximum: limit => `Use a number of ${limit} or less`,
  exclusiveMinimum: limit => `Use a number more than ${limit}`,
  exclusiveMaximum: limit => `Use a number less than ${limit}`,
  multipleOf: step => `Use a multiple of ${step}`,
  enum: () => 'Use one of the permitted values',
  minItems: limit => `Select at least ${limit}`,
  maxItems: limit => `Select ${limit} or fewer`,
  uniqueItems: () => 'Use each value one time only',
  format: format => `Use a valid ${FORMAT_NAMES[format] ?? format}`,
  additionalProperties: () => 'This value is not permitted',
}

const SUPPORTED = new Set([
  'type',
  'required',
  'properties',
  'additionalProperties',
  'items',
  'enum',
  'const',
  'minLength',
  'maxLength',
  'minimum',
  'maximum',
  'exclusiveMinimum',
  'exclusiveMaximum',
  'multipleOf',
  'minItems',
  'maxItems',
  'uniqueItems',
  'format',
])

const ANNOTATIONS = new Set([
  'title',
  'description',
  'default',
  'examples',
  '$schema',
  '$id',
  '$comment',
  'readOnly',
  'writeOnly',
  'deprecated',
])

const MAX_DEPTH = 32

type Path = (string | number)[]
type Issue = { message: string; path: Path }
type Check = (value: unknown, path: Path, issues: Issue[]) => void

const isObject = (value: unknown): value is Record<string, unknown> =>
  typeof value === 'object' && value !== null && !Array.isArray(value)

const own = (object: Record<string, unknown>, key: string) => Object.hasOwn(object, key)

function validDate(text: string): boolean {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(text)
  if (!match) return false
  const [year, month, day] = match.slice(1).map(Number) as [number, number, number]
  const date = new Date(Date.UTC(year, month - 1, day))
  return (
    date.getUTCFullYear() === year && date.getUTCMonth() === month - 1 && date.getUTCDate() === day
  )
}

/**
 * One "@", no space, and a "." in the domain with text on each side. A loop, not a regular
 * expression: the expression was super-linear on a long domain. 254 characters is the longest
 * address that SMTP accepts.
 */
function validEmail(text: string): boolean {
  if (text.length > 254 || /\s/.test(text)) return false
  const parts = text.split('@')
  if (parts.length !== 2) return false
  const [local, domain] = parts as [string, string]
  return local !== '' && domain.slice(1, -1).includes('.')
}

/** A key that is the same for two values that `deepEqual` finds equal: object keys are sorted. */
function stableKey(value: unknown): string {
  if (Array.isArray(value)) return `[${value.map(stableKey).join(',')}]`
  if (isObject(value)) {
    const keys = Object.keys(value).sort()
    return `{${keys.map(key => `${JSON.stringify(key)}:${stableKey(value[key])}`).join(',')}}`
  }
  return JSON.stringify(value) ?? 'undefined'
}

const FORMATS: Record<string, (text: string) => boolean> = {
  email: validEmail,
  uri: text => URL.canParse(text) && ['http:', 'https:'].includes(new URL(text).protocol),
  date: validDate,
  'date-time': text =>
    /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2})$/.test(text) &&
    validDate(text.slice(0, 10)) &&
    !Number.isNaN(Date.parse(text)),
  time: text => /^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/.test(text),
}

function typeMatches(type: string, value: unknown): boolean {
  switch (type) {
    case 'string':
      return typeof value === 'string'
    case 'number':
      return typeof value === 'number' && Number.isFinite(value)
    case 'integer':
      return typeof value === 'number' && Number.isInteger(value)
    case 'boolean':
      return typeof value === 'boolean'
    case 'object':
      return isObject(value)
    case 'array':
      return Array.isArray(value)
    case 'null':
      return value === null
    default:
      return false
  }
}

const empty = (value: unknown) => value === undefined || value === null || value === ''

class TooDeep extends Error {}

/**
 * Compiles a subset of JSON Schema to a Standard Schema validator, for forms that a model
 * writes. It does not support `pattern` (a regular expression from a model can stop the page),
 * references or combinators. Each keyword that it does not support is in `issues`, and the
 * validator then does not check it. The server must validate the data again.
 */
export function compileJsonSchema(
  schema: unknown,
  options: { messages?: Partial<JsonSchemaMessages> } = {},
): { validator: StandardSchema<unknown>; issues: string[] } {
  const messages = { ...defaultJsonSchemaMessages, ...options.messages }
  const issues: string[] = []
  const where = (path: Path) => (path.length === 0 ? 'the root' : path.join('.'))

  function compile(node: unknown, path: Path, depth: number): Check {
    if (depth > MAX_DEPTH) throw new TooDeep()
    if (!isObject(node)) return () => {}

    for (const key of Object.keys(node)) {
      if (SUPPORTED.has(key) || ANNOTATIONS.has(key)) continue
      issues.push(
        key === 'pattern'
          ? `"pattern" at ${where(path)} is not supported: a regular expression from a model can stop the page`
          : `"${key}" at ${where(path)} is not supported`,
      )
    }
    if (typeof node.format === 'string' && !FORMATS[node.format]) {
      issues.push(`The format "${node.format}" at ${where(path)} is not supported`)
    }

    const checks: Check[] = []
    const types =
      typeof node.type === 'string' ? [node.type] : Array.isArray(node.type) ? node.type : undefined
    if (types) {
      checks.push((value, at, out) => {
        if (!types.some(type => typeMatches(String(type), value))) {
          out.push({ message: messages.type(String(types[0])), path: at })
        }
      })
    }
    if (Array.isArray(node.enum)) {
      const values = node.enum
      checks.push((value, at, out) => {
        if (!values.some(item => deepEqual(item, value)))
          out.push({ message: messages.enum(), path: at })
      })
    }
    if (own(node, 'const')) {
      const expected = node.const
      checks.push((value, at, out) => {
        if (!deepEqual(expected, value)) out.push({ message: messages.enum(), path: at })
      })
    }

    const number = (
      key: keyof JsonSchemaMessages,
      fails: (value: number, limit: number) => boolean,
    ) => {
      const limit = node[key]
      if (typeof limit !== 'number') return
      checks.push((value, at, out) => {
        if (typeof value === 'number' && fails(value, limit)) {
          out.push({ message: (messages[key] as (limit: number) => string)(limit), path: at })
        }
      })
    }
    number('minimum', (value, limit) => value < limit)
    number('maximum', (value, limit) => value > limit)
    number('exclusiveMinimum', (value, limit) => value <= limit)
    number('exclusiveMaximum', (value, limit) => value >= limit)
    number('multipleOf', (value, step) => {
      if (step <= 0) return false
      const ratio = value / step
      return Math.abs(ratio - Math.round(ratio)) > 1e-9
    })

    const length = (
      key: 'minLength' | 'maxLength',
      fails: (length: number, limit: number) => boolean,
    ) => {
      const limit = node[key]
      if (typeof limit !== 'number') return
      checks.push((value, at, out) => {
        if (typeof value === 'string' && fails([...value].length, limit)) {
          out.push({ message: messages[key](limit), path: at })
        }
      })
    }
    length('minLength', (size, limit) => size < limit)
    length('maxLength', (size, limit) => size > limit)

    if (typeof node.format === 'string' && FORMATS[node.format]) {
      const format = node.format
      const test = FORMATS[format]!
      checks.push((value, at, out) => {
        if (typeof value === 'string' && !test(value))
          out.push({ message: messages.format(format), path: at })
      })
    }

    const items = (
      key: 'minItems' | 'maxItems',
      fails: (size: number, limit: number) => boolean,
    ) => {
      const limit = node[key]
      if (typeof limit !== 'number') return
      checks.push((value, at, out) => {
        if (Array.isArray(value) && fails(value.length, limit))
          out.push({ message: messages[key](limit), path: at })
      })
    }
    items('minItems', (size, limit) => size < limit)
    items('maxItems', (size, limit) => size > limit)
    if (node.uniqueItems === true) {
      checks.push((value, at, out) => {
        if (Array.isArray(value) && new Set(value.map(stableKey)).size !== value.length) {
          out.push({ message: messages.uniqueItems(), path: at })
        }
      })
    }
    if (Array.isArray(node.items)) {
      issues.push(`"items" as a list at ${where(path)} is not supported`)
    }
    if (isObject(node.items)) {
      const item = compile(node.items, [...path, '*'], depth + 1)
      checks.push((value, at, out) => {
        if (Array.isArray(value)) value.forEach((entry, index) => item(entry, [...at, index], out))
      })
    }

    const properties = isObject(node.properties) ? node.properties : {}
    const required = Array.isArray(node.required)
      ? node.required.filter(key => typeof key === 'string')
      : []
    const children = Object.entries(properties).map(
      ([key, child]) => [key, compile(child, [...path, key], depth + 1)] as const,
    )
    const extra = isObject(node.additionalProperties)
      ? compile(node.additionalProperties, [...path, '*'], depth + 1)
      : undefined
    if (
      required.length > 0 ||
      children.length > 0 ||
      node.additionalProperties === false ||
      extra
    ) {
      const known = new Set(Object.keys(properties))
      const closed = node.additionalProperties === false
      checks.push((value, at, out) => {
        if (!isObject(value)) return
        for (const key of required) {
          if (!own(value, key) || empty(value[key]))
            out.push({ message: messages.required(), path: [...at, key] })
        }
        for (const [key, check] of children) {
          // An optional property with no value has nothing to check.
          if (own(value, key) && !empty(value[key])) check(value[key], [...at, key], out)
        }
        if (closed || extra) {
          for (const key of Object.keys(value)) {
            if (known.has(key)) continue
            if (extra) extra(value[key], [...at, key], out)
            else out.push({ message: messages.additionalProperties(), path: [...at, key] })
          }
        }
      })
    }

    return (value, at, out) => {
      for (const check of checks) check(value, at, out)
    }
  }

  let root: Check = () => {}
  if (!isObject(schema)) {
    issues.push('The schema is not an object')
  } else {
    try {
      root = compile(schema, [], 1)
    } catch (error) {
      if (!(error instanceof TooDeep)) throw error
      issues.length = 0
      issues.push(`The schema is deeper than ${MAX_DEPTH} levels`)
    }
  }

  const validator: StandardSchema<unknown> = {
    '~standard': {
      version: 1,
      vendor: 'marquetry-json-schema',
      validate(value) {
        const found: Issue[] = []
        root(value, [], found)
        return found.length === 0 ? { value } : { issues: found }
      },
    },
  }
  return { validator, issues }
}
