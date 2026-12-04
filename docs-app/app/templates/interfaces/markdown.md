# Markdown

`@ember-marquetry/markdown` is a markdown parser for streamed model text. It gives a tree of blocks
with no HTML. While the text streams, it parses again only the last block. The `<Markdown>`
component of `@ember-marquetry/chat` renders the tree with Ember components. It uses Joinery `Table`
for tables, and Joinery `CodeBlock` for code.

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

## Try it

Push **Stream the reply**: the text arrives in chunks of 12 characters. The heading, the bold
text and the table render with components. The script tag and the `javascript:` link stay text.

<Example @name="markdown-stream" @title="Streamed markdown" />

## What it reads

- Blocks: paragraphs, ATX and setext headings, fenced code, bullet and ordered lists, block
  quotes, rules, and GFM tables with alignment.
- Inline: strong, emphasis, strikethrough, code spans, links, images, autolinks, backslash
  escapes and hard breaks.

It does not read indented code blocks, link reference definitions, footnotes or HTML. HTML
stays text.

## Safety

- The tree holds no HTML. A renderer makes each node from data.
- A link or an image with a URL that is not safe becomes its text. The default check,
  `isSafeUrl`, accepts `http:`, `https:`, `mailto:`, `tel:` and relative URLs.
- Give `<Markdown @isSafeUrl>` the check of your catalog to permit only some hosts.
- An image must also pass `@isSafeImageUrl`. The default accepts only a relative URL, because the
  browser loads an image with no click. The URL of an image can send data to its host. The image has
  `referrerpolicy="no-referrer"`.
- A block of more than 20,000 characters is plain text. The parser reads each block in one pass,
  so a long reply cannot freeze the tab.
