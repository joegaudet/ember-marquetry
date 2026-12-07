import { click, fillIn, getRootElement } from '@ember/test-helpers'
import { ComponentHarness, Harness as HarnessedHost, role } from '@harnessed-ts/core'
import type { EnvConfig, Selector } from '@harnessed-ts/core'
import { ember } from '@harnessed-ts/ember'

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

/** The value of `key` on `harness`: a getter's value, or what a method resolves to. */
type Read<H, K extends keyof H> = H[K] extends (...args: never[]) => infer R ? Awaited<R> : H[K]

/** The arguments of `key` when it is a method, and none for a getter. */
type ReadArgs<H, K extends keyof H> = H[K] extends (...args: infer A) => unknown ? A : []

/** The parts of the DOM env of Harnessed (a Jig story) that the actions use. */
interface DomEnvLike {
  user?: {
    click(element: Element): Promise<void>
    clear(element: Element): Promise<void>
    type(element: Element, text: string): Promise<void>
  }
  afterAction?: () => Promise<void>
}

/** An element, or a CSS selector that the harness looks up in its scope. */
export type Target = Element | string

const CONTROL = 'input, select, textarea'

/** The text of an element, with the whitespace collapsed. */
export const collapse = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim()

/** What a harness takes: `{ within }`, or the env of Harnessed. */
export type HarnessInit = HarnessOptions | EnvConfig

const isEnv = (value: HarnessOptions | EnvConfig): value is EnvConfig => 'driver' in value

/**
 * The base of each Marquetry harness: a `ComponentHarness` of Harnessed. A harness does a new
 * lookup on each read, so one harness stays valid after a render.
 *
 * Make one with no argument, with `{ within }`, or with the env of Harnessed, as Jig does:
 *
 *   new RenderHarness()
 *   new RenderHarness({ within: card })
 *   new RenderHarness(env)
 *
 * With `@harnessed-ts/should/register` in the test setup, each method has a `should`, and
 * `read` gives one to each getter:
 *
 *   await spec.text('title').should.equal('Orders')
 *   await spec.read('fallbacks').should.eql([])
 *
 * The base has no host of its own: `self`, `count()` and `should.be.absent()` look for any
 * element. A subclass sets its host with `@Harness({ host })` of `@harnessed-ts/core`.
 */
@HarnessedHost({ host: role('generic') })
export class Harness extends ComponentHarness {
  readonly #within: Element | undefined

  constructor(options: HarnessInit = {}, parentScope: readonly Selector[] = []) {
    const env = isEnv(options) ? options : ember({ root: options.within })
    super(env, parentScope)
    const { root, container } = env as { root?: Element; container?: Element }
    this.#within = isEnv(options) ? (root ?? container) : options.within
  }

  /** The element that the harness looks in. */
  get scope(): Element {
    return this.#within ?? (getRootElement() as Element)
  }

  /**
   * Reads a getter, or calls a method with `args`, and resolves to its value. The result has a
   * `should`: `await spec.read('has', 'card').should.be.true()`.
   */
  async read<K extends keyof this & string>(
    key: K,
    ...args: ReadArgs<this, K>
  ): Promise<Read<this, K>> {
    const value: unknown = this[key]
    return (
      typeof value === 'function'
        ? await (value as (...a: unknown[]) => unknown).apply(this, args)
        : value
    ) as Read<this, K>
  }

  /**
   * What a child harness takes to look in `element`, with the env of this harness: so the
   * child of a harness in a Jig story also clicks as a user.
   */
  protected within(element: Element): HarnessInit {
    const env = this._env as DomEnvLike & EnvConfig
    return env.user ? ({ ...env, container: element } as EnvConfig) : { within: element }
  }

  /**
   * Clicks `target`, and waits for Ember to settle. With the env of a Jig story it clicks as a
   * user (`user-event`), because the test helpers wait for the story runner itself.
   */
  async clickOn(target: Target): Promise<void> {
    const element = this.elementAt(target)
    const env = this._env as DomEnvLike
    if (env.user) {
      await env.user.click(element)
      await env.afterAction?.()
    } else await click(element)
  }

  /**
   * Types `text` in place of the value of `target`, or of the first form control in it, as
   * `clickOn` clicks.
   */
  async fillInto(target: Target, text: string): Promise<void> {
    const element = this.#control(target)
    const env = this._env as DomEnvLike
    if (env.user) {
      await env.user.clear(element)
      if (text) await env.user.type(element, text)
      await env.afterAction?.()
    } else await fillIn(element, text)
  }

  /** The text of `target`, with the whitespace collapsed. */
  async textOf(target: Target): Promise<string> {
    return collapse(this.elementAt(target).textContent)
  }

  /** The value of the attribute `name` on `target`, or `null` when it has none. */
  async attributeOf(target: Target, name: string): Promise<string | null> {
    return this.elementAt(target).getAttribute(name)
  }

  /** The tag name of `target`, in lower case. */
  async tagNameOf(target: Target): Promise<string> {
    return this.elementAt(target).tagName.toLowerCase()
  }

  /** The value of `target`, or of the first form control in it. */
  async inputValue(target: Target): Promise<string> {
    return (this.#control(target) as HTMLInputElement).value
  }

  /** True when `target` has the focus. */
  async isFocused(target: Target): Promise<boolean> {
    return this.elementAt(target) === document.activeElement
  }

  /** The number of elements in the scope that match the CSS selector `css`. */
  async countOf(css: string): Promise<number> {
    return this.queryAll(css).length
  }

  /** The element for `target`. Throws when a selector finds nothing in the scope. */
  elementAt(target: Target): HTMLElement {
    return typeof target === 'string' ? this.query(target, `"${target}"`) : (target as HTMLElement)
  }

  #control(target: Target): HTMLElement {
    const element = this.elementAt(target)
    return element.matches(CONTROL)
      ? element
      : (element.querySelector<HTMLElement>(CONTROL) ?? element)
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
