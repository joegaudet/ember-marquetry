import type { Message } from '@ember-marquetry/ember'

/**
 * Each string that `@ember-marquetry/chat` shows by itself, in English. An app translates them
 * with `translator:main`, as for `@ember-marquetry/ember`.
 */
export const messages = {
  composerLabel: { id: 'marquetry.chat.composer', message: 'Message' },
  send: { id: 'marquetry.chat.send', message: 'Send' },
  stop: { id: 'marquetry.chat.stop', message: 'Stop' },
  transcript: {
    id: 'marquetry.chat.transcript',
    message: 'Messages',
    description: 'The name of the region that holds the messages.',
  },
  reasoning: {
    id: 'marquetry.chat.reasoning',
    message: 'Reasoning',
    description: 'The title of the region that holds the reasoning of the model.',
  },
  approve: { id: 'marquetry.chat.tool.approve', message: 'Approve' },
  deny: { id: 'marquetry.chat.tool.deny', message: 'Deny' },
  'input-streaming': { id: 'marquetry.chat.tool.input-streaming', message: 'Preparing' },
  'input-available': { id: 'marquetry.chat.tool.input-available', message: 'Running' },
  'approval-requested': {
    id: 'marquetry.chat.tool.approval-requested',
    message: 'Waits for your approval',
  },
  'approval-responded': { id: 'marquetry.chat.tool.approval-responded', message: 'Approved' },
  'output-available': { id: 'marquetry.chat.tool.output-available', message: 'Done' },
  'output-error': { id: 'marquetry.chat.tool.output-error', message: 'Failed' },
  'output-denied': { id: 'marquetry.chat.tool.output-denied', message: 'Denied' },
  line: {
    id: 'marquetry.chat.notice.line',
    message: 'Line',
    description: 'Before the number of a line of the stream that is not valid: "Line 3: …".',
  },
  appFailed: {
    id: 'marquetry.chat.app.failed',
    message: 'The app could not load',
    description: 'Before the reason why an MCP App did not load.',
  },
} satisfies Record<string, Message>
