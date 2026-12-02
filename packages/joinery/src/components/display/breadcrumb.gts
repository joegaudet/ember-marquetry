import type { TOC } from '@ember/component/template-only'
import { Breadcrumb as JoineryBreadcrumb } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

const isLast = (index: number, items: readonly unknown[]): boolean => index === items.length - 1

export const Breadcrumb: TOC<SignatureOf<DisplayDefinitions, 'Breadcrumb'>> = <template>
  <JoineryBreadcrumb @label={{@props.label}} @name={{@id}} ...attributes as |breadcrumb|>
    <breadcrumb.List>
      {{#each @props.items as |item index|}}
        {{#if index}}<breadcrumb.Separator @as="li" />{{/if}}
        <breadcrumb.Item>
          {{#if (isLast index @props.items)}}
            <breadcrumb.Page>{{item.label}}</breadcrumb.Page>
          {{else if item.href}}
            <breadcrumb.Link href={{item.href}}>{{item.label}}</breadcrumb.Link>
          {{else}}
            {{item.label}}
          {{/if}}
        </breadcrumb.Item>
      {{/each}}
    </breadcrumb.List>
  </JoineryBreadcrumb>
</template>
