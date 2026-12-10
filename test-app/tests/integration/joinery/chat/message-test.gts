import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { BubbleHarness, MessageHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Message and Bubble', function (hooks) {
  setupRenderingTest(hooks)

  test('a Message has an author, an avatar, Bubble children and a footer', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Message',
        props: { author: 'Ada', footer: 'Read at 10:42' },
        children: ['first', 'second'],
        slots: { avatar: ['face'] },
      },
      face: { type: 'Avatar', props: { alt: 'Ada', fallback: 'A' } },
      first: { type: 'Bubble', props: { text: 'Hello.' } },
      second: { type: 'Bubble', props: { text: '<b>not bold</b>', variant: 'muted' } },
    })
    const message = new MessageHarness('root')

    assert.strictEqual(message.element, scene.harness.find('root'))
    assert.strictEqual(message.align, 'start')
    assert.strictEqual(message.headerText, 'Ada')
    assert.strictEqual(message.footerText, 'Read at 10:42')
    assert.true(message.avatar.contains(scene.harness.find('face')))
    assert.deepEqual(
      message.bubbles.map(bubble => bubble.text),
      ['Hello.', '<b>not bold</b>'],
      'the text is text, never HTML',
    )
    await scene.harness.countOf('b').should.equal(0)

    const second = new BubbleHarness('second')
    assert.strictEqual(second.variant, 'muted')
    assert.strictEqual(second.element, scene.harness.find('second'))
    await a11yAudit()
  })

  test('a Message and a Bubble at the end, with no author and no avatar', async function (assert) {
    await renderSpec({
      root: { type: 'Message', props: { align: 'end' }, children: ['mine'] },
      mine: { type: 'Bubble', props: { text: 'Thanks!', align: 'end' } },
    })
    const message = new MessageHarness('root')

    assert.strictEqual(message.align, 'end')
    assert.false(message.hasAvatar)
    assert.strictEqual(message.headerText, '')
    assert.strictEqual(new BubbleHarness('mine').align, 'end')
    await a11yAudit()
  })
})
