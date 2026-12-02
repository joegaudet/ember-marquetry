import type { TOC } from '@ember/component/template-only'
import {
  Attachment as JoineryAttachment,
  Bubble as JoineryBubble,
  Icon,
  Marker as JoineryMarker,
  Message as JoineryMessage,
  Spinner,
  Trace as JoineryTrace,
  TraceLine,
} from '@ember-joinery/ember'
import type { ChatDefinitions } from '../../catalog/chat.ts'
import { filled } from '../../helpers.ts'
import { resolveIcon } from '../../icons.ts'
import type { SignatureOf } from '../../types.ts'

type Signature<Name extends keyof ChatDefinitions> = SignatureOf<ChatDefinitions, Name>

export const Message: TOC<Signature<'Message'>> = <template>
  <JoineryMessage @name={{@id}} @align={{@props.align}} ...attributes as |message|>
    {{#if (filled @element "avatar")}}
      <message.Avatar><@slots.avatar /></message.Avatar>
    {{/if}}
    <message.Content>
      {{#if @props.author}}<message.Header>{{@props.author}}</message.Header>{{/if}}
      {{yield}}
      {{#if @props.footer}}<message.Footer>{{@props.footer}}</message.Footer>{{/if}}
    </message.Content>
  </JoineryMessage>
</template>

export const Bubble: TOC<Signature<'Bubble'>> = <template>
  <JoineryBubble
    @name={{@id}}
    @variant={{@props.variant}}
    @align={{@props.align}}
    ...attributes
    as |bubble|
  >
    <bubble.Content>{{@props.text}}</bubble.Content>
  </JoineryBubble>
</template>

const roleOf = (status: boolean | undefined): string | undefined => (status ? 'status' : undefined)

export const Marker: TOC<Signature<'Marker'>> = <template>
  <JoineryMarker
    @name={{@id}}
    @variant={{@props.variant}}
    role={{roleOf @props.status}}
    ...attributes
    as |marker|
  >
    {{#let (resolveIcon @props.icon) as |icon|}}
      {{#if icon}}
        <marker.Icon><Icon @icon={{icon}} /></marker.Icon>
      {{else if @props.status}}
        <marker.Icon><Spinner /></marker.Icon>
      {{/if}}
    {{/let}}
    <marker.Content>{{@props.text}}</marker.Content>
  </JoineryMarker>
</template>

export const Trace: TOC<Signature<'Trace'>> = <template>
  <JoineryTrace @name={{@id}} ...attributes>
    {{#each @props.lines as |line|}}
      <TraceLine @status={{line.status}} as |parts|>
        {{#let (resolveIcon line.icon) as |icon|}}
          {{#if icon}}<parts.Icon><Icon @icon={{icon}} /></parts.Icon>{{/if}}
        {{/let}}
        <parts.Title>{{line.title}}</parts.Title>
        {{#if line.description}}<parts.Description>{{line.description}}</parts.Description>{{/if}}
      </TraceLine>
    {{/each}}
  </JoineryTrace>
</template>

const isBusy = (state: string | undefined): boolean =>
  state === 'uploading' || state === 'processing'
const or = (value: string | undefined, fallback: string): string => value ?? fallback

/** The `image` and `href` props passed the URL check of the catalog schema. */
export const Attachment: TOC<Signature<'Attachment'>> = <template>
  <JoineryAttachment
    @name={{@id}}
    @state={{@props.state}}
    @size={{@props.size}}
    @orientation={{@props.orientation}}
    ...attributes
    as |attachment|
  >
    {{#if @props.image}}
      <attachment.Media @variant="image"><img src={{@props.image}} alt={{or @props.alt ""}} /></attachment.Media>
    {{else if (isBusy @props.state)}}
      <attachment.Media><Spinner /></attachment.Media>
    {{else}}
      {{#let (resolveIcon (or @props.icon "file")) as |icon|}}
        {{#if icon}}<attachment.Media><Icon @icon={{icon}} /></attachment.Media>{{/if}}
      {{/let}}
    {{/if}}
    <attachment.Content>
      <attachment.Title>{{@props.title}}</attachment.Title>
      {{#if @props.description}}
        <attachment.Description>{{@props.description}}</attachment.Description>
      {{/if}}
    </attachment.Content>
    {{#if @props.href}}
      <attachment.Trigger @as="a" href={{@props.href}} aria-label={{@props.title}} />
    {{/if}}
    {{#if (filled @element "actions")}}
      <attachment.Actions><@slots.actions /></attachment.Actions>
    {{/if}}
  </JoineryAttachment>
</template>
