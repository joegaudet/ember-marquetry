import type { TOC } from '@ember/component/template-only'
import { Skeleton as JoinerySkeleton } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'
import { cssVars } from '../../vars.ts'

function size(width?: number, height?: number): Record<string, string> {
  const vars: Record<string, string> = {}
  if (width !== undefined) vars['--mq-skeleton-width'] = `${width}px`
  if (height !== undefined) vars['--mq-skeleton-height'] = `${height}px`
  return vars
}

export const Skeleton: TOC<SignatureOf<DisplayDefinitions, 'Skeleton'>> = <template>
  <JoinerySkeleton
    @name={{@id}}
    class="mq-skeleton"
    data-shape={{@props.shape}}
    {{cssVars (size @props.width @props.height)}}
    ...attributes
  />
</template>
