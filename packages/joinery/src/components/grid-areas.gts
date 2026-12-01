import Component from '@glimmer/component'
import type { TOC } from '@ember/component/template-only'
import type { LayoutDefinitions } from '../catalog/layout.ts'
import { Consume, ContextKey, Provide } from '../context.gts'
import { BREAKPOINTS, cascade, responsiveVars, type Breakpoint } from '../responsive.ts'
import { areaNames, areasToCss, parseTrack } from '../tracks.ts'
import type { SignatureOf } from '../types.ts'
import { cssVars } from '../vars.ts'
import { space } from './stack.gts'

type Signature<Name extends keyof LayoutDefinitions> = SignatureOf<LayoutDefinitions, Name>

/** The area names of each breakpoint. */
type AreasByBreakpoint = Record<Breakpoint, Set<string>>

const AREAS = new ContextKey<AreasByBreakpoint>('GridAreas')

/** The CSS for a list of tracks. The schema parsed each track before. */
const tracksToCss = (tracks: readonly string[] | undefined): string =>
  tracks ? tracks.map(track => parseTrack(track) ?? 'auto').join(' ') : 'none'

export class GridAreas extends Component<Signature<'GridAreas'>> {
  get names(): AreasByBreakpoint {
    const rows = cascade<readonly (readonly string[])[]>(this.args.props.areas, [])
    return Object.fromEntries(
      BREAKPOINTS.map(breakpoint => [breakpoint, areaNames(rows[breakpoint])]),
    ) as AreasByBreakpoint
  }

  get vars(): Record<string, string> {
    const { areas, columns, rows, gap } = this.args.props
    return {
      ...responsiveVars<readonly (readonly string[])[]>('areas', areas, [], areasToCss),
      ...responsiveVars<readonly string[] | undefined>('columns', columns, undefined, tracksToCss),
      ...responsiveVars<readonly string[] | undefined>('rows', rows, undefined, tracksToCss),
      ...responsiveVars('gap', gap, 4, space),
    }
  }

  <template>
    <div class="mq-grid-areas" {{cssVars this.vars}} ...attributes>
      <Provide @key={{AREAS}} @value={{this.names}}>{{yield}}</Provide>
    </div>
  </template>
}

/** True when one breakpoint or more has the area. */
const isKnown = (names: AreasByBreakpoint, area: string): boolean =>
  BREAKPOINTS.some(breakpoint => names[breakpoint].has(area))

/** `grid-area` and the display for each breakpoint: the area shows only where the grid has it. */
function areaVars(names: AreasByBreakpoint, area: string): Record<string, string> {
  const vars: Record<string, string> = { '--mq-area': area }
  for (const breakpoint of BREAKPOINTS) {
    vars[`--mq-area-display-${breakpoint}`] = names[breakpoint].has(area) ? 'block' : 'none'
  }
  return vars
}

export const GridArea: TOC<Signature<'GridArea'>> = <template>
  <Consume @key={{AREAS}} as |names|>
    {{#if (isKnown names @props.area)}}
      <div
        class="mq-grid-area"
        data-area={{@props.area}}
        {{cssVars (areaVars names @props.area)}}
        ...attributes
      >{{yield}}</div>
    {{/if}}
  </Consume>
</template>
