import { Harness } from './harness.ts'

/** Holds the values that `the()` asserts on. It drives no component. */
class Value extends Harness {
  async of<T>(value: T): Promise<T> {
    return value
  }
}

let holder: Value | undefined

/**
 * A value as a promise with a `should`, for state that a test keeps itself (the state of a
 * scene, an action that it recorded), or a value that a harness of another library reads.
 *
 *   await the(scene.state).should.eql({ name: 'Grace' })
 *   await the(card.title).should.equal('Revenue')
 *
 * It takes a value, not a function: call a method first.
 */
export function the<T>(value: T extends (...args: never[]) => unknown ? never : T): Promise<T> {
  holder ??= new Value()
  return holder.of(value as T)
}
