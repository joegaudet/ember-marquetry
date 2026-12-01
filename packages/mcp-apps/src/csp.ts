import type { UiCsp } from './types'

/**
 * A CSP source that the host accepts: a scheme (`https`, `http`, `wss`, `ws`), a host with an
 * optional `*.` before it, and an optional port. No keywords, no paths, no other schemes.
 */
const SOURCE =
  /^(?:https?|wss?):\/\/(?:\*\.)?(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)*[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?::(\d{1,5}))?$/

export function isCspSource(source: string): boolean {
  const match = SOURCE.exec(source)
  if (!match) return false
  return match[1] === undefined || Number(match[1]) <= 65535
}

const KEYS = ['connectDomains', 'resourceDomains', 'frameDomains', 'baseUriDomains'] as const

export interface BuiltCsp {
  /** The policy for the `Content-Security-Policy` meta of the app document. */
  policy: string
  /** The domains that the policy allows, for `hostCapabilities.sandbox.csp`. */
  csp: Required<UiCsp>
  /** The domains that the host removed, and why. */
  issues: string[]
}

/**
 * Builds the CSP of an app from its declared domains. With no domains, the policy is the
 * restrictive default of the MCP Apps spec (2026-01-26), with `object-src`, `frame-src` and
 * `form-action` closed. A domain that is not a valid source, or that `approve` refuses, is
 * removed and reported.
 */
export function buildCsp(
  declared: UiCsp = {},
  approve: (source: string, key: (typeof KEYS)[number]) => boolean = () => true,
): BuiltCsp {
  const issues: string[] = []
  const csp = {
    connectDomains: [],
    resourceDomains: [],
    frameDomains: [],
    baseUriDomains: [],
  } as Required<UiCsp>
  for (const key of KEYS) {
    const list: unknown = declared[key]
    if (list === undefined) continue
    if (!Array.isArray(list)) {
      issues.push(`csp.${key} is not a list`)
      continue
    }
    for (const source of list) {
      if (typeof source !== 'string' || !isCspSource(source)) {
        issues.push(`csp.${key}: ${JSON.stringify(source)} is not a valid source`)
      } else if (!approve(source, key)) {
        issues.push(`csp.${key}: the host does not approve ${source}`)
      } else if (!csp[key].includes(source)) {
        csp[key].push(source)
      }
    }
  }
  const list = (base: string, extra: string[]) => [base, ...extra].filter(Boolean).join(' ')
  const resources = csp.resourceDomains
  const policy = [
    "default-src 'none'",
    `script-src ${list("'self' 'unsafe-inline'", resources)}`,
    `style-src ${list("'self' 'unsafe-inline'", resources)}`,
    `img-src ${list("'self' data:", resources)}`,
    `font-src ${list("'self'", resources)}`,
    `media-src ${list("'self' data:", resources)}`,
    `connect-src ${csp.connectDomains.length ? csp.connectDomains.join(' ') : "'none'"}`,
    `frame-src ${csp.frameDomains.length ? csp.frameDomains.join(' ') : "'none'"}`,
    `base-uri ${csp.baseUriDomains.length ? csp.baseUriDomains.join(' ') : "'self'"}`,
    "object-src 'none'",
    "form-action 'none'",
  ].join('; ')
  return { policy, csp, issues }
}

/**
 * Puts a doctype and a CSP meta at offset 0 of the HTML of an app. The function does not parse
 * the HTML: a regular expression and the HTML parser do not agree on where a document starts,
 * and leading text or a comment could move the meta after a script. A second doctype in the app
 * is a parse error that the parser ignores.
 */
export function insertCsp(html: string, policy: string): string {
  const content = policy.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;')
  return `<!doctype html><meta http-equiv="Content-Security-Policy" content="${content}">${html}`
}
