import Component from '@glimmer/component'
import type { TOC } from '@ember/component/template-only'
import { Badge, ScrollArea, Table, Tabs } from '@ember-joinery/ember'
import type { Spec, StreamError } from '@ember-marquetry/core'
import type { GenerationPatch, MarquetryError } from '@ember-marquetry/ember'
import {
  json,
  problems,
  specTree,
  type InspectorCatalog,
  type InspectorNode,
  type Problem,
} from '../model.ts'

export interface InspectorSignature {
  Element: HTMLElement
  Args: {
    /** The spec that `<Render>` shows. */
    spec: Spec
    /** With a catalog, the inspector shows the validation issues and the repairs. */
    catalog?: InspectorCatalog
    /** True while the stream is open. Then the validation accepts a partial spec. */
    streaming?: boolean
    /** The patches with their line numbers: `generation.patches`. */
    patches?: readonly GenerationPatch[]
    /** The lines that are not valid patches: `generation.errors`. */
    streamErrors?: readonly StreamError[]
    /** The state from `@onStateChange` of `<Render>`. Default: the state of the spec. */
    state?: Record<string, unknown>
    /** The errors that `<Render>` gave to `@onError`. */
    errors?: readonly MarquetryError[]
    /** The accessible name of the panel. Default: "Marquetry inspector". */
    label?: string
  }
}

const NONE: readonly never[] = []
const next = (depth: number): number => depth + 1
const value = (patch: GenerationPatch): string => ('value' in patch.op ? json(patch.op.value) : '')

interface NodeSignature {
  Args: { node: InspectorNode; depth: number }
}

/**
 * One element of the tree, and its children in a list below it. "missing" and "cycle" use the
 * outline badge: the destructive badge of Joinery is under 4.5:1 in dark mode
 * (docs/prd/2026-12-01-marquetry-plan/index.html, Risks).
 */
const TreeNode: TOC<NodeSignature> = <template>
    <li data-test-mq-inspector-node={{@node.id}} data-depth={{@depth}}>
      <code>{{@node.id}}</code>
      {{#if @node.missing}}
        <Badge @variant="outline">missing</Badge>
      {{else}}
        <Badge @variant="secondary" data-test-mq-inspector-type>{{@node.type}}</Badge>
      {{/if}}
      {{#if @node.slot}}<span>in slot <code>{{@node.slot}}</code></span>{{/if}}
      {{#if @node.cycle}}<Badge @variant="outline">cycle</Badge>{{/if}}
      {{#if @node.children.length}}
        <ul>
          {{#each @node.children as |child|}}
            <TreeNode @node={{child}} @depth={{next @depth}} />
          {{/each}}
        </ul>
      {{/if}}
    </li>
</template>

const Empty: TOC<{ Blocks: { default: [] } }> = <template>
  <p style="margin: 0.5rem 0;">{{yield}}</p>
</template>

/**
 * A dev panel for `<Render>`: the tree of the spec, the patches with their line numbers, the
 * state, and the problems. Each value shows as text. The panel never renders HTML from a spec.
 *
 *   <Inspector @spec={{g.spec}} @catalog={{catalog}} @streaming={{g.isStreaming}}
 *     @patches={{g.patches}} @streamErrors={{g.errors}} @state={{this.state}}
 *     @errors={{this.errors}} />
 */
export class Inspector extends Component<InspectorSignature> {
  get label(): string {
    return this.args.label ?? 'Marquetry inspector'
  }

  get tree(): InspectorNode[] {
    return specTree(this.args.spec)
  }

  get patches(): readonly GenerationPatch[] {
    return this.args.patches ?? NONE
  }

  get state(): Record<string, unknown> {
    return this.args.state ?? this.args.spec.state
  }

  get problems(): Problem[] {
    return problems({
      spec: this.args.spec,
      catalog: this.args.catalog,
      streaming: this.args.streaming,
      streamErrors: this.args.streamErrors,
      errors: this.args.errors,
    })
  }

  <template>
    <section class="mq-inspector" aria-label={{this.label}} data-test-mq-inspector ...attributes>
      <Tabs @defaultValue="spec" as |tabs|>
        <tabs.List aria-label={{this.label}}>
          <tabs.Trigger @value="spec" data-test-mq-inspector-tab="spec">Spec</tabs.Trigger>
          <tabs.Trigger @value="patches" data-test-mq-inspector-tab="patches">
            Patches ({{this.patches.length}})
          </tabs.Trigger>
          <tabs.Trigger @value="state" data-test-mq-inspector-tab="state">State</tabs.Trigger>
          <tabs.Trigger @value="problems" data-test-mq-inspector-tab="problems">
            Problems ({{this.problems.length}})
          </tabs.Trigger>
        </tabs.List>

        <tabs.Content @value="spec">
          <ScrollArea style="height: 24rem;">
            {{#if this.tree.length}}
              <ul data-test-mq-inspector-tree>
                {{#each this.tree as |node|}}<TreeNode @node={{node}} @depth={{0}} />{{/each}}
              </ul>
            {{else}}
              <Empty>The spec has no root element.</Empty>
            {{/if}}
            <pre data-test-mq-inspector-json="spec" style="margin: 0; font-size: 0.75rem; white-space: pre-wrap; overflow-wrap: anywhere;">{{json @spec}}</pre>
          </ScrollArea>
        </tabs.Content>

        <tabs.Content @value="patches">
          <ScrollArea style="height: 24rem;">
            {{#if this.patches.length}}
              <Table as |table|>
                <table.Caption>The patches of the stream, in order.</table.Caption>
                <table.Header>
                  <table.Row>
                    <table.Head>Line</table.Head>
                    <table.Head>Operation</table.Head>
                    <table.Head>Path</table.Head>
                    <table.Head>Value</table.Head>
                  </table.Row>
                </table.Header>
                <table.Body>
                  {{#each this.patches as |patch|}}
                    <table.Row data-test-mq-inspector-patch>
                      <table.Cell data-test-line>{{patch.line}}</table.Cell>
                      <table.Cell data-test-op>{{patch.op.op}}</table.Cell>
                      <table.Cell data-test-path><code>{{patch.op.path}}</code></table.Cell>
                      <table.Cell><pre style="margin: 0; font-size: 0.75rem; white-space: pre-wrap; overflow-wrap: anywhere;">{{value patch}}</pre></table.Cell>
                    </table.Row>
                  {{/each}}
                </table.Body>
              </Table>
            {{else}}
              <Empty>No patches.</Empty>
            {{/if}}
          </ScrollArea>
        </tabs.Content>

        <tabs.Content @value="state">
          <ScrollArea style="height: 24rem;">
            <pre data-test-mq-inspector-json="state" style="margin: 0; font-size: 0.75rem; white-space: pre-wrap; overflow-wrap: anywhere;">{{json this.state}}</pre>
          </ScrollArea>
        </tabs.Content>

        <tabs.Content @value="problems">
          <ScrollArea style="height: 24rem;">
            {{#if this.problems.length}}
              <Table as |table|>
                <table.Caption>The problems of the spec, the stream and the render.</table.Caption>
                <table.Header>
                  <table.Row>
                    <table.Head>Source</table.Head>
                    <table.Head>Where</table.Head>
                    <table.Head>Message</table.Head>
                  </table.Row>
                </table.Header>
                <table.Body>
                  {{#each this.problems as |problem|}}
                    <table.Row data-test-mq-inspector-problem>
                      <table.Cell data-test-source>
                        <Badge @variant="outline">{{problem.source}}</Badge>
                      </table.Cell>
                      <table.Cell data-test-where><code>{{problem.where}}</code></table.Cell>
                      <table.Cell data-test-message>{{problem.message}}</table.Cell>
                    </table.Row>
                  {{/each}}
                </table.Body>
              </Table>
            {{else}}
              <Empty>No problems.</Empty>
            {{/if}}
          </ScrollArea>
        </tabs.Content>
      </Tabs>
    </section>
  </template>
}
