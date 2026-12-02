# ember-vite-basic

Marquetry in a Vite (Embroider) Ember app. The page replays two recorded model streams from
`recordings/` through `<Render>`: a dashboard with the Joinery catalog, and a sign-up form with
the Formwright forms. `config/environment.js` reads the recordings at build time, so the app
makes no request for them.

The smoke test opens the page and waits until the replay is done. It then checks the dashboard
and the form, and does an axe audit. CI builds the app and runs this test.

```bash
pnpm --filter ember-vite-basic test
```
