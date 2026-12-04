# Rails server

`examples/server-rails` in the repository shows the files that a Rails app needs to stream a
Marquetry spec from Claude. It is not a complete Rails app. Copy the files into your app.

| File                               | What it does                                             |
| ---------------------------------- | -------------------------------------------------------- |
| `lib/marquetry/ui_stream.rb`       | Calls Claude and gives each chunk of patches to a block. |
| `app/controllers/ui_controller.rb` | Streams the chunks with `ActionController::Live`.        |
| `config/marquetry_prompt.txt`      | The catalog prompt. A script makes this file.            |
| `script/export-prompt.mjs`         | Writes the catalog prompt from the JavaScript catalog.   |

## Use it

1. Add the SDK to your Gemfile: `gem "anthropic"`.
2. Copy `lib/marquetry/ui_stream.rb` and `app/controllers/ui_controller.rb` into your app.
   Make sure that Rails loads `lib/` (`config.autoload_lib` in Rails 7.1 and later).
3. Write the prompt file: `node script/export-prompt.mjs path/to/your/catalog.js`. A catalog
   in a `.ts` file needs Node 24.
4. Add the route: `post "/api/ui", to: "ui#create"`.
5. Set `ANTHROPIC_API_KEY` on the server.

The request and the response are the same as in the [Node example](/tools/server-node.md). The
request is `POST { prompt, spec? }`. The response is a JSONL body with one RFC 6902 patch operation
on each line.

## The catalog prompt

The catalog is JavaScript, because the Ember app validates each element with it. The Rails server
needs only the prompt text. Run the script again each time the catalog changes. The prompt must
agree with the catalog of the app. If it does not, the model writes elements that the app refuses.

## Tests

```bash
ruby test/ui_stream_test.rb
```

The tests use a fake client. They do not call the API and do not need the gems.

## Limits

- A refused request does not run again on a fallback model.
- Use a server that can stream, for example Puma. Each open stream uses one thread.
