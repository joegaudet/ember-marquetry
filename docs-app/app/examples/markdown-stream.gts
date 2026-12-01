import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { waitForPromise } from '@ember/test-waiters'
import { Button } from '@ember-joinery/ember'
import { Markdown } from '@ember-marquetry/chat'

const reply = `## Release notes

The renderer is **faster**. Text that looks like HTML stays text: <script>alert(1)</script>.
A [link with a script URL](javascript:alert(1)) shows as its text.

| Package | Change |
| ------- | ------ |
| core | A smaller prompt |
| chat | Approvals |
`

export default class MarkdownStream extends Component {
  @tracked text = ''

  // The text arrives in small chunks, as a model writes it. Only the last block parses again.
  stream = async () => {
    this.text = ''
    for (let at = 0; at < reply.length; at += 12) {
      await Promise.resolve()
      if (this.isDestroying) return
      this.text += reply.slice(at, at + 12)
    }
  }

  play = () => waitForPromise(this.stream())

  <template>
    <div class="demo">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Stream the reply</Button>
      </div>
      <Markdown @text={{this.text}} />
    </div>
  </template>
}
