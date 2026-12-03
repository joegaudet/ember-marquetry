// Helpers for the `play` functions of the stories.

/**
 * Waits until `check` gives `true`: for a result that comes after a stream. Fails the story
 * with `message` when it does not come in 3 seconds.
 */
export async function eventually(check: () => boolean, message: string): Promise<void> {
  const deadline = Date.now() + 3000
  while (!check()) {
    if (Date.now() > deadline) throw new Error(message)
    await new Promise(resolve => setTimeout(resolve, 20))
  }
}
