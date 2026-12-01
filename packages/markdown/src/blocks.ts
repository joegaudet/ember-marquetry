import { parseInline } from './inline'
import type { Align, Block, Inline, MarkdownOptions } from './types'

const FENCE = /^( {0,3})(`{3,}|~{3,})(.*)$/
const ATX = /^ {0,3}(#{1,6})(?:[ \t]|$)/
const RULE = /^ {0,3}(?:(?:\*[ \t]*){3,}|(?:-[ \t]*){3,}|(?:_[ \t]*){3,})$/
const SETEXT = /^ {0,3}(=+|-+)[ \t]*$/
const QUOTE = /^ {0,3}> ?/
const LIST = /^( {0,3})([-*+]|(\d{1,9})([.)]))(?:([ \t]+)(.*))?$/
const DELIMITER_CELL = /^:?-+:?$/

/** The blocks of some lines, and the index of the first line of each block. */
export interface Parsed {
  blocks: Block[]
  starts: number[]
}

interface ListMarker {
  indent: number
  /** `-`, `*`, `+`, `.` or `)`. Two items of one list have the same kind. */
  kind: string
  ordered: boolean
  start: number
  /** The column where the content of the item starts. */
  content: number
  /** The first line of content. */
  first: string
}

const isBlank = (line: string) => line.trim() === ''

/** Block quotes and lists nested deeper than this are a paragraph. The limit keeps the stack. */
const MAX_DEPTH = 32

/**
 * The text of an ATX heading, or undefined. The text has no closing "#" sequence. A regular
 * expression with a lazy group is quadratic on a long line of spaces, so this is a loop.
 */
function atx(line: string): { level: number; text: string } | undefined {
  const match = ATX.exec(line)
  if (!match) return undefined
  let text = line.slice(match[0].length - (match[0].endsWith('#') ? 0 : 1)).replace(/[ \t]+$/, '')
  const closing = /[ \t]#+$/.exec(text)
  if (closing) text = text.slice(0, closing.index)
  return { level: match[1]!.length, text: text.trim() }
}

function indentOf(line: string): number {
  return line.length - line.trimStart().length
}

function listMarker(line: string): ListMarker | undefined {
  const match = LIST.exec(line)
  if (!match) return undefined
  const indent = match[1]!.length
  const marker = match[2]!
  const ordered = match[3] !== undefined
  const spaces = match[5] ?? ''
  const rest = match[6] ?? ''
  const empty = rest.trim() === ''
  // More than four spaces after the marker start an indented line in the item; one space counts.
  const gap = empty ? 1 : spaces.length > 4 ? 1 : spaces.length
  return {
    indent,
    kind: ordered ? match[4]! : marker,
    ordered,
    start: ordered ? Number(match[3]) : 1,
    content: indent + marker.length + gap,
    first: empty ? '' : spaces.length > 4 ? spaces.slice(1) + rest : rest,
  }
}

function fenceOf(line: string) {
  const match = FENCE.exec(line)
  if (!match) return undefined
  const info = match[3]!.trim()
  // The info string of a backtick fence cannot hold a backtick.
  if (match[2]![0] === '`' && info.includes('`')) return undefined
  return { indent: match[1]!.length, char: match[2]![0]!, length: match[2]!.length, info }
}

/** True when the line starts a block that ends a paragraph. */
function interrupts(line: string): boolean {
  if (fenceOf(line) || ATX.test(line) || RULE.test(line) || QUOTE.test(line)) return true
  const marker = listMarker(line)
  // An empty item, or an ordered item that does not start at 1, cannot end a paragraph.
  return marker !== undefined && marker.first !== '' && (!marker.ordered || marker.start === 1)
}

/** The cells of a table row. An escaped pipe stays in the cell, and the inline parser reads it. */
function cells(line: string): string[] {
  let text = line.trim()
  if (text.startsWith('|')) text = text.slice(1)
  if (text.endsWith('|') && !text.endsWith('\\|')) text = text.slice(0, -1)
  const out: string[] = []
  let cell = ''
  for (let index = 0; index < text.length; index++) {
    const char = text[index]
    if (char === '\\' && text[index + 1] === '|') {
      cell += '\\|'
      index++
    } else if (char === '|') {
      out.push(cell.trim())
      cell = ''
    } else {
      cell += char
    }
  }
  out.push(cell.trim())
  return out
}

function delimiterRow(line: string | undefined, count: number): Align[] | undefined {
  if (line === undefined || !line.includes('-')) return undefined
  const row = cells(line)
  if (row.length !== count || !row.every(cell => DELIMITER_CELL.test(cell))) return undefined
  return row.map(cell => {
    const start = cell.startsWith(':')
    const end = cell.endsWith(':')
    return start && end ? 'center' : end ? 'end' : start ? 'start' : null
  })
}

function paragraphText(lines: string[]): string {
  return lines
    .map(line => line.trimStart())
    .join('\n')
    .trimEnd()
}

/** Parses lines to blocks. */
export function parseLines(lines: string[], options: MarkdownOptions = {}, depth = 0): Parsed {
  const blocks: Block[] = []
  const starts: number[] = []
  const inline = (text: string): Inline[] => parseInline(text, options)
  if (depth > MAX_DEPTH) {
    const text = paragraphText(lines.filter(line => !isBlank(line)))
    return text === ''
      ? { blocks, starts }
      : { blocks: [{ type: 'paragraph', children: inline(text) }], starts: [0] }
  }
  let index = 0

  const add = (block: Block, start: number) => {
    blocks.push(block)
    starts.push(start)
  }

  while (index < lines.length) {
    const line = lines[index]!
    const start = index

    if (isBlank(line)) {
      index++
      continue
    }

    const fence = fenceOf(line)
    if (fence) {
      const close = new RegExp(`^ {0,3}\\${fence.char}{${fence.length},}[ \\t]*$`)
      const body: string[] = []
      index++
      let open = true
      while (index < lines.length) {
        const current = lines[index]!
        index++
        if (close.test(current)) {
          open = false
          break
        }
        const strip = Math.min(fence.indent, indentOf(current))
        body.push(current.slice(strip))
      }
      const lang = fence.info.split(/\s+/)[0]
      const block: Block = { type: 'code', text: body.join('\n'), open }
      add(lang ? { type: 'code', lang, text: block.text, open } : block, start)
      continue
    }

    const heading = atx(line)
    if (heading) {
      const level = heading.level as 1 | 2 | 3 | 4 | 5 | 6
      add({ type: 'heading', level, children: inline(heading.text) }, start)
      index++
      continue
    }

    if (RULE.test(line)) {
      add({ type: 'rule' }, start)
      index++
      continue
    }

    if (QUOTE.test(line)) {
      const inner: string[] = []
      let lazy = false
      while (index < lines.length) {
        const current = lines[index]!
        if (QUOTE.test(current)) {
          const stripped = current.replace(QUOTE, '')
          inner.push(stripped)
          lazy = !isBlank(stripped) && !fenceOf(stripped)
        } else if (lazy && !isBlank(current) && !interrupts(current)) {
          inner.push(current)
        } else {
          break
        }
        index++
      }
      add({ type: 'blockquote', children: parseLines(inner, options, depth + 1).blocks }, start)
      continue
    }

    const marker = listMarker(line)
    if (marker) {
      const items: Block[][] = []
      let loose = false
      let item: string[] = [marker.first]
      let content = marker.content
      let previousBlank = false
      let previousText = marker.first !== ''

      const finish = () => {
        // Blank lines at the end belong to the list, not to the item.
        while (item.length > 1 && isBlank(item.at(-1)!)) item.pop()
        const parsed = parseLines(item, options, depth + 1)
        if (
          parsed.starts.some((first, position) => position > 0 && isBlank(item[first - 1] ?? ''))
        ) {
          loose = true
        }
        items.push(parsed.blocks)
      }

      index++
      while (index < lines.length) {
        const current = lines[index]!
        if (isBlank(current)) {
          item.push('')
          previousBlank = true
          previousText = false
          index++
          continue
        }
        if (indentOf(current) >= content) {
          item.push(current.slice(content))
        } else {
          const sibling = listMarker(current)
          if (sibling && sibling.kind === marker.kind && sibling.indent < content) {
            finish()
            if (previousBlank) loose = true
            item = [sibling.first]
            content = sibling.content
            previousText = sibling.first !== ''
            previousBlank = false
            index++
            continue
          }
          // A line that cannot end a paragraph continues the paragraph of the item.
          const lazy = previousText && !interrupts(current)
          if (!lazy) break
          item.push(current.trim())
        }
        previousBlank = false
        previousText = true
        index++
      }
      finish()
      const list: Block = marker.ordered
        ? { type: 'list', ordered: true, start: marker.start, tight: !loose, items }
        : { type: 'list', ordered: false, tight: !loose, items }
      add(list, start)
      continue
    }

    if (line.includes('|')) {
      const head = cells(line)
      const align = delimiterRow(lines[index + 1], head.length)
      if (align) {
        const rows: Inline[][][] = []
        index += 2
        // As in GFM, the rows end at a blank line or at the start of another block. A row with no
        // pipe is a row too, so a later chunk of the line cannot move it out of the table.
        while (index < lines.length && !isBlank(lines[index]!) && !interrupts(lines[index]!)) {
          const row = cells(lines[index]!)
          rows.push(head.map((_, column) => inline(row[column] ?? '')))
          index++
        }
        add({ type: 'table', align, head: head.map(cell => inline(cell)), rows }, start)
        continue
      }
    }

    const paragraph = [line]
    index++
    let level: 1 | 2 | undefined
    while (index < lines.length) {
      const current = lines[index]!
      const setext = SETEXT.exec(current)
      if (setext) {
        level = setext[1]![0] === '=' ? 1 : 2
        index++
        break
      }
      if (isBlank(current) || interrupts(current)) break
      paragraph.push(current)
      index++
    }
    const children = inline(paragraphText(paragraph))
    add(level ? { type: 'heading', level, children } : { type: 'paragraph', children }, start)
  }

  return { blocks, starts }
}

/** Splits text into lines, and removes the carriage return of a CRLF line end. */
export function splitLines(text: string): string[] {
  return text.split('\n').map(line => (line.endsWith('\r') ? line.slice(0, -1) : line))
}

/** Parses markdown to a tree of blocks. The tree holds no HTML. */
export function parseMarkdown(text: string, options: MarkdownOptions = {}): Block[] {
  return parseLines(splitLines(text), options).blocks
}
