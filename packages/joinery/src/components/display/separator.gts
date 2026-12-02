import type { TOC } from '@ember/component/template-only'
import { Separator as JoinerySeparator } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

export const Separator: TOC<SignatureOf<DisplayDefinitions, 'Separator'>> = <template>
  <JoinerySeparator
    @orientation={{@props.orientation}}
    @decorative={{@props.decorative}}
    @name={{@id}}
    ...attributes
  />
</template>
