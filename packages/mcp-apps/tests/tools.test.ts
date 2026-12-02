import { describe, expect, it } from 'vitest'
import { modelTools, toolVisibility, uiResourceUri } from '../src/index'

describe('tool helpers', () => {
  it('reads the resource URI, and reports the deprecated key', () => {
    expect(uiResourceUri({ name: 'a', _meta: { ui: { resourceUri: 'ui://a/view' } } })).toEqual({
      uri: 'ui://a/view',
      issues: [],
    })
    expect(uiResourceUri({ name: 'b', _meta: { 'ui/resourceUri': 'ui://b' } })).toEqual({
      uri: 'ui://b',
      issues: ['The tool "b" uses the deprecated key _meta["ui/resourceUri"]'],
    })
    expect(uiResourceUri({ name: 'c', _meta: { ui: { resourceUri: 'https://x' } } })).toEqual({
      uri: undefined,
      issues: ['The resource URI of the tool "c" does not start with ui://'],
    })
    expect(uiResourceUri({ name: 'd' })).toEqual({ uri: undefined, issues: [] })
  })

  it('reads the visibility, with both as the default', () => {
    expect(toolVisibility({ name: 'a' })).toEqual(['model', 'app'])
    expect(toolVisibility({ name: 'a', _meta: { ui: { visibility: ['app'] } } })).toEqual(['app'])
    expect(toolVisibility({ name: 'a', _meta: { ui: { visibility: ['app', 'other'] } } })).toEqual([
      'app',
    ])
  })

  it('gives the model only the tools that it can see', () => {
    const tools = [
      { name: 'a' },
      { name: 'b', _meta: { ui: { visibility: ['app'] } } },
      { name: 'c', _meta: { ui: { visibility: ['model'] } } },
    ]
    expect(modelTools(tools).map(tool => tool.name)).toEqual(['a', 'c'])
  })
})
