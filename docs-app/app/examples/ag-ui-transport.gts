import { agUiTransport } from '@ember-marquetry/ag-ui'
import { Chat } from '@ember-marquetry/chat'
import { catalog, registry } from '@ember-marquetry/joinery'

// A recorded AG-UI run: a text message, and a spec as a `marquetry` activity.
const events = [
  { type: 'RUN_STARTED', threadId: 'guide', runId: 'run-1' },
  { type: 'TEXT_MESSAGE_START', messageId: 'm1', role: 'assistant' },
  { type: 'TEXT_MESSAGE_CONTENT', messageId: 'm1', delta: 'The build passed.' },
  { type: 'TEXT_MESSAGE_END', messageId: 'm1' },
  {
    type: 'ACTIVITY_SNAPSHOT',
    messageId: 'status',
    activityType: 'marquetry',
    content: { root: 'status', elements: {}, state: {} },
  },
  {
    type: 'ACTIVITY_DELTA',
    messageId: 'status',
    activityType: 'marquetry',
    patch: [
      {
        op: 'add',
        path: '/elements/status',
        value: { type: 'Badge', props: { text: 'Passed', icon: 'circle-check' } },
      },
    ],
  },
  { type: 'RUN_FINISHED', threadId: 'guide', runId: 'run-1' },
]
const body = events.map(event => `data: ${JSON.stringify(event)}\n\n`).join('')

// A fake fetch: the guide calls no server. In an app, leave `fetch` out.
const fetch = () =>
  Promise.resolve(new Response(body, { headers: { 'content-type': 'text/event-stream' } }))

const transport = agUiTransport('/agent', { threadId: 'guide', runId: () => 'run-1', fetch })

<template>
  <div class="demo demo-wide">
    <Chat @transport={{transport}} @catalog={{catalog}} @registry={{registry}} />
  </div>
</template>
