import { Harness } from '@ember-marquetry/test-support'

/** The tabs of the inspector. */
export type InspectorTab = 'spec' | 'patches' | 'state' | 'problems'

const text = (element: Element | null | undefined): string =>
  element?.textContent?.replace(/\s+/g, ' ').trim() ?? ''

/**
 * Reads the `<Inspector>` of `@ember-marquetry/inspector`. A tab shows its content only when it
 * is selected, so select the tab before you read its values.
 *
 *   const inspector = new InspectorHarness()
 *   await inspector.select('patches')
 *   await inspector.read('patches').should.deep.include({ line: 1, op: 'add', path: '/root' })
 */
export class InspectorHarness extends Harness {
  /** The panel. Throws when no inspector shows. */
  get element(): HTMLElement {
    return this.query('[data-test-mq-inspector]', 'inspector')
  }

  /** The tab of a part. */
  trigger(tab: InspectorTab): HTMLElement {
    return this.query(`[data-test-mq-inspector-tab="${tab}"]`, `inspector tab "${tab}"`)
  }

  /** The text of each tab, such as `Patches (3)`. */
  get tabs(): string[] {
    return this.queryAll('[data-test-mq-inspector-tab]').map(tab => text(tab))
  }

  /** The tab that is selected. */
  get selectedTab(): InspectorTab | null {
    const tab = this.queryAll('[data-test-mq-inspector-tab]').find(
      element => element.getAttribute('aria-selected') === 'true',
    )
    return (tab?.dataset['testMqInspectorTab'] as InspectorTab | undefined) ?? null
  }

  async select(tab: InspectorTab): Promise<void> {
    await this.clickOn(this.trigger(tab))
  }

  /** The Spec tab: each element of the tree, in document order, with its depth from 0. */
  get tree(): { id: string; type: string; depth: number }[] {
    return this.queryAll('[data-test-mq-inspector-node]').map(node => ({
      id: node.dataset['testMqInspectorNode'] ?? '',
      type: text(node.querySelector(':scope > [data-test-mq-inspector-type]')),
      depth: Number(node.dataset['depth']),
    }))
  }

  /** The Spec tab: the spec, parsed from its JSON. */
  get spec(): unknown {
    return this.json('spec')
  }

  /** The State tab: the state, parsed from its JSON. */
  get state(): unknown {
    return this.json('state')
  }

  /** The accessible name of the panel. */
  get label(): string {
    return this.element.getAttribute('aria-label') ?? ''
  }

  /** The text of each column head in the selected tab, in order. Only that tab renders. */
  get headers(): string[] {
    return this.queryAll('th').map(head => text(head))
  }

  /** The Patches tab: the line, the operation and the path of each patch. */
  get patches(): { line: number; op: string; path: string }[] {
    return this.queryAll('[data-test-mq-inspector-patch]').map(row => ({
      line: Number(text(row.querySelector('[data-test-line]'))),
      op: text(row.querySelector('[data-test-op]')),
      path: text(row.querySelector('[data-test-path]')),
    }))
  }

  /** The Problems tab: each problem, in order. */
  get problems(): { source: string; where: string; message: string }[] {
    return this.queryAll('[data-test-mq-inspector-problem]').map(row => ({
      source: text(row.querySelector('[data-test-source]')),
      where: text(row.querySelector('[data-test-where]')),
      message: text(row.querySelector('[data-test-message]')),
    }))
  }

  private json(name: 'spec' | 'state'): unknown {
    const pre = this.query(`[data-test-mq-inspector-json="${name}"]`, `the ${name} JSON`)
    return JSON.parse(pre.textContent ?? '') as unknown
  }
}
