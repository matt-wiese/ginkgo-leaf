# 0008. Licensed fonts are served from a private bucket, never stored in Git

- **Status:** Accepted
- **Date:** 2026-12-12

## Context

The site's display face, Melodrama, is licensed under the ITF Free Font License (FFL) v2.0. It allows self-hosting the fonts on our own servers, but not redistributing them or modifying the files, which rules out subsetting and format conversion. This repository is public, so committing the files would redistribute them. **Use of this font is purely a placeholder until artistic services and artifact deliverables are met**.

## Decision

- Font files never go in Git. `.gitignore` blocks font file extensions.
- `static-site` creates a private, versioned fonts bucket per environment (`fonts_bucket_name`). The files are uploaded by hand, unmodified, with the license kept beside them.
- CloudFront serves them from that bucket as a second origin at `/fonts/*`. The bucket policy lets only that distribution read, and only under `fonts/`, so the license file stays private.
- Paths carry a version (`/fonts/melodrama-v1/`), so a new release of the font goes to a new path.
- No CORS headers are sent. Browsers load cross-origin fonts only with CORS, so other sites can't use our copy.
- The deploy smoke test requests every font path that the CSS references.

## Consequences

- Setting up an environment includes a manual upload. Its smoke test fails until the fonts are there.
- Bucket versioning stands in for Git history for these files.
- The deploy role can write only the site bucket, so CI can't change or delete the fonts.
- The fonts don't get their cache headers from the deploy pipeline (ADR 0011). Their versioned paths make them safe to mark immutable by hand.
