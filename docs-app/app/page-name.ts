/**
 * The page of a catalog component: `InputOTP` → `input-otp`, `DashboardPage` →
 * `dashboard-page`. catalog-pages.mjs names the generated pages with the same rule, and the
 * guide's tests check that each component has its page.
 */
export function pageName(component: string): string {
  return component
    .replace(/([a-z0-9])([A-Z])/g, '$1-$2')
    .replace(/([A-Z]+)([A-Z][a-z])/g, '$1-$2')
    .toLowerCase()
}
