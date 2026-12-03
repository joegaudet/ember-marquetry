import { triggerEvent, triggerKeyEvent } from '@ember/test-helpers'
import { Harness as HarnessedHost, role } from '@harnessed-ts/core'
import { attributes, Harness, selector } from './harness.ts'

/**
 * Controls the confirm dialog that `<Render>` shows before an action with `confirm`.
 *
 *   const confirm = new ConfirmHarness()
 *   await confirm.read('title').should.equal('Delete the item?')
 *   await confirm.confirm()
 *   await confirm.should.be.absent()
 *
 * A component that you pass as `@Confirm` gets `data-test-mq-confirm` through `...attributes`.
 * Its buttons need `data-test-mq-confirm-accept` and `data-test-mq-confirm-cancel` for
 * `confirm()` and `cancel()`. The host is an `alertdialog`: `should.be.absent()` needs that role.
 */
@HarnessedHost({ host: role('alertdialog') })
export class ConfirmHarness extends Harness {
  /** True while the dialog shows. */
  get isOpen(): boolean {
    return this.queryAll(selector(attributes.confirm)).length > 0
  }

  /** The root of the dialog. Throws when the dialog does not show. */
  get element(): HTMLElement {
    return this.query(selector(attributes.confirm), 'confirm dialog')
  }

  get title(): string | null {
    return this.#text(attributes.confirmTitle)
  }

  get description(): string | null {
    return this.#text(attributes.confirmDescription)
  }

  get confirmButton(): HTMLElement {
    return this.query(selector(attributes.confirmAccept), 'confirm button')
  }

  get cancelButton(): HTMLElement {
    return this.query(selector(attributes.confirmCancel), 'cancel button')
  }

  /** Clicks the confirm button. */
  async confirm(): Promise<void> {
    await this.clickOn(this.confirmButton)
  }

  /** Clicks the cancel button. */
  async cancel(): Promise<void> {
    await this.clickOn(this.cancelButton)
  }

  /**
   * Does what the browser does when the user presses Escape in a modal dialog: a `keydown`
   * event, then a `cancel` event on the dialog. A script cannot make the browser do this.
   */
  async pressEscape(): Promise<void> {
    const element = this.element
    await triggerKeyEvent(element, 'keydown', 'Escape')
    if (this.isOpen) await triggerEvent(element, 'cancel', { cancelable: true, bubbles: false })
  }

  #text(attribute: string): string | null {
    const element = this.element.querySelector(selector(attribute))
    return element ? (element.textContent ?? '').trim() : null
  }
}
