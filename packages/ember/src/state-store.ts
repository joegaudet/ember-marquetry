import { applyPatch, deepEqual, joinPointer, type PatchOp } from '@ember-marquetry/core'

export type State = Record<string, unknown>

export function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}

/** Keeps the last value while the next value is deeply equal, so its identity is stable. */
export class Stable<T> {
  #value: T | undefined

  get current(): T | undefined {
    return this.#value
  }

  keep(next: T): T {
    if (this.#value === undefined || !deepEqual(this.#value, next)) this.#value = next
    return this.#value
  }
}

/** The patches that change `before` to `after`. Lists are replaced whole. */
function diff(before: unknown, after: unknown, path: string, out: PatchOp[]): PatchOp[] {
  if (isObject(before) && isObject(after)) {
    for (const key of Object.keys(after)) {
      const at = path + joinPointer([key])
      if (Object.hasOwn(before, key)) diff(before[key], after[key], at, out)
      else out.push({ op: 'add', path: at, value: after[key] })
    }
    for (const key of Object.keys(before)) {
      if (!Object.hasOwn(after, key)) out.push({ op: 'remove', path: path + joinPointer([key]) })
    }
  } else if (!deepEqual(before, after)) {
    out.push({ op: 'replace', path, value: after })
  }
  return out
}

/** Applies the patches that fit. A patch from a spec can fail after a change by the user. */
function patched(state: State, patches: PatchOp[]): State {
  let next: unknown = state
  for (const patch of patches) {
    try {
      next = applyPatch(next, patch)
    } catch {
      // The state here is different from the state of the spec at this path.
    }
  }
  return isObject(next) ? next : state
}

/**
 * The state of a `<Render>` that the owner does not control, and the last `state` of the spec.
 * The store is not tracked. `<Render>` has a tracked version that it changes with each write.
 */
export class StateStore {
  #own: State = {}
  #specState: unknown = undefined
  #started = false
  readonly #notify: (state: State, patches: PatchOp[]) => void

  /** `notify` runs when a later spec changes the state. */
  constructor(notify: (state: State, patches: PatchOp[]) => void) {
    this.#notify = notify
  }

  /**
   * The current state. The first read starts from `defaultState` or from the state of the
   * spec. When a later spec has a different state, the difference applies to the current
   * state, so the changes that the user made stay.
   */
  read(specState: unknown, defaultState: State | undefined, controlled: State | undefined): State {
    if (!this.#started) {
      this.#started = true
      this.#specState = specState
      this.#own = defaultState ?? (isObject(specState) ? specState : {})
    } else if (specState !== this.#specState) {
      const patches = diff(this.#specState, specState, '', [])
      this.#specState = specState
      if (patches.length > 0) {
        const next = patched(controlled ?? this.#own, patches)
        if (controlled === undefined) this.#own = next
        this.#notify(next, patches)
      }
    }
    return controlled ?? this.#own
  }

  write(state: State): void {
    this.#own = state
  }
}
