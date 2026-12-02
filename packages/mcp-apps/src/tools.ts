/** The part of an MCP tool that MCP Apps reads. */
export interface UiTool {
  name: string
  description?: string
  inputSchema?: unknown
  _meta?: Record<string, unknown>
}

export type Visibility = 'model' | 'app'

function uiMeta(tool: UiTool): Record<string, unknown> | undefined {
  const ui = tool._meta?.ui
  return typeof ui === 'object' && ui !== null ? (ui as Record<string, unknown>) : undefined
}

/** The `ui://` resource of a tool. The issues name a deprecated key or a URI that is not valid. */
export function uiResourceUri(tool: UiTool): { uri: string | undefined; issues: string[] } {
  const issues: string[] = []
  let uri = uiMeta(tool)?.resourceUri
  if (uri === undefined && tool._meta?.['ui/resourceUri'] !== undefined) {
    uri = tool._meta['ui/resourceUri']
    issues.push(`The tool "${tool.name}" uses the deprecated key _meta["ui/resourceUri"]`)
  }
  if (uri === undefined) return { uri: undefined, issues }
  if (typeof uri !== 'string' || !uri.startsWith('ui://')) {
    issues.push(`The resource URI of the tool "${tool.name}" does not start with ui://`)
    return { uri: undefined, issues }
  }
  return { uri, issues }
}

/** Who can call a tool: the model, the app, or both (the default). */
export function toolVisibility(tool: UiTool): Visibility[] {
  const visibility = uiMeta(tool)?.visibility
  if (!Array.isArray(visibility)) return ['model', 'app']
  return visibility.filter((item): item is Visibility => item === 'model' || item === 'app')
}

/** The tools to give the model: each tool whose visibility has "model". */
export function modelTools<T extends UiTool>(tools: readonly T[]): T[] {
  return tools.filter(tool => toolVisibility(tool).includes('model'))
}
