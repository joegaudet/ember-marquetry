import type { TOC } from '@ember/component/template-only'
import { Icon as JoineryIcon } from '@ember-joinery/ember'
import type { LayoutDefinitions } from '../catalog/layout.ts'
import { resolveIcon } from '../icons.ts'
import type { SignatureOf } from '../types.ts'

type Signature<Name extends keyof LayoutDefinitions> = SignatureOf<LayoutDefinitions, Name>

const or = <T,>(value: T | undefined, fallback: T): T => value ?? fallback

export const Text: TOC<Signature<'Text'>> = <template>
  <p
    class="mq-text"
    data-variant={{or @props.variant "body"}}
    data-align={{@props.align}}
    ...attributes
  >{{@props.text}}</p>
</template>

export const Heading: TOC<Signature<'Heading'>> = <template>
  {{#let (or @props.level 2) as |level|}}
    <div class="mq-heading" role="heading" aria-level={{level}} data-level={{level}} ...attributes>
      {{@props.text}}
    </div>
  {{/let}}
</template>

export const Link: TOC<Signature<'Link'>> = <template>
  <a
    class="mq-link"
    href={{@props.href}}
    target={{if @props.external "_blank"}}
    rel={{if @props.external "noopener noreferrer"}}
    ...attributes
  >{{@props.text}}</a>
</template>

export const Image: TOC<Signature<'Image'>> = <template>
  <img
    class="mq-image"
    src={{@props.src}}
    alt={{@props.alt}}
    data-fit={{@props.fit}}
    data-rounded={{if @props.rounded "true"}}
    ...attributes
  />
</template>

export const Icon: TOC<Signature<'Icon'>> = <template>
  {{#let (resolveIcon @props.name) as |icon|}}
    {{#if icon}}
      <JoineryIcon
        @icon={{icon}}
        @size={{@props.size}}
        @label={{@props.label}}
        @name={{@id}}
        ...attributes
      />
    {{/if}}
  {{/let}}
</template>
