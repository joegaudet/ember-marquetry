import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { z } from 'zod'
import { defineCatalog, mergeCatalogs, type Spec } from '@ember-marquetry/core'
import { Render } from '@ember-marquetry/ember'
import { catalog as joinery, Confirm, registry } from '@ember-marquetry/joinery'

// An action with `confirm`: the user agrees in a dialog before the handler runs.
const catalog = mergeCatalogs(
  joinery,
  defineCatalog({
    components: {},
    actions: {
      saveList: {
        description: 'Saves the shopping list.',
        params: z.strictObject({ items: z.array(z.string()) }),
        confirm: { title: 'Save the list?', description: 'The team sees the saved list.' },
      },
    },
  }),
)

const spec: Spec = {
  root: 'main',
  state: { items: ['Bread'], next: 'Milk' },
  elements: {
    main: { type: 'Stack', props: { gap: 3 }, children: ['list', 'buttons'] },
    list: { type: 'Stack', props: { gap: 1 }, repeat: { each: '/items' }, children: ['item'] },
    item: { type: 'Text', props: { text: { $template: '• ${$item}' } } },
    buttons: {
      type: 'Stack',
      props: { direction: 'row', gap: 2, wrap: true },
      children: ['add', 'remove', 'save'],
    },
    add: {
      type: 'Button',
      props: { label: 'Add milk', variant: 'outline' },
      on: { press: { action: 'state.push', params: { path: '/items', value: { $state: '/next' } } } },
    },
    remove: {
      type: 'Button',
      props: { label: 'Remove the first item', variant: 'outline' },
      on: { press: { action: 'state.remove', params: { path: '/items/0' } } },
    },
    save: {
      type: 'Button',
      props: { label: 'Save' },
      on: { press: { action: 'saveList', params: { items: { $state: '/items' } } } },
    },
  },
}

export default class ActionsDemo extends Component {
  @tracked log = ''

  actions = {
    saveList: (params: Record<string, unknown>) => {
      const count = (params['items'] as string[]).length
      this.log = `saveList: saved ${count} ${count === 1 ? 'item' : 'items'}`
    },
  }

  <template>
    <div class="demo">
      <Render
        @spec={{spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @actions={{this.actions}}
        @Confirm={{Confirm}}
      />
      <p role="status" data-test-log>{{this.log}}</p>
    </div>
  </template>
}
