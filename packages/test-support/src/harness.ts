import { getRootElement } from '@ember/test-helpers'

/**
 * The `data-test-mq-*` attributes that Marquetry renders. They are public API: the harnesses
 * find the parts with them, and your tests can use them too.
 *
 *   data-test-mq-element="<id>"    the root of a registered component, when it has `...attributes`
 *   data-test-mq-fallback="<id>"   the fallback for an element that cannot render
 *   data-test-mq-skeleton="<id>"   the skeleton for an element that did not arrive yet
 *   data-test-mq-confirm           the confirm dialog, and its parts `-title`, `-description`,
 *                                  `-accept` and `-cancel`
 */
export const attributes = {
  element: 'data-test-mq-element',
  fallback: 'data-test-mq-fallback',
  skeleton: 'data-test-mq-skeleton',
  confirm: 'data-test-mq-confirm',
  confirmTitle: 'data-test-mq-confirm-title',
  confirmDescription: 'data-test-mq-confirm-description',
  confirmAccept: 'data-test-mq-confirm-accept',
  confirmCancel: 'data-test-mq-confirm-cancel',
} as const

/** A CSS selector for an attribute, with an optional value. */
export function selector(attribute: string, value?: string): string {
  return value === undefined ? `[${attribute}]` : `[${attribute}="${CSS.escape(value)}"]`
}

export interface HarnessOptions {
  /** Where the harness looks. Default: the root element of the test. */
  within?: Element
}

/** Thrown when a harness finds nothing. */
export class NotFoundError extends Error {
  constructor(message: string) {
    super(`Marquetry harness: ${message}`)
    this.name = 'NotFoundError'
  }
}

/**
 * The base of each Marquetry harness. A harness does a new lookup on each read, so one harness
 * stays valid after a render.
 */
export class Harness {
  readonly #within: Element | undefined

  constructor(options: HarnessOptions = {}) {
    this.#within = options.within
  }

  /** The element that the harness looks in. */
  get scope(): Element {
    return this.#within ?? (getRootElement() as Element)
  }

  protected queryAll(css: string): HTMLElement[] {
    return [...this.scope.querySelectorAll<HTMLElement>(css)]
  }

  protected query(css: string, description: string): HTMLElement {
    const element = this.scope.querySelector<HTMLElement>(css)
    if (!element) throw new NotFoundError(`found no ${description}`)
    return element
  }
}
