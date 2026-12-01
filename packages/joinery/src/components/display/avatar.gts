import type { TOC } from '@ember/component/template-only'
import { Avatar as JoineryAvatar } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

// The fallback has the role `img` and the name, so a screen reader reads the name, not the
// initials.
export const Avatar: TOC<SignatureOf<DisplayDefinitions, 'Avatar'>> = <template>
  <JoineryAvatar @src={{@props.src}} @size={{@props.size}} @name={{@id}} ...attributes as |avatar|>
    {{#if @props.src}}<avatar.Image @src={{@props.src}} alt={{@props.alt}} />{{/if}}
    <avatar.Fallback role="img" aria-label={{@props.alt}}>{{@props.fallback}}</avatar.Fallback>
  </JoineryAvatar>
</template>
