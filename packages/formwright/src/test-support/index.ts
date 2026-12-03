import { attributes, Harness, selector, type HarnessOptions } from '@ember-marquetry/test-support'

/**
 * A `Fieldset` element, by its spec id. Use Formwright's `FormHarness` and `FieldHarness`, and
 * the field harnesses of `@ember-joinery/formwright/test-support`, for the form and its fields.
 *
 *   const address = new FieldsetHarness('address')
 *   await address.read('legend').should.equal('Address')
 */
export class FieldsetHarness extends Harness {
  readonly id: string

  constructor(id: string, options: HarnessOptions = {}) {
    super(options)
    this.id = id
  }

  /** The `<fieldset>`. Throws when the element does not show. */
  get element(): HTMLFieldSetElement {
    return this.query(
      `fieldset${selector(attributes.element, this.id)}`,
      `fieldset "${this.id}"`,
    ) as HTMLFieldSetElement
  }

  get legend(): string {
    return this.element.querySelector('legend')?.textContent?.trim() ?? ''
  }

  /** The `data-test-fw-field` path of each field in the fieldset. */
  get fields(): string[] {
    return [...this.element.querySelectorAll('[data-test-fw-field]')].map(
      field => field.getAttribute('data-test-fw-field') ?? '',
    )
  }
}
