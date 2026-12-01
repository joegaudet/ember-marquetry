import Component from '@glimmer/component'
import type { TOC } from '@ember/component/template-only'
import { CodeBlock, highlightedCode } from '@ember-joinery/code-block'
import { Table } from '@ember-joinery/ember'
import {
  createMarkdownStream,
  type Block,
  type Inline,
  type MarkdownStream,
} from '@ember-marquetry/markdown'

/** The member of the union `U` whose `type` can be `T`. */
type Of<U, T> = U extends { type: infer K } ? (T extends K ? U : never) : never

/** The block of a type, or `undefined`: a template cannot narrow a union. */
function as<T extends Block['type']>(block: Block, type: T): Of<Block, T> | undefined {
  return block.type === type ? (block as Of<Block, T>) : undefined
}

function inline<T extends Inline['type']>(part: Inline, type: T): Of<Inline, T> | undefined {
  return part.type === type ? (part as Of<Inline, T>) : undefined
}

const is = (a: unknown, b: unknown): boolean => a === b

const Inlines: TOC<{ Args: { inlines: Inline[] } }> = <template>
  {{~#each @inlines as |part|~}}
    {{~#let (inline part "text") as |p|~}}{{~#if p~}}{{p.text}}{{~/if~}}{{~/let~}}
    {{~#let (inline part "strong") as |p|~}}
      {{~#if p~}}<strong><Inlines @inlines={{p.children}} /></strong>{{~/if~}}
    {{~/let~}}
    {{~#let (inline part "emphasis") as |p|~}}
      {{~#if p~}}<em><Inlines @inlines={{p.children}} /></em>{{~/if~}}
    {{~/let~}}
    {{~#let (inline part "delete") as |p|~}}
      {{~#if p~}}<del><Inlines @inlines={{p.children}} /></del>{{~/if~}}
    {{~/let~}}
    {{~#let (inline part "code") as |p|~}}{{~#if p~}}<code>{{p.text}}</code>{{~/if~}}{{~/let~}}
    {{~#let (inline part "link") as |p|~}}
      {{~#if p~}}
        <a href={{p.href}} rel="noopener noreferrer"><Inlines @inlines={{p.children}} /></a>
      {{~/if~}}
    {{~/let~}}
    {{~#let (inline part "image") as |p|~}}{{~#if p~}}<img src={{p.src}} alt={{p.alt}} referrerpolicy="no-referrer" />{{~/if~}}{{~/let~}}
    {{~#let (inline part "break") as |p|~}}{{~#if p~}}<br />{{~/if~}}{{~/let~}}
  {{~/each~}}
</template>

const Heading: TOC<{ Args: { level: number; inlines: Inline[] } }> = <template>
  {{#if (is @level 1)}}
    <h1><Inlines @inlines={{@inlines}} /></h1>
  {{else if (is @level 2)}}
    <h2><Inlines @inlines={{@inlines}} /></h2>
  {{else if (is @level 3)}}
    <h3><Inlines @inlines={{@inlines}} /></h3>
  {{else if (is @level 4)}}
    <h4><Inlines @inlines={{@inlines}} /></h4>
  {{else if (is @level 5)}}
    <h5><Inlines @inlines={{@inlines}} /></h5>
  {{else}}
    <h6><Inlines @inlines={{@inlines}} /></h6>
  {{/if}}
</template>

// `{{~ ~}}` keeps whitespace out of the `pre`: it shows each space and each newline.
const Code: TOC<{ Args: { code: string; language: string | undefined } }> = <template>
  <CodeBlock as |b|>
    <b.Actions><b.CopyButton @value={{@code}} /></b.Actions>
    {{#if @language}}
      <b.Content>
        {{~#each (highlightedCode @code @language) as |line|~}}
          <b.Line @code={{line}} />
        {{~/each~}}
      </b.Content>
    {{else}}
      <b.Content @code={{@code}} />
    {{/if}}
  </CodeBlock>
</template>

/** In a tight list, a paragraph shows its text with no `<p>`. */
const Blocks: TOC<{ Args: { blocks: Block[]; tight?: boolean } }> = <template>
  {{#each @blocks as |block|}}
    {{#let (as block "paragraph") as |b|}}
      {{#if b}}
        {{#if @tight}}<Inlines @inlines={{b.children}} />{{else}}<p><Inlines
              @inlines={{b.children}}
            /></p>{{/if}}
      {{/if}}
    {{/let}}
    {{#let (as block "heading") as |b|}}
      {{#if b}}<Heading @level={{b.level}} @inlines={{b.children}} />{{/if}}
    {{/let}}
    {{#let (as block "code") as |b|}}
      {{#if b}}<Code @code={{b.text}} @language={{b.lang}} />{{/if}}
    {{/let}}
    {{#let (as block "list") as |b|}}
      {{#if b}}
        {{#if b.ordered}}
          <ol start={{b.start}}>
            {{#each b.items as |item|}}<li><Blocks @blocks={{item}} @tight={{b.tight}} /></li>{{/each}}
          </ol>
        {{else}}
          <ul>
            {{#each b.items as |item|}}<li><Blocks @blocks={{item}} @tight={{b.tight}} /></li>{{/each}}
          </ul>
        {{/if}}
      {{/if}}
    {{/let}}
    {{#let (as block "blockquote") as |b|}}
      {{#if b}}<blockquote><Blocks @blocks={{b.children}} /></blockquote>{{/if}}
    {{/let}}
    {{#let (as block "rule") as |b|}}{{#if b}}<hr />{{/if}}{{/let}}
    {{#let (as block "table") as |b|}}
      {{#if b}}
        <Table as |t|>
          <t.Header>
            <t.Row>
              {{#each b.head as |cell|}}<t.Head><Inlines @inlines={{cell}} /></t.Head>{{/each}}
            </t.Row>
          </t.Header>
          <t.Body>
            {{#each b.rows as |row|}}
              <t.Row>
                {{#each row as |cell|}}<t.Cell><Inlines @inlines={{cell}} /></t.Cell>{{/each}}
              </t.Row>
            {{/each}}
          </t.Body>
        </Table>
      {{/if}}
    {{/let}}
  {{/each}}
</template>

/** One markdown stream for a text that grows. A text that does not continue starts again. */
type Check = ((url: string) => boolean) | undefined

class StreamedText {
  #stream: MarkdownStream | undefined
  #check: Check
  #imageCheck: Check
  #seen = ''
  #blocks: Block[] = []

  read(text: string, isSafeUrl: Check, isSafeImageUrl: Check): Block[] {
    if (
      !this.#stream ||
      isSafeUrl !== this.#check ||
      isSafeImageUrl !== this.#imageCheck ||
      !text.startsWith(this.#seen)
    ) {
      this.#stream = createMarkdownStream({
        ...(isSafeUrl && { isSafeUrl }),
        ...(isSafeImageUrl && { isSafeImageUrl }),
      })
      this.#check = isSafeUrl
      this.#imageCheck = isSafeImageUrl
      this.#seen = ''
      this.#blocks = []
    }
    if (text.length > this.#seen.length) {
      this.#blocks = this.#stream.push(text.slice(this.#seen.length)).blocks
      this.#seen = text
    }
    return this.#blocks
  }
}

export interface MarkdownSignature {
  Args: {
    /** The markdown so far. While it streams, each new text continues the text before it. */
    text: string
    /** Says if a link or an image can use a URL. Default: `isSafeUrl` of the markdown package. */
    isSafeUrl?: (url: string) => boolean
    /**
     * Says if an image can use a URL. An image must pass `@isSafeUrl` too. Default:
     * `isRelativeUrl` of the markdown package, because the browser loads an image with no click.
     */
    isSafeImageUrl?: (url: string) => boolean
  }
  Element: HTMLDivElement
}

/**
 * Renders markdown with Ember components. The parser makes no HTML, so text that looks like HTML
 * stays text. While `@text` grows, only the last block is parsed again, and each block before it
 * keeps its elements.
 *
 *   <Markdown @text={{part.text}} />
 */
export class Markdown extends Component<MarkdownSignature> {
  readonly #parser = new StreamedText()

  get blocks(): Block[] {
    return this.#parser.read(this.args.text, this.args.isSafeUrl, this.args.isSafeImageUrl)
  }

  <template>
    <div data-test-mq-markdown ...attributes><Blocks @blocks={{this.blocks}} /></div>
  </template>
}
