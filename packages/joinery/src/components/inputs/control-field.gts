import type { TOC } from '@ember/component/template-only'
import { concat, hash, uniqueId } from '@ember/helper'
import { Field, FieldDescription, FieldError, FieldLabel } from '@ember-joinery/ember'

/** What `ControlField` gives to the control in its block. */
export interface ControlAttributes {
  /** The `id` for the control. The label points at it. */
  id: string
  /** The value for `aria-describedby`, or `undefined`. */
  describedBy: string | undefined
  /** The `id` of the label. A control that is not a labelable element names itself with it. */
  labelId: string
  /** The value for `aria-invalid`, or `undefined`. */
  invalid: 'true' | undefined
}

interface ControlFieldSignature {
  Element: HTMLElement
  Args: {
    /** The id of the spec element. It is the `@name` of the Joinery `Field`. */
    id: string
    label: string
    hideLabel?: boolean | undefined
    description?: string | undefined
    error?: string | undefined
    disabled?: boolean | undefined
    orientation?: 'vertical' | 'horizontal' | undefined
  }
  Blocks: { default: [control: ControlAttributes] }
}

const describedBy = (id: string, description?: string, error?: string): string | undefined =>
  [description ? `${id}-description` : '', error ? `${id}-error` : ''].filter(Boolean).join(' ') ||
  undefined

const errors = (message: string) => [{ message }]

/**
 * The label, the description and the error of one control, on the `Field` of Joinery. Each
 * input of the catalog uses it, so each control has an accessible name.
 */
export const ControlField: TOC<ControlFieldSignature> = <template>
  {{#let (uniqueId) as |id|}}
    <Field
      @name={{@id}}
      @invalid={{if @error true}}
      @disabled={{@disabled}}
      @orientation={{@orientation}}
      ...attributes
    >
      {{#if @hideLabel}}
        {{yield
          (hash id=id labelId=(concat id "-label") describedBy=(describedBy id @description @error) invalid=(if @error "true"))
        }}
        <FieldLabel for={{id}} id={{concat id "-label"}} class="mq-visually-hidden">{{@label}}</FieldLabel>
      {{else if (isHorizontal @orientation)}}
        {{yield
          (hash id=id labelId=(concat id "-label") describedBy=(describedBy id @description @error) invalid=(if @error "true"))
        }}
        <FieldLabel for={{id}} id={{concat id "-label"}}>{{@label}}</FieldLabel>
      {{else}}
        <FieldLabel for={{id}} id={{concat id "-label"}}>{{@label}}</FieldLabel>
        {{yield
          (hash id=id labelId=(concat id "-label") describedBy=(describedBy id @description @error) invalid=(if @error "true"))
        }}
      {{/if}}
      {{#if @description}}
        <FieldDescription id={{concat id "-description"}}>{{@description}}</FieldDescription>
      {{/if}}
      {{#if @error}}
        <FieldError id={{concat id "-error"}} @errors={{errors @error}} />
      {{/if}}
    </Field>
  {{/let}}
</template>

function isHorizontal(orientation: string | undefined): boolean {
  return orientation === 'horizontal'
}
