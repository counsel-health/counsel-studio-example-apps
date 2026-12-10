# Review instructions

This repository is public. Partners copy its code as a reference for their own Counsel integrations.
Review each change as code that a partner will copy.

## What Important means here

Use Important only for a finding that breaks behavior, leaks a secret or personal data, or weakens
security. Style, naming, and refactor suggestions are Nit at most.

## Cap the nits

Report a maximum of five Nits in one review.

## Do not report

- Anything that CI already enforces: oxlint and TypeScript errors.
- Changes to `bun.lock`, `*.xcassets`, and other generated files.
- Version numbers, or a package that looks unbumped.

## Public repository hygiene

- Flag a secret, a private key, a token, or a real credential in code, config, tests, or docs.
  Doppler holds every secret. `.env.example` holds placeholders only.
- Flag PHI or customer PII in fixtures, seed data, logs, docs, or screenshots. Use clearly fake
  names and emails.
- Flag a named Counsel customer or partner in code, copy, or docs.
- Flag a link to an internal-only resource in code or docs that a partner reads, such as a private
  Notion page or a Datadog dashboard.

## Counsel integration

- Flag a change to `server/nodejs/src/routes/onCounselWebhook` that reads the payload before
  `lib/webhook-verification.ts` verifies the signature.
- Flag a Counsel API key or signing key that reaches client code under `web/nextjs`. Only the
  server holds these keys.
- Flag a change that loosens `X-Frame-Options` from `SAMEORIGIN`, or adds a
  `Content-Security-Policy` that allows more framing.
- Flag a change to the server `cors()` call that replaces `origin: "*"` with `origin: true`, a
  function that echoes the request origin, or any wider origin list, while `credentials` is on.
  `@elysiajs/cors` turns `credentials` on by default, so the change does not need to set it.
  Also flag an explicit `credentials: true`.

## Package structure and dependencies

- Flag a named or namespace import from a CJS package that does not expose those names statically,
  such as `import { sign } from "jsonwebtoken"`. Node ESM can reject it at startup. A default import
  of a CJS package, such as `import jwt from "jsonwebtoken"`, is correct.
- Flag a new dependency when the standard library, Bun, or an installed dependency covers the need.

## Frontend environment variables

- Flag client code that reads `process.env.X` when `X` does not start with `NEXT_PUBLIC_`. Next.js
  inlines only `NEXT_PUBLIC_*` values into the client bundle. Do not flag `NODE_ENV`, which Next.js
  also inlines, or a key listed under `env` in the Next.js config.

## Logging

The server uses pino.

- Flag a log message that does not start with a verb. Write "received webhook", not "Webhook was
  received".
- Flag dynamic data in the log message string. Put it in the first argument as an object, such as
  `logger.info({ userId }, "created user")`.
- Flag a log line that includes a token, a key, an email address, or a full request body.

## TODO comments

Flag a TODO comment that has no Linear ticket ID or public GitHub issue link. Do not ask for a
Linear URL, because it is an internal link.

## Documentation quality

- Flag commented-out code. Git keeps the old code.
- Flag editing-session text in a comment, such as "as requested", "we now", "this change", or
  "Claude". Change history belongs in the commit and the PR.
- Flag an `oxlint-disable` or `@ts-expect-error` directive that has no concrete reason.
- Flag a comment that does not agree with the code.
- Flag a README step that the change makes incorrect, such as a renamed script or an env var that
  the change adds or removes.

## Tests

- Flag new complex logic without unit tests when the package already has tests. Complex logic
  includes branches, parsing, validation, and retry behavior.
- Flag a new Vitest test file under `server/nodejs` or `web/nextjs` that is outside a `__tests__`
  folder next to the code it tests.
- Flag a unit test that uses the network, the filesystem, or the real clock.
- Flag a `vi.mock` of an internal module that has no comment about what breaks without it.
- Flag a test whose only assertions are `toHaveBeenCalled` on a mock. That test does not prove
  that the code under test is correct.
- Flag a `retry` option on a test. A retry hides a race.
- Flag a test that the change deletes or skips without a reason.

## PR size

Flag a PR that mixes unrelated features, or a feature with unrelated refactors. Name the smaller PRs
to split it into. Do not flag lockfile updates, dependency bumps, or mechanical changes across many
files.
