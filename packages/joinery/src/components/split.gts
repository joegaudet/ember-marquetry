import type { TOC } from '@ember/component/template-only'
import { ResizableHandle, ResizablePanel, ResizablePanelGroup } from '@ember-joinery/ember'
import type { LayoutDefinitions } from '../catalog/layout.ts'
import { Consume, ContextKey, indexOf, Provide } from '../context.gts'
import type { SignatureOf } from '../types.ts'

type Signature<Name extends keyof LayoutDefinitions> = SignatureOf<LayoutDefinitions, Name>

interface SplitContext {
  ids: readonly string[] | undefined
  withHandle: boolean | undefined
}

const SPLIT = new ContextKey<SplitContext>('Split')
const context = (ids: readonly string[] | undefined, withHandle: boolean | undefined) => ({
  ids,
  withHandle,
})
const percent = (size: number | undefined) => (size === undefined ? undefined : `${size}%`)
const isAfterFirst = (split: SplitContext, id: string) => indexOf(split.ids, id) > 0

export const Split: TOC<Signature<'Split'>> = <template>
  <ResizablePanelGroup
    class="mq-split"
    @orientation={{@props.orientation}}
    @name={{@id}}
    ...attributes
  >
    <Provide @key={{SPLIT}} @value={{context @element.children @props.withHandle}}>
      {{yield}}
    </Provide>
  </ResizablePanelGroup>
</template>

export const SplitPane: TOC<Signature<'SplitPane'>> = <template>
  <Consume @key={{SPLIT}} as |split|>
    {{#if (isAfterFirst split @id)}}
      <ResizableHandle @withHandle={{split.withHandle}} />
    {{/if}}
    <ResizablePanel
      @id={{@id}}
      @defaultSize={{percent @props.size}}
      @minSize={{percent @props.minSize}}
      ...attributes
    >
      {{yield}}
    </ResizablePanel>
  </Consume>
</template>
