import Component from '@glimmer/component'

// A copy of `context.gts` of `@ember-marquetry/joinery`, which does not export it. A `Field`
// comes to its `Form` through `{{yield}}`, so the form cannot pass an argument to it.

/** The key of a context. `T` is the type of the value. */
export class ContextKey<T> {
  declare readonly type: T
  readonly name: string

  constructor(name: string) {
    this.name = name
  }
}

// The node of each provider, with its key and a function that reads its value.
const PROVIDERS = new WeakMap<Node, [key: ContextKey<unknown>, read: () => unknown]>()

interface ProvideSignature<T> {
  Args: { key: ContextKey<T>; value: T }
  Blocks: { default: [] }
}

/** Gives a value to the components in its block. It marks its place with an empty text node. */
export class Provide<T> extends Component<ProvideSignature<T>> {
  readonly node = document.createTextNode('')

  constructor(owner: ConstructorParameters<typeof Component>[0], args: ProvideSignature<T>['Args']) {
    super(owner, args)
    PROVIDERS.set(this.node, [args.key, () => this.args.value])
  }

  <template>
    {{this.node}}{{yield}}
  </template>
}

function find<T>(start: Node, key: ContextKey<T>): T | undefined {
  let level: Node | null = start
  while (level) {
    for (let node: Node | null = level; node; node = node.previousSibling) {
      const provider = PROVIDERS.get(node)
      if (provider && provider[0] === key) return provider[1]() as T
    }
    level = level.parentElement
  }
  return undefined
}

interface ConsumeSignature<T> {
  Args: { key: ContextKey<T> }
  Blocks: { default: [value: T]; else: [] }
}

/** Reads the value of the nearest `Provide` with the same key. `else` renders with none. */
export class Consume<T> extends Component<ConsumeSignature<T>> {
  readonly node = document.createTextNode('')

  get value(): T | undefined {
    return find(this.node, this.args.key)
  }

  <template>
    {{this.node}}
    {{#let this.value as |value|}}
      {{#if value}}{{yield value}}{{else}}{{yield to="else"}}{{/if}}
    {{/let}}
  </template>
}
