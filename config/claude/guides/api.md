# APIs

## REST design

- An existing API's conventions win over this guide: match its other endpoints.
- Paths are plural nouns, with `/orders/{id}` for one item. Nest one level at most:
  `/users/{id}/orders`. An action that isn't plain CRUD is a POST to a sub-path:
  `POST /orders/{id}/cancel`.
- GET never changes state. POST creates and returns 201 with a `Location` header and the new
  resource. Updates are PATCH; PUT only when the client sends the whole resource. DELETE
  returns 204.
- PATCH merges: an absent field stays unchanged, `null` clears it. The request type must tell
  the two apart.
- POSTs where a duplicate is costly (orders, payments) take an `Idempotency-Key` header and
  return the stored response when a key repeats.
- Status codes: 400 when the body or query can't be parsed, 422 when validation fails, 409
  when the request conflicts with current state (duplicate, invalid transition). 401 when not
  authenticated, 403 when not allowed, 404 instead of 403 when the resource's existence is
  private. 429 with `Retry-After`. Never 200 with an error in the body.
- Errors are `{"error": {"code", "message", "details": [{"field", "message"}]}}`. `code` is a
  stable string clients branch on (`email_taken`), `message` is for people, `details` lists
  every invalid field, not just the first. 5xx bodies never expose internals such as SQL or
  stack traces: log them and return a generic message.
- Query parameters filter, sort and paginate, never act: `?status=paid&sort=-created_at`. No
  tokens or passwords in paths or query strings: they end up in logs.
- Path segments, query parameters and JSON fields are snake_case. Timestamps are RFC 3339 in
  UTC (`2026-10-28T09:30:00Z`), dates `YYYY-MM-DD`. IDs are strings: JavaScript loses integers
  above 2^53. Money is integer minor units (cents) with a currency code, never a float.
- Paginate every list from the first version, since adding it later breaks clients:
  `?limit=20&cursor=...`, response `{"data": [...], "next_cursor": "..."}` with `null` on the
  last page. `limit` has a maximum. Never a bare top-level array.
- Breaking changes: removing, renaming or retyping a response field or making it nullable, a
  new required request field, stricter validation, a changed status or error code. A new enum
  value breaks clients that reject unknown values. Say so before making any of these. Adding
  an optional field is safe as long as clients ignore unknown fields.
- Version with a `/v1` path prefix. Bump it only for breaking changes and keep the old version
  until its clients have moved.

## Auth

- Browser clients keep the session or refresh token in an `HttpOnly; Secure; SameSite=Lax`
  cookie, never in localStorage or sessionStorage: any script on the page can read those.
  Always set `SameSite`: Firefox and Safari don't default to Lax.
- Serve the frontend and the API from one site (subdomains or a proxy), so the cookie is
  first-party: browsers block third-party cookies.
- Requests authenticated by cookie that change state check the `Origin` header against an
  allowlist: SameSite doesn't stop a sibling subdomain.
- CORS with credentials lists exact origins, never `*`.
- Bearer tokens are for non-browser clients: a short-lived access token (about 15 minutes) and
  a refresh token that rotates on use, stored hashed. A reused refresh token revokes the whole
  family, after a few seconds' grace for concurrent refreshes. Logout deletes it on the server.

## HTTP scenarios

- Requests and API tests are `.http` files run with httpyac. Use httpyac syntax; REST Client
  syntax doesn't work.
- Everything lives in an `http` folder: `.httpyac.json` marks the root, `http-client.env.json`
  holds the environments, `http-client.private.env.json` holds the secrets and is gitignored.
  Shared requests such as auth go in their own file, flows go under `scenarios`. httpyac ignores
  `$shared`, so repeat values in each environment.
- Name every request. Refer to an earlier request's response by its name and mark it with `@ref`
  so it runs first. Share requests across files with `@import`. Capture headers in a script
  block after the request.
- Assert with `??` lines. Use a test block only for checks `??` can't express. Group requests
  with tags. Nothing that asks for input.
- Always run with `--all`, `--name` or `--tag`, otherwise httpyac asks which request to send.
- Scenarios clean up what they create, so they can run again. Never read or print the private
  env file.

### Rust

Rust projects use Hurl instead of httpyac; the httpyac rules above don't apply there.

- One scenario per `.hurl` file in the `http` folder. Variables come from the project's `.env`,
  which Hurl reads as is. Never read or print `.env`.
- Run with `hurl --test` and the `.env` as the variables file. Add `--very-verbose` to see a
  failing request, `--jobs 1` when files depend on order.
- Take values from responses with `[Captures]` and check them with `[Asserts]`. Files can't
  import each other, so each scenario logs in itself. Scenarios clean up what they create.
