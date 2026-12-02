import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { click, render } from '@ember/test-helpers'
import { on } from '@ember/modifier'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { TOC } from '@ember/component/template-only'
import type { ActionCall, Spec } from '@ember-marquetry/core'
import {
  Render,
  type ActionContext,
  type ActionEvent,
  type ConfirmSignature,
  type MarquetryError,
} from '@ember-marquetry/ember'
import { ConfirmHarness, RenderHarness } from '@ember-marquetry/test-support'
import { catalog, makeSpec } from '../fixtures/catalog'
import { registry } from '../fixtures/registry.gts'

/** A button that starts `calls`, and a text that shows `/count` and `/log`. */
function buttonSpec(calls: ActionCall | ActionCall[], state: Record<string, unknown> = {}): Spec {
  return makeSpec(
    'main',
    {
      main: { type: 'Stack', children: ['button', 'out'] },
      button: { type: 'Button', props: { label: 'Go' }, on: { press: calls } },
      out: { type: 'Text', props: { text: { $template: 'count=${/count} log=${/log}' } } },
    },
    { count: 0, log: [], ...state },
  )
}

class Log {
  events: ActionEvent[] = []
  errors: MarquetryError[] = []
  calls: { name: string; params: unknown; context: ActionContext }[] = []

  onAction = (event: ActionEvent) => {
    this.events.push(event)
  }

  onError = (error: MarquetryError) => {
    this.errors.push(error)
  }

  handler(name: string, result?: unknown) {
    return (params: unknown, context: ActionContext) => {
      this.calls.push({ name, params, context })
      return result
    }
  }
}

const markDone: ActionCall = { action: 'state.set', params: { path: '/count', value: 99 } }

module('Integration | Render | actions', function (hooks) {
  setupRenderingTest(hooks)

  test('state actions change the state in order', async function (assert) {
    const spec = buttonSpec(
      [
        { action: 'state.set', params: { path: '/count', value: 2 } },
        { action: 'state.push', params: { path: '/log', value: { $state: '/count' } } },
        { action: 'state.toggle', params: { path: '/open' } },
        { action: 'state.remove', params: { path: '/extra' } },
      ],
      { extra: 1 },
    )
    const seen = new Log()
    let state: Record<string, unknown> = {}
    const onStateChange = (next: Record<string, unknown>) => (state = next)
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onStateChange={{onStateChange}}
          @onAction={{seen.onAction}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))

    assert.dom(harness.find('out')).hasText('count=2 log=[2]')
    assert.deepEqual(state, { count: 2, log: [2], open: true })
    assert.deepEqual(
      seen.events.map(event => event.action),
      ['state.set', 'state.push', 'state.toggle', 'state.remove'],
    )
    // @onAction gets resolved params, as for a catalog action.
    assert.deepEqual(seen.events[1]!.params, { path: '/log', value: 2 })
    await a11yAudit()
  })

  test('a catalog action gets resolved params, and its result goes to @onAction', async function (assert) {
    const spec = buttonSpec([{ action: 'save', params: { name: { $state: '/name' } } }, markDone], {
      name: 'Ada',
    })
    const seen = new Log()
    const actions = { save: seen.handler('save', Promise.resolve({ saved: true })) }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @onAction={{seen.onAction}}
          @onError={{seen.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))

    assert.deepEqual(seen.calls[0]!.params, { name: 'Ada' })
    assert.strictEqual(seen.calls[0]!.context.elementId, 'button')
    assert.strictEqual(seen.calls[0]!.context.event, 'press')
    assert.strictEqual(seen.calls[0]!.context.detail, 'pressed')
    assert.deepEqual(seen.calls[0]!.context.state, { count: 0, log: [], name: 'Ada' })
    assert.deepEqual(seen.events[0], {
      action: 'save',
      params: { name: 'Ada' },
      elementId: 'button',
      event: 'press',
      detail: 'pressed',
      result: { saved: true },
    })
    assert.dom(harness.find('out')).hasText('count=99 log=[]', 'the next action ran')
    assert.deepEqual(seen.errors, [])
    await a11yAudit()
  })

  test('an action with no handler reports an error and stops the list', async function (assert) {
    const spec = buttonSpec([{ action: 'ping' }, markDone])
    const seen = new Log()
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onAction={{seen.onAction}}
          @onError={{seen.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))

    assert.deepEqual(
      seen.errors.map(error => [error.code, error.elementId, error.action]),
      [['missing-handler', 'button', 'ping']],
    )
    assert.deepEqual(seen.events, [])
    assert.dom(harness.find('out')).hasText('count=0 log=[]')
    await a11yAudit()
  })

  test('a handler that rejects reports to @onAction and @onError, and stops the list', async function (assert) {
    const spec = buttonSpec([{ action: 'ping' }, markDone])
    const seen = new Log()
    const failure = new Error('The server said no')
    const actions = { ping: () => Promise.reject(failure) }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @onAction={{seen.onAction}}
          @onError={{seen.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))

    assert.strictEqual(seen.events.length, 1)
    assert.strictEqual(seen.events[0]!.error, failure)
    assert.false('result' in seen.events[0]!)
    assert.deepEqual(
      seen.errors.map(error => [error.code, error.cause]),
      [['action-failed', failure]],
    )
    assert.dom(harness.find('out')).hasText('count=0 log=[]')
    await a11yAudit()
  })

  test('a handler that throws stops the list', async function (assert) {
    const spec = buttonSpec([{ action: 'ping' }, markDone])
    const seen = new Log()
    const actions = {
      ping: () => {
        throw new Error('No')
      },
    }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @onError={{seen.onError}}
        />
      </template>,
    )
    await click(new RenderHarness().find('button'))

    assert.deepEqual(
      seen.errors.map(error => error.code),
      ['action-failed'],
    )
    assert.dom(new RenderHarness().find('out')).hasText('count=0 log=[]')
    await a11yAudit()
  })

  test('params that are not valid, and an action outside the catalog, do not run', async function (assert) {
    const spec = makeSpec('main', {
      main: { type: 'Stack', children: ['bad', 'unknown'] },
      bad: {
        type: 'Button',
        props: { label: 'Bad' },
        on: { press: { action: 'save', params: { name: 5 } } },
      },
      unknown: { type: 'Button', props: { label: 'Unknown' }, on: { press: { action: 'eval' } } },
    })
    const seen = new Log()
    const actions = { save: seen.handler('save'), eval: seen.handler('eval') }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @onError={{seen.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('bad'))
    await click(harness.find('unknown'))

    assert.deepEqual(seen.calls, [])
    assert.deepEqual(
      seen.errors.map(error => [error.code, error.action]),
      [
        ['invalid-params', 'save'],
        ['unknown-action', 'eval'],
      ],
    )
    assert.deepEqual(seen.errors[0]!.issues[0]!.path, ['name'])
    await a11yAudit()
  })

  test('confirm: the action runs after the user agrees', async function (assert) {
    const spec = buttonSpec([{ action: 'remove', params: { id: 7 } }, markDone])
    const seen = new Log()
    const actions = { remove: seen.handler('remove') }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @onAction={{seen.onAction}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    assert.false(harness.isConfirmOpen)

    await click(harness.find('button'))

    assert.true(harness.isConfirmOpen)
    assert.deepEqual(seen.calls, [], 'the handler waits for the answer')
    const confirm = harness.confirmDialog
    assert.strictEqual(confirm.title, 'Delete the item?')
    assert.strictEqual(confirm.description, 'You cannot undo this.')
    assert.dom(confirm.element).hasAttribute('role', 'alertdialog')
    assert.dom(confirm.cancelButton).hasText('Cancel').isFocused()
    assert.dom(confirm.confirmButton).hasText('Confirm')
    await a11yAudit()

    await harness.confirm()

    assert.false(harness.isConfirmOpen)
    assert.deepEqual(seen.calls[0]!.params, { id: 7 })
    assert.dom(harness.find('out')).hasText('count=99 log=[]')
    assert.dom(harness.find('button')).isFocused('the focus goes back to the control')
    await a11yAudit()
  })

  test('confirm: a refusal stops the list', async function (assert) {
    const spec = buttonSpec([{ action: 'remove', params: { id: 7 } }, markDone])
    const seen = new Log()
    const actions = { remove: seen.handler('remove') }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @onAction={{seen.onAction}}
          @onError={{seen.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))
    await harness.cancel()

    assert.false(harness.isConfirmOpen)
    assert.deepEqual(seen.calls, [])
    assert.deepEqual(seen.events, [])
    assert.deepEqual(seen.errors, [])
    assert.dom(harness.find('out')).hasText('count=0 log=[]')
    assert.dom(harness.find('button')).isFocused()
    await a11yAudit()
  })

  test('confirm: Escape cancels', async function (assert) {
    const spec = buttonSpec([{ action: 'archive' }, markDone])
    const seen = new Log()
    const actions = { archive: seen.handler('archive') }
    await render(
      <template>
        <Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} @actions={{actions}} />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))
    const confirm = new ConfirmHarness()
    assert.strictEqual(confirm.title, 'Are you sure?', 'the default title')
    assert.strictEqual(confirm.description, null)

    await confirm.pressEscape()

    assert.false(confirm.isOpen)
    assert.deepEqual(seen.calls, [])
    assert.dom(harness.find('button')).isFocused()
    await a11yAudit()
  })

  test('confirm: the labels are arguments', async function (assert) {
    const spec = buttonSpec({ action: 'archive' })
    const actions = { archive: () => undefined }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @confirmTitle="Sûr ?"
          @confirmLabel="Oui"
          @cancelLabel="Non"
        />
      </template>,
    )
    const harness = new RenderHarness()
    await click(harness.find('button'))

    assert.strictEqual(harness.confirmDialog.title, 'Sûr ?')
    assert.dom(harness.confirmDialog.confirmButton).hasText('Oui')
    assert.dom(harness.confirmDialog.cancelButton).hasText('Non')
    await a11yAudit()
  })

  test('@Confirm replaces the built-in dialog', async function (assert) {
    const Confirm: TOC<ConfirmSignature> = <template>
      <div role="group" aria-label={{@title}} ...attributes>
        {{@description}}
        for
        {{@action}}
        <button type="button" data-yes {{on "click" @onConfirm}}>{{@confirmLabel}}</button>
        <button type="button" data-no {{on "click" @onCancel}}>{{@cancelLabel}}</button>
      </div>
    </template>
    const spec = buttonSpec({ action: 'remove', params: { id: 7 } })
    const seen = new Log()
    const actions = { remove: seen.handler('remove') }
    await render(
      <template>
        <Render
          @spec={{spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @actions={{actions}}
          @Confirm={{Confirm}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await click(harness.find('button'))

    assert.true(harness.isConfirmOpen)
    assert.dom(harness.confirmDialog.element).hasTagName('div').includesText('for remove')
    await a11yAudit()

    await click('[data-no]')
    assert.false(harness.isConfirmOpen)
    assert.deepEqual(seen.calls, [])

    await click(harness.find('button'))
    await click('[data-yes]')
    assert.deepEqual(seen.calls[0]!.params, { id: 7 })
    await a11yAudit()
  })
})
