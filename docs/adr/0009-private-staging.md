# 0009. Staging is private behind HTTP Basic auth at CloudFront

- **Status:** Accepted
- **Date:** 2026-12-13

## Context

Staging shows work before it's released, so it shouldn't be public or indexed by search engines. The options were an IP allow-list (AWS WAF: a monthly cost, and home IPs change), a full login through Cognito and Lambda@Edge (heavy for a holding page), or HTTP Basic auth in a CloudFront Function (cheap and fast, with no origin changes).

## Decision

- `static-site`'s `basic_auth` option attaches a viewer-request CloudFront Function (runtime 2.0) to every cache behavior, `/fonts/*` included.
- Accepted credentials live in a CloudFront KeyValueStore as the SHA-256 of the base64 token browsers send. There's one key per person or system, such as a browser login and the CI smoke test. The function only checks whether the hash exists. Anything else, including an error, gets a 401 with `Cache-Control: no-store`.
- Credentials are set with the CLI and are never in Terraform or Git. CI's credential is the staging environment secret `BASIC_AUTH`.
- Staging also sends `X-Robots-Tag: noindex`, and the deploy smoke test checks for a 401 without credentials.
- `basic_auth` and `redirect_to_primary` can't both be on, and Terraform validation enforces it.

## Consequences

- Basic auth is a gate, not an identity system: there's no per-user audit trail and no lockout. Deleting a key revokes that credential.
- The hashes are unsalted, so the passwords must be long and randomly generated, not chosen.
- Browsers keep Basic credentials for the session, so test the prompt in a private window.
- Every staging request runs the function. At this traffic the cost is negligible.
