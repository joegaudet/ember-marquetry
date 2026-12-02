import { module, test } from 'qunit'
import { PROVIDERS, providerSource, type ProviderRequest } from 'test-app/demo/providers'
import { FakeClients, anthropicText, openaiText } from './fake-clients'

const request = (overrides: Partial<ProviderRequest> = {}): ProviderRequest => ({
  provider: 'anthropic',
  apiKey: 'sk-test-key',
  model: 'claude-opus-5-5',
  baseURL: '',
  system: 'THE SYSTEM PROMPT',
  prompt: 'A sign-up form',
  ...overrides,
})

/** Reads a source to its end, and returns the text, or the message of the error that it threw. */
async function read(source: (signal: AbortSignal) => AsyncIterable<string>) {
  let text = ''
  try {
    for await (const chunk of source(new AbortController().signal)) text += chunk
    return { text }
  } catch (error) {
    return { text, error: error instanceof Error ? error.message : String(error) }
  }
}

module('Unit | demo | providers', function () {
  test('it offers Anthropic, OpenAI, OpenRouter and an OpenAI-compatible endpoint', function (assert) {
    assert.deepEqual(
      PROVIDERS.map(provider => provider.id),
      ['anthropic', 'openai', 'openrouter', 'compatible'],
    )
    assert.strictEqual(PROVIDERS[0]?.model, 'claude-opus-5-5')
    const openrouter = PROVIDERS.find(provider => provider.id === 'openrouter')!
    assert.strictEqual(openrouter.model, '', 'no guessed model: the visitor picks one')
    assert.false(openrouter.needsBaseURL)
  })

  test('Anthropic: one streamed message, with the system prompt and the key in the browser', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText(['{"op":', '"add"}']) })
    const result = await read(providerSource(request(), clients))

    assert.deepEqual(result, { text: '{"op":"add"}' })
    assert.deepEqual(clients.anthropicOptions, [
      { apiKey: 'sk-test-key', dangerouslyAllowBrowser: true },
    ])
    assert.deepEqual(clients.openaiOptions, [], 'the other provider gets nothing')
    const call = clients.anthropicCalls[0]!
    assert.strictEqual(call.body.system, 'THE SYSTEM PROMPT')
    assert.strictEqual(call.body.model, 'claude-opus-5-5')
    assert.deepEqual(call.body.messages, [{ role: 'user', content: 'A sign-up form' }])
    assert.true(call.signal instanceof AbortSignal, 'the abort signal goes to the request')
  })

  test('the source drops its copy of the key when the run starts', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText(['{}']) })
    const source = providerSource(request(), clients)
    await read(source)
    const again = await read(source)
    assert.strictEqual(again.error, 'This request ran already. Start a new run.')
    assert.strictEqual(clients.anthropicOptions.length, 1, 'no second client gets the key')
  })

  test('Anthropic: a refusal is an error with a clear message', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText(['{"op"'], 'refusal') })
    const result = await read(providerSource(request(), clients))
    assert.strictEqual(result.error, 'The model refused this prompt. Try another prompt.')
  })

  test('Anthropic: an answer with no text is an error', async function (assert) {
    const clients = new FakeClients({ anthropic: anthropicText([]) })
    const result = await read(providerSource(request(), clients))
    assert.strictEqual(result.error, 'The model sent an empty answer. Try again.')
  })

  test('OpenAI: a streamed chat completion, with the system prompt, and no base URL', async function (assert) {
    const clients = new FakeClients({ openai: openaiText(['{"op":', '"add"}']) })
    const result = await read(
      providerSource(request({ provider: 'openai', model: 'gpt-5.5' }), clients),
    )

    assert.deepEqual(result, { text: '{"op":"add"}' })
    assert.deepEqual(clients.openaiOptions, [
      { apiKey: 'sk-test-key', dangerouslyAllowBrowser: true },
    ])
    assert.deepEqual(clients.anthropicOptions, [])
    const call = clients.openaiCalls[0]!
    assert.strictEqual(call.body.model, 'gpt-5.5')
    assert.true(call.body.stream)
    assert.deepEqual(call.body.messages, [
      { role: 'system', content: 'THE SYSTEM PROMPT' },
      { role: 'user', content: 'A sign-up form' },
    ])
    assert.true(call.signal instanceof AbortSignal)
  })

  test('OpenAI-compatible: the request goes to the base URL', async function (assert) {
    const clients = new FakeClients({ openai: openaiText(['{}']) })
    await read(
      providerSource(
        request({
          provider: 'compatible',
          model: 'some/model',
          baseURL: ' https://openrouter.ai/api/v1 ',
        }),
        clients,
      ),
    )
    assert.deepEqual(clients.openaiOptions, [
      {
        apiKey: 'sk-test-key',
        baseURL: 'https://openrouter.ai/api/v1',
        dangerouslyAllowBrowser: true,
      },
    ])
    assert.strictEqual(clients.openaiCalls[0]?.body.messages[0]?.content, 'THE SYSTEM PROMPT')
  })

  test('OpenRouter: the OpenAI client goes to the OpenRouter API', async function (assert) {
    const clients = new FakeClients({ openai: openaiText(['{}']) })
    await read(
      providerSource(request({ provider: 'openrouter', model: 'some/model:free' }), clients),
    )
    assert.deepEqual(clients.openaiOptions, [
      {
        apiKey: 'sk-test-key',
        baseURL: 'https://openrouter.ai/api/v1',
        dangerouslyAllowBrowser: true,
      },
    ])
    assert.strictEqual(clients.openaiCalls[0]?.body.model, 'some/model:free')
    assert.deepEqual(clients.anthropicOptions, [])
  })

  test('OpenAI: a refusal or a content filter is an error with a clear message', async function (assert) {
    const refusal = new FakeClients({ openai: openaiText([], { refusal: 'I cannot help.' }) })
    assert.strictEqual(
      (await read(providerSource(request({ provider: 'openai' }), refusal))).error,
      'The model refused this prompt: I cannot help.',
    )

    const filtered = new FakeClients({ openai: openaiText(['{'], { finish: 'content_filter' }) })
    assert.strictEqual(
      (await read(providerSource(request({ provider: 'openai' }), filtered))).error,
      'The content filter of the provider stopped the answer.',
    )
  })

  test('OpenAI: an answer with no text is an error', async function (assert) {
    const clients = new FakeClients({ openai: openaiText([]) })
    const result = await read(providerSource(request({ provider: 'openai' }), clients))
    assert.strictEqual(result.error, 'The model sent an empty answer. Try again.')
  })
})
