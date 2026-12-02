import { module, test } from 'qunit'
import { title } from 'docs-app/titles'

module('Unit | title', function () {
  test('names read in title case, as in the ui.shadcn.com sidebar', function (assert) {
    assert.strictEqual(title('getting-started'), 'Getting Started')
    assert.strictEqual(title('alert-dialog'), 'Alert Dialog')
    assert.strictEqual(title('button.md'), 'Button')
    assert.strictEqual(title('chart.gts.md'), 'Chart')
  })

  test('acronyms keep their capitals', function (assert) {
    assert.strictEqual(title('input-otp'), 'Input OTP')
    assert.strictEqual(title('rtl'), 'RTL')
    assert.strictEqual(title('dom-context'), 'DOM Context')
    assert.strictEqual(title('ai-sdk'), 'AI SDK')
    assert.strictEqual(title('sse'), 'SSE')
    assert.strictEqual(title('a2ui'), 'A2UI')
    assert.strictEqual(title('mcp-apps'), 'MCP Apps')
    assert.strictEqual(title('copy-cli'), 'Copy CLI')
  })

  test('some names keep their own spelling', function (assert) {
    assert.strictEqual(title('ag-ui'), 'AG-UI')
    assert.strictEqual(title('eslint-plugin'), 'ESLint Plugin')
  })

  test("a section's index page is its overview", function (assert) {
    assert.strictEqual(title('index'), 'Overview')
    assert.strictEqual(title('index.md'), 'Overview')
  })
})
