import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import ChatScripted from 'docs-app/examples/chat-scripted'

module('Example | chat-scripted', function (hooks) {
  setupRenderingTest(hooks)

  test('a reply with markdown and a surface, then a tool call that asks for approval', async function (assert) {
    await render(<template><ChatScripted /></template>)
    const chat = new ChatHarness()

    await chat.send('Show the sales of this week')
    const reply = chat.messages[1]!
    assert.strictEqual(reply.role, 'assistant')
    assert.true(reply.text.includes('The sales of this week'), reply.text)
    assert.true(new RenderHarness().has('sales'), 'the surface renders')
    await a11yAudit()

    await chat.send('Email it to the team')
    const tool = chat.tool('t1')
    assert.true(tool.waitsForApproval)
    await tool.approve()
    assert.strictEqual(tool.status, 'output-available')
    assert.true(chat.messages.at(-1)!.text.includes('I sent the report.'))
    await a11yAudit()
  })
})
