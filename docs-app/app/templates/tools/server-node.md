# Node server

`examples/server-node` in the repository is a small Node server. It asks Claude for a Marquetry
spec and streams the JSONL patches to the browser.

## Run it

1. Install the workspace: `pnpm install`.
2. Build the packages: `pnpm build`.
3. Give the server a credential: set `ANTHROPIC_API_KEY`, or run `ant auth login`.
4. Start the server: `pnpm --filter marquetry-example-server-node start`.

The server listens on port 8787. Set `PORT` to change the port. Set `ALLOWED_ORIGIN` to the
origin of your Ember app (default: `http://localhost:4200`).

## The endpoint

`POST /api/ui` with a JSON body:

| Field    | What it is                                                               |
| -------- | ------------------------------------------------------------------------ |
| `prompt` | What the user wants. Required.                                           |
| `spec`   | The current spec. With it, the model writes only patches that change it. |

The response body is JSONL: one RFC 6902 patch operation on each line. Read it in the app with
[`streamFrom`](/adapters/sse.md), or with `jsonlTransport` in a [chat](/interfaces/chat.md).

| Status | Meaning                                          |
| ------ | ------------------------------------------------ |
| 200    | The stream of patches.                           |
| 400    | The body is not JSON, or it has no prompt.       |
| 413    | The body is larger than 256 KB.                  |
| 422    | The model refused the request.                   |
| 502    | The model request failed before the first patch. |

If the model request fails after the first patch, the server breaks the connection. The client
then sees a stream error.

## What to copy

- `src/handler.ts`: `createUiHandler({ catalog, client })`. It has no dependency on a framework,
  so it works in Express, Fastify and plain `node:http`.
- The system prompt is `catalog.prompt()`. It is the same text for each request, and the
  handler marks it for prompt caching.
- The handler stops the model request when the browser closes the connection.

## Safety

- Keep the API key on the server. Do not send it to the browser.
- The server and the client must use the same catalog. The client validates each element again
  before it renders.
- Add your own authentication and a rate limit before you put this endpoint on the internet.

## Record streams

`src/record-cli.ts` records real streams from Claude, so the demo and the tests can play them
again with no key. It calls the API and costs money.

```bash
node --experimental-strip-types src/record-cli.ts <catalog module> prompts.json ../../recordings
```

Each recording is a JSON file with each chunk of text and its time from the start. `source` is
`model` for a recording, and `scripted` for a file that a person wrote. The examples of this
guide play these files with `replayChunks`.
