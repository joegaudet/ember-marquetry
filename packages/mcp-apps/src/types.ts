/** The `_meta.ui.csp` of an MCP Apps resource. */
export interface UiCsp {
  /** Origins for fetch, XHR and WebSocket (`connect-src`). */
  connectDomains?: string[]
  /** Origins for scripts, styles, images, fonts and media. */
  resourceDomains?: string[]
  /** Origins for nested frames (`frame-src`). */
  frameDomains?: string[]
  /** Origins for `<base>` (`base-uri`). */
  baseUriDomains?: string[]
}

/** The `_meta.ui.permissions` of an MCP Apps resource. Each one is an empty object. */
export interface UiPermissions {
  camera?: object
  microphone?: object
  geolocation?: object
  clipboardWrite?: object
}

/** The `_meta.ui` of an MCP Apps resource. */
export interface UiResourceMeta {
  csp?: UiCsp
  permissions?: UiPermissions
  domain?: string
  prefersBorder?: boolean
}

export interface JsonRpcRequest {
  jsonrpc: '2.0'
  id: string | number
  method: string
  params?: Record<string, unknown>
}

export interface JsonRpcNotification {
  jsonrpc: '2.0'
  method: string
  params?: Record<string, unknown>
}

export interface JsonRpcResponse {
  jsonrpc: '2.0'
  id: string | number
  result?: unknown
  error?: { code: number; message: string; data?: unknown }
}

export type JsonRpcMessage = JsonRpcRequest | JsonRpcNotification | JsonRpcResponse
