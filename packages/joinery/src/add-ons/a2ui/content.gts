import type { TOC } from '@ember/component/template-only'
import { Icon as JoineryIcon } from '@ember-joinery/ember'
import { Separator } from '../../components/display/separator.gts'
import type { SignatureOf } from '../../types.ts'
import type { A2uiDefinitions } from './catalog.ts'
import { a2uiIcon } from './icons.ts'
import { grow, separatorProps } from './props.ts'

type Signature<Name extends keyof A2uiDefinitions> = SignatureOf<A2uiDefinitions, Name>

/** The heading level of an h1 to h5 variant, or `undefined` for text. */
const headingLevel = (variant: string | undefined): string | undefined =>
  variant?.match(/^h([1-5])$/)?.[1]

const or = <T,>(...values: (T | undefined)[]): T | undefined =>
  values.find(value => value !== undefined)

// The text shows as plain text. A2UI permits this when a renderer does not parse markdown.
export const Text: TOC<Signature<'Text'>> = <template>
  {{#let (headingLevel @props.variant) as |level|}}
    {{#if level}}
      <div
        class="mq-heading"
        role="heading"
        aria-level={{level}}
        data-level={{level}}
        {{grow @props.weight}}
        ...attributes
      >{{@props.text}}</div>
    {{else}}
      <p
        class="mq-text"
        data-variant={{or @props.variant "body"}}
        {{grow @props.weight}}
        ...attributes
      >{{@props.text}}</p>
    {{/if}}
  {{/let}}
</template>

export const Image: TOC<Signature<'Image'>> = <template>
  <img
    class="mq-image mq-a2ui-image"
    src={{@props.url}}
    alt={{or @props.description @props.accessibility.label ""}}
    data-fit={{@props.fit}}
    data-variant={{or @props.variant "mediumFeature"}}
    {{grow @props.weight}}
    ...attributes
  />
</template>

export const Icon: TOC<Signature<'Icon'>> = <template>
  {{#let (a2uiIcon @props.name) as |icon|}}
    {{#if icon}}
      <JoineryIcon
        @icon={{icon}}
        @size={{24}}
        @label={{@props.accessibility.label}}
        @name={{@id}}
        {{grow @props.weight}}
        ...attributes
      />
    {{/if}}
  {{/let}}
</template>

export const Video: TOC<Signature<'Video'>> = <template>
  <figure
    class="mq-a2ui-media"
    aria-label={{@props.accessibility.label}}
    {{grow @props.weight}}
    ...attributes
  >
    <video src={{@props.url}} controls></video>
  </figure>
</template>

export const AudioPlayer: TOC<Signature<'AudioPlayer'>> = <template>
  <figure
    class="mq-a2ui-media"
    aria-label={{@props.accessibility.label}}
    {{grow @props.weight}}
    ...attributes
  >
    <audio src={{@props.url}} controls></audio>
    {{#if @props.description}}<figcaption>{{@props.description}}</figcaption>{{/if}}
  </figure>
</template>

export const Divider: TOC<Signature<'Divider'>> = <template>
  <Separator
    @props={{separatorProps @props}}
    @id={{@id}}
    @element={{@element}}
    @emit={{@emit}}
    @update={{@update}}
    @bindings={{@bindings}}
    @slots={{@slots}}
    @child={{@child}}
    @report={{@report}}
    {{grow @props.weight}}
    ...attributes
  />
</template>
