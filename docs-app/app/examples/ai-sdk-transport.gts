import { aiSdkTransport } from '@ember-marquetry/ai-sdk'
import { Chat } from '@ember-marquetry/chat'
import { catalog, registry } from '@ember-marquetry/joinery'

// A recorded AI SDK UI message stream: text parts, and a spec in `data-spec` parts.
const parts = [
  { type: 'start', messageId: 'm1' },
  { type: 'text-start', id: 't1' },
  { type: 'text-delta', id: 't1', delta: 'The build ' },
  { type: 'text-delta', id: 't1', delta: 'passed.' },
  { type: 'text-end', id: 't1' },
  { type: 'data-spec', id: 'status', data: { op: 'add', path: '/root', value: 'status' } },
  {
    type: 'data-spec',
    id: 'status',
    data: {
      op: 'add',
      path: '/elements/status',
      value: { type: 'Badge', props: { text: 'Passed', icon: 'circle-check' } },
    },
  },
  { type: 'finish' },
]
const body = [...parts.map(part => `data: ${JSON.stringify(part)}\n\n`), 'data: [DONE]\n\n'].join('')

// A fake fetch: the guide calls no server. In an app, leave `fetch` out.
const fetch = () =>
  Promise.resolve(new Response(body, { headers: { 'content-type': 'text/event-stream' } }))

const transport = aiSdkTransport('/api/chat', { chatId: 'guide', fetch })

<template>
  <div class="demo demo-wide">
    <Chat @transport={{transport}} @catalog={{catalog}} @registry={{registry}} />
  </div>
</template>
