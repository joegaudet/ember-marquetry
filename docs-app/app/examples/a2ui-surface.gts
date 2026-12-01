import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { createA2uiConverter } from '@ember-marquetry/a2ui'
import { Render } from '@ember-marquetry/ember'
import { a2uiCatalog, a2uiEventHandler, a2uiRegistry } from '@ember-marquetry/joinery/a2ui'

// A2UI v0.9.1 server messages, as an agent sends them.
const messages = [
  {
    version: 'v0.9.1',
    createSurface: {
      surfaceId: 'profile',
      catalogId: 'https://a2ui.org/specification/v0_9_1/catalogs/basic/catalog.json',
      theme: { primaryColor: '#0f766e' },
    },
  },
  {
    version: 'v0.9.1',
    updateComponents: {
      surfaceId: 'profile',
      components: [
        { id: 'root', component: 'Card', child: 'column' },
        { id: 'column', component: 'Column', children: ['name', 'title', 'follow'] },
        { id: 'name', component: 'Text', text: { path: '/user/name' }, variant: 'h3' },
        { id: 'title', component: 'Text', text: 'Software engineer', variant: 'caption' },
        { id: 'follow-label', component: 'Text', text: 'Follow' },
        {
          id: 'follow',
          component: 'Button',
          child: 'follow-label',
          action: { event: { name: 'follow', context: { user: { path: '/user/name' } } } },
        },
      ],
    },
  },
  {
    version: 'v0.9.1',
    updateDataModel: { surfaceId: 'profile', path: '/user/name', value: 'Jane Doe' },
  },
]

const converter = createA2uiConverter()
const issues = messages.flatMap(message => converter.push(message).issues)
const spec = converter.spec('profile')!

export default class A2uiSurface extends Component {
  @tracked sent = ''

  // The client message for the agent. An app sends it to the agent.
  actions = {
    'a2ui.event': a2uiEventHandler(message => {
      this.sent = JSON.stringify(message.action, null, 2)
    }),
  }

  <template>
    <div class="demo">
      <Render
        @spec={{spec}}
        @catalog={{a2uiCatalog}}
        @registry={{a2uiRegistry}}
        @actions={{this.actions}}
      />
      <p>What the converter reports:</p>
      <ul data-test-issues>
        {{#each issues as |issue|}}<li>{{issue}}</li>{{/each}}
      </ul>
      <pre class="demo-output" data-test-sent>{{this.sent}}</pre>
    </div>
  </template>
}
