import type { Condition } from './expressions'

/** A call of an action from an event of an element. */
export interface ActionCall {
  action: string
  params?: Record<string, unknown>
}

/** One element of a spec. Its children and slots refer to other elements by id. */
export interface SpecElement {
  /** A component name from the catalog. */
  type: string
  /** Literal values or expressions. */
  props?: Record<string, unknown>
  children?: string[]
  /** Named groups of children, for components that have slots. */
  slots?: Record<string, string[]>
  /** The element shows only while this condition is true. */
  visible?: Condition
  /** Renders the children one time for each item of the list at the state pointer `each`. */
  repeat?: { each: string; key?: string }
  /** Event name to the action or actions that it starts. */
  on?: Record<string, ActionCall | ActionCall[]>
}

/** A generated user interface: a flat map of elements, the id of the root, and the state. */
export interface Spec {
  root: string | null
  elements: Record<string, SpecElement>
  state: Record<string, unknown>
}

export function emptySpec(): Spec {
  return { root: null, elements: {}, state: {} }
}

/** The ids of the children and the slot children of an element, with the path of each one. */
export function childRefs(element: SpecElement): { id: string; path: (string | number)[] }[] {
  const refs: { id: string; path: (string | number)[] }[] = []
  if (Array.isArray(element.children)) {
    element.children.forEach((id, i) => refs.push({ id, path: ['children', i] }))
  }
  if (element.slots && typeof element.slots === 'object') {
    for (const [slot, ids] of Object.entries(element.slots)) {
      if (Array.isArray(ids)) ids.forEach((id, i) => refs.push({ id, path: ['slots', slot, i] }))
    }
  }
  return refs
}

export function actionCalls(value: ActionCall | ActionCall[] | undefined): ActionCall[] {
  if (value === undefined) return []
  return Array.isArray(value) ? value : [value]
}
