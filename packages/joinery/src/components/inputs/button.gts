import type { TOC } from '@ember/component/template-only'
import { fn } from '@ember/helper'
import { on } from '@ember/modifier'
import { Button as JoineryButton, Icon } from '@ember-joinery/ember'
import type { InputsDefinitions } from '../../catalog/inputs.ts'
import { Lookup } from '../../context.gts'
import { send } from '../../helpers.ts'
import { resolveIcon } from '../../icons.ts'
import type { SignatureOf } from '../../types.ts'
import { noTrigger, TRIGGER } from '../trigger.gts'

const isIconSize = (size: string | undefined): boolean => size?.startsWith('icon') ?? false
const isEnd = (position: string | undefined): boolean => position === 'end'

export const Button: TOC<SignatureOf<InputsDefinitions, 'Button'>> = <template>
  <Lookup @key={{TRIGGER}} as |trigger|>
    {{#let (resolveIcon @props.icon) (isIconSize @props.size) as |icon iconOnly|}}
      <JoineryButton
        type="button"
        @variant={{@props.variant}}
        @size={{@props.size}}
        @name={{@id}}
        disabled={{@props.disabled}}
        aria-label={{if iconOnly @props.label}}
        {{on "click" (fn send @emit "press")}}
        {{(if trigger trigger noTrigger)}}
        ...attributes
      >
        {{#if icon}}{{#unless (isEnd @props.iconPosition)}}<Icon @icon={{icon}} />{{/unless}}{{/if}}
        {{#unless iconOnly}}{{@props.label}}{{/unless}}
        {{#if icon}}{{#if (isEnd @props.iconPosition)}}<Icon @icon={{icon}} />{{/if}}{{/if}}
      </JoineryButton>
    {{/let}}
  </Lookup>
</template>
