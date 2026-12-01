import type { TOC } from '@ember/component/template-only'
import { ButtonGroup as JoineryButtonGroup } from '@ember-joinery/ember'
import type { InputsDefinitions } from '../../catalog/inputs.ts'
import type { SignatureOf } from '../../types.ts'

export const ButtonGroup: TOC<SignatureOf<InputsDefinitions, 'ButtonGroup'>> = <template>
  <JoineryButtonGroup
    @orientation={{@props.orientation}}
    @name={{@id}}
    aria-label={{@props.label}}
    ...attributes
  >
    {{yield}}
  </JoineryButtonGroup>
</template>
