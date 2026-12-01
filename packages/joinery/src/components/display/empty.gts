import type { TOC } from '@ember/component/template-only'
import { Empty as JoineryEmpty, Icon } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import { resolveIcon } from '../../icons.ts'
import type { SignatureOf } from '../../types.ts'

export const Empty: TOC<SignatureOf<DisplayDefinitions, 'Empty'>> = <template>
  <JoineryEmpty @name={{@id}} ...attributes as |empty|>
    <empty.Header>
      {{#let (resolveIcon @props.icon) as |icon|}}
        {{#if icon}}<empty.Media @variant="icon"><Icon @icon={{icon}} /></empty.Media>{{/if}}
      {{/let}}
      <empty.Title>{{@props.title}}</empty.Title>
      {{#if @props.description}}
        <empty.Description>{{@props.description}}</empty.Description>
      {{/if}}
    </empty.Header>
    {{#if @element.children.length}}<empty.Content>{{yield}}</empty.Content>{{/if}}
  </JoineryEmpty>
</template>
