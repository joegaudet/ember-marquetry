import { module, test } from 'qunit'
import { setupRenderingTest } from 'docs-app/tests/helpers'
import { render } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChatHarness } from '@ember-marquetry/chat/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import ChatScripted from 'docs-app/examples/chat-scripted'

module('Example | chat-scripted', function (hooks) {
  setupRenderingTest(hooks)

  test('a reply with markdown and a surface, then a tool call that asks for approval', async function () {
    await render(<template><ChatScripted /></template>)
    const chat = new ChatHarness()

    await chat.send('Show the sales of this week')
    const reply = chat.messages[1]!
    await reply.read('role').should.equal('assistant')
    await reply.read('text').should.include('The sales of this week')
    // The surface renders.
    await new RenderHarness().read('has', 'sales').should.be.true()
    await a11yAudit()

    await chat.send('Email it to the team')
    const tool = chat.tool('t1')
    await tool.read('waitsForApproval').should.be.true()
    await tool.approve()
    await tool.read('status').should.equal('output-available')
    await chat.messages.at(-1)!.read('text').should.include('I sent the report.')
    await a11yAudit()
  })
})
