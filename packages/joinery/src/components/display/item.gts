import type { TOC } from '@ember/component/template-only'
import { Icon, Item as JoineryItem } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import { filled } from '../../helpers.ts'
import { resolveIcon } from '../../icons.ts'
import type { SignatureOf } from '../../types.ts'

export const Item: TOC<SignatureOf<DisplayDefinitions, 'Item'>> = <template>
  <JoineryItem @variant={{@props.variant}} @size={{@props.size}} @name={{@id}} ...attributes as |item|>
    {{#let (resolveIcon @props.icon) as |icon|}}
      {{#if icon}}<item.Media @variant="icon"><Icon @icon={{icon}} /></item.Media>{{/if}}
    {{/let}}
    <item.Content>
      <item.Title>{{@props.title}}</item.Title>
      {{#if @props.description}}<item.Description>{{@props.description}}</item.Description>{{/if}}
    </item.Content>
    {{#if (filled @element "actions")}}<item.Actions><@slots.actions /></item.Actions>{{/if}}
  </JoineryItem>
</template>
