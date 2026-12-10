import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { fn } from '@ember/helper'
import { on } from '@ember/modifier'
import { Badge, Button, Label, Spinner, Textarea } from '@ember-joinery/ember'
import { Generation, Render } from '@ember-marquetry/ember'
import { actions, catalog, registry } from 'ember-vite-basic/marquetry'
import { theme } from 'ember-vite-basic/theme'

// The Node example server: `pnpm --filter marquetry-example-server-node live`.
const ENDPOINT = 'http://127.0.0.1:8787/api/ui'

const THEMES = [
  { value: 'light', label: 'Light' },
  { value: 'dark', label: 'Dark' },
  { value: 'system', label: 'System' },
]

const pressed = (choice, value) => String(choice === value)

const EXAMPLES = [
  'A sales dashboard for last week, with four metrics and a table by day',
  'A sign-up form with name, email and plan, with validation',
  'A settings page with tabs for profile, notifications and billing',
  'An order list with a filter sidebar and a details panel',
]

/** Sends a prompt to the example server, and renders the spec that the model streams. */
class Live extends Component {
  generation = new Generation({ owner: this, catalog })
  @tracked prompt = ''
  @tracked lastPrompt = ''

  examples = EXAMPLES
  themes = THEMES
  theme = theme

  updatePrompt = value => {
    this.prompt = value
  }

  useExample = text => {
    this.prompt = text
  }

  submitOnShortcut = event => {
    if (event.key === 'Enter' && (event.metaKey || event.ctrlKey)) this.generate(event)
  }

  generate = event => {
    event.preventDefault()
    const prompt = this.prompt.trim()
    if (prompt === '' || this.generation.isStreaming) return
    this.lastPrompt = prompt
    this.generation.run(async signal => {
      const response = await fetch(ENDPOINT, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ prompt }),
        signal,
      })
      if (!response.ok) {
        throw new Error(`The server answered ${response.status}: ${await response.text()}`)
      }
      return response.body.pipeThrough(new TextDecoderStream())
    })
  }

  stop = () => this.generation.abort()

  get error() {
    const error = this.generation.error
    if (error === undefined) return undefined
    if (error instanceof TypeError) {
      return 'The server did not answer. Start it with: pnpm --filter marquetry-example-server-node live'
    }
    return String(error?.message ?? error)
  }

  get hasResult() {
    return typeof this.generation.spec.root === 'string'
  }

  get status() {
    if (this.generation.isStreaming) return { text: 'Streaming', variant: 'secondary' }
    if (this.error) return { text: 'Error', variant: 'destructive' }
    if (this.hasResult) return { text: 'Done', variant: 'outline' }
    return { text: 'Ready', variant: 'outline' }
  }

  <template>
    <main class="live">
      <header class="live-header">
        <div>
          <h1>Marquetry, live</h1>
          <p class="live-muted">
            Claude writes a spec in the Joinery catalog. The page renders each patch as it arrives.
          </p>
        </div>
        <div class="live-tools">
          <div class="live-theme" role="group" aria-label="Color theme">
            {{#each this.themes as |option|}}
              <Button
                type="button"
                @variant="ghost"
                @size="sm"
                class="live-theme-option"
                aria-pressed={{pressed this.theme.choice option.value}}
                data-test-theme={{option.value}}
                {{on "click" (fn this.theme.set option.value)}}
              >{{option.label}}</Button>
            {{/each}}
          </div>
          <Badge @variant={{this.status.variant}} data-test-status>{{this.status.text}}</Badge>
        </div>
      </header>

      <div class="live-body">
        <aside class="live-panel" aria-label="Prompt">
          <form class="live-form" {{on "submit" this.generate}}>
            <Label for="prompt">What do you want to see?</Label>
            <Textarea
              id="prompt"
              rows="5"
              placeholder="Describe a page, a form or a dashboard"
              data-test-prompt
              @value={{this.prompt}}
              @onValueChange={{this.updatePrompt}}
              {{on "keydown" this.submitOnShortcut}}
            />
            <p class="live-hint live-muted">Press Ctrl or Cmd and Enter to generate.</p>
            <div class="live-actions">
              <Button type="submit" disabled={{this.generation.isStreaming}} data-test-generate>
                Generate
              </Button>
              {{#if this.generation.isStreaming}}
                <Button type="button" @variant="outline" {{on "click" this.stop}}>Stop</Button>
              {{/if}}
            </div>
          </form>

          <section class="live-examples" aria-labelledby="examples-title">
            <h2 id="examples-title">Examples</h2>
            <ul>
              {{#each this.examples as |text index|}}
                <li>
                  <Button
                    type="button"
                    @variant="ghost"
                    class="live-example"
                    data-test-example={{index}}
                    {{on "click" (fn this.useExample text)}}
                  >{{text}}</Button>
                </li>
              {{/each}}
            </ul>
          </section>

          {{#if this.generation.patches.length}}
            <p class="live-muted" data-test-patches>
              {{this.generation.patches.length}}
              patches
            </p>
          {{/if}}
          {{#if this.error}}
            <p class="live-error" role="alert">{{this.error}}</p>
          {{/if}}
          {{#each this.generation.errors as |problem|}}
            <p class="live-error">Line {{problem.line}}: {{problem.message}}</p>
          {{/each}}
        </aside>

        <section class="live-canvas" aria-label="The generated interface" data-test-live>
          {{#if this.hasResult}}
            {{#if this.lastPrompt}}
              <p class="live-prompt">“{{this.lastPrompt}}”</p>
            {{/if}}
            <div class="live-surface">
              <Render
                @spec={{this.generation.spec}}
                @catalog={{catalog}}
                @registry={{registry}}
                @streaming={{this.generation.isStreaming}}
                @actions={{actions}}
              />
            </div>
          {{else if this.generation.isStreaming}}
            <div class="live-empty"><Spinner /> Waiting for the first patch…</div>
          {{else}}
            <div class="live-empty" data-test-empty>
              The generated interface shows here. Type a prompt, or select an example.
            </div>
          {{/if}}
        </section>
      </div>
    </main>
  </template>
}

<template><Live /></template>
