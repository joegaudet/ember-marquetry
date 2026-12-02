# @ember-marquetry/markdown

A markdown parser for streamed model text. It gives a tree of blocks with no HTML, and it
parses again only the last block while the text streams. The chat package of
[Marquetry](https://joegaudet.com/ember-marquetry/) renders the tree with Joinery components.

```bash
pnpm add @ember-marquetry/markdown
```

```ts
import { createMarkdownStream, parseMarkdown } from '@ember-marquetry/markdown'

parseMarkdown('# Hello\n\nSome **bold** text.')

const stream = createMarkdownStream()
for await (const chunk of text) {
  const { blocks } = stream.push(chunk) // a block that did not change keeps its identity
}
stream.end()
```

## What it reads

- Blocks: paragraphs, ATX and setext headings, fenced code (`open` while the closing fence did
  not arrive), bullet and ordered lists (tight or loose, nested), block quotes, rules, and GFM
  tables with alignment.
- Inline: strong, emphasis, strikethrough, code spans, links, images, autolinks
  (`<https://...>` and bare `https://` URLs), backslash escapes and hard breaks.

It does not read indented code blocks, link reference definitions, footnotes or HTML. HTML
stays text.

## Safety

- The tree holds no HTML. A renderer makes each node from data.
- A link or an image with a URL that is not safe becomes its text. The default check,
  `isSafeUrl`, accepts `http:`, `https:`, `mailto:`, `tel:` and relative URLs, and refuses
  every other scheme. Pass `{ isSafeUrl }` to use your own check.
- An image must also pass `isSafeImageUrl`. The default, `isRelativeUrl`, accepts only a relative
  URL, because the browser loads an image with no click, and the URL can send data to its host.
  Pass `{ isSafeImageUrl }` to permit some hosts.
- An image is a node with `src` and `alt`. The renderer decides if it shows images.
- A block of more than 20,000 characters is plain text, and emphasis or links nested more than
  16 levels deep are text. Each scanner reads a block in one pass, so a long reply cannot freeze
  the tab.

## Streams

`createMarkdownStream()` parses the text again only after the last final block. A block is
final when a later block starts in the complete lines, because later text can only change the
last block. A partial line never makes a block final: `#` is a heading, but `#tag` is text.
A test checks this rule against `parseMarkdown` after each character of many random documents.
