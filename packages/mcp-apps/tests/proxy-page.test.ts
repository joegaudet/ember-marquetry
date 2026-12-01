import { describe, expect, it } from 'vitest'
import { createProxyPage } from '../src/proxy-page'

const script = 'run()'

describe('createProxyPage', () => {
  it('writes a page with the config and the script of the proxy', async () => {
    const page = await createProxyPage({ hostOrigins: ['https://app.example.com'] }, script)
    expect(page).toMatch(/^<!doctype html>/)
    expect(page).toContain('<meta name="referrer" content="no-referrer">')
    expect(page).toContain(
      'window.__MARQUETRY_PROXY__ = {"hostOrigins":["https://app.example.com"]}',
    )
    expect(page).toContain('<script>run()</script>')
  })

  it('refuses host origins that are not origins', async () => {
    await expect(createProxyPage({ hostOrigins: ['*'] }, script)).rejects.toThrow(/origin/)
    await expect(createProxyPage({ hostOrigins: [] }, script)).rejects.toThrow(/origin/)
  })

  it('escapes the characters that could end the script element', async () => {
    const page = await createProxyPage({ hostOrigins: ['https://a.example'] }, 'x("</script>")')
    expect(page).not.toContain('x("</script>")')
    expect(page).toContain('x("<\\/script>")')
  })
})
