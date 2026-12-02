import type { Thread } from '@ember-marquetry/core'
import { describe, expect, it } from 'vitest'
import { toAiSdkRequest, toUiMessages } from '../src/index'

const spec = { root: 'a', elements: {}, state: {} }

const thread: Thread = {
  status: 'done',
  state: undefined,
  stateErrors: [],
  messages: [
    { id: 'u1', role: 'user', status: 'done', parts: [{ type: 'text', id: 'u1', text: 'Hi' }] },
    {
      id: 'm1',
      role: 'assistant',
      status: 'done',
      parts: [
        { type: 'reasoning', id: 'r', text: 'think' },
        { type: 'text', id: 't', text: 'Hello' },
        { type: 'surface', surfaceId: 'main', spec, errors: [] },
        { type: 'data', name: 'weather', id: 'w', data: { t: 1 } },
        {
          type: 'tool',
          toolCallId: 'c0',
          toolName: 'draft',
          status: 'input-streaming',
          inputText: '{"a',
        },
        {
          type: 'tool',
          toolCallId: 'c1',
          toolName: 'search',
          status: 'input-available',
          inputText: '',
          input: { q: 'x' },
        },
        {
          type: 'tool',
          toolCallId: 'c2',
          toolName: 'search',
          status: 'output-available',
          inputText: '',
          input: {},
          output: [1],
        },
        {
          type: 'tool',
          toolCallId: 'c3',
          toolName: 'search',
          status: 'output-error',
          inputText: '',
          input: {},
          error: 'Down',
        },
        {
          type: 'tool',
          toolCallId: 'c4',
          toolName: 'delete',
          status: 'approval-requested',
          inputText: '',
          input: {},
          approvalId: 'p4',
        },
        {
          type: 'tool',
          toolCallId: 'c5',
          toolName: 'delete',
          status: 'approval-responded',
          inputText: '',
          input: {},
          approvalId: 'p5',
          approved: true,
        },
        {
          type: 'tool',
          toolCallId: 'c6',
          toolName: 'delete',
          status: 'output-denied',
          inputText: '',
          input: {},
          approvalId: 'p6',
          approved: false,
          reason: 'No',
        },
      ],
    },
  ],
}

describe('toUiMessages', () => {
  it('converts each part to the UIMessage part of the AI SDK', () => {
    const [user, assistant] = toUiMessages(thread)
    expect(user).toEqual({
      id: 'u1',
      role: 'user',
      parts: [{ type: 'text', text: 'Hi', state: 'done' }],
    })
    expect(assistant!.parts).toEqual([
      { type: 'reasoning', text: 'think', state: 'done' },
      { type: 'text', text: 'Hello', state: 'done' },
      { type: 'data-spec', id: 'main', data: spec },
      { type: 'data-weather', id: 'w', data: { t: 1 } },
      { type: 'tool-draft', toolCallId: 'c0', state: 'input-streaming' },
      { type: 'tool-search', toolCallId: 'c1', state: 'input-available', input: { q: 'x' } },
      { type: 'tool-search', toolCallId: 'c2', state: 'output-available', input: {}, output: [1] },
      {
        type: 'tool-search',
        toolCallId: 'c3',
        state: 'output-error',
        input: {},
        errorText: 'Down',
      },
      {
        type: 'tool-delete',
        toolCallId: 'c4',
        state: 'approval-requested',
        input: {},
        approval: { id: 'p4' },
      },
      {
        type: 'tool-delete',
        toolCallId: 'c5',
        state: 'approval-responded',
        input: {},
        approval: { id: 'p5', approved: true },
      },
      {
        type: 'tool-delete',
        toolCallId: 'c6',
        state: 'output-denied',
        input: {},
        approval: { id: 'p6', approved: false, reason: 'No' },
      },
    ])
  })

  // The reader makes these parts in the browser. They are reports for the app, not content of
  // the conversation, and a server that validates its data parts can refuse them.
  it('does not send the stream-error and unconverted reports back', () => {
    const reports: Thread = {
      ...thread,
      messages: [
        {
          id: 'm2',
          role: 'assistant',
          status: 'done',
          parts: [
            { type: 'data', name: 'stream-error', data: { message: 'x' } },
            { type: 'data', name: 'unconverted', data: { type: 'source-url' } },
            { type: 'data', name: 'weather', data: { t: 1 } },
          ],
        },
      ],
    }
    expect(toUiMessages(reports)[0]!.parts).toEqual([{ type: 'data-weather', data: { t: 1 } }])
  })

  it('uses the spec part name that the caller sets', () => {
    const [, assistant] = toUiMessages(thread, { specPart: 'ui' })
    expect(assistant!.parts).toContainEqual({ type: 'data-ui', id: 'main', data: spec })
  })
})

describe('toAiSdkRequest', () => {
  it('makes the body that DefaultChatTransport sends', () => {
    expect(toAiSdkRequest(thread, { chatId: 'chat-1', body: { model: 'x' } })).toEqual({
      model: 'x',
      id: 'chat-1',
      messages: toUiMessages(thread),
      trigger: 'submit-message',
    })
  })

  it('names the message to make again', () => {
    expect(
      toAiSdkRequest(thread, { chatId: 'c', trigger: 'regenerate-message', messageId: 'm1' }),
    ).toMatchObject({ trigger: 'regenerate-message', messageId: 'm1' })
  })
})
