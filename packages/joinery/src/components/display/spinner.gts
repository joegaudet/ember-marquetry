import type { TOC } from '@ember/component/template-only'
import { Spinner as JoinerySpinner } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

export const Spinner: TOC<SignatureOf<DisplayDefinitions, 'Spinner'>> = <template>
  <JoinerySpinner @label={{@props.label}} @name={{@id}} ...attributes />
</template>
