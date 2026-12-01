type Model = Record<string, unknown>

/**
 * The copy of the bound model that a form edits. A new source replaces the copy while the user
 * has no edits. After an edit, the copy stays until `reset()`.
 */
export class WorkingCopy {
  /** True after the user changes a value, until `reset()`. */
  edited = false
  #source: unknown
  #copy: Model | undefined

  /** The copy for `source`. */
  of(source: Model): Model {
    if (this.#copy === undefined || (source !== this.#source && !this.edited)) {
      this.#source = source
      this.#copy = structuredClone(source)
    }
    return this.#copy
  }

  /** Forgets the edits. The next `of()` makes a new copy. */
  reset(): void {
    this.edited = false
    this.#copy = undefined
  }
}
