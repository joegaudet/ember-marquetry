import { z } from 'zod'
import type { IconNode } from '@ember-joinery/ember'
import { iconNames, registerIcons } from './icons.ts'
import { isSafeMediaUrl, isSafeUrl, type UrlOptions } from './url.ts'

export interface JoineryCatalogOptions {
  /** The limits for each prop that becomes a URL. */
  urls?: UrlOptions
  /** More icons: name to lucide icon node. They add to the curated icons. */
  icons?: Readonly<Record<string, IconNode>>
}

/** The schemas that the options of a catalog change. Each group of definitions gets them. */
export interface CatalogContext {
  /** A prop that becomes a URL: `href`, `src`. */
  url: z.ZodType<string>
  /** A URL that the browser loads with no click: the `src` of an image, a video or audio. */
  mediaUrl: z.ZodType<string>
  /** The name of an icon, as a list of each name. Only `Icon` uses it: the list is long. */
  iconName: z.ZodType<string>
  /** The name of an icon, with no list. The description sends the model to `Icon`. */
  icon: z.ZodType<string>
}

export function catalogContext(options: JoineryCatalogOptions = {}): CatalogContext {
  registerIcons(options.icons ?? {})
  const names = [...new Set([...iconNames(), ...Object.keys(options.icons ?? {})])]
  const known = new Set(names)
  return {
    url: z
      .string()
      .refine(value => isSafeUrl(value, options.urls), { error: 'The URL is not permitted' })
      .describe('A URL: http, https, mailto, tel or relative.'),
    mediaUrl: z
      .string()
      .refine(value => isSafeMediaUrl(value, options.urls), { error: 'The URL is not permitted' })
      .describe(
        options.urls?.mediaHosts?.length
          ? `A relative URL, or an http or https URL on one of these hosts: ${options.urls.mediaHosts.join(', ')}.`
          : 'A relative URL.',
      ),
    iconName: z.enum(names),
    icon: z
      .string()
      .refine(value => known.has(value), { error: 'The icon name is not in the catalog' })
      .describe('An icon name from the list of Icon.'),
  }
}
