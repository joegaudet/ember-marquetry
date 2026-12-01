import type { AgentEvent, ChatTransport } from '@ember-marquetry/core'
import { Chat } from '@ember-marquetry/chat'
import { catalog, registry } from '@ember-marquetry/joinery'

const start: AgentEvent = { type: 'run-start' }
const finish: AgentEvent = { type: 'finish' }
const say = (messageId: string, delta: string): AgentEvent => ({ type: 'text', messageId, delta })
const patch = (op: object): AgentEvent => ({
  type: 'spec',
  surfaceId: 'sales',
  op: op as Extract<AgentEvent, { type: 'spec' }>['op'],
})

// The recorded replies of the agent, one for each send.
const replies: AgentEvent[][] = [
  [
    start,
    say('r1', 'The sales of this week are **up 12%**.\n\n'),
    patch({ op: 'add', path: '/root', value: 'sales' }),
    patch({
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
    }),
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
    say('r3', 'I sent the report.'),
    finish,
  ],
]

// A transport is an object with send(thread, signal). This one plays the next recorded reply.
// A real app uses jsonlTransport, aiSdkTransport or agUiTransport here.
let next = 0
const transport: ChatTransport = {
  async *send() {
    for (const event of replies[next++ % replies.length]!) yield await Promise.resolve(event)
  },
}

<template>
  <div class="demo demo-wide">
    <Chat @transport={{transport}} @catalog={{catalog}} @registry={{registry}} />
  </div>
</template>
