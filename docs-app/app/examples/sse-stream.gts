import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { Button } from '@ember-joinery/ember'
import { Generation, Render } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import { streamFrom } from '@ember-marquetry/sse'
import recording from '../../../recordings/signup.json'

// The recorded patch lines, as a server sends them in Server-Sent Events.
const lines = recording.chunks
  .map(chunk => chunk.text)
  .join('')
  .split('\n')
  .filter(line => line.trim() !== '')
const body = [...lines.map(line => `data: ${line}\n\n`), 'data: [DONE]\n\n'].join('')

export default class SseStream extends Component {
  generation = new Generation({ owner: this, catalog })
  @tracked requests: string[] = []

  // A fake fetch: the guide calls no server. In an app, leave `fetch` out.
  fetch = (input: string | URL | Request): Promise<Response> => {
    this.requests = [...this.requests, String(input)]
    return Promise.resolve(
      new Response(body, { headers: { 'content-type': 'text/event-stream' } }),
    )
  }

  play = () => {
    this.generation.run(
      streamFrom('/api/ui', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ prompt: recording.prompt }),
        fetch: this.fetch,
      }),
    )
  }

  get requestText() {
    const count = this.requests.length
    return count ? `${count} ${count === 1 ? 'request' : 'requests'} to ${this.requests[0]}` : ''
  }

  <template>
    <div class="demo">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Send the prompt</Button>
        <span data-test-requests>{{this.requestText}}</span>
      </div>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
      />
    </div>
  </template>
}
