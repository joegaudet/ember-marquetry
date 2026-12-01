import { tracked } from '@glimmer/tracking'

const KEY = 'marquetry-theme'
const query = () => window.matchMedia?.('(prefers-color-scheme: dark)')

// Storage can throw (private mode, blocked site data). The theme then is not kept.
function read() {
  try {
    const value = localStorage.getItem(KEY)
    return value === 'light' || value === 'dark' ? value : 'system'
  } catch {
    return 'system'
  }
}

function write(choice) {
  try {
    if (choice === 'system') localStorage.removeItem(KEY)
    else localStorage.setItem(KEY, choice)
  } catch {
    // The choice applies to this page only.
  }
}

/** The light or dark mode of the page: Joinery's tokens switch with a `.dark` class on `<html>`. */
class Theme {
  @tracked choice = read()

  constructor() {
    query()?.addEventListener('change', () => this.apply())
    this.apply()
  }

  set = choice => {
    this.choice = choice
    write(choice)
    this.apply()
  }

  apply() {
    const dark = this.choice === 'dark' || (this.choice === 'system' && query()?.matches === true)
    document.documentElement.classList.toggle('dark', dark)
  }
}

export const theme = new Theme()
