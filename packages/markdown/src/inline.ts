import type { Inline, MarkdownOptions } from './types'
import { isRelativeUrl, isSafeUrl } from './url'

const PUNCTUATION = /[!-/:-@[-`{-~]/
const ALPHANUMERIC = /[\p{L}\p{N}]/u
const AUTOLINK = /^<([a-zA-Z][a-zA-Z0-9+.-]{1,31}:[^\s<>]*)>/
const BARE_URL = /^https?:\/\/[^\s<]+/

type Check = (url: string) => boolean
interface Checks {
  link: Check
  image: Check
}

/** Adds text, and joins it to the text node before it. */
function pushText(out: Inline[], text: string): void {
  if (text === '') return
  const last = out.at(-1)
  if (last?.type === 'text') last.text += text
  else out.push({ type: 'text', text })
}

function pushAll(out: Inline[], nodes: Inline[]): void {
  for (const node of nodes) {
    if (node.type === 'text') pushText(out, node.text)
    else out.push(node)
  }
}

/** The text of a list of nodes, with no markup. */
function plainText(nodes: Inline[]): string {
  return nodes
    .map(node => {
      if (node.type === 'text' || node.type === 'code') return node.text
      if (node.type === 'image') return node.alt
      if (node.type === 'break') return '\n'
      return plainText(node.children)
    })
    .join('')
}

function runLength(source: string, at: number, char: string): number {
  let end = at
  while (source[end] === char) end++
  return end - at
}

/** The first item of a sorted list that is at least `min`, or undefined. */
function firstFrom(list: readonly number[] | undefined, min: number): number | undefined {
  if (!list) return undefined
  let low = 0
  let high = list.length
  while (low < high) {
    const middle = (low + high) >> 1
    if (list[middle]! < min) low = middle + 1
    else high = middle
  }
  return list[low]
}

/**
 * The matches of one source, found in one pass, so that each look-up is fast. Without them, a
 * search from each opener to the end of the text is quadratic, and a long reply freezes the tab.
 */
class Tables {
  /** For each length, the start of each backtick run of that length. */
  readonly #runs = new Map<number, number[]>()
  /** The positions that the scan from the start reaches: escapes and code spans are skipped. */
  readonly #onWalk: Uint8Array
  /** "[" to its "]". */
  readonly #brackets = new Map<number, number>()
  /** `char + length` to each run that can close emphasis. */
  readonly #closers = new Map<string, number[]>()
  /** "(" to its ")", in a link destination. */
  readonly #parens = new Map<number, number>()
  readonly #next = new Map<string, Int32Array>()

  constructor(readonly source: string) {
    const length = source.length
    for (let at = 0; at < length;) {
      if (source[at] !== '`') {
        at++
        continue
      }
      const run = runLength(source, at, '`')
      let list = this.#runs.get(run)
      if (!list) this.#runs.set(run, (list = []))
      list.push(at)
      at += run
    }

    this.#onWalk = new Uint8Array(length + 1)
    const open: number[] = []
    for (let at = 0; at < length;) {
      this.#onWalk[at] = 1
      const char = source[at]!
      if (char === '\\') {
        at += 2
        continue
      }
      if (char === '`') {
        const span = this.codeSpanEnd(at)
        at = span ? span.end + span.length : at + runLength(source, at, '`')
        continue
      }
      if (char === '[') open.push(at)
      else if (char === ']' && open.length > 0) this.#brackets.set(open.pop()!, at)
      else if (
        (char === '*' || char === '_' || char === '~') &&
        !(this.#onWalk[at - 1] && source[at - 1] === char)
      ) {
        const run = runLength(source, at, char)
        const before = source[at - 1] ?? ' '
        const after = source[at + run] ?? ' '
        if (!/\s/.test(before) && (char !== '_' || !ALPHANUMERIC.test(after))) {
          const key = char + run
          let list = this.#closers.get(key)
          if (!list) this.#closers.set(key, (list = []))
          list.push(at)
        }
      }
      at++
    }

    const parens: number[] = []
    for (let at = 0; at < length; at++) {
      const char = source[at]
      if (char === '\\' && PUNCTUATION.test(source[at + 1] ?? '')) at++
      else if (char === '(') parens.push(at)
      else if (char === ')' && parens.length > 0) this.#parens.set(parens.pop()!, at)
    }
  }

  /** The end of a code span that starts at `at`, or undefined. */
  codeSpanEnd(at: number): { end: number; length: number } | undefined {
    const length = runLength(this.source, at, '`')
    const end = firstFrom(this.#runs.get(length), at + length)
    return end === undefined ? undefined : { end, length }
  }

  /** The index of the "]" that closes the "[" at `at`, or -1. */
  closingBracket(at: number): number {
    return (this.#onWalk[at] && this.#brackets.get(at)) || -1
  }

  /** The index of the delimiter run that closes `marker`, from `from`, or -1. */
  closingDelimiter(from: number, marker: string): number {
    if (!this.#onWalk[from]) return -1
    return firstFrom(this.#closers.get(marker[0]! + marker.length), from + 1) ?? -1
  }

  /** The ")" that closes the "(" at `at`, or -1. */
  closingParen(at: number): number {
    return this.#parens.get(at) ?? -1
  }

  /** The first index from `from` where `test` is true for the character, or the length. */
  next(name: string, test: (char: string) => boolean, from: number): number {
    let table = this.#next.get(name)
    if (!table) {
      const source = this.source
      table = new Int32Array(source.length + 1)
      table[source.length] = source.length
      for (let at = source.length - 1; at >= 0; at--) {
        table[at] = test(source[at]!) ? at : table[at + 1]!
      }
      this.#next.set(name, table)
    }
    return from >= this.source.length ? this.source.length : table[from]!
  }
}

const isSpace = (char: string) => /\s/.test(char)
const notBlank = (char: string) => char !== ' ' && char !== '\n'

/** The index of `char` from `from`, or -1. */
function indexOf(tables: Tables, char: string, from: number): number {
  const at = tables.next(char, c => c === char, from)
  return at === tables.source.length ? -1 : at
}

/** Reads `(url "title")` at `at`. Gives the URL and the index after ")". */
function destination(tables: Tables, at: number): { url: string; end: number } | undefined {
  const source = tables.source
  if (source[at] !== '(') return undefined
  let index = tables.next('blank', notBlank, at + 1)
  // The URL is read only when the destination is complete: a slice for each failed opener is
  // quadratic.
  let url: () => string
  if (source[index] === '<') {
    const close = indexOf(tables, '>', index)
    if (close === -1) return undefined
    const line = indexOf(tables, '\n', index)
    if (line !== -1 && line < close) return undefined
    const from = index + 1
    url = () => source.slice(from, close)
    index = close + 1
  } else {
    const paren = tables.closingParen(at)
    const space = tables.next('space', isSpace, index)
    const from = index
    const end = paren === -1 ? space : Math.min(paren, space)
    url = () => source.slice(from, end).replace(/\\([!-/:-@[-`{-~])/g, '$1')
    index = end
  }
  index = tables.next('blank', notBlank, index)
  const quote = source[index]
  if (quote === '"' || quote === "'" || quote === '(') {
    const close = indexOf(tables, quote === '(' ? ')' : quote, index + 1)
    if (close === -1) return undefined
    index = tables.next('blank', notBlank, close + 1)
  }
  return source[index] === ')' ? { url: url(), end: index + 1 } : undefined
}

/** Nested emphasis and links deeper than this are text. The limit keeps the cost linear. */
const MAX_DEPTH = 16

/** A block with more characters shows as plain text. */
export const MAX_INLINE_LENGTH = 20_000

const AUTOLINK_AT = new RegExp(AUTOLINK.source.slice(1), 'y')
const BARE_URL_AT = new RegExp(BARE_URL.source.slice(1), 'y')

function parse(source: string, checks: Checks, depth: number): Inline[] {
  const check = checks.link
  if (depth > MAX_DEPTH) return source === '' ? [] : [{ type: 'text', text: source }]
  const tables = new Tables(source)
  const out: Inline[] = []
  let index = 0

  while (index < source.length) {
    const char = source[index]!
    const next = source[index + 1] ?? ''

    if (char === '\\') {
      if (next === '\n') {
        out.push({ type: 'break' })
        index += 2
      } else if (PUNCTUATION.test(next)) {
        pushText(out, next)
        index += 2
      } else {
        pushText(out, char)
        index++
      }
      continue
    }

    if (char === '\n') {
      const last = out.at(-1)
      if (last?.type === 'text' && / {2,}$/.test(last.text)) {
        last.text = last.text.replace(/ +$/, '')
        out.push({ type: 'break' })
      } else {
        if (last?.type === 'text') last.text = last.text.replace(/ +$/, '')
        pushText(out, '\n')
      }
      index++
      continue
    }

    if (char === '`') {
      const span = tables.codeSpanEnd(index)
      if (!span) {
        const run = runLength(source, index, '`')
        pushText(out, '`'.repeat(run))
        index += run
        continue
      }
      let text = source.slice(index + span.length, span.end).replace(/\n/g, ' ')
      if (text.length > 2 && text.startsWith(' ') && text.endsWith(' ') && text.trim() !== '') {
        text = text.slice(1, -1)
      }
      out.push({ type: 'code', text })
      index = span.end + span.length
      continue
    }

    if (char === '[' || (char === '!' && next === '[')) {
      const image = char === '!'
      const open = image ? index + 1 : index
      const close = tables.closingBracket(open)
      const target = close === -1 ? undefined : destination(tables, close + 1)
      if (target) {
        const label = parse(source.slice(open + 1, close), checks, depth + 1)
        if (image) {
          const alt = plainText(label)
          if (check(target.url) && checks.image(target.url)) {
            out.push({ type: 'image', src: target.url, alt })
          } else pushText(out, alt)
        } else if (check(target.url)) {
          out.push({ type: 'link', href: target.url, children: label })
        } else {
          pushAll(out, label)
        }
        index = target.end
        continue
      }
      pushText(out, char)
      index++
      continue
    }

    if (char === '<') {
      AUTOLINK_AT.lastIndex = index
      const match = AUTOLINK_AT.exec(source)
      if (match && check(match[1]!)) {
        out.push({ type: 'link', href: match[1]!, children: [{ type: 'text', text: match[1]! }] })
        index += match[0].length
        continue
      }
    }

    if (char === 'h' && !ALPHANUMERIC.test(source[index - 1] ?? ' ')) {
      BARE_URL_AT.lastIndex = index
      const match = BARE_URL_AT.exec(source)
      if (match) {
        let url = match[0].replace(/[.,:;!?'"]+$/, '')
        const opens = url.match(/\(/g)?.length ?? 0
        let closes = url.match(/\)/g)?.length ?? 0
        while (url.endsWith(')') && opens < closes) {
          url = url.slice(0, -1)
          closes--
        }
        // A URL that the check refuses stays text, so the next "h" does not read it again.
        if (check(url))
          out.push({ type: 'link', href: url, children: [{ type: 'text', text: url }] })
        else pushText(out, url)
        index += url.length
        continue
      }
    }

    if (char === '*' || char === '_' || (char === '~' && next === '~')) {
      const run = runLength(source, index, char)
      const marker = char === '~' ? '~~' : char.repeat(run >= 2 ? 2 : 1)
      const after = source[index + marker.length] ?? ''
      const before = source[index - 1] ?? ' '
      const opens =
        run === marker.length &&
        after !== '' &&
        !/\s/.test(after) &&
        (char !== '_' || !ALPHANUMERIC.test(before))
      const close = opens ? tables.closingDelimiter(index + marker.length, marker) : -1
      if (close !== -1) {
        const type = char === '~' ? 'delete' : marker.length === 2 ? 'strong' : 'emphasis'
        out.push({
          type,
          children: parse(source.slice(index + marker.length, close), checks, depth + 1),
        })
        index = close + marker.length
        continue
      }
      pushText(out, char.repeat(run))
      index += run
      continue
    }

    pushText(out, char)
    index++
  }
  return out
}

/** Parses the inline markdown of one block. HTML stays text. */
export function parseInline(source: string, options: MarkdownOptions = {}): Inline[] {
  if (source.length > MAX_INLINE_LENGTH) return [{ type: 'text', text: source }]
  const checks = {
    link: options.isSafeUrl ?? isSafeUrl,
    image: options.isSafeImageUrl ?? isRelativeUrl,
  }
  return parse(source, checks, 0)
}
