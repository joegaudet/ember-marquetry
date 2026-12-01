import type { TOC } from '@ember/component/template-only'
import { Alert as JoineryAlert, Icon } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import { filled } from '../../helpers.ts'
import { resolveIcon } from '../../icons.ts'
import type { SignatureOf } from '../../types.ts'

export const Alert: TOC<SignatureOf<DisplayDefinitions, 'Alert'>> = <template>
  <JoineryAlert @variant={{@props.variant}} @name={{@id}} ...attributes as |alert|>
    {{#let (resolveIcon @props.icon) as |icon|}}{{#if icon}}<Icon @icon={{icon}} />{{/if}}{{/let}}
    {{#if @props.title}}<alert.Title>{{@props.title}}</alert.Title>{{/if}}
    {{#if @props.description}}
      <alert.Description>{{@props.description}}</alert.Description>
    {{/if}}
    {{#if (filled @element "action")}}<alert.Action><@slots.action /></alert.Action>{{/if}}
  </JoineryAlert>
</template>
