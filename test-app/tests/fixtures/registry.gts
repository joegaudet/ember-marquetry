import Component from '@glimmer/component'
import { fn } from '@ember/helper'
import { on } from '@ember/modifier'
import type { TOC } from '@ember/component/template-only'
import type { PropsOf } from '@ember-marquetry/core'
import { defineRegistry, type MarquetryComponentSignature } from '@ember-marquetry/ember'
import { catalog, type TestCatalog } from './catalog'

type Signature<Name extends keyof TestCatalog['components']> = MarquetryComponentSignature<
  PropsOf<TestCatalog, Name>
>

/** Each `@props` object that a `Text` component got, in order. A test reads the identities. */
export const seenTextProps: object[] = []

class Text extends Component<Signature<'Text'>> {
  get text() {
    seenTextProps.push(this.args.props)
    return this.args.props.text
  }

  <template>
    <span data-size={{@props.size}} ...attributes>{{this.text}}</span>
  </template>
}

const Stack: TOC<Signature<'Stack'>> = <template>
  <div ...attributes>{{yield}}</div>
</template>

const Page: TOC<Signature<'Page'>> = <template>
  <section aria-label={{@props.title}} ...attributes>
    <div data-header><@slots.header /></div>
    <div data-body>{{yield}}</div>
    <div data-footer><@slots.footer /></div>
  </section>
</template>

const Button: TOC<Signature<'Button'>> = <template>
  <button type="button" {{on "click" (fn @emit "press" "pressed")}} ...attributes>
    {{@props.label}}
  </button>
</template>

class TextInput extends Component<Signature<'TextInput'>> {
  change = (event: Event) => {
    this.args.update('value', (event.target as HTMLInputElement).value)
    void this.args.emit('change')
  }

  <template>
    <label ...attributes>
      {{@props.label}}
      <input value={{@props.value}} {{on "input" this.change}} />
    </label>
  </template>
}

/** The registry has no `Chart`, so a test can show the fallback for a missing component. */
export const registry = defineRegistry(
  catalog.pick(['Text', 'Stack', 'Page', 'Button', 'TextInput']),
  { Text, Stack, Page, Button, TextInput },
)
