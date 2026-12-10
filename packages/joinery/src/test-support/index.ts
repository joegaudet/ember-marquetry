import {
  attributes,
  Harness,
  NotFoundError,
  selector,
  type HarnessInit,
} from '@ember-marquetry/test-support'

/**
 * The base of the harnesses for the layout parts and the page templates. It finds the root
 * element of one spec element by its id.
 *
 *   const stack = new StackHarness('main')
 *   await stack.read('direction').should.equal('row')
 */
export class PartHarness extends Harness {
  readonly id: string

  constructor(id: string, options: HarnessInit = {}) {
    super(options)
    this.id = id
  }

  /** The root element. Throws when the spec element does not show. */
  get element(): HTMLElement {
    return this.query(selector(attributes.element, this.id), `element "${this.id}"`)
  }

  /** True when the spec element shows. */
  get exists(): boolean {
    return this.queryAll(selector(attributes.element, this.id)).length > 0
  }

  /** The value that the browser computed for a CSS property of the root element. */
  protected css(property: string): string {
    return getComputedStyle(this.element).getPropertyValue(property)
  }

  /** The part of the root element with `data-mq-part="<name>"`, or `null`. */
  protected part(name: string): HTMLElement | null {
    return this.element.querySelector<HTMLElement>(`[data-mq-part="${name}"]`)
  }

  protected need(name: string): HTMLElement {
    const part = this.part(name)
    if (!part) throw new NotFoundError(`found no "${name}" part in "${this.id}"`)
    return part
  }
}

/** Reads a `Stack`. Each value is the value at the width of the test window. */
export class StackHarness extends PartHarness {
  get direction(): string {
    return this.css('flex-direction')
  }

  /** The gap in pixels. */
  get gap(): number {
    return Number.parseFloat(this.css('row-gap'))
  }

  /** The CSS `align-items` value. */
  get align(): string {
    return this.css('align-items')
  }

  /** The CSS `justify-content` value. */
  get justify(): string {
    return this.css('justify-content')
  }

  get wraps(): boolean {
    return this.css('flex-wrap') === 'wrap'
  }
}

/** Reads a `Grid`. */
export class GridHarness extends PartHarness {
  /** The number of columns at the width of the test window. */
  get columns(): number {
    return this.css('grid-template-columns').trim().split(/\s+/).length
  }

  /** The gap in pixels. */
  get gap(): number {
    return Number.parseFloat(this.css('row-gap'))
  }
}

/** Reads a `GridAreas`. */
export class GridAreasHarness extends PartHarness {
  /** The rows of area names at the width of the test window. */
  get areas(): string[][] {
    const rows = this.css('grid-template-areas').match(/"[^"]*"/g) ?? []
    return rows.map(row => row.slice(1, -1).trim().split(/\s+/))
  }

  /** The custom property that holds the column tracks of a breakpoint. Default: `base`. */
  columnTracks(breakpoint = 'base'): string {
    return this.element.style.getPropertyValue(`--mq-columns-${breakpoint}`)
  }

  /** The custom property that holds the row tracks of a breakpoint. Default: `base`. */
  rowTracks(breakpoint = 'base'): string {
    return this.element.style.getPropertyValue(`--mq-rows-${breakpoint}`)
  }

  /** The element of each `GridArea` child that rendered, in document order. */
  get areaElements(): HTMLElement[] {
    return [...this.element.querySelectorAll<HTMLElement>(':scope > [data-area]')]
  }

  /** The area names of the `GridArea` children that show at the width of the test window. */
  get shownAreas(): string[] {
    return this.areaElements
      .filter(element => getComputedStyle(element).display !== 'none')
      .map(element => element.dataset['area'] ?? '')
  }

  /** The element of the `GridArea` child for an area. Throws when there is none. */
  area(name: string): HTMLElement {
    const element = this.areaElements.find(item => item.dataset['area'] === name)
    if (!element) throw new NotFoundError(`found no area "${name}" in "${this.id}"`)
    return element
  }
}

/** Reads the parts that each page template has. */
export class PageHarness extends PartHarness {
  get title(): string {
    return (this.need('title').textContent ?? '').trim()
  }

  get description(): string | null {
    const part = this.part('description')
    return part ? (part.textContent ?? '').trim() : null
  }

  /** The element of the title. */
  get titleElement(): HTMLElement {
    return this.need('title')
  }

  /** The heading level of the title. */
  get headingLevel(): number {
    return Number(this.need('title').getAttribute('aria-level'))
  }

  /** The main content. */
  get main(): HTMLElement {
    return this.need('main')
  }

  /** The element of the `actions` slot, or `null` when the slot is empty. */
  get actions(): HTMLElement | null {
    return this.part('actions')
  }
}

/** Reads a `DashboardPage`. */
export class DashboardPageHarness extends PageHarness {
  /** The element of the `metrics` slot, or `null` when the slot is empty. */
  get metrics(): HTMLElement | null {
    return this.part('metrics')
  }

  /** The element of the `aside` slot, or `null` when the slot is empty. */
  get aside(): HTMLElement | null {
    return this.part('aside')
  }
}

/** Reads a `DetailPage`. */
export class DetailPageHarness extends PageHarness {
  /** The element of the `breadcrumb` slot, or `null` when the slot is empty. */
  get breadcrumb(): HTMLElement | null {
    return this.part('breadcrumb')
  }

  /** The element of the `aside` slot, or `null` when the slot is empty. */
  get aside(): HTMLElement | null {
    return this.part('aside')
  }
}

/** Reads and controls a `WizardPage`. */
export class WizardPageHarness extends PageHarness {
  /** The name of each step, in order. */
  get steps(): string[] {
    return this.#stepElements.map(element => (element.textContent ?? '').trim())
  }

  /** The name of the current step, or `null`. */
  get currentStep(): string | null {
    const current = this.#stepElements.find(
      element => element.getAttribute('aria-current') === 'step',
    )
    return current ? (current.textContent ?? '').trim() : null
  }

  get backButton(): HTMLButtonElement {
    return this.need('back') as HTMLButtonElement
  }

  /** The Next button. Throws on the last step, which has the Finish button. */
  get nextButton(): HTMLButtonElement {
    return this.need('next') as HTMLButtonElement
  }

  /** The Finish button. Throws when the current step is not the last step. */
  get finishButton(): HTMLButtonElement {
    return this.need('finish') as HTMLButtonElement
  }

  get isLastStep(): boolean {
    return this.part('finish') !== null
  }

  async back(): Promise<void> {
    await this.clickOn(this.backButton)
  }

  async next(): Promise<void> {
    await this.clickOn(this.nextButton)
  }

  async finish(): Promise<void> {
    await this.clickOn(this.finishButton)
  }

  get #stepElements(): HTMLElement[] {
    return [...this.need('steps').querySelectorAll<HTMLElement>('[data-mq-part="step"]')]
  }
}
