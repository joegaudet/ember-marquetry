import type { TOC } from '@ember/component/template-only'
import { ScrollArea as JoineryScrollArea } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'
import { cssVars } from '../../vars.ts'

const height = (pixels: number): Record<string, string> => ({
  '--mq-scroll-area-height': `${pixels}px`,
})

export const ScrollArea: TOC<SignatureOf<DisplayDefinitions, 'ScrollArea'>> = <template>
  <JoineryScrollArea
    @name={{@id}}
    class="mq-scroll-area"
    {{cssVars (height @props.height)}}
    ...attributes
  >
    {{yield}}
  </JoineryScrollArea>
</template>
