import { ConfirmHarness } from './confirm.ts'
import { attributes, Harness, selector } from './harness.ts'

const CONTROL = 'button, input, select, textarea, fieldset'

const collapse = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim()

/**
 * Reads what a `<Render>` shows.
 *
 *   const spec = new RenderHarness()
 *   await spec.text('title').should.equal('Orders')
 *   await spec.read('fallbacks').should.eql([])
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

  /** The text of the spec element `id`, with the whitespace collapsed. */
  async text(id: string): Promise<string> {
    return collapse(this.find(id).textContent)
  }

  /** The text of each root element for the spec element `id`, in document order. */
  async texts(id: string): Promise<string[]> {
    return this.findAll(id).map(element => collapse(element.textContent))
  }

  /** True when the spec element `id`, or the first form control in it, is disabled. */
  async isDisabled(id: string): Promise<boolean> {
    const element = this.find(id)
    const control = element.matches(CONTROL) ? element : element.querySelector(CONTROL)
    return control?.matches(':disabled') ?? false
  }

  /** Clicks the root element of the spec element `id`, as a user does. */
  async press(id: string): Promise<void> {
    await this.clickOn(this.find(id))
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
    return new ConfirmHarness(this.within(this.scope))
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
