import type { TOC } from '@ember/component/template-only'
import { CodeBlock as JoineryCodeBlock, highlightedCode } from '@ember-joinery/code-block'
import type { SignatureOf } from '../../types.ts'
import type { CodeBlockDefinitions } from './catalog.ts'

const showsCopy = (copy?: boolean): boolean => copy !== false

// `{{~ ~}}` keeps whitespace out of the `pre`: it shows each space and each newline.
export const CodeBlock: TOC<SignatureOf<CodeBlockDefinitions, 'CodeBlock'>> = <template>
  <JoineryCodeBlock @name={{@id}} ...attributes as |b|>
    {{#if @props.filename}}
      <b.Header>
        <b.Title>{{@props.filename}}</b.Title>
        {{#if (showsCopy @props.copy)}}
          <b.Actions><b.CopyButton @value={{@props.code}} /></b.Actions>
        {{/if}}
      </b.Header>
    {{else if (showsCopy @props.copy)}}
      <b.Actions><b.CopyButton @value={{@props.code}} /></b.Actions>
    {{/if}}
    {{#if @props.language}}
      <b.Content @lineNumbers={{@props.lineNumbers}}>
        {{~#each (highlightedCode @props.code @props.language) as |line|~}}
          <b.Line @code={{line}} />
        {{~/each~}}
      </b.Content>
    {{else}}
      <b.Content @code={{@props.code}} @lineNumbers={{@props.lineNumbers}} />
    {{/if}}
  </JoineryCodeBlock>
</template>
