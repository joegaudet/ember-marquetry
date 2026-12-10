import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { settled } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { AvatarHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { renderSpec } from '../../../helpers/joinery.gts'

// Joinery draws the initials in `--muted-foreground` on `--muted`, under 4.5:1. Its own avatar
// test leaves out the same rule for the fallback.
const BUT_THE_INITIALS = {
  include: [['#ember-testing-container']],
  exclude: [['[data-slot="avatar-fallback"]']],
}

// The other name of the test server is another host. A request to it stays on this machine.
const otherHost = location.hostname === 'localhost' ? '127.0.0.1' : 'localhost'
const leakUrl = `${location.protocol}//${otherHost}:${location.port}/leak.png`

module('Integration | joinery | Avatar', function (hooks) {
  setupRenderingTest(hooks)

  test('without an image, it shows the fallback text', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Avatar', props: { fallback: 'AL', alt: 'Ada Lovelace', size: 'lg' } },
    })
    const avatar = new AvatarHarness('root')

    assert.strictEqual(avatar.element, scene.harness.find('root'))
    assert.strictEqual(avatar.fallbackText, 'AL')
    assert.strictEqual(avatar.size, 'lg')
    assert.strictEqual(avatar.image, null)
    await a11yAudit(BUT_THE_INITIALS)
  })

  // The browser loads an image with no click. A template must not put the state in a URL of
  // another host: the image request would send what the user types to that host.
  test('an image URL with another host is removed, and the initials show', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Avatar',
          props: {
            fallback: 'AL',
            alt: 'Ada Lovelace',
            src: { $template: `${leakUrl}?v=\${/form/password}` },
          },
        },
      },
      { state: { form: { password: 'hunter2' } } },
    )
    await settled()
    const avatar = new AvatarHarness('root')

    // The request is the leak, so the test looks for the request, not only for an element.
    const requests = performance
      .getEntriesByType('resource')
      .filter(entry => entry.name.startsWith(leakUrl))
    assert.deepEqual(requests, [], 'the browser sent no request to the other host')
    assert.strictEqual(avatar.image, null)
    await scene.harness.countOf('img').should.equal(0)
    assert.strictEqual(avatar.fallbackText, 'AL')
    await a11yAudit(BUT_THE_INITIALS)
  })

  test('the image URL passes the URL check', function (assert) {
    assert.true(catalog.validateProps('Avatar', { fallback: 'A', src: '/a.png', alt: 'A' }).ok)
    assert.false(
      catalog.validateProps('Avatar', { fallback: 'A', src: 'https://a.example/a.png', alt: 'A' })
        .ok,
      'by default, an image URL is relative',
    )
    assert.false(
      catalog.validateProps('Avatar', { fallback: 'A', src: 'javascript:alert(1)', alt: 'A' }).ok,
    )
  })
})
