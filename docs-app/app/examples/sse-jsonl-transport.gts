import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { Chat } from '@ember-marquetry/chat'
import { catalog, registry } from '@ember-marquetry/joinery'
import { jsonlTransport } from '@ember-marquetry/sse'
import recording from '../../../recordings/signup.json'

// The recorded reply: JSONL, one patch on each line, as the example servers send it.
const body = recording.chunks.map(chunk => chunk.text).join('')

export default class SseJsonlTransport extends Component {
  @tracked request = ''

  // A fake fetch: the guide calls no server. In an app, leave `fetch` out.
  fetch = (_input: string | URL | Request, init?: RequestInit): Promise<Response> => {
    this.request = JSON.stringify(JSON.parse(String(init?.body)), null, 2)
    return Promise.resolve(
      new Response(body, { headers: { 'content-type': 'application/jsonl' } }),
    )
  }

  transport = jsonlTransport('/api/ui', { fetch: this.fetch })

  <template>
    <div class="demo demo-wide">
      <Chat @transport={{this.transport}} @catalog={{catalog}} @registry={{registry}} />
      <p>The body of the last request:</p>
      <pre class="demo-output" data-test-request>{{this.request}}</pre>
    </div>
  </template>
}
