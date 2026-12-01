import type { TOC } from '@ember/component/template-only'
import { AspectRatio as JoineryAspectRatio } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

export const AspectRatio: TOC<SignatureOf<DisplayDefinitions, 'AspectRatio'>> = <template>
  <JoineryAspectRatio @ratio={{@props.ratio}} @name={{@id}} ...attributes>
    {{yield}}
  </JoineryAspectRatio>
</template>
