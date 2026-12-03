import { click } from '@ember/test-helpers'
import { Harness, NotFoundError } from '@ember-marquetry/test-support'

const collapse = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim()

/**
 * Drives an example of the guide. An example has a play button (`data-test-play`) and shows
 * its results in elements with `data-test-<name>`, such as `data-test-log`.
 */
export class ExampleHarness extends Harness {
  /** Clicks the play button, and waits for the end of the stream. */
  async play(): Promise<void> {
    await click(this.#play)
  }

  /** Clicks the play button, and does not wait: for a stream that the test pushes. */
  start(): void {
    this.#play.click()
  }

  /** The text of the result `name` (`data-test-<name>`), with the whitespace collapsed. */
  async output(name: string): Promise<string> {
    return collapse(this.query(`[data-test-${name}]`, `output "${name}"`).textContent)
  }

  /** The `href` of each link that the example shows. */
  async links(): Promise<string[]> {
    return this.queryAll('a[href]').map(link => link.getAttribute('href')!)
  }

  get #play(): HTMLButtonElement {
    const button = this.scope.querySelector<HTMLButtonElement>('[data-test-play]')
    if (!button) throw new NotFoundError('found no play button')
    return button
  }
}
