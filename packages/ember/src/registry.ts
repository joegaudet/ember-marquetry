import type { ComponentLike } from '@glint/template'
import type {
  Catalog,
  ComponentDefinition,
  Issue,
  PropsOf,
  SpecElement,
} from '@ember-marquetry/core'

/** The component that `@slots` gives for each slot. It renders the children of the slot. */
export type SlotComponent = ComponentLike<{ Args: Record<never, never> }>

/**
 * The component that `@child` gives. It renders one child of the element: `<@child @id="b" />`.
 * An id that is not in `children` renders nothing.
 */
export type ChildComponent = ComponentLike<{ Args: { id: string } }>

/**
 * The contract of a component in a registry.
 *
 * Put `...attributes` on the root element. `<Render>` sends `data-test-mq-element` through it,
 * and the test harness finds the element with that attribute.
 */
export interface MarquetryComponentSignature<Props = Record<string, unknown>> {
  Element: Element
  Args: {
    /** The props after the expressions resolve and the schema of the catalog validates them. */
    props: Props
    /** The id of the spec element. */
    id: string
    /** The spec element as the model wrote it. */
    element: SpecElement
    /** Starts the actions that the spec lists under `on[event]`. */
    emit: (event: string, detail?: unknown) => Promise<void>
    /** Writes the state that the prop binds to. No effect when the prop has no binding. */
    update: (prop: string, value: unknown) => void
    /** Prop name to state pointer, for each prop with `$bind` or `$bindItem`. */
    bindings: Readonly<Record<string, string>>
    /** Slot name to a component that renders the children of the slot: `<@slots.header />`. */
    slots: Readonly<Record<string, SlotComponent>>
    /**
     * Renders one child by id, for a component that shows its children one at a time, such as
     * tabs. `{{yield}}` renders all the children.
     */
    child: ChildComponent
    /**
     * Reports a problem of the component to `@onError`, as a `MarquetryError` with the code
     * `component-error`. The component still renders. Each message goes one time only.
     */
    report: (message: string, issues?: Issue[]) => void
  }
  Blocks: {
    /** The children of the element. */
    default: []
  }
}

/** A catalog, as far as a registry reads it. */
type AnyCatalog = Catalog<Record<string, ComponentDefinition>, Record<never, never>> | Catalog

/** A component for each component name of the catalog `C`. */
export type RegistryFor<C extends Catalog> = {
  [Name in keyof C['components']]: ComponentLike<MarquetryComponentSignature<PropsOf<C, Name>>>
}

/** A component of some registry. `never` props make this type accept each props type. */
export type RegistryEntry = ComponentLike<MarquetryComponentSignature<never>>

/** A map from catalog component name to Glimmer component. */
export type Registry<Names extends string = string> = Readonly<Record<Names, RegistryEntry>>

/**
 * Maps each component name of a catalog to a Glimmer component. A name that is not there, a
 * name that is not in the catalog, and a component with other props are type errors.
 *
 *   const registry = defineRegistry(catalog, { Text, Stack })
 */
export function defineRegistry<C extends AnyCatalog, const R extends RegistryFor<C>>(
  _catalog: C,
  components: R & Record<Exclude<keyof R, keyof C['components']>, never>,
): Registry<keyof C['components'] & string> {
  return Object.freeze({ ...components }) as Registry<keyof C['components'] & string>
}

/** Merges registries. For a name in more than one registry, the last one wins. */
export function mergeRegistries(...registries: Registry[]): Registry {
  return Object.freeze(Object.assign({}, ...registries) as Registry)
}
