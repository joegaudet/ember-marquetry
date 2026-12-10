import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CodeBlockHarness, setupClipboard } from '@ember-joinery/code-block/test-support'
import { mergeCatalogs } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import { codeBlockCatalog, codeBlockRegistry } from '@ember-marquetry/joinery/code-block'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = {
  catalog: mergeCatalogs(catalog, codeBlockCatalog),
  registry: mergeRegistries(registry, codeBlockRegistry),
}

const code = 'const greeting = "<b>hi</b>"\nconsole.log(greeting)\n'

module('Integration | joinery | add-ons | CodeBlock', function (hooks) {
  setupRenderingTest(hooks)
  const clipboard = setupClipboard(hooks)

  test('it highlights the code, numbers the lines and copies the code', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'CodeBlock',
          props: {
            code: { $state: '/code' },
            language: 'typescript',
            filename: 'greeting.ts',
            lineNumbers: true,
          },
        },
      },
      { ...options, state: { code } },
    )
    const block = new CodeBlockHarness('root')

    assert.strictEqual(block.element, scene.harness.find('root'))
    assert.strictEqual(block.title, 'greeting.ts')
    assert.true(block.isNumbered)
    assert.true(block.isHighlighted)
    assert.deepEqual(
      block.lines.map(line => line.text),
      ['const greeting = "<b>hi</b>"', 'console.log(greeting)'],
    )
    assert.deepEqual(
      block.lines.map(line => line.number),
      [1, 2],
    )
    // The code is text, not HTML.
    await new RenderHarness({ within: block.element }).countOf('b').should.equal(0)

    await block.copy()
    assert.strictEqual(clipboard.text, code)
    assert.true(block.isCopied)
    await a11yAudit()
  })

  test('without a language the code is plain text, and the copy button can go', async function (assert) {
    await renderSpec(
      { root: { type: 'CodeBlock', props: { code: 'ls -la\n<i>x</i>', copy: false } } },
      options,
    )
    const block = new CodeBlockHarness('root')

    assert.strictEqual(block.title, null)
    assert.false(block.isNumbered)
    assert.false(block.isHighlighted)
    assert.strictEqual(block.code, 'ls -la\n<i>x</i>')
    // The code is text, not HTML.
    await new RenderHarness({ within: block.element }).countOf('i').should.equal(0)
    assert.strictEqual(block.copyButton, null)
    await a11yAudit()
  })

  test('repair removes a language that is not in the list, and the code is plain text', async function (assert) {
    const scene = await renderSpec(
      { root: { type: 'CodeBlock', props: { code: 'fn main() {}', language: 'rust' } } },
      options,
    )
    const block = new CodeBlockHarness('root')

    assert.deepEqual(scene.harness.fallbacks, [])
    assert.false(block.isHighlighted)
    assert.strictEqual(block.code, 'fn main() {}')
    await a11yAudit()
  })

  test('code that is not a string shows the fallback', async function (assert) {
    const scene = await renderSpec(
      { root: { type: 'CodeBlock', props: { code: ['a', 'b'] } } },
      options,
    )

    assert.deepEqual(scene.harness.fallbacks, ['root'])
  })
})
