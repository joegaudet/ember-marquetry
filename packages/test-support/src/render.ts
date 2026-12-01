import { ConfirmHarness } from './confirm.ts'
import { attributes, Harness, selector } from './harness.ts'

/**
 * Reads what a `<Render>` shows.
 *
 *   const harness = new RenderHarness()
 *   assert.dom(harness.find('title')).hasText('Orders')
 *   assert.deepEqual(harness.fallbacks, [])
 *
 * `find` needs the registered component to put `...attributes` on its root element.
 */
export class RenderHarness extends Harness {
  /** The root element of the component for the spec element `id`. Throws when there is none. */
  find(id: string): HTMLElement {
    return this.query(selector(attributes.element, id), `element "${id}"`)
  }

  /** Each root element for the spec element `id`. A `repeat` renders an element many times. */
  findAll(id: string): HTMLElement[] {
    return this.queryAll(selector(attributes.element, id))
  }

  /** True when the spec element `id` shows. */
  has(id: string): boolean {
    return this.findAll(id).length > 0
  }

  /** The ids of the elements that show a fallback, in document order. */
  get fallbacks(): string[] {
    return this.#ids(attributes.fallback)
  }

  /** The fallback for the spec element `id`. */
  fallback(id: string): HTMLElement {
    return this.query(selector(attributes.fallback, id), `fallback for "${id}"`)
  }

  /** The ids of the elements that show a skeleton, in document order. */
  get skeletons(): string[] {
    return this.#ids(attributes.skeleton)
  }

  /** The skeleton for the spec element `id`. */
  skeleton(id: string): HTMLElement {
    return this.query(selector(attributes.skeleton, id), `skeleton for "${id}"`)
  }

  /** The harness of the confirm dialog. */
  get confirmDialog(): ConfirmHarness {
    return new ConfirmHarness({ within: this.scope })
  }

  /** True while a confirm dialog shows. */
  get isConfirmOpen(): boolean {
    return this.confirmDialog.isOpen
  }

  /** Agrees in the confirm dialog. */
  async confirm(): Promise<void> {
    await this.confirmDialog.confirm()
  }

  /** Refuses in the confirm dialog. */
  async cancel(): Promise<void> {
    await this.confirmDialog.cancel()
  }

  #ids(attribute: string): string[] {
    return this.queryAll(selector(attribute)).map(element => element.getAttribute(attribute) ?? '')
  }
}
