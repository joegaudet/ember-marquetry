import { modifier } from 'ember-modifier'

/**
 * Sets CSS custom properties on an element with the CSSOM. `setProperty` sets one property, so
 * a value cannot add a declaration. The values come from props that a schema validated.
 */
export const cssVars = modifier(
  (element: HTMLElement | SVGElement, [vars]: [Record<string, string>]) => {
    const names = Object.keys(vars)
    for (const name of names) element.style.setProperty(name, vars[name]!)
    return () => {
      for (const name of names) element.style.removeProperty(name)
    }
  },
)
