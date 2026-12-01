import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import type { ConfirmSignature } from '@ember-marquetry/ember'
import { AlertDialog, Button } from '@ember-joinery/ember'

/**
 * The confirm dialog for `<Render @Confirm={{Confirm}}>`, on the `AlertDialog` of Joinery. It
 * shows before an action that has `confirm` in the catalog. Escape and the cancel button refuse.
 */
export class Confirm extends Component<ConfirmSignature> {
  // `<Render>` removes this component after the answer, so `open` stays true.
  openChange = (open: boolean) => {
    if (!open) this.args.onCancel()
  }

  <template>
    <AlertDialog @open={{true}} @onOpenChange={{this.openChange}} @name="mq-confirm" as |dialog|>
      <dialog.Content ...attributes>
        <dialog.Header>
          <dialog.Title data-test-mq-confirm-title>{{@title}}</dialog.Title>
          {{#if @description}}
            <dialog.Description data-test-mq-confirm-description>
              {{@description}}
            </dialog.Description>
          {{/if}}
        </dialog.Header>
        <dialog.Footer>
          <dialog.Cancel data-test-mq-confirm-cancel>{{@cancelLabel}}</dialog.Cancel>
          <Button type="button" data-test-mq-confirm-accept {{on "click" @onConfirm}}>
            {{@confirmLabel}}
          </Button>
        </dialog.Footer>
      </dialog.Content>
    </AlertDialog>
  </template>
}
