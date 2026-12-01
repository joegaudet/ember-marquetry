# Marquetry example: a Rails endpoint

This example shows the files that a Rails app needs to stream a Marquetry spec from Claude.
It is not a complete Rails app. Copy the files into your app.

| File                               |                                                          |
| ---------------------------------- | -------------------------------------------------------- |
| `lib/marquetry/ui_stream.rb`       | Calls Claude and gives each chunk of patches to a block. |
| `app/controllers/ui_controller.rb` | Streams the chunks with `ActionController::Live`.        |
| `config/marquetry_prompt.txt`      | The catalog prompt. A script makes this file.            |
| `script/export-prompt.mjs`         | Writes the catalog prompt from the JavaScript catalog.   |

## Use it

1. Add the SDK to your Gemfile: `gem "anthropic"`.
2. Copy `lib/marquetry/ui_stream.rb` and `app/controllers/ui_controller.rb` into your app.
   Make sure Rails loads `lib/` (`config.autoload_lib` in Rails 7.1 and later).
3. Write the prompt file: `node script/export-prompt.mjs path/to/your/catalog.js`. A catalog
   in a `.ts` file needs Node 24.
4. Add the route: `post "/api/ui", to: "ui#create"`.
5. Set `ANTHROPIC_API_KEY` on the server.

The request and the response are the same as in the Node example: `POST { prompt, spec? }`,
and a JSONL body with one RFC 6902 patch operation on each line.

## The catalog prompt

The catalog is JavaScript, because the Ember app validates each element with it. The Rails
server needs only the prompt text. `script/export-prompt.mjs` writes that text to a file, and
the server reads the file one time at boot.

Run the script again each time the catalog changes. A prompt that does not agree with the
catalog of the app makes the model write elements that the app refuses.

## Tests

```bash
ruby test/ui_stream_test.rb
```

The tests use a fake client. They do not call the API and do not need the gems.

## Limits

- A refused request does not run again on a fallback model. The Node example uses the
  server-side fallback of the API. This example does not, because the reference for the Ruby
  SDK does not show that call for a stream.
- Use a server that can stream, for example Puma. Each open stream uses one thread.
