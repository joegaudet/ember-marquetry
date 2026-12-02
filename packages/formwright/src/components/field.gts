import Component from '@glimmer/component'
import type Owner from '@ember/owner'
import type { TOC } from '@ember/component/template-only'
import { FieldGroup, FieldLegend, FieldSet } from '@ember-joinery/ember'
import type { PropsOf } from '@ember-marquetry/core'
import type { MarquetryComponentSignature } from '@ember-marquetry/ember'
import type { FormwrightCatalog } from '../catalog.ts'
import { Consume } from '../context.gts'
import type { RuledField } from '../validation.ts'
import { FORM, type FormContext } from './form.gts'

type FieldProps = PropsOf<FormwrightCatalog, 'Field'>

interface ControlSignature {
  Args: { form: FormContext; props: FieldProps }
  Element: HTMLDivElement
}

/** Renders `<f.Field>` of the form, and gives its rules to the validator of the form. */
class FieldControl extends Component<ControlSignature> implements RuledField {
  constructor(owner: Owner, args: ControlSignature['Args']) {
    super(owner, args)
    args.form.fields.add(this)
  }

  get path(): string {
    return this.args.props.for
  }

  get rules(): FieldProps {
    return this.args.props
  }

  override willDestroy(): void {
    super.willDestroy()
    this.args.form.fields.delete(this)
  }

  <template>
    <@form.parts.Field
      @for={{@props.for}}
      @label={{@props.label}}
      @hint={{@props.hint}}
      @placeholder={{@props.placeholder}}
      @control={{@props.control}}
      @options={{@props.options}}
      @storeKey={{if @props.options true}}
      @required={{@props.required}}
      @min={{@props.min}}
      @max={{@props.max}}
      @step={{@props.step}}
      @maxLength={{@props.maxLength}}
      @disabled={{@props.disabled}}
      @readonly={{@props.readonly}}
      ...attributes
    />
  </template>
}

/** One labelled control of the nearest `Form`. Outside a form, it reports to `@onError`. */
export class FormField extends Component<MarquetryComponentSignature<FieldProps>> {
  outside = (): string => {
    this.args.report(`The field "${this.args.id}" is not in a Form`)
    return ''
  }

  <template>
    <Consume @key={{FORM}}>
      <:default as |form|><FieldControl @form={{form}} @props={{@props}} ...attributes /></:default>
      <:else>{{(this.outside)}}</:else>
    </Consume>
  </template>
}

/** A group of fields under a legend. It only groups them: each path starts at the model. */
export const Fieldset: TOC<MarquetryComponentSignature<PropsOf<FormwrightCatalog, 'Fieldset'>>> =
  <template>
    <FieldSet ...attributes>
      <FieldLegend>{{@props.legend}}</FieldLegend>
      <FieldGroup>{{yield}}</FieldGroup>
    </FieldSet>
  </template>
