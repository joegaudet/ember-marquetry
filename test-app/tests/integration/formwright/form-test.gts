import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { settled } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { SpecElement } from '@ember-marquetry/core'
import type { ActionContext } from '@ember-marquetry/ember'
import { FormHarness } from '@ember-formwright/test-support'
import { InputFieldHarness, NumberFieldHarness } from '@ember-joinery/formwright/test-support'
import { ButtonHarness } from '@ember-joinery/test-support'
import { FieldsetHarness } from '@ember-marquetry/formwright/test-support'
import { renderForm } from './scene.ts'

const log = (event: string) => ({ action: 'state.push', params: { path: '/log', value: event } })

/** A sign-up form. `form` adds props to the `Form`, and `email` to the email `Field`. */
function signupForm(
  form: Record<string, unknown> = {},
  email: Record<string, unknown> = {},
): Record<string, SpecElement> {
  return {
    root: { type: 'Stack', children: ['form', 'rename'] },
    form: {
      type: 'Form',
      props: {
        name: 'signup',
        title: 'Create an account',
        description: 'It takes one minute.',
        submitLabel: 'Sign up',
        resetLabel: 'Start again',
        model: { $bind: '/signup' },
        ...form,
      },
      children: ['email', 'name', 'about'],
      on: {
        submit: [
          { action: 'createAccount', params: { email: { $state: '/signup/email' } } },
          log('submit'),
        ],
        reset: log('reset'),
        invalid: log('invalid'),
      },
    },
    email: {
      type: 'Field',
      props: { for: 'email', label: 'Email', required: true, format: 'email', ...email },
    },
    name: { type: 'Field', props: { for: 'name', label: 'Name', minLength: 2 } },
    about: { type: 'Fieldset', props: { legend: 'About you' }, children: ['age'] },
    age: {
      type: 'Field',
      props: { for: 'age', label: 'Age', control: 'number', hint: 'In years' },
    },
    rename: {
      type: 'Button',
      props: { label: 'Rename' },
      on: { press: { action: 'state.set', params: { path: '/signup/name', value: 'Linus' } } },
    },
  }
}

const state = () => ({ signup: { email: '', name: 'Ada', age: null }, log: [] })

class SignupForm extends FormHarness {
  static override formName = 'signup'

  get email(): InputFieldHarness {
    return this.field('email', InputFieldHarness)
  }

  get name(): InputFieldHarness {
    return this.field('name', InputFieldHarness)
  }

  get age(): NumberFieldHarness {
    return this.field('age', NumberFieldHarness)
  }
}

module('Integration | formwright | Form', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders a form from a spec', async function (assert) {
    const scene = await renderForm(signupForm(), { state: state() })
    const form = new SignupForm()

    assert.deepEqual(scene.harness.fallbacks, [])
    assert.deepEqual(scene.errors, [])
    assert.strictEqual(form.element, scene.harness.find('form'))
    await scene.harness.textOf(form.element).should.include('Create an account')
    await scene.harness.textOf(form.element).should.include('It takes one minute.')
    assert.strictEqual(form.email.label, 'Email')
    assert.true(form.email.isRequired)
    assert.strictEqual(form.name.value, 'Ada')
    assert.strictEqual(form.age.hint, 'In years')
    assert.strictEqual(new FieldsetHarness('about').legend, 'About you')
    assert.deepEqual(new FieldsetHarness('about').fields, ['age'])
    await scene.harness.textOf('[data-test-fw-submit]').should.equal('Sign up')
    await scene.harness.textOf('[data-test-fw-reset]').should.equal('Start again')
    await a11yAudit()
  })

  test('the field rules: required, minLength and format', async function (assert) {
    const scene = await renderForm(signupForm(), { state: state() })
    const form = new SignupForm()

    await form.name.fillIn('A')
    await form.submit()
    assert.deepEqual(form.email.errors, ['This is required'])
    assert.deepEqual(form.name.errors, ['Use at least 2 characters'])
    assert.strictEqual(form.status, 'invalid')

    await form.email.fillIn('ada')
    await form.submit()
    assert.deepEqual(form.email.errors, ['Use a valid email address'])
    assert.deepEqual(
      scene.state['log'],
      ['invalid', 'invalid'],
      'each submit with errors emits invalid',
    )
    assert.deepEqual(scene.state['signup'], state().signup, 'the state does not change')
    await a11yAudit()
  })

  test('a JSON Schema error', async function (assert) {
    await renderForm(
      signupForm({
        schema: { type: 'object', properties: { age: { type: 'integer', minimum: 18 } } },
      }),
      { state: state() },
    )
    const form = new SignupForm()

    await form.email.fillIn('ada@example.com')
    await form.age.fillIn('3')
    await form.submit()
    assert.deepEqual(form.age.errors, ['Use a number of 18 or more'])
    await a11yAudit()
  })

  test('a named validator error', async function (assert) {
    await renderForm(signupForm({ validator: 'signup' }), { state: state() })
    const form = new SignupForm()

    await form.email.fillIn('taken@example.com')
    await form.submit()
    assert.deepEqual(form.email.errors, ['This email has an account'])
    await a11yAudit()
  })

  test('a named validator still works after a repair removes an unknown prop', async function (assert) {
    // The schema of `validator` transforms the name to the validator object, so a second
    // validation of the repaired output fails. The renderer must use the repaired output as it is.
    await renderForm(signupForm({ validator: 'signup', color: 'red' }), { state: state() })
    const form = new SignupForm()

    await form.email.fillIn('taken@example.com')
    await form.submit()
    assert.deepEqual(form.email.errors, ['This email has an account'])
    await a11yAudit()
  })

  test('the order: the validator of the app, then the schema, then the field rules', async function (assert) {
    await renderForm(
      signupForm(
        {
          validator: 'signup',
          schema: { type: 'object', properties: { email: { type: 'string', maxLength: 12 } } },
        },
        { minLength: 20 },
      ),
      { state: state() },
    )
    const form = new SignupForm()

    // Each source fails: the validator of the app has the first message.
    await form.email.fillIn('taken@example.com')
    await form.submit()
    assert.deepEqual(form.email.errors, ['This email has an account'])

    // The schema and the rules fail: the schema has the first message.
    await form.email.fillIn('a.very.long.name')
    await form.submit()
    assert.deepEqual(form.email.errors, ['Use 12 characters or fewer'])

    // Only the rules fail.
    await form.email.fillIn('ada@x')
    await form.submit()
    assert.deepEqual(form.email.errors, ['Use at least 20 characters'])
    await a11yAudit()
  })

  test('a valid submit writes the bound state, then emits submit', async function (assert) {
    const seen: unknown[] = []
    const scene = await renderForm(signupForm(), {
      state: state(),
      actions: {
        createAccount: (params: Record<string, unknown>, context: ActionContext) =>
          void seen.push(params['email'], context.state['signup']),
      },
    })
    const form = new SignupForm()
    const before = scene.state['signup']

    await form.email.fillIn('ada@example.com')
    await form.age.fillIn('36')
    assert.deepEqual(scene.state['signup'], state().signup, 'an edit changes only the copy')
    assert.strictEqual(scene.state['signup'], before)

    await form.submit()
    const saved = { email: 'ada@example.com', name: 'Ada', age: 36 }
    assert.deepEqual(scene.state['signup'], saved)
    assert.deepEqual(seen, ['ada@example.com', saved], 'the action reads the new state')
    assert.deepEqual(scene.state['log'], ['submit'])
    assert.deepEqual(before, state().signup, 'the form does not change the state object')
    assert.strictEqual(form.status, 'clean')
    await a11yAudit()
  })

  test('reset restores the copy from the state, and emits reset', async function (assert) {
    const scene = await renderForm(signupForm(), { state: state() })
    const form = new SignupForm()

    await form.email.fillIn('ada@example.com')
    await form.name.fillIn('Grace')
    await form.reset()

    assert.strictEqual(form.email.value, '')
    assert.strictEqual(form.name.value, 'Ada')
    assert.deepEqual(scene.state['log'], ['reset'])
    await a11yAudit()
  })

  test('the copy follows the state while the user has no edits, and keeps the edits after', async function (assert) {
    const scene = await renderForm(signupForm(), { state: state() })
    const form = new SignupForm()
    const rename = new ButtonHarness('rename')

    scene.spec = {
      ...scene.spec,
      state: { ...scene.spec.state, signup: { ...state().signup, name: 'Ida' } },
    }
    await settled()
    assert.strictEqual(form.name.value, 'Ida', 'no edits: the copy follows a later spec')

    await rename.click()
    assert.strictEqual(form.name.value, 'Linus', 'no edits: the copy follows the state')

    await form.email.fillIn('ada@example.com')
    scene.spec = {
      ...scene.spec,
      elements: {
        ...scene.spec.elements,
        rename: {
          type: 'Button',
          props: { label: 'Rename' },
          on: { press: { action: 'state.set', params: { path: '/signup/name', value: 'Grace' } } },
        },
      },
    }
    await rename.click()
    assert.strictEqual(form.email.value, 'ada@example.com', 'the edits stay')
    assert.strictEqual(form.name.value, 'Linus', 'the copy does not follow the state')

    await form.reset()
    assert.strictEqual(form.email.value, '')
    assert.strictEqual(form.name.value, 'Grace', 'reset takes the copy from the state')
    await a11yAudit()
  })

  test('a schema keyword that the form does not check goes to @onError, and the form renders', async function (assert) {
    const scene = await renderForm(
      signupForm({
        schema: { type: 'object', properties: { email: { type: 'string', pattern: '^a' } } },
      }),
      { state: state() },
    )

    assert.true(new SignupForm().email.element instanceof HTMLElement)
    assert.deepEqual(
      scene.errors.map(error => [error.code, error.elementId]),
      [['component-error', 'form']],
    )
    assert.deepEqual(
      scene.errors[0]!.issues.map(issue => [issue.path, issue.message]),
      [
        [
          ['schema'],
          '"pattern" at email is not supported: a regular expression from a model can stop the page',
        ],
      ],
    )

    // A later spec with another keyword that the form does not check reports it too.
    const form = scene.spec.elements['form']!
    scene.spec = {
      ...scene.spec,
      elements: {
        ...scene.spec.elements,
        form: { ...form, props: { ...form.props, schema: { anyOf: [] } } },
      },
    }
    await settled()
    assert.deepEqual(
      scene.errors.map(error => error.issues.map(issue => issue.message)),
      [
        [
          '"pattern" at email is not supported: a regular expression from a model can stop the page',
        ],
        ['"anyOf" at the root is not supported'],
      ],
    )
    await a11yAudit()
  })

  test('a Field outside a Form goes to @onError', async function (assert) {
    const scene = await renderForm({
      root: { type: 'Field', props: { for: 'email', label: 'Email' } },
    })

    assert.deepEqual(
      scene.errors.map(error => [error.code, error.elementId, error.message]),
      [['component-error', 'root', 'The field "root" is not in a Form']],
    )
    await a11yAudit()
  })
})
