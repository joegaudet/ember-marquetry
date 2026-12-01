import Component from '@glimmer/component'
import { concat, uniqueId } from '@ember/helper'
import { on } from '@ember/modifier'
import { modifier } from 'ember-modifier'

export interface ConfirmSignature {
  Element: Element
  Args: {
    title: string
    description?: string
    confirmLabel: string
    cancelLabel: string
    /** The name of the action that waits for the answer. */
    action: string
    /** The resolved params of the action. */
    params: Record<string, unknown>
    onConfirm: () => void
    onCancel: () => void
  }
}

/** Opens the dialog as a modal, and puts the focus back where it was when the dialog goes. */
const modal = modifier((dialog: HTMLDialogElement) => {
  const previous = document.activeElement
  dialog.showModal()
  return () => {
    dialog.close()
    if (previous instanceof HTMLElement && previous.isConnected) previous.focus()
  }
})

/**
 * The built-in confirm dialog: a native modal `<dialog>`. The browser keeps the focus in it.
 * The focus starts on the cancel button, and Escape cancels.
 */
export class Confirm extends Component<ConfirmSignature> {
  cancel = (event: Event) => {
    // The owner removes the dialog, so the browser must not close it first.
    event.preventDefault()
    this.args.onCancel()
  }

  <template>
    {{#let (uniqueId) as |id|}}
      <dialog
        role="alertdialog"
        aria-labelledby="{{id}}-title"
        aria-describedby={{if @description (concat id "-description")}}
        {{modal}}
        {{on "cancel" this.cancel}}
        ...attributes
      >
        <h2 id="{{id}}-title" data-test-mq-confirm-title>{{@title}}</h2>
        {{#if @description}}
          <p id="{{id}}-description" data-test-mq-confirm-description>{{@description}}</p>
        {{/if}}
        <button type="button" autofocus data-test-mq-confirm-cancel {{on "click" @onCancel}}>
          {{@cancelLabel}}
        </button>
        <button type="button" data-test-mq-confirm-accept {{on "click" @onConfirm}}>
          {{@confirmLabel}}
        </button>
      </dialog>
    {{/let}}
  </template>
}
