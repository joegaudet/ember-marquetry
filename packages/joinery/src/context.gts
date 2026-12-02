import Component from '@glimmer/component'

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

/**
 * Gives a value to the registry components that render in its block. A compound component
 * uses it: `Tabs` gives its parts to each `Tab` child. A child comes through `{{yield}}`, so
 * the parent cannot pass an argument to it.
 *
 * The provider marks its place with an empty text node, as `Provide` of Joinery does. A
 * consumer goes up the DOM from its own node until it finds the marker.
 */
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

/**
 * Reads the value of the nearest `Provide` with the same key. The `else` block renders when
 * there is none: a part element that is not in its parent element.
 */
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

interface LookupSignature<T> {
  Args: { key: ContextKey<T> }
  Blocks: { default: [value: T | undefined] }
}

/** As `Consume`, but its block always renders: the value is `undefined` with no provider. */
export class Lookup<T> extends Component<LookupSignature<T>> {
  readonly node = document.createTextNode('')

  get value(): T | undefined {
    return find(this.node, this.args.key)
  }

  <template>
    {{this.node}}{{yield this.value}}
  </template>
}

/** The position of a part element in the `children` of its parent element. */
export function indexOf(ids: readonly string[] | undefined, id: string): number {
  return (ids ?? []).indexOf(id)
}
