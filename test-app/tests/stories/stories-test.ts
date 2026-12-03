// Every story as a test: it renders, and its play function passes. No story calls a model or
// the network, so `block` fails a story that sends a request to another origin.
import { jigStoryTests } from '@jig-ts/test'
import { harnessed } from '@jig-ts/harnessed'

jigStoryTests({
  stories: import.meta.glob('./**/*.story.gts', { eager: true }),
  block: [/^https?:\/\/(?!localhost|127\.0\.0\.1)/],
  plugins: [harnessed()],
})
