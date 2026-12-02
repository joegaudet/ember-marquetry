import type { TOC } from '@ember/component/template-only'
import { Badge as JoineryBadge, Icon } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import { resolveIcon } from '../../icons.ts'
import type { SignatureOf } from '../../types.ts'

export const Badge: TOC<SignatureOf<DisplayDefinitions, 'Badge'>> = <template>
  <JoineryBadge @variant={{@props.variant}} @name={{@id}} ...attributes>
    {{#let (resolveIcon @props.icon) as |icon|}}
      {{#if icon}}<Icon @icon={{icon}} data-icon="inline-start" />{{/if}}
    {{/let}}
    {{@props.text}}
  </JoineryBadge>
</template>
