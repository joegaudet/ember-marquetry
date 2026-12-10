import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { AttachmentHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Attachment', function (hooks) {
  setupRenderingTest(hooks)

  test('a file with an icon, a link and an action', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Attachment',
        props: {
          title: 'report.pdf',
          description: 'PDF · 1.8 MB',
          icon: 'file-text',
          href: '/files/report.pdf',
        },
        slots: { actions: ['remove'] },
      },
      remove: { type: 'Button', props: { label: 'Remove report.pdf', icon: 'x', size: 'icon-xs' } },
    })
    const attachment = new AttachmentHarness('root')

    assert.strictEqual(attachment.element, scene.harness.find('root'))
    assert.strictEqual(attachment.state, 'done')
    assert.strictEqual(attachment.title, 'report.pdf')
    assert.strictEqual(attachment.description, 'PDF · 1.8 MB')
    assert.strictEqual(attachment.mediaVariant, 'icon')
    assert.strictEqual(attachment.href, '/files/report.pdf')
    assert.strictEqual(attachment.triggerLabel, 'report.pdf')
    assert.true(attachment.actionsElement.contains(scene.harness.find('remove')))
    await a11yAudit()
  })

  test('an upload shows a spinner; an image shows a preview', async function (assert) {
    await renderSpec({
      root: { type: 'Stack', props: {}, children: ['upload', 'photo'] },
      upload: {
        type: 'Attachment',
        props: { title: 'data.zip', description: 'Uploading · 64%', state: 'uploading' },
      },
      photo: {
        type: 'Attachment',
        props: { title: 'cat.png', image: '/cat.png', alt: 'A cat', orientation: 'vertical' },
      },
    })
    const upload = new AttachmentHarness('upload')
    const photo = new AttachmentHarness('photo')

    assert.true(upload.isBusy)
    await new RenderHarness({ within: upload.media })
      .countOf('[data-slot="spinner"]')
      .should.be.above(0)
    assert.false(upload.hasTrigger)
    assert.strictEqual(photo.mediaVariant, 'image')
    assert.strictEqual(photo.imageAlt, 'A cat')
    assert.strictEqual(photo.orientation, 'vertical')
    await a11yAudit()
  })

  test('the catalog refuses a script URL', function (assert) {
    assert.false(catalog.validateProps('Attachment', { title: 'x', href: 'javascript:1' }).ok)
    assert.false(catalog.validateProps('Attachment', { title: 'x', image: 'javascript:1' }).ok)
  })
})
