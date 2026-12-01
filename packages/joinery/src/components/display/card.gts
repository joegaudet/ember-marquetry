import type { TOC } from '@ember/component/template-only'
import { Card as JoineryCard } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import { filled } from '../../helpers.ts'
import type { SignatureOf } from '../../types.ts'

const hasHeader = (title?: string, description?: string, action?: boolean): boolean =>
  Boolean(title || description || action)

export const Card: TOC<SignatureOf<DisplayDefinitions, 'Card'>> = <template>
  <JoineryCard @size={{@props.size}} @name={{@id}} ...attributes as |card|>
    {{#if (hasHeader @props.title @props.description (filled @element "action"))}}
      <card.Header>
        {{#if @props.title}}<card.Title>{{@props.title}}</card.Title>{{/if}}
        {{#if @props.description}}
          <card.Description>{{@props.description}}</card.Description>
        {{/if}}
        {{#if (filled @element "action")}}<card.Action><@slots.action /></card.Action>{{/if}}
      </card.Header>
    {{/if}}
    {{#if @element.children.length}}<card.Content>{{yield}}</card.Content>{{/if}}
    {{#if (filled @element "footer")}}<card.Footer><@slots.footer /></card.Footer>{{/if}}
  </JoineryCard>
</template>
