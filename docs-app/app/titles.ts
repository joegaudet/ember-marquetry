/** Words the sidebar spells in capitals. */
const ACRONYMS: Record<string, string> = {
  a2ui: 'A2UI',
  ai: 'AI',
  api: 'API',
  cli: 'CLI',
  dom: 'DOM',
  mcp: 'MCP',
  otp: 'OTP',
  rtl: 'RTL',
  sdk: 'SDK',
  sse: 'SSE',
  ui: 'UI',
}

/** Names with a spelling of their own. */
const NAMES: Record<string, string> = {
  'ag-ui': 'AG-UI',
  'eslint-plugin': 'ESLint Plugin',
}

/**
 * A page or section's name in the sidebar, in title case as on ui.shadcn.com:
 * `alert-dialog` → "Alert Dialog", `input-otp` → "Input OTP". A section's `index` page is its
 * "Overview".
 */
export function title(name: string): string {
  const bare = name.replace(/\.(g[jt]s\.)?md$/, '')
  if (bare === 'index') return 'Overview'
  if (NAMES[bare]) return NAMES[bare]
  return bare
    .split('-')
    .filter(Boolean)
    .map(word => ACRONYMS[word] ?? word.charAt(0).toUpperCase() + word.slice(1))
    .join(' ')
}
