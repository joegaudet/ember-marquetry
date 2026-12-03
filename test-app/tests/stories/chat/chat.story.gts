import { createStoryProps } from '@jig-ts/ember'
import type { PlayContext } from '@jig-ts/harnessed'
import type { AgentEvent, ChatTransport } from '@ember-marquetry/core'
import { Chat } from '@ember-marquetry/chat'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { catalog, registry } from 'test-app/tests/stories/support/catalog'

const props = createStoryProps({
  label: { type: 'string', label: 'Label of the text field', defaultValue: 'Message' },
})

const start: AgentEvent = { type: 'run-start' }
const finish: AgentEvent = { type: 'finish' }

// The recorded replies of the agent, one for each send: markdown and a surface, then a tool
// call that asks for approval, then its result. No model and no network.
const replies: AgentEvent[][] = [
  [
    start,
    { type: 'text', messageId: 'r1', delta: 'The sales of this week are **up 12%**.\n\n' },
    { type: 'spec', surfaceId: 'sales', op: { op: 'add', path: '/root', value: 'sales' } },
    {
      type: 'spec',
      surfaceId: 'sales',
      op: {
        op: 'add',
        path: '/elements/sales',
        value: {
          type: 'Table',
          props: {
            caption: 'Sales by region',
            columns: [
              { key: 'region', label: 'Region' },
              { key: 'total', label: 'Total', align: 'end' },
            ],
            rows: [
              { region: 'Europe', total: '$7,100' },
              { region: 'Americas', total: '$5,300' },
            ],
          },
        },
      },
    },
    finish,
  ],
  [
    start,
    { type: 'tool-call', toolCallId: 't1', toolName: 'sendEmail', input: { to: 'team' } },
    { type: 'tool-approval-request', toolCallId: 't1', approvalId: 'a1' },
    finish,
  ],
  [
    start,
    { type: 'tool-result', toolCallId: 't1', output: 'sent' },
    { type: 'text', messageId: 'r3', delta: 'I sent the report.' },
    finish,
  ],
]

let next = 0
const transport: ChatTransport = {
  async *send() {
    for (const event of replies[next++ % replies.length]!) yield await Promise.resolve(event)
  },
}

export const story = {
  name: 'Marquetry/Chat/Chat',
  parameters: { order: 2 },
  props,
  harness: ChatHarness,
  // One send: the reply has markdown text and a surface.
  play: async ({ harness, env }: PlayContext<ChatHarness>) => {
    next = 0
    await harness.send('Show the sales of this week')
    // shortcut: the step wrapper of @jig-ts/harnessed returns promises with no `should`, so the
    // checks use a second harness on the same env; remove when Jig keeps the `should`.
    const chat = new ChatHarness(env)
    await chat.read('messages').should.have.length(2)
    await chat.messages[1]!.read('text').should.include('The sales of this week')
    await chat.messages[1]!.read('parts').should.include('surface')
  },
}

export const template = <template>
  <div style="height: 520px; display: grid">
    <Chat
      @transport={{transport}}
      @catalog={{catalog}}
      @registry={{registry}}
      @label={{story.props.label}}
    />
  </div>
</template>
