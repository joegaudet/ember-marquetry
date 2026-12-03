import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { find, render, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CodeBlockHarness } from '@ember-joinery/code-block/test-support'
import { Markdown } from '@ember-marquetry/chat'
import { MarkdownHarness } from '@ember-marquetry/chat/test-support'

const document = [
  '## Orders',
  '',
  'Some **bold**, *soft*, ~~old~~ and `code` text, a [link](https://example.com/a).',
  '',
  '- one',
  '- two',
  '',
  '1. first',
  '',
  '> A quote',
  '',
  '---',
  '',
  '| Name | Total |',
  '| :--- | ----: |',
  '| Ada | 3 |',
  '',
  '```ts',
  'const a = 1',
  '```',
].join('\n')

module('Integration | chat | Markdown', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders the blocks and the inline parts with components', async function (assert) {
    await render(<template><Markdown @text={{document}} /></template>)

    assert.dom('h2').hasText('Orders')
    assert.dom('p strong').hasText('bold')
    assert.dom('p em').hasText('soft')
    assert.dom('p del').hasText('old')
    assert.dom('p code').hasText('code')
    assert.dom('a').hasAttribute('href', 'https://example.com/a').hasText('link')
    assert.dom('a').hasAttribute('rel', 'noopener noreferrer')
    assert.dom('ul li').exists({ count: 2 })
    assert.dom('ol li').hasText('first')
    assert.dom('blockquote').hasText('A quote')
    assert.dom('hr').exists()
    assert.dom('table th').exists({ count: 2 })
    assert.dom('table td').exists({ count: 2 })
    const code = new CodeBlockHarness()
    assert.deepEqual(
      code.lines.map(line => line.text),
      ['const a = 1'],
    )
    assert.true(code.isHighlighted)
    await a11yAudit()
  })

  test('a link with a URL that is not safe stays text', async function (assert) {
    const text = 'Click [here](javascript:alert(1)) now.'
    await render(<template><Markdown @text={{text}} /></template>)

    assert.dom('a').doesNotExist()
    assert.dom('p').includesText('here')
    await a11yAudit()
  })

  test('@isSafeUrl replaces the URL check', async function (assert) {
    const text = '[a](https://example.com) and [b](https://other.example)'
    const onlyExample = (url: string) => new URL(url).hostname === 'example.com'
    await render(<template><Markdown @text={{text}} @isSafeUrl={{onlyExample}} /></template>)

    assert.dom('a').exists({ count: 1 })
    assert.dom('a').hasText('a')
    await a11yAudit()
  })

  test('an image loads only from a relative URL, unless @isSafeImageUrl permits the host', async function (assert) {
    const text = '![Logo](/logo.png) ![Leak](https://attacker.example/p.png?d=secret)'
    await render(<template><Markdown @text={{text}} /></template>)

    assert.dom('img').exists({ count: 1 })
    assert.dom('img').hasAttribute('src', '/logo.png')
    assert.dom('img').hasAttribute('referrerpolicy', 'no-referrer')
    assert.dom('p').includesText('Leak')

    const images = (url: string) => url.startsWith('https://cdn.example/')
    const cdn = '![Chart](https://cdn.example/chart.png)'
    await render(<template><Markdown @text={{cdn}} @isSafeImageUrl={{images}} /></template>)
    assert.dom('img').hasAttribute('src', 'https://cdn.example/chart.png')
    await a11yAudit()
  })

  test('model text that looks like HTML stays text', async function (assert) {
    const text = 'Hello <img src=x onerror=alert(1)> <b>bold</b>'
    await render(<template><Markdown @text={{text}} /></template>)

    assert.dom('img').doesNotExist()
    assert.dom('b').doesNotExist()
    assert.dom('p').includesText('<b>bold</b>')
    await a11yAudit()
  })

  test('while the text streams, a finished block keeps its element', async function (assert) {
    class Stream {
      @tracked text = 'First paragraph.\n\nSec'
    }
    const stream = new Stream()
    await render(<template><Markdown @text={{stream.text}} /></template>)

    const first = find('p')
    assert.dom('p').exists({ count: 2 })
    stream.text += 'ond paragraph.\n\nThird'
    await settled()

    assert.strictEqual(find('p'), first, 'the first paragraph is the same element')
    assert.dom('p').exists({ count: 3 })

    stream.text = 'A new text'
    await settled()
    assert.dom('p').hasText('A new text', 'a text that does not continue the old text starts again')
    await a11yAudit()
  })
})

module('Integration | chat | MarkdownHarness', function (hooks) {
  setupRenderingTest(hooks)

  test('reads the headings, the bold text, the tables, the scripts and the links', async function () {
    const text = [
      '## Notes',
      '',
      'It is **fast** and <script>x()</script> stays text.',
      '[Docs](https://example.com/docs) and [bad](javascript:alert(1)).',
      '',
      '| a | b |',
      '| - | - |',
      '| 1 | 2 |',
    ].join('\n')
    await render(<template><Markdown @text={{text}} /></template>)
    const markdown = new MarkdownHarness()
    await markdown.headings().should.eql(['Notes'])
    await markdown.bold().should.eql(['fast'])
    await markdown.tables().should.equal(1)
    await markdown.scripts().should.equal(0)
    await markdown.links().should.eql(['https://example.com/docs'])
    await markdown.text().should.include('<script>x()</script>')
    await a11yAudit()
  })
})
