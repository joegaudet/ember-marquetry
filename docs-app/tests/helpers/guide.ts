import { Harness } from '@ember-marquetry/test-support'

const collapse = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim()

/**
 * Reads the pages of the guide: the lists and the tables that the base `Harness` reads one
 * element at a time.
 *
 *   const guide = new GuideHarness()
 *   await guide.textOf('.guide-prose h1').should.equal('Button')
 *   await guide.texts('[data-test-catalog-slots] li').should.eql(['action', 'footer'])
 */
export class GuideHarness extends Harness {
  /** True when an element in the scope matches `css`. */
  shows(css: string): boolean {
    return this.queryAll(css).length > 0
  }

  /** Each element that matches `css`, in document order. */
  elementsOf(css: string): HTMLElement[] {
    return this.queryAll(css)
  }

  /** The text of each element that matches `css`, with the whitespace collapsed. */
  async texts(css: string): Promise<string[]> {
    return this.queryAll(css).map(element => collapse(element.textContent))
  }

  /** The value of the attribute `name` on each element that matches `css`. */
  async attributes(css: string, name: string): Promise<(string | null)[]> {
    return this.queryAll(css).map(element => element.getAttribute(name))
  }

  /** The text of each cell (`td`) of each row that matches `css`. */
  async rows(css: string): Promise<string[][]> {
    return this.queryAll(css).map(row =>
      [...row.querySelectorAll('td')].map(cell => collapse(cell.textContent)),
    )
  }
}
