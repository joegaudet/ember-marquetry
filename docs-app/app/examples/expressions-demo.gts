import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import type { Spec } from '@ember-marquetry/core'
import { Render } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'

// A condition: true when both tasks are done.
const ALL_DONE = { and: [{ $state: '/tasks/0/done' }, { $state: '/tasks/1/done' }] }

// Each expression is data: the renderer reads the state, and runs no code from the model.
const spec: Spec = {
  root: 'main',
  state: {
    user: { name: 'Ada' },
    tasks: [
      { title: 'Write the spec', done: true },
      { title: 'Ship it', done: false },
    ],
  },
  elements: {
    main: { type: 'Stack', props: { gap: 4 }, children: ['name', 'greeting', 'status', 'list'] },
    name: { type: 'Input', props: { label: 'Name', value: { $bind: '/user/name' } } },
    greeting: {
      type: 'Text',
      props: {
        text: { $template: 'Hello, ${/user/name}. The plan has two tasks.' },
      },
    },
    status: {
      type: 'Badge',
      props: {
        text: { $cond: ALL_DONE, $then: 'Done', $else: 'In progress' },
        variant: { $cond: ALL_DONE, $then: 'default', $else: 'outline' },
      },
    },
    list: {
      type: 'Stack',
      props: { gap: 2 },
      repeat: { each: '/tasks' },
      children: ['number', 'task'],
    },
    number: { type: 'Text', props: { text: { $template: 'Task ${$index}' }, variant: 'muted' } },
    task: {
      type: 'Checkbox',
      props: { label: { $item: '/title' }, checked: { $bindItem: '/done' } },
    },
  },
}

const json = (value: unknown) => JSON.stringify(value, null, 2)

export default class ExpressionsDemo extends Component {
  @tracked state: Record<string, unknown> = spec.state

  onStateChange = (state: Record<string, unknown>) => (this.state = state)

  <template>
    <div class="demo">
      <Render
        @spec={{spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @state={{this.state}}
        @onStateChange={{this.onStateChange}}
      />
      <pre class="demo-output" data-test-state>{{json this.state}}</pre>
    </div>
  </template>
}
