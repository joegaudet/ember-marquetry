import type { ESLint, Linter, Rule } from 'eslint'
import type * as ESTree from 'estree'

/** The functions whose first argument is a catalog definition. */
const DEFAULT_FUNCTIONS = ['defineCatalog']
const HTML_PROPS = new Set(['html', 'innerHTML', 'outerHTML', 'dangerouslySetInnerHTML'])
const OBJECT_SCHEMAS = new Set(['object', 'looseObject', 'strictObject'])

const schema = [
  {
    type: 'object',
    properties: {
      functions: {
        type: 'array',
        items: { type: 'string' },
        description: 'More functions that take a catalog definition.',
      },
    },
    additionalProperties: false,
  },
]

interface Entry {
  name: string
  key: ESTree.Property
  /** The definition, when it is an object literal that the rule can read. */
  value?: ESTree.ObjectExpression
}

function keyName(property: ESTree.Property): string | undefined {
  if (!property.computed && property.key.type === 'Identifier') return property.key.name
  if (property.key.type === 'Literal') return String(property.key.value)
  return undefined
}

function property(object: ESTree.ObjectExpression, name: string): ESTree.Property | undefined {
  return object.properties.find(
    (item): item is ESTree.Property => item.type === 'Property' && keyName(item) === name,
  )
}

function entries(definition: ESTree.ObjectExpression, group: string): Entry[] {
  const value = property(definition, group)?.value
  if (value?.type !== 'ObjectExpression') return []
  const out: Entry[] = []
  for (const item of value.properties) {
    if (item.type !== 'Property') continue
    const name = keyName(item)
    if (name === undefined) continue
    out.push({
      name,
      key: item,
      value: item.value.type === 'ObjectExpression' ? item.value : undefined,
    })
  }
  return out
}

/** Calls `visit` with the definition of each catalog in the file. */
function onCatalog(
  context: Rule.RuleContext,
  visit: (definition: ESTree.ObjectExpression) => void,
): Rule.RuleListener {
  const options = context.options[0] as { functions?: string[] } | undefined
  const functions = new Set([...DEFAULT_FUNCTIONS, ...(options?.functions ?? [])])
  return {
    CallExpression(node) {
      const callee = node.callee
      const name =
        callee.type === 'Identifier'
          ? callee.name
          : callee.type === 'MemberExpression' && callee.property.type === 'Identifier'
            ? callee.property.name
            : undefined
      const definition = node.arguments[0]
      if (name && functions.has(name) && definition?.type === 'ObjectExpression') visit(definition)
    },
  }
}

/** The text of a string that the rule can read, or `undefined` for other expressions. */
function staticText(node: ESTree.Node): string | undefined {
  if (node.type === 'Literal' && typeof node.value === 'string') return node.value
  if (node.type === 'TemplateLiteral' && node.expressions.length === 0) {
    return node.quasis.map(quasi => quasi.value.cooked ?? '').join('')
  }
  return undefined
}

/** For `z.object(...)` and other object schema calls: the method name node and the call. */
function schemaCall(
  node: ESTree.Node,
): { method: ESTree.Identifier; call: ESTree.CallExpression } | undefined {
  if (node.type !== 'CallExpression' || node.callee.type !== 'MemberExpression') return undefined
  const method = node.callee.property
  if (method.type !== 'Identifier' || !OBJECT_SCHEMAS.has(method.name)) return undefined
  return { method, call: node }
}

const requireDescription: Rule.RuleModule = {
  meta: {
    type: 'problem',
    docs: {
      description:
        'Each catalog component and action has a description. The model reads it to select the correct one.',
    },
    messages: { missing: 'The {{kind}} "{{name}}" needs a description for the model.' },
    schema,
  },
  create(context) {
    return onCatalog(context, definition => {
      for (const [group, kind] of [
        ['components', 'component'],
        ['actions', 'action'],
      ] as const) {
        for (const entry of entries(definition, group)) {
          if (!entry.value) continue
          const description = property(entry.value, 'description')
          const text = description ? staticText(description.value) : ''
          // A description that is not a plain string is not readable here, so it passes.
          if (text !== undefined && text.trim() === '') {
            context.report({
              node: entry.key.key,
              messageId: 'missing',
              data: { kind, name: entry.name },
            })
          }
        }
      }
    })
  },
}

const strictProps: Rule.RuleModule = {
  meta: {
    type: 'problem',
    fixable: 'code',
    docs: {
      description:
        'The props schema of a catalog component is strict, so the catalog refuses and repairs props that the model invents.',
    },
    messages: {
      loose: 'The props of "{{name}}" accept unknown keys. Use a strict object schema.',
    },
    schema,
  },
  create(context) {
    return onCatalog(context, definition => {
      for (const entry of entries(definition, 'components')) {
        const props = entry.value && property(entry.value, 'props')?.value
        if (!props) continue
        const direct = schemaCall(props)
        if (direct) {
          if (direct.method.name === 'strictObject') continue
          context.report({
            node: props,
            messageId: 'loose',
            data: { name: entry.name },
            fix: fixer => fixer.replaceText(direct.method, 'strictObject'),
          })
          continue
        }
        // `z.object({}).passthrough()` and `.loose()` open a schema again.
        if (
          props.type === 'CallExpression' &&
          props.callee.type === 'MemberExpression' &&
          props.callee.property.type === 'Identifier' &&
          ['passthrough', 'loose', 'catchall'].includes(props.callee.property.name)
        ) {
          context.report({ node: props, messageId: 'loose', data: { name: entry.name } })
        }
      }
    })
  },
}

const noReservedActionName: Rule.RuleModule = {
  meta: {
    type: 'problem',
    docs: {
      description: 'Action names that start with "state." are the state actions of Marquetry.',
    },
    messages: {
      reserved:
        'The action name "{{name}}" is reserved. Names that start with "state." are state actions.',
    },
    schema,
  },
  create(context) {
    return onCatalog(context, definition => {
      for (const entry of entries(definition, 'actions')) {
        if (entry.name.startsWith('state.')) {
          context.report({ node: entry.key.key, messageId: 'reserved', data: { name: entry.name } })
        }
      }
    })
  },
}

const noHtmlProps: Rule.RuleModule = {
  meta: {
    type: 'problem',
    docs: {
      description:
        'A catalog component does not accept HTML from the model. A prop that holds HTML lets the model put markup in the page.',
    },
    messages: {
      html: 'The prop "{{prop}}" of "{{name}}" holds HTML from the model. Use text props and components.',
    },
    schema,
  },
  create(context) {
    return onCatalog(context, definition => {
      for (const entry of entries(definition, 'components')) {
        const props = entry.value && property(entry.value, 'props')?.value
        const shape = props && schemaCall(props)?.call.arguments[0]
        if (shape?.type !== 'ObjectExpression') continue
        for (const item of shape.properties) {
          if (item.type !== 'Property') continue
          const prop = keyName(item)
          if (prop !== undefined && HTML_PROPS.has(prop)) {
            context.report({ node: item.key, messageId: 'html', data: { name: entry.name, prop } })
          }
        }
      }
    })
  },
}

const rules = {
  'require-description': requireDescription,
  'strict-props': strictProps,
  'no-reserved-action-name': noReservedActionName,
  'no-html-props': noHtmlProps,
} satisfies Record<string, Rule.RuleModule>

interface MarquetryPlugin extends ESLint.Plugin {
  meta: { name: string }
  rules: typeof rules
  configs: {
    recommended: Linter.Config & {
      plugins: Record<string, ESLint.Plugin>
      rules: Linter.RulesRecord
    }
  }
}

const plugin: MarquetryPlugin = {
  meta: { name: '@ember-marquetry/eslint-plugin' },
  rules,
  configs: { recommended: { plugins: {}, rules: {} } },
}

plugin.configs.recommended = {
  plugins: { marquetry: plugin },
  rules: Object.fromEntries(
    Object.keys(rules).map(name => [`marquetry/${name}`, 'error' as const]),
  ),
}

export default plugin
