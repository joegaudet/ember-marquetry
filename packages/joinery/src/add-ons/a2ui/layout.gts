import Component from '@glimmer/component'
import type { TOC } from '@ember/component/template-only'
import { Dialog as JoineryDialog, Tabs as JoineryTabs } from '@ember-joinery/ember'
import { translate } from '@ember-marquetry/ember'
import { Card as JoineryCard } from '../../components/display/card.gts'
import { Stack } from '../../components/stack.gts'
import { TriggerSlot } from '../../components/trigger.gts'
import { messages } from '../../messages.ts'
import type { SignatureOf } from '../../types.ts'
import type { A2uiDefinitions } from './catalog.ts'
import { grow, listProps, NO_CARD_PROPS, stackProps } from './props.ts'

type Signature<Name extends keyof A2uiDefinitions> = SignatureOf<A2uiDefinitions, Name>

/** A container with an accessible name is a group. */
const group = (label: string | undefined): string | undefined => (label ? 'group' : undefined)

export const Row: TOC<Signature<'Row'>> = <template>
  <Stack
    @props={{stackProps "row" @props}}
    @id={{@id}}
    @element={{@element}}
    @emit={{@emit}}
    @update={{@update}}
    @bindings={{@bindings}}
    @slots={{@slots}}
    @child={{@child}}
    @report={{@report}}
    role={{group @props.accessibility.label}}
    aria-label={{@props.accessibility.label}}
    {{grow @props.weight}}
    ...attributes
  >{{yield}}</Stack>
</template>

export const Column: TOC<Signature<'Column'>> = <template>
  <Stack
    @props={{stackProps "column" @props}}
    @id={{@id}}
    @element={{@element}}
    @emit={{@emit}}
    @update={{@update}}
    @bindings={{@bindings}}
    @slots={{@slots}}
    @child={{@child}}
    @report={{@report}}
    role={{group @props.accessibility.label}}
    aria-label={{@props.accessibility.label}}
    {{grow @props.weight}}
    ...attributes
  >{{yield}}</Stack>
</template>

export const List: TOC<Signature<'List'>> = <template>
  <Stack
    @props={{listProps @props}}
    @id={{@id}}
    @element={{@element}}
    @emit={{@emit}}
    @update={{@update}}
    @bindings={{@bindings}}
    @slots={{@slots}}
    @child={{@child}}
    @report={{@report}}
    class="mq-a2ui-list"
    role={{group @props.accessibility.label}}
    aria-label={{@props.accessibility.label}}
    {{grow @props.weight}}
    ...attributes
  >{{yield}}</Stack>
</template>

export const Card: TOC<Signature<'Card'>> = <template>
  <JoineryCard
    @props={{NO_CARD_PROPS}}
    @id={{@id}}
    @element={{@element}}
    @emit={{@emit}}
    @update={{@update}}
    @bindings={{@bindings}}
    @slots={{@slots}}
    @child={{@child}}
    @report={{@report}}
    role={{group @props.accessibility.label}}
    aria-label={{@props.accessibility.label}}
    {{grow @props.weight}}
    ...attributes
  >{{yield}}</JoineryCard>
</template>

const value = (index: number): string => String(index)

// A2UI keeps the selected tab in the component, and the first tab is selected at the start.
export const Tabs: TOC<Signature<'Tabs'>> = <template>
  <JoineryTabs @name={{@id}} @defaultValue="0" {{grow @props.weight}} ...attributes as |tabs|>
    <tabs.List aria-label={{@props.accessibility.label}}>
      {{#each @props.tabs as |tab index|}}
        <tabs.Trigger @value={{value index}}>{{tab.title}}</tabs.Trigger>
      {{/each}}
    </tabs.List>
    {{#each @element.children as |id index|}}
      <tabs.Content @value={{value index}}><@child @id={{id}} /></tabs.Content>
    {{/each}}
  </JoineryTabs>
</template>

/** A dialog. A2UI gives it no title, so the accessible name is a title for screen readers. */
export class Modal extends Component<Signature<'Modal'>> {
  get title(): string {
    return this.args.props.accessibility?.label ?? translate(this, messages.a2uiModalTitle)
  }

  <template>
    <JoineryDialog @name={{@id}} {{grow @props.weight}} ...attributes as |dialog|>
      <TriggerSlot @trigger={{dialog.trigger}}><@slots.trigger /></TriggerSlot>
      <dialog.Content>
        <dialog.Header>
          <dialog.Title class="mq-visually-hidden">{{this.title}}</dialog.Title>
        </dialog.Header>
        <@slots.content />
      </dialog.Content>
    </JoineryDialog>
  </template>
}
