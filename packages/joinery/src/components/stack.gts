import Component from '@glimmer/component'
import type { LayoutDefinitions } from '../catalog/layout.ts'
import { responsiveVars } from '../responsive.ts'
import type { SignatureOf } from '../types.ts'
import { cssVars } from '../vars.ts'

type Signature<Name extends keyof LayoutDefinitions> = SignatureOf<LayoutDefinitions, Name>

/** A gap in units of 0.25rem, as CSS. */
export const space = (units: number): string => `${units * 0.25}rem`

const ALIGN = { start: 'flex-start', end: 'flex-end' } as const
const JUSTIFY = {
  start: 'flex-start',
  end: 'flex-end',
  between: 'space-between',
  around: 'space-around',
  evenly: 'space-evenly',
} as const
const flex = (map: Record<string, string>) => (value: string) => map[value] ?? value

export class Stack extends Component<Signature<'Stack'>> {
  get vars(): Record<string, string> {
    const { direction, gap, align, justify, wrap } = this.args.props
    return {
      ...responsiveVars('direction', direction, 'column', value => value),
      ...responsiveVars('gap', gap, 4, space),
      ...responsiveVars('align', align, 'stretch', flex(ALIGN)),
      ...responsiveVars('justify', justify, 'start', flex(JUSTIFY)),
      ...responsiveVars('wrap', wrap, false, value => (value ? 'wrap' : 'nowrap')),
    }
  }

  <template>
    <div class="mq-stack" {{cssVars this.vars}} ...attributes>{{yield}}</div>
  </template>
}

export class Grid extends Component<Signature<'Grid'>> {
  get vars(): Record<string, string> {
    const { columns, gap } = this.args.props
    return {
      ...responsiveVars('columns', columns, 1, String),
      ...responsiveVars('gap', gap, 4, space),
    }
  }

  <template>
    <div class="mq-grid" {{cssVars this.vars}} ...attributes>{{yield}}</div>
  </template>
}
