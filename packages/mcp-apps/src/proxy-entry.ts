import { runSandboxProxy, type SandboxProxyConfig } from './proxy'

declare global {
  interface Window {
    __MARQUETRY_PROXY__?: SandboxProxyConfig
  }
}

// The page that `createProxyPage` writes sets the config before this script runs.
runSandboxProxy(window.__MARQUETRY_PROXY__ ?? { hostOrigins: [] })
