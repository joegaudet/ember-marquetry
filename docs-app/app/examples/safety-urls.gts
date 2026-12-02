import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import type { Spec } from '@ember-marquetry/core'
import { Render, type MarquetryError } from '@ember-marquetry/ember'
import { createJoineryCatalog, registry } from '@ember-marquetry/joinery'

// A catalog that permits absolute URLs on example.com only.
const catalog = createJoineryCatalog({ urls: { hosts: ['example.com', '*.example.com'] } })

const spec: Spec = {
  root: 'main',
  state: {},
  elements: {
    main: { type: 'Stack', props: { gap: 2 }, children: ['docs', 'other-host', 'script'] },
    docs: { type: 'Link', props: { text: 'The docs', href: 'https://example.com/docs' } },
    'other-host': {
      type: 'Link',
      props: { text: 'A host that is not on the list', href: 'https://evil.example/login' },
    },
    script: { type: 'Link', props: { text: 'A script URL', href: 'javascript:alert(1)' } },
  },
}

export default class SafetyUrls extends Component {
  @tracked errors: readonly MarquetryError[] = []

  onError = (error: MarquetryError) => (this.errors = [...this.errors, error])

  <template>
    <div class="demo">
      <Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} @onError={{this.onError}} />
      <p>What <code>@onError</code> got:</p>
      <ul data-test-errors>
        {{#each this.errors as |error|}}
          <li>{{error.elementId}}: {{error.code}}</li>
        {{/each}}
      </ul>
    </div>
  </template>
}
