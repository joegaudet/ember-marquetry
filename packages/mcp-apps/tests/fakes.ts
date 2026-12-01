type Listener = (event: { data: unknown; origin: string; source: unknown }) => void

/** A window that records what it gets, and sends message events to its listeners. */
export class FakeWindow {
  readonly posted: { data: unknown; targetOrigin: string }[] = []
  readonly listeners = new Set<Listener>()
  parent: FakeWindow = this
  top: FakeWindow = this
  self: FakeWindow = this
  location = { origin: 'https://proxy.test', href: 'https://proxy.test/sandbox.html' }

  postMessage(data: unknown, targetOrigin: string) {
    this.posted.push({ data, targetOrigin })
  }

  addEventListener(type: string, listener: Listener) {
    if (type === 'message') this.listeners.add(listener)
  }

  removeEventListener(type: string, listener: Listener) {
    if (type === 'message') this.listeners.delete(listener)
  }

  /** Sends a message event to this window, as if `source` at `origin` posted it. */
  receive(data: unknown, origin: string, source: unknown) {
    for (const listener of [...this.listeners]) listener({ data, origin, source })
  }

  /** The data of the messages that this window got through `postMessage`. */
  get data() {
    return this.posted.map(entry => entry.data)
  }
}

export class FakeIframe {
  readonly attributes = new Map<string, string>()
  readonly loadListeners: (() => void)[] = []
  srcdoc = ''
  style: Record<string, string> = {}
  contentWindow = new FakeWindow()

  addEventListener(type: string, listener: () => void) {
    if (type === 'load') this.loadListeners.push(listener)
  }

  /** Fires the load event, as when a document loads in the frame. */
  load() {
    for (const listener of this.loadListeners) listener()
  }

  setAttribute(name: string, value: string) {
    this.attributes.set(name, value)
  }

  getAttribute(name: string) {
    return this.attributes.get(name) ?? null
  }
}

export class FakeMeta {
  httpEquiv = ''
  content = ''
}

export class FakeDocument {
  readonly frames: FakeIframe[] = []
  /** The order in which elements went into the document. */
  readonly added: (FakeIframe | FakeMeta)[] = []
  body = {
    appendChild: (frame: FakeIframe) => {
      this.added.push(frame)
      this.frames.push(frame)
    },
  }
  head = { appendChild: (meta: FakeMeta) => this.added.push(meta) }

  createElement(tag: string) {
    if (tag === 'iframe') return new FakeIframe()
    if (tag === 'meta') return new FakeMeta()
    throw new Error(`unexpected element ${tag}`)
  }
}
