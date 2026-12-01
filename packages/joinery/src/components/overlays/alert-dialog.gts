import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import { AlertDialog as JoineryAlertDialog } from '@ember-joinery/ember'
import { translate } from '@ember-marquetry/ember'
import type { OverlaysDefinitions } from '../../catalog/overlays.ts'
import { controlled } from '../../helpers.ts'
import { messages } from '../../messages.ts'
import type { SignatureOf } from '../../types.ts'
import { TriggerSlot } from '../trigger.gts'

/**
 * An alert dialog. The confirm button starts the `confirm` event. Each other close (the cancel
 * button, Escape) starts the `cancel` event.
 */
export class AlertDialog extends Component<SignatureOf<OverlaysDefinitions, 'AlertDialog'>> {
  // The click listener of the confirm button runs before the dialog closes.
  confirmed = false

  get cancelLabel(): string {
    return this.args.props.cancelLabel ?? translate(this, messages.alertDialogCancel)
  }

  get open(): boolean | undefined {
    return controlled(this.args.bindings, 'open', this.args.props.open, false)
  }

  confirm = (): void => {
    this.confirmed = true
    void this.args.emit('confirm')
  }

  openChange = (open: boolean): void => {
    this.args.update('open', open)
    void this.args.emit('openChange', open)
    if (!open && !this.confirmed) void this.args.emit('cancel')
    this.confirmed = false
  }

  <template>
    <JoineryAlertDialog
      @name={{@id}}
      @open={{this.open}}
      @defaultOpen={{@props.open}}
      @onOpenChange={{this.openChange}}
      ...attributes
      as |dialog|
    >
      <TriggerSlot @trigger={{dialog.trigger}}><@slots.trigger /></TriggerSlot>
      <dialog.Content>
        <dialog.Header>
          <dialog.Title>{{@props.title}}</dialog.Title>
          {{#if @props.description}}
            <dialog.Description>{{@props.description}}</dialog.Description>
          {{/if}}
        </dialog.Header>
        <dialog.Footer>
          <dialog.Cancel>{{this.cancelLabel}}</dialog.Cancel>
          <dialog.Action @variant={{@props.variant}} {{on "click" this.confirm}}>
            {{@props.confirmLabel}}
          </dialog.Action>
        </dialog.Footer>
      </dialog.Content>
    </JoineryAlertDialog>
  </template>
}
