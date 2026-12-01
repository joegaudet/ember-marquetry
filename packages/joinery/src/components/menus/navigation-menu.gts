import type { TOC } from '@ember/component/template-only'
import {
  NavigationMenu as JoineryNavigationMenu,
  navigationMenuTriggerStyle,
} from '@ember-joinery/ember'
import type { MenusDefinitions } from '../../catalog/menus.ts'
import type { SignatureOf } from '../../types.ts'

/** Each `href` passed the URL check of the catalog schema. */
export const NavigationMenu: TOC<SignatureOf<MenusDefinitions, 'NavigationMenu'>> = <template>
  <JoineryNavigationMenu @name={{@id}} aria-label={{@props.label}} ...attributes as |nav|>
    <nav.List>
      {{#each @props.items as |item|}}
        {{#if item.links}}
          <nav.Item as |entry|>
            <entry.Trigger>{{item.label}}</entry.Trigger>
            <entry.Content>
              <ul class="mq-navigation-links">
                {{#each item.links as |link|}}
                  <li>
                    <nav.Link href={{link.href}}>
                      <span class="mq-navigation-link-label">{{link.label}}</span>
                      {{#if link.description}}
                        <span class="mq-navigation-link-description">{{link.description}}</span>
                      {{/if}}
                    </nav.Link>
                  </li>
                {{/each}}
              </ul>
            </entry.Content>
          </nav.Item>
        {{else}}
          <nav.Item>
            <nav.Link href={{item.href}} class={{(navigationMenuTriggerStyle)}}>
              {{item.label}}
            </nav.Link>
          </nav.Item>
        {{/if}}
      {{/each}}
    </nav.List>
  </JoineryNavigationMenu>
</template>
