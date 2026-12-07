import { module, test } from 'qunit'
import { linkHeadings } from 'docs-app/heading-anchors'
import { GuideHarness } from 'docs-app/tests/helpers'

function prose(): HTMLElement {
  const element = document.createElement('article')
  element.innerHTML =
    '<h1>Title</h1><h2 id="setup">Setup</h2><p>…</p><h3 id="more">More</h3><h2>No id</h2>'
  return element
}

module('Unit | linkHeadings', function () {
  test('gives every h2 and h3 with an id a link to itself', async function () {
    const element = prose()
    const article = new GuideHarness({ within: element })
    linkHeadings(element, '')
    await article.attributeOf('#setup a.heading-anchor', 'href').should.equal('#setup')
    await article.attributeOf('#more a.heading-anchor', 'href').should.equal('#more')
    await article.countOf('h1 a').should.equal(0)
    await article.countOf('a.heading-anchor').should.equal(2)
    await article
      .attributeOf('#setup a.heading-anchor', 'aria-label')
      .should.equal('Link to “Setup”')
  })

  test("leaves an example's own headings alone", async function () {
    const element = prose()
    const article = new GuideHarness({ within: element })
    element.insertAdjacentHTML(
      'beforeend',
      '<figure class="example"><div><h2 id="typography">Typography</h2></div></figure>',
    )
    linkHeadings(element, '')
    await article.countOf('#typography a').should.equal(0)
    await article.countOf('a.heading-anchor').should.equal(2)
  })

  test('scrolls to the heading the hash names', function (assert) {
    const element = prose()
    const scrolled: string[] = []
    new GuideHarness({ within: element }).elementAt('#more').scrollIntoView = () =>
      scrolled.push('more')
    assert.true(linkHeadings(element, '#more'), 'it found the target')
    assert.deepEqual(scrolled, ['more'])
  })

  test('ignores a hash that names nothing, and running twice adds one link', async function (assert) {
    const element = prose()
    assert.false(linkHeadings(element, '#nothing'), 'not there (yet)')
    linkHeadings(element, '')
    await new GuideHarness({ within: element }).countOf('a.heading-anchor').should.equal(2)
  })
})
