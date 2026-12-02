import type { TOC } from '@ember/component/template-only'
import { Kbd as JoineryKbd, KbdGroup } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

export const Kbd: TOC<SignatureOf<DisplayDefinitions, 'Kbd'>> = <template>
  <KbdGroup @name={{@id}} ...attributes>
    {{#each @props.keys as |key|}}<JoineryKbd>{{key}}</JoineryKbd>{{/each}}
  </KbdGroup>
</template>
