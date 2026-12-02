/** A part of a line of text. */
export type Inline =
  | { type: 'text'; text: string }
  | { type: 'strong' | 'emphasis' | 'delete'; children: Inline[] }
  | { type: 'code'; text: string }
  | { type: 'link'; href: string; children: Inline[] }
  | { type: 'image'; src: string; alt: string }
  | { type: 'break' }

export type Align = 'start' | 'center' | 'end' | null

/** A block of a document. The tree holds no HTML. */
export type Block =
  | { type: 'paragraph'; children: Inline[] }
  | { type: 'heading'; level: 1 | 2 | 3 | 4 | 5 | 6; children: Inline[] }
  /** `open` is true while the closing fence did not arrive. */
  | { type: 'code'; lang?: string; text: string; open: boolean }
  | { type: 'list'; ordered: boolean; start?: number; tight: boolean; items: Block[][] }
  | { type: 'blockquote'; children: Block[] }
  | { type: 'rule' }
  | { type: 'table'; align: Align[]; head: Inline[][]; rows: Inline[][][] }

export interface MarkdownOptions {
  /** Says if a link or an image can use a URL. Default: `isSafeUrl`. */
  isSafeUrl?: (url: string) => boolean
  /**
   * Says if an image can use a URL. An image must pass `isSafeUrl` too. Default: `isRelativeUrl`,
   * because the browser loads an image with no click.
   */
  isSafeImageUrl?: (url: string) => boolean
}
