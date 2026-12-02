import Component from '@glimmer/component'
import { cached, tracked } from '@glimmer/tracking'
import { Form as FormwrightForm, type FormSignature } from '@ember-formwright/ember'
import {
  asButton,
  Field,
  FieldDescription,
  FieldGroup,
  FieldLegend,
  FieldSet,
} from '@ember-joinery/ember'
import { compileJsonSchema, type StandardSchema } from '@ember-marquetry/core'
import type { MarquetryComponentSignature } from '@ember-marquetry/ember'
import type { FormProps } from '../catalog.ts'
import { ContextKey, Provide } from '../context.gts'
import { WorkingCopy } from '../copy.ts'
import { combineValidators, rulesSchema, type RuledField } from '../validation.ts'

type Model = Record<string, unknown>

/** What `<Form>` yields: Formwright's form parts. */
export type FormParts = FormSignature<Model>['Blocks']['default'][0]

/** What a `Field` gets from the nearest `Form`. */
export interface FormContext {
  parts: FormParts
  /** The fields that have rules. The validator reads them on each validation. */
  fields: Set<RuledField>
}

export const FORM = new ContextKey<FormContext>('marquetry-form')

/**
 * Formwright's `<Form>` on a copy of the bound `model`. A valid submit writes the copy to the
 * state, then starts `submit`. The copy follows the state while the user has no edits.
 */
export class Form extends Component<MarquetryComponentSignature<FormProps>> {
  readonly fields = new Set<RuledField>()
  readonly copy = new WorkingCopy()
  // A reset makes a new copy: this tells the readers of `model`.
  @tracked resets = 0

  /** The working copy. A new model from the spec or the state replaces it, if no edits. */
  get model(): Model {
    void this.resets
    return this.copy.of(this.args.props.model)
  }

  get name(): string {
    return this.args.props.name ?? this.args.id
  }

  get layout(): string {
    const { layout } = this.args.props
    return layout ? `joinery-${layout}` : 'joinery'
  }

  /** The validator of the `schema` prop. Keywords that it does not check go to `@onError`. */
  @cached
  get schema(): StandardSchema | undefined {
    const { schema } = this.args.props
    if (!schema) return undefined
    const { validator, issues } = compileJsonSchema(schema)
    if (issues.length > 0) {
      this.args.report(
        // The renderer reports each message one time, so the message names each issue.
        `The form "${this.args.id}" does not check this part of the schema: ${issues.join('; ')}`,
        issues.map(message => ({ code: 'invalid-props', path: ['schema'], message })),
      )
    }
    return validator
  }

  /** Glimmer reads `@validator` late, so the template reads this to report the schema at once. */
  get checkSchema(): string {
    void this.schema
    return ''
  }

  /** The rules of the fields. The fields register while they render, so it reads them late. */
  readonly rules: StandardSchema = {
    '~standard': {
      version: 1,
      vendor: 'marquetry-formwright',
      validate: value =>
        compileJsonSchema(rulesSchema([...this.fields])).validator['~standard'].validate(value),
    },
  }

  /** The three sources in order: the validator of the app, the schema, the field rules. */
  @cached
  get validator(): StandardSchema {
    return combineValidators([this.args.props.validator, this.schema, this.rules])
  }

  contextFor = (parts: FormParts): FormContext => ({ parts, fields: this.fields })

  changed = () => {
    this.copy.edited = true
  }

  submit = async (copy: Model): Promise<void> => {
    const value = structuredClone(copy)
    this.copy.edited = false
    this.args.update('model', value)
    await this.args.emit('submit', value)
  }

  didReset = () => {
    this.copy.reset()
    this.resets++
    void this.args.emit('reset')
  }

  invalid = () => void this.args.emit('invalid')

  <template>
    <FormwrightForm
      @model={{this.model}}
      @name={{this.name}}
      @validator={{this.validator}}
      @layout={{this.layout}}
      @disabled={{@props.disabled}}
      @onSubmit={{this.submit}}
      @onChange={{this.changed}}
      @didReset={{this.didReset}}
      @didNotSubmit={{this.invalid}}
      ...attributes
      as |f|
    >
      {{this.checkSchema}}
      <FieldSet>
        {{#if @props.title}}<FieldLegend>{{@props.title}}</FieldLegend>{{/if}}
        {{#if @props.description}}
          <FieldDescription>{{@props.description}}</FieldDescription>
        {{/if}}
        <FieldGroup>
          <Provide @key={{FORM}} @value={{this.contextFor f}}>{{yield}}</Provide>
          <f.Errors />
          <Field @orientation="horizontal">
            <f.Submit {{asButton}}>{{@props.submitLabel}}</f.Submit>
            {{#if @props.resetLabel}}
              <f.Reset {{asButton variant="outline"}}>{{@props.resetLabel}}</f.Reset>
            {{/if}}
          </Field>
        </FieldGroup>
      </FieldSet>
    </FormwrightForm>
  </template>
}
