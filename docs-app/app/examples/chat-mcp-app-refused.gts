import type { MessagePart } from '@ember-marquetry/core'
import type { UiTool } from '@ember-marquetry/mcp-apps'
import { McpApp, type McpAppResource } from '@ember-marquetry/chat'

const weather: UiTool = { name: 'weather', _meta: { ui: { resourceUri: 'ui://weather/app.html' } } }

const part: Extract<MessagePart, { type: 'tool' }> = {
  type: 'tool',
  toolCallId: 'w1',
  toolName: 'weather',
  status: 'input-available',
  inputText: '',
  input: { city: 'Oslo' },
}

// The proxy page is on the origin of this page, so the app would not be isolated.
const proxyUrl = `${location.origin}/sandbox.html`
const loadResource = (): Promise<McpAppResource> => Promise.resolve({ html: '<p>Weather</p>' })

<template>
  <div class="demo">
    <McpApp @part={{part}} @tool={{weather}} @proxyUrl={{proxyUrl}} @loadResource={{loadResource}} />
  </div>
</template>
