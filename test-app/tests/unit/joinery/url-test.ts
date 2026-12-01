import { module, test } from 'qunit'
import { isSafeMediaUrl, isSafeUrl } from '@ember-marquetry/joinery'

module('Unit | joinery | isSafeUrl', function () {
  test('it permits http, https, mailto, tel and relative URLs', function (assert) {
    for (const url of [
      'https://example.com/a?b=c#d',
      'http://example.com',
      'HTTPS://EXAMPLE.COM/',
      'mailto:ada@example.com',
      'tel:+15551234',
      '/orders/12',
      'orders/12',
      './a',
      '../a',
      '?page=2',
      '#top',
      '  https://example.com  ',
    ]) {
      assert.true(isSafeUrl(url), url)
    }
  })

  test('it refuses other schemes and values that hide a scheme', function (assert) {
    for (const url of [
      'javascript:alert(1)',
      'JaVaScRiPt:alert(1)',
      ' javascript:alert(1)',
      'java\tscript:alert(1)',
      'java\nscript:alert(1)',
      '\u0001javascript:alert(1)',
      'data:text/html,<script>alert(1)</script>',
      'vbscript:msgbox(1)',
      'blob:https://example.com/1',
      'file:///etc/passwd',
      'ftp://example.com',
      'ws://example.com',
      '\\\\example.com\\a',
      '/\\example.com',
      'https:\\\\example.com',
      'http://',
      '',
      '   ',
    ]) {
      assert.false(isSafeUrl(url), JSON.stringify(url))
    }
    for (const value of [undefined, null, 4, {}, ['https://example.com']]) {
      assert.false(isSafeUrl(value), String(value))
    }
  })

  test('a host list limits absolute and protocol-relative URLs', function (assert) {
    const options = { hosts: ['example.com', '*.cdn.example.com'] }
    assert.true(isSafeUrl('https://example.com/a', options))
    assert.true(isSafeUrl('https://EXAMPLE.com/a', options))
    assert.true(isSafeUrl('https://img.cdn.example.com/a.png', options))
    assert.true(isSafeUrl('//example.com/a', options))
    assert.true(isSafeUrl('/a', options), 'a relative URL has the host of the page')
    assert.true(isSafeUrl('mailto:ada@elsewhere.test', options), 'mailto has no host')
    assert.false(isSafeUrl('https://evil.test/a', options))
    assert.false(isSafeUrl('https://example.com.evil.test/a', options))
    assert.false(isSafeUrl('https://cdn.example.com/a', options), 'the wildcard needs a subdomain')
    assert.false(isSafeUrl('https://example.com@evil.test/a', options))
    assert.false(isSafeUrl('//evil.test/a', options))
  })

  test('without a host list, a protocol-relative URL is permitted', function (assert) {
    assert.true(isSafeUrl('//example.com/a'))
  })

  test('isSafeMediaUrl permits only relative URLs, unless mediaHosts lists the host', function (assert) {
    for (const url of ['/a.png', 'a.png', './a.png', '?v=1']) {
      assert.true(isSafeMediaUrl(url), url)
    }
    for (const url of [
      'https://attacker.example/p.png?v=secret',
      '//attacker.example/p.png',
      'mailto:ada@example.com',
      'tel:+15551234',
      'data:image/png;base64,xx',
      'javascript:alert(1)',
      '/\\attacker.example/p.png',
    ]) {
      assert.false(isSafeMediaUrl(url), url)
    }
    const options = { mediaHosts: ['cdn.example.com'], hosts: ['example.com'] }
    assert.true(isSafeMediaUrl('https://cdn.example.com/a.png', options))
    assert.false(isSafeMediaUrl('https://example.com/a.png', options), 'hosts is for links')
    assert.false(isSafeMediaUrl('mailto:ada@cdn.example.com', options))
  })
})
