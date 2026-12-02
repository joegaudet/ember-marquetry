import { describe, expect, it } from 'vitest'
import { z } from 'zod'
import { CONTROL_NAMES, createFormwrightCatalog, formwrightCatalog } from '../src/catalog.ts'

const form = {
  submitLabel: 'Sign up',
  model: { email: '' },
}

describe('the formwright catalog', () => {
  it('has Form, Field and Fieldset, with the events of a form', () => {
    expect(Object.keys(formwrightCatalog.components)).toEqual(['Form', 'Field', 'Fieldset'])
    expect(formwrightCatalog.components.Form.events).toEqual(['submit', 'reset', 'invalid'])
    expect(formwrightCatalog.components.Form.children).toBe(true)
    expect(formwrightCatalog.components.Fieldset.children).toBe(true)
  })

  it('accepts a form, a field with rules and a fieldset', () => {
    expect(formwrightCatalog.validateProps('Form', { ...form, layout: 'horizontal' }).ok).toBe(true)
    expect(
      formwrightCatalog.validateProps('Field', {
        for: 'address.city',
        label: 'City',
        control: 'select',
        options: [{ value: 'lis', label: 'Lisbon' }],
        required: true,
        minLength: 2,
        format: 'email',
      }).ok,
    ).toBe(true)
    expect(formwrightCatalog.validateProps('Fieldset', { legend: 'Address' }).ok).toBe(true)
  })

  it('refuses a path that is not a dot path, or that names a part of the prototype', () => {
    for (const path of ['', 'a..b', 'items[0]', '__proto__.x', 'a.constructor', 'prototype']) {
      expect(formwrightCatalog.validateProps('Field', { for: path, label: 'X' }).ok, path).toBe(
        false,
      )
    }
  })

  it('refuses a control that the Joinery bridge does not register', () => {
    expect(
      formwrightCatalog.validateProps('Field', { for: 'a', label: 'A', control: 'x' }).ok,
    ).toBe(false)
    expect(CONTROL_NAMES).toContain('switch')
  })

  it('has no validator prop without validators', () => {
    expect(formwrightCatalog.validateProps('Form', { ...form, validator: 'signup' }).ok).toBe(false)
  })

  it('names the validators of the app, and gives the validator itself to the component', () => {
    const signup = z.object({ email: z.string() })
    const catalog = createFormwrightCatalog({ validators: { signup } })
    const result = catalog.validateProps('Form', { ...form, validator: 'signup' })
    expect(result).toEqual({ ok: true, props: { ...form, validator: signup } })
    expect(catalog.validateProps('Form', { ...form, validator: 'other' }).ok).toBe(false)
    expect(JSON.stringify(catalog.jsonSchema())).toContain('"enum":["signup"]')
    expect(catalog.prompt()).toContain('signup')
  })

  it('writes a prompt and a JSON Schema', () => {
    expect(formwrightCatalog.prompt()).toContain('Field')
    expect(formwrightCatalog.jsonSchema()).toBeTypeOf('object')
  })
})
