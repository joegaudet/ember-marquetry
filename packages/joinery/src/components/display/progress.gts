import type { TOC } from '@ember/component/template-only'
import { Progress as JoineryProgress } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

export const Progress: TOC<SignatureOf<DisplayDefinitions, 'Progress'>> = <template>
  <JoineryProgress
    @value={{@props.value}}
    @max={{@props.max}}
    @name={{@id}}
    aria-label={{@props.label}}
    ...attributes
  />
</template>
