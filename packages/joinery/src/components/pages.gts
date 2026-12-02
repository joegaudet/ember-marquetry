import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import type { TOC } from '@ember/component/template-only'
import { translate } from '@ember-marquetry/ember'
import { Button } from '@ember-joinery/ember'
import { modifier } from 'ember-modifier'
import type { LayoutDefinitions } from '../catalog/layout.ts'
import { Consume, ContextKey, indexOf, Provide } from '../context.gts'
import { filled } from '../helpers.ts'
import { messages } from '../messages.ts'
import type { SignatureOf } from '../types.ts'

type Signature<Name extends keyof LayoutDefinitions> = SignatureOf<LayoutDefinitions, Name>

const or = <T,>(value: T | undefined, fallback: T): T => value ?? fallback

interface HeaderSignature {
  Args: { title: string; description: string | undefined; level: number | undefined }
  Blocks: { before: []; default: [] }
}

const PageHeader: TOC<HeaderSignature> = <template>
  <header class="mq-page-header" data-mq-part="header">
    {{yield to="before"}}
    <div class="mq-page-heading">
      <div class="mq-page-title" role="heading" aria-level={{or @level 1}} data-mq-part="title">
        {{@title}}
      </div>
      {{#if @description}}
        <p class="mq-page-description" data-mq-part="description">{{@description}}</p>
      {{/if}}
    </div>
    {{yield}}
  </header>
</template>

export const DashboardPage: TOC<Signature<'DashboardPage'>> = <template>
  <div class="mq-page mq-dashboard-page" ...attributes>
    <PageHeader
      @title={{@props.title}}
      @description={{@props.description}}
      @level={{@props.headingLevel}}
    >
      {{#if (filled @element "actions")}}
        <div class="mq-page-actions" data-mq-part="actions"><@slots.actions /></div>
      {{/if}}
    </PageHeader>
    {{#if (filled @element "metrics")}}
      <div class="mq-page-metrics" data-mq-part="metrics"><@slots.metrics /></div>
    {{/if}}
    <div class="mq-page-body" data-aside={{if (filled @element "aside") "true"}}>
      <div class="mq-page-main" data-mq-part="main">{{yield}}</div>
      {{#if (filled @element "aside")}}
        <div class="mq-page-aside" data-mq-part="aside"><@slots.aside /></div>
      {{/if}}
    </div>
  </div>
</template>

export const DetailPage: TOC<Signature<'DetailPage'>> = <template>
  <div class="mq-page mq-detail-page" ...attributes>
    <PageHeader
      @title={{@props.title}}
      @description={{@props.description}}
      @level={{@props.headingLevel}}
    >
      <:before>
        {{#if (filled @element "breadcrumb")}}
          <div class="mq-page-breadcrumb" data-mq-part="breadcrumb"><@slots.breadcrumb /></div>
        {{/if}}
      </:before>
      <:default>
        {{#if (filled @element "actions")}}
          <div class="mq-page-actions" data-mq-part="actions"><@slots.actions /></div>
        {{/if}}
      </:default>
    </PageHeader>
    <div class="mq-page-body" data-aside={{if (filled @element "aside") "true"}}>
      <div class="mq-page-main" data-mq-part="main">{{yield}}</div>
      {{#if (filled @element "aside")}}
        <div class="mq-page-aside" data-mq-part="aside"><@slots.aside /></div>
      {{/if}}
    </div>
  </div>
</template>

interface WizardContext {
  ids: readonly string[] | undefined
  step: number
  /** The list of steps. A step renders its name in it. */
  list: HTMLElement | undefined
}

const WIZARD = new ContextKey<WizardContext>('WizardPage')

export class WizardPage extends Component<Signature<'WizardPage'>> {
  // The step when the spec does not bind `step`.
  @tracked own: number | undefined
  @tracked list: HTMLElement | undefined

  capture = modifier((element: HTMLElement) => {
    this.list = element
  })

  get count(): number {
    return this.args.element.children?.length ?? 0
  }

  get step(): number {
    const bound = Object.hasOwn(this.args.bindings, 'step')
    const step = (bound ? undefined : this.own) ?? this.args.props.step ?? 0
    return Math.min(Math.max(step, 0), Math.max(this.count - 1, 0))
  }

  get isFirst(): boolean {
    return this.step === 0
  }

  get isLast(): boolean {
    return this.step >= this.count - 1
  }

  get context(): WizardContext {
    return { ids: this.args.element.children, step: this.step, list: this.list }
  }

  go(step: number): void {
    this.own = step
    this.args.update('step', step)
    void this.args.emit('stepChange', step)
  }

  back = () => this.go(this.step - 1)
  next = () => this.go(this.step + 1)
  finish = () => void this.args.emit('finish', this.step)

  label = (name: keyof typeof messages) => translate(this, messages[name])

  <template>
    <div class="mq-page mq-wizard-page" ...attributes>
      <PageHeader
        @title={{@props.title}}
        @description={{@props.description}}
        @level={{@props.headingLevel}}
      />
      <ol
        class="mq-wizard-steps"
        aria-label={{this.label "wizardSteps"}}
        data-mq-part="steps"
        {{this.capture}}
      ></ol>
      <div class="mq-page-main" data-mq-part="main">
        <Provide @key={{WIZARD}} @value={{this.context}}>{{yield}}</Provide>
      </div>
      <footer class="mq-wizard-footer" data-mq-part="footer">
        <Button
          type="button"
          @variant="outline"
          @name="{{@id}}-back"
          disabled={{this.isFirst}}
          data-mq-part="back"
          {{on "click" this.back}}
        >{{this.label "wizardBack"}}</Button>
        <@slots.actions />
        {{#if this.isLast}}
          <Button type="button" @name="{{@id}}-finish" data-mq-part="finish" {{on "click" this.finish}}>
            {{this.label "wizardFinish"}}
          </Button>
        {{else}}
          <Button type="button" @name="{{@id}}-next" data-mq-part="next" {{on "click" this.next}}>
            {{this.label "wizardNext"}}
          </Button>
        {{/if}}
      </footer>
    </div>
  </template>
}

const isCurrent = (wizard: WizardContext, id: string) => indexOf(wizard.ids, id) === wizard.step

export const WizardStep: TOC<Signature<'WizardStep'>> = <template>
  <Consume @key={{WIZARD}} as |wizard|>
    {{#if wizard.list}}
      {{#in-element wizard.list insertBefore=null}}
        <li
          class="mq-wizard-step-name"
          aria-current={{if (isCurrent wizard @id) "step"}}
          data-mq-part="step"
        >{{@props.label}}</li>
      {{/in-element}}
    {{/if}}
    {{#if (isCurrent wizard @id)}}
      <div class="mq-wizard-step" ...attributes>{{yield}}</div>
    {{/if}}
  </Consume>
</template>
