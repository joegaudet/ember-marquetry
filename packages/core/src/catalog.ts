import { isStateAction, STATE_ACTIONS } from './actions'
import { containsExpression, resolveProps, type Scope } from './expressions'
import { getAt, isPlainObject, joinPointer } from './pointer'
import { actionCalls, childRefs, type ActionCall, type Spec, type SpecElement } from './spec'

/** The part of Standard Schema (standardschema.dev) that Marquetry uses. */
export interface StandardSchema<Output = unknown> {
  readonly '~standard': {
    readonly version: 1
    readonly vendor: string
    readonly validate: (value: unknown) => StandardResult<Output> | Promise<StandardResult<Output>>
    readonly types?: { readonly input: unknown; readonly output: Output } | undefined
    /** Standard JSON Schema, where the library has it. */
    readonly jsonSchema?: { readonly input: (options: { target: string }) => JsonSchema }
  }
}

type StandardResult<Output> =
  | { readonly value: Output; readonly issues?: undefined }
  | { readonly issues: readonly StandardIssue[] }

interface StandardIssue {
  readonly message: string
  readonly path?: readonly (PropertyKey | { readonly key: PropertyKey })[] | undefined
}

export type JsonSchema = Record<string, unknown>

export interface ComponentDefinition {
  /** What the component is for. The model reads this. */
  description: string
  /** A Standard Schema for the props: zod, valibot, ArkType and others. */
  props: StandardSchema
  /** True when the component renders `children`. */
  children?: boolean
  /** The names of the slots that the component has. */
  slots?: readonly string[]
  /** The names of the events that can start an action. */
  events?: readonly string[]
  /** A JSON Schema for the props. Default: the one that the schema library gives. */
  jsonSchema?: JsonSchema
}

export interface ActionDefinition {
  description: string
  params?: StandardSchema
  /** True when the user must agree before the action runs. */
  confirm?: boolean | { title?: string; description?: string }
  jsonSchema?: JsonSchema
}

export type IssueCode =
  | 'no-root'
  | 'unknown-type'
  | 'invalid-props'
  | 'missing-child'
  | 'children-not-allowed'
  | 'unknown-slot'
  | 'cycle'
  | 'unknown-event'
  | 'unknown-action'

export interface Issue {
  code: IssueCode
  elementId?: string
  /** Where in the element: `['props', 'text']` is reported as `['text']` for invalid props. */
  path: (string | number)[]
  message: string
}

export type Repair =
  | {
      kind: 'removed-prop' | 'coerced-prop'
      elementId: string
      prop: string
      from: unknown
      to?: unknown
    }
  | { kind: 'removed-child'; elementId: string; child: string }
  | { kind: 'removed-slot'; elementId: string; slot: string }
  | { kind: 'removed-event'; elementId: string; event: string }
  | { kind: 'removed-action'; elementId: string; event: string; action: string }

export type PropsResult =
  { ok: true; props: Record<string, unknown> } | { ok: false; issues: Issue[] }

export interface ValidateOptions {
  /** True while the stream is open: a child or a root that did not arrive yet is not an error. */
  partial?: boolean
}

export interface PromptOptions {
  /** More rules for the model, one for each line. */
  rules?: readonly string[]
}

export interface CatalogOptions {
  /** Converts a schema to JSON Schema when the library has no Standard JSON Schema. */
  toJsonSchema?: (schema: StandardSchema) => JsonSchema
}

export interface CatalogDefinition<
  C extends Record<string, ComponentDefinition> = Record<string, ComponentDefinition>,
  A extends Record<string, ActionDefinition> = Record<string, ActionDefinition>,
> extends CatalogOptions {
  components: C
  actions?: A
}

/** The output type of the props schema of a catalog component. */
export type PropsOf<T extends Catalog, Name extends keyof T['components']> =
  T['components'][Name]['props'] extends StandardSchema<infer Output> ? Output : never

export interface Catalog<
  C extends Record<string, ComponentDefinition> = Record<string, ComponentDefinition>,
  A extends Record<string, ActionDefinition> = Record<string, ActionDefinition>,
> {
  readonly components: C
  readonly actions: A
  readonly options: CatalogOptions
  /** Checks a spec. Expressions resolve against the state of the spec first. */
  validate(spec: Spec, options?: ValidateOptions): Issue[]
  /** Checks props that are already resolved. The renderer uses this for each element. */
  validateProps(type: string, props: unknown): PropsResult
  /** Checks the resolved params of an action before it runs. */
  validateAction(name: string, params: unknown): PropsResult
  /** Repairs what it can, and returns the issues that stay. The input does not change. */
  repair(spec: Spec, options?: ValidateOptions): { spec: Spec; repairs: Repair[]; issues: Issue[] }
  /** Repairs props that are already resolved. */
  repairProps(
    type: string,
    props: Record<string, unknown>,
  ): {
    props: Record<string, unknown>
    repairs: { kind: 'removed-prop' | 'coerced-prop'; prop: string; from: unknown; to?: unknown }[]
    issues: Issue[]
  }
  /** The system prompt that teaches a model the format and this catalog. */
  prompt(options?: PromptOptions): string
  /** A JSON Schema for a complete spec, for tool definitions and structured output. */
  jsonSchema(): JsonSchema
  /** A catalog with only these components, so that a request sends a shorter prompt. */
  pick<Name extends keyof C & string>(names: readonly Name[]): Catalog<Pick<C, Name>, A>
}

function issuePath(issue: StandardIssue): (string | number)[] {
  return (issue.path ?? []).map(segment => {
    const key = typeof segment === 'object' && segment !== null ? segment.key : segment
    return typeof key === 'number' ? key : String(key)
  })
}

function runSchema(schema: StandardSchema, value: unknown, code: IssueCode): PropsResult {
  const result = schema['~standard'].validate(value)
  if (result instanceof Promise) {
    // Nobody waits for this promise; a rejection must not become an unhandled one.
    result.catch(() => {})
    return {
      ok: false,
      issues: [
        { code, path: [], message: 'Schemas that validate asynchronously are not supported' },
      ],
    }
  }
  if (result.issues) {
    return {
      ok: false,
      issues: result.issues.map(issue => ({
        code,
        path: issuePath(issue),
        message: issue.message,
      })),
    }
  }
  return { ok: true, props: (result.value ?? {}) as Record<string, unknown> }
}

function coercions(value: unknown): unknown[] {
  if (typeof value === 'string') {
    const out: unknown[] = []
    const text = value.trim()
    if (text !== '' && Number.isFinite(Number(text))) out.push(Number(text))
    if (text === 'true') out.push(true)
    if (text === 'false') out.push(false)
    return out
  }
  if (typeof value === 'number' || typeof value === 'boolean') return [String(value)]
  return []
}

function schemaOf(
  source: { jsonSchema?: JsonSchema },
  schema: StandardSchema | undefined,
  options: CatalogOptions,
): JsonSchema {
  let out: JsonSchema | undefined = source.jsonSchema
  if (!out && schema) {
    try {
      out = schema['~standard'].jsonSchema?.input({ target: 'draft-2020-12' })
    } catch {
      out = undefined
    }
    out ??= options.toJsonSchema?.(schema)
  }
  const { $schema: _ignored, ...rest } = out ?? { type: 'object' }
  return rest
}

const idList: JsonSchema = { type: 'array', items: { type: 'string' } }

/**
 * Defines what a model can render and what it can do: the components, with a schema for the
 * props of each one, and the actions.
 */
export function defineCatalog<
  const C extends Record<string, ComponentDefinition>,
  const A extends Record<string, ActionDefinition> = Record<never, ActionDefinition>,
>(definition: CatalogDefinition<C, A>): Catalog<C, A> {
  const components = definition.components
  const actions = (definition.actions ?? {}) as A
  const options: CatalogOptions = { toJsonSchema: definition.toJsonSchema }

  for (const name of Object.keys(actions)) {
    if (name.startsWith('state.')) {
      throw new Error(`The action name "${name}" is reserved: "state." names are state actions`)
    }
  }

  const component = (type: unknown): ComponentDefinition | undefined =>
    typeof type === 'string' && Object.hasOwn(components, type) ? components[type] : undefined

  const knownAction = (name: unknown): boolean =>
    typeof name === 'string' && (isStateAction(name) || Object.hasOwn(actions, name))

  function validateProps(type: string, props: unknown): PropsResult {
    const def = component(type)
    if (!def) {
      return {
        ok: false,
        issues: [{ code: 'unknown-type', path: [], message: `"${type}" is not in the catalog` }],
      }
    }
    return runSchema(def.props, props ?? {}, 'invalid-props')
  }

  function validateAction(name: string, params: unknown): PropsResult {
    if (isStateAction(name)) return { ok: true, props: (params ?? {}) as Record<string, unknown> }
    const def = Object.hasOwn(actions, name) ? actions[name] : undefined
    if (!def) {
      return {
        ok: false,
        issues: [{ code: 'unknown-action', path: [], message: `"${name}" is not in the catalog` }],
      }
    }
    if (!def.params) return { ok: true, props: (params ?? {}) as Record<string, unknown> }
    return runSchema(def.params, params ?? {}, 'invalid-props')
  }

  /**
   * Repairs resolved props. `locked` names the props that the caller cannot change, because
   * their raw value is an expression.
   */
  function repairResolved(
    type: string,
    props: Record<string, unknown>,
    locked: ReadonlySet<string>,
  ) {
    const repairs: {
      kind: 'removed-prop' | 'coerced-prop'
      prop: string
      from: unknown
      to?: unknown
    }[] = []
    let current = props
    let result = validateProps(type, current)
    if (result.ok || result.issues[0]?.code === 'unknown-type') {
      return { props: current, repairs, issues: result.ok ? [] : result.issues }
    }

    const issuesFor = (r: PropsResult, key: string) =>
      r.ok ? 0 : r.issues.filter(issue => issue.path[0] === key).length

    for (const key of new Set(result.issues.map(issue => issue.path[0]))) {
      if (typeof key !== 'string' || locked.has(key) || !Object.hasOwn(current, key)) continue
      for (const candidate of coercions(current[key])) {
        const attempt = { ...current, [key]: candidate }
        const next = validateProps(type, attempt)
        if (issuesFor(next, key) === 0) {
          repairs.push({ kind: 'coerced-prop', prop: key, from: current[key], to: candidate })
          current = attempt
          result = next
          break
        }
      }
    }

    for (const key of Object.keys(current)) {
      if (result.ok) break
      if (locked.has(key)) continue
      const { [key]: removed, ...attempt } = current
      const next = validateProps(type, attempt)
      const fewer = next.ok || (!result.ok && next.issues.length < result.issues.length)
      if (fewer) {
        repairs.push({ kind: 'removed-prop', prop: key, from: removed })
        current = attempt
        result = next
      }
    }
    return { props: current, repairs, issues: result.ok ? [] : result.issues }
  }

  /** Walks the tree from the root, with the scope that each element resolves against. */
  function walk(
    spec: Spec,
    visit: (
      id: string,
      element: SpecElement,
      context: { scope: Scope; skipProps: boolean; ancestors: ReadonlySet<string> },
    ) => void,
  ) {
    const seen = new Set<string>()
    const step = (id: string, scope: Scope, skipProps: boolean, ancestors: ReadonlySet<string>) => {
      const element = spec.elements[id]
      if (!isPlainObject(element) || seen.has(id)) return
      seen.add(id)
      visit(id, element as SpecElement, { scope, skipProps, ancestors })
      if (!component(element.type)) return

      let childScope = scope
      let childSkip = skipProps
      const each = (element as SpecElement).repeat?.each
      if (typeof each === 'string') {
        let list: unknown
        try {
          list = getAt(spec.state, each)
        } catch {
          list = undefined
        }
        if (Array.isArray(list) && list.length > 0) {
          childScope = {
            state: spec.state,
            item: list[0],
            index: 0,
            itemPath: `${each}${joinPointer([0])}`,
          }
        } else {
          childSkip = true
        }
      }
      const below = new Set(ancestors).add(id)
      for (const ref of childRefs(element as SpecElement)) {
        if (!below.has(ref.id)) step(ref.id, childScope, childSkip, below)
      }
    }
    if (spec.root !== null) step(spec.root, { state: spec.state }, false, new Set())
  }

  function validate(spec: Spec, { partial = false }: ValidateOptions = {}): Issue[] {
    const issues: Issue[] = []
    if (spec.root === null || !isPlainObject(spec.elements[spec.root])) {
      if (partial) return issues
      return [{ code: 'no-root', path: ['root'], message: 'The spec has no root element' }]
    }

    walk(spec, (id, element, { scope, skipProps, ancestors }) => {
      const def = component(element.type)
      if (!def) {
        issues.push({
          code: 'unknown-type',
          elementId: id,
          path: ['type'],
          message: `"${String(element.type)}" is not in the catalog`,
        })
        return
      }
      if (!skipProps) {
        const result = validateProps(element.type, resolveProps(element.props, scope).props)
        if (!result.ok) issues.push(...result.issues.map(issue => ({ ...issue, elementId: id })))
      }
      if (element.children?.length && !def.children) {
        issues.push({
          code: 'children-not-allowed',
          elementId: id,
          path: ['children'],
          message: `${element.type} does not accept children`,
        })
      }
      for (const slot of Object.keys(element.slots ?? {})) {
        if (!def.slots?.includes(slot)) {
          issues.push({
            code: 'unknown-slot',
            elementId: id,
            path: ['slots', slot],
            message: `${element.type} has no slot "${slot}"`,
          })
        }
      }
      for (const ref of childRefs(element)) {
        if (ref.id === id || ancestors.has(ref.id)) {
          issues.push({
            code: 'cycle',
            elementId: id,
            path: ref.path,
            message: `"${ref.id}" contains this element`,
          })
        } else if (!isPlainObject(spec.elements[ref.id]) && !partial) {
          issues.push({
            code: 'missing-child',
            elementId: id,
            path: ref.path,
            message: `The element "${ref.id}" does not exist`,
          })
        }
      }
      for (const [event, value] of Object.entries(element.on ?? {})) {
        if (!def.events?.includes(event)) {
          issues.push({
            code: 'unknown-event',
            elementId: id,
            path: ['on', event],
            message: `${element.type} has no event "${event}"`,
          })
          continue
        }
        for (const call of actionCalls(value)) {
          if (!knownAction(call?.action)) {
            issues.push({
              code: 'unknown-action',
              elementId: id,
              path: ['on', event],
              message: `"${String(call?.action)}" is not in the catalog`,
            })
          }
        }
      }
    })
    return issues
  }

  function repair(spec: Spec, validateOptions: ValidateOptions = {}) {
    const partial = validateOptions.partial ?? false
    const repairs: Repair[] = []
    const elements: Record<string, SpecElement> = { ...spec.elements }

    walk(spec, (id, original, { scope, skipProps, ancestors }) => {
      const def = component(original.type)
      if (!def) return
      let element = original
      const change = (patch: Partial<SpecElement>) => {
        element = { ...element, ...patch }
      }
      const keep = (child: string) => {
        const cyclic = child === id || ancestors.has(child)
        const missing = !isPlainObject(spec.elements[child]) && !partial
        if (cyclic || missing) repairs.push({ kind: 'removed-child', elementId: id, child })
        return !cyclic && !missing
      }

      if (Array.isArray(element.children)) {
        if (!def.children && element.children.length > 0) {
          for (const child of element.children)
            repairs.push({ kind: 'removed-child', elementId: id, child })
          change({ children: [] })
        } else {
          const children = element.children.filter(keep)
          if (children.length !== element.children.length) change({ children })
        }
      }
      if (isPlainObject(element.slots)) {
        const slots: Record<string, string[]> = {}
        let changed = false
        for (const [slot, ids] of Object.entries(element.slots)) {
          if (!def.slots?.includes(slot)) {
            repairs.push({ kind: 'removed-slot', elementId: id, slot })
            changed = true
            continue
          }
          slots[slot] = Array.isArray(ids) ? ids.filter(keep) : []
          if (!Array.isArray(ids) || slots[slot].length !== ids.length) changed = true
        }
        if (changed) change({ slots })
      }
      if (isPlainObject(element.on)) {
        const on: Record<string, ActionCall | ActionCall[]> = {}
        let changed = false
        for (const [event, value] of Object.entries(element.on)) {
          if (!def.events?.includes(event)) {
            repairs.push({ kind: 'removed-event', elementId: id, event })
            changed = true
            continue
          }
          const calls = actionCalls(value)
          const kept = calls.filter(call => {
            const known = knownAction(call?.action)
            if (!known)
              repairs.push({
                kind: 'removed-action',
                elementId: id,
                event,
                action: String(call?.action),
              })
            return known
          })
          if (kept.length === calls.length) on[event] = value
          else {
            changed = true
            if (kept.length > 0) on[event] = Array.isArray(value) ? kept : kept[0]!
          }
        }
        if (changed) change({ on })
      }

      if (!skipProps && isPlainObject(element.props)) {
        const raw = element.props
        const locked = new Set(Object.keys(raw).filter(key => containsExpression(raw[key])))
        const fixed = repairResolved(element.type, resolveProps(raw, scope).props, locked)
        if (fixed.repairs.length > 0) {
          const props: Record<string, unknown> = {}
          for (const key of Object.keys(fixed.props))
            props[key] = locked.has(key) ? raw[key] : fixed.props[key]
          change({ props })
          for (const item of fixed.repairs) repairs.push({ ...item, elementId: id })
        }
      }
      if (element !== original) elements[id] = element
    })

    const repaired = repairs.length > 0 ? { ...spec, elements } : spec
    return { spec: repaired, repairs, issues: validate(repaired, validateOptions) }
  }

  function jsonSchema(): JsonSchema {
    const actionNames = [...Object.keys(STATE_ACTIONS), ...Object.keys(actions)]
    const call: JsonSchema = {
      type: 'object',
      required: ['action'],
      properties: { action: { enum: actionNames }, params: { type: 'object' } },
    }
    const variants = Object.entries(components).map(([name, def]) => {
      const properties: Record<string, JsonSchema> = {
        type: { const: name },
        props: schemaOf(def, def.props, options),
        visible: {},
        repeat: {
          type: 'object',
          required: ['each'],
          properties: { each: { type: 'string' }, key: { type: 'string' } },
        },
      }
      if (def.children) properties.children = idList
      if (def.slots?.length) {
        properties.slots = {
          type: 'object',
          properties: Object.fromEntries(def.slots.map(slot => [slot, idList])),
          additionalProperties: false,
        }
      }
      if (def.events?.length) {
        properties.on = {
          type: 'object',
          properties: Object.fromEntries(
            def.events.map(event => [event, { anyOf: [call, { type: 'array', items: call }] }]),
          ),
          additionalProperties: false,
        }
      }
      return { type: 'object', description: def.description, required: ['type'], properties }
    })
    return {
      type: 'object',
      required: ['root', 'elements'],
      properties: {
        root: { type: 'string', description: 'The id of the root element.' },
        elements: { type: 'object', additionalProperties: { anyOf: variants } },
        state: { type: 'object' },
      },
    }
  }

  function prompt({ rules = [] }: PromptOptions = {}): string {
    const names = Object.keys(components)
    const container = names.find(name => components[name]!.children) ?? names[0] ?? 'Component'
    const leaf = names.find(name => !components[name]!.children) ?? container
    const example = [
      { op: 'add', path: '/root', value: 'main' },
      {
        op: 'add',
        path: '/elements/main',
        value: { type: container, props: {}, children: ['first'] },
      },
      { op: 'add', path: '/elements/first', value: { type: leaf, props: {} } },
      { op: 'add', path: '/state/count', value: 0 },
    ]

    const componentText = names.map(name => {
      const def = components[name]!
      const lines = [
        `### ${name}`,
        def.description,
        `Props: ${JSON.stringify(schemaOf(def, def.props, options))}`,
      ]
      lines.push(`Children: ${def.children ? 'yes' : 'no'}`)
      if (def.slots?.length) lines.push(`Slots: ${def.slots.join(', ')}`)
      if (def.events?.length) lines.push(`Events: ${def.events.join(', ')}`)
      return lines.join('\n')
    })

    const actionText = [
      ...Object.entries(STATE_ACTIONS).map(([name, description]) => `- ${name}: ${description}`),
      ...Object.entries(actions).map(([name, def]) => {
        const params =
          def.params || def.jsonSchema
            ? ` Params: ${JSON.stringify(schemaOf(def, def.params, options))}`
            : ''
        const confirm = def.confirm ? ' The app asks the user before this action runs.' : ''
        return `- ${name}: ${def.description}${params}${confirm}`
      }),
    ]

    return [
      'You build a user interface. You write a spec, and the app renders it.',
      '',
      '## Output format',
      'Write JSON Lines. Each line is one RFC 6902 JSON Patch operation on the spec document.',
      'Write one complete JSON object on each line. Do not write a code fence around the lines.',
      'The spec document has three keys:',
      '- `/root`: the id of the root element.',
      '- `/elements/<id>`: one element: `{ "type", "props", "children", "slots", "visible", "repeat", "on" }`.',
      '- `/state`: the data that the interface reads and changes.',
      'Elements are a flat map. `children` and `slots` hold element ids, not nested elements.',
      'Write the root first, then each parent before its children, so the interface shows as it streams.',
      '',
      'Example:',
      ...example.map(line => JSON.stringify(line)),
      '',
      '## Components',
      'Use only these components. Use only the props that each schema permits.',
      '',
      componentText.join('\n\n'),
      '',
      '## Expressions',
      'A prop value is a literal or one of these expressions:',
      '- `{ "$state": "/path" }`: reads the state at a JSON pointer.',
      '- `{ "$bind": "/path" }`: reads the state, and writes it when the user changes the control.',
      '- `{ "$item": "/field" }`: reads a field of the current item of a repeat. `""` is the whole item.',
      '- `{ "$bindItem": "/field" }`: binds a control to a field of the current item.',
      '- `{ "$index": true }`: the index of the current item.',
      '- `{ "$cond": <condition>, "$then": <value>, "$else": <value> }`: selects a value.',
      '- `{ "$template": "Hello ${/user/name}" }`: fills a text from the state. `${$item/field}` and `${$index}` read the current item.',
      '',
      'A condition is a value (true when the value is truthy) or one of: `{ "eq": [a, b] }`, `neq`, `gt`, `gte`, `lt`, `lte`, `{ "and": [...] }`, `{ "or": [...] }`, `{ "not": <condition> }`.',
      'An element with `"visible": <condition>` shows only while the condition is true.',
      'An element with `"repeat": { "each": "/path", "key": "id" }` renders its children one time for each item of the list at that state pointer.',
      '',
      '## Actions',
      'An element starts an action from one of its events: `"on": { "<event>": { "action": "<name>", "params": { ... } } }`. A list of actions runs in order.',
      'Use only these actions:',
      ...actionText,
      '',
      '## Rules',
      '- Give each element a short, unique id.',
      '- Do not write HTML, CSS, scripts or URLs with a `javascript:` scheme.',
      '- Put data in `/state` and read it with expressions, so one patch can change it later.',
      ...rules.map(rule => `- ${rule}`),
      '',
    ].join('\n')
  }

  const catalog: Catalog<C, A> = {
    components,
    actions,
    options,
    validate,
    validateProps,
    validateAction,
    repair,
    repairProps(type, props) {
      const fixed = repairResolved(type, props, new Set())
      if (fixed.issues.length > 0) return fixed
      // The schema output has the defaults and the transforms of the schema.
      const result = validateProps(type, fixed.props)
      return result.ok ? { ...fixed, props: result.props } : fixed
    },
    prompt,
    jsonSchema,
    pick(names) {
      const picked: Record<string, ComponentDefinition> = {}
      for (const name of names) {
        const def = component(name)
        if (!def) throw new Error(`The catalog has no component "${name}"`)
        picked[name] = def
      }
      return defineCatalog({ ...options, components: picked, actions }) as unknown as Catalog<
        Pick<C, (typeof names)[number]>,
        A
      >
    },
  }
  return catalog
}

/** Merges catalogs. For a name in more than one catalog, the last one wins. */
export function mergeCatalogs(...catalogs: Catalog[]): Catalog {
  return defineCatalog({
    toJsonSchema: catalogs
      .map(c => c.options.toJsonSchema)
      .filter(Boolean)
      .at(-1),
    components: Object.assign({}, ...catalogs.map(c => c.components)),
    actions: Object.assign({}, ...catalogs.map(c => c.actions)),
  })
}
