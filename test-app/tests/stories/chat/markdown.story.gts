import { createStoryProps } from '@jig-ts/ember'
import type { PlayContext } from '@jig-ts/harnessed'
import { Markdown } from '@ember-marquetry/chat'
import { MarkdownHarness } from '@ember-marquetry/chat/test-support'

const TEXT = `## Release notes

The renderer is **faster**. Text that looks like HTML stays text: <script>alert(1)</script>.
A [link with a script URL](javascript:alert(1)) shows as its text, and
[the guide](https://ember-workbench.dev/marquetry/guide/) is a link.

| Version | Change           |
| ------- | ---------------- |
| 1.1     | Faster patches   |
| 1.0     | The first release |
`

const props = createStoryProps({
  text: { type: 'string', label: 'Markdown', defaultValue: TEXT, multiline: true },
})

export const story = {
  name: 'Marquetry/Chat/Markdown',
  parameters: { order: 3 },
  props,
  harness: MarkdownHarness,
  // HTML stays text, and only the safe link renders.
  play: async ({ env }: PlayContext<MarkdownHarness>) => {
    // shortcut: the step wrapper of @jig-ts/harnessed returns promises with no `should`, so the
    // checks use a second harness on the same env; remove when Jig keeps the `should`.
    const harness = new MarkdownHarness(env)
    await harness.headings().should.eql(['Release notes'])
    await harness.bold().should.eql(['faster'])
    await harness.tables().should.equal(1)
    await harness.scripts().should.equal(0)
    await harness.links().should.eql(['https://ember-workbench.dev/marquetry/guide/'])
  },
}

export const template = <template><Markdown @text={{story.props.text}} /></template>
