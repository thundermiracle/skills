---
name: nextjs-vercel-best-practices
description: Apply official Next.js and Vercel best practices for rendering, caching/revalidation, performance, security, deployment environments, and production readiness. Use when building, reviewing, or deploying Next.js applications on Vercel, creating launch checklists, auditing pull requests, or fixing production-readiness gaps.
---

# Next.js Vercel Best Practices

## Overview

Use official Next.js and Vercel documentation as the source of truth, matched to the Next.js version the project actually uses. Convert that guidance into actionable code changes, review findings, and rollout checklists. The references hold durable practices and known version traps, not a copy of the API docs.

## Workflow

1. Identify context: Next.js version (`node_modules/next/package.json`, else `package.json`), App Router or Pages Router, whether `cacheComponents` is enabled in `next.config.*`, deployment environment, runtime, and data store location.
2. Load version-matched docs before relying on memory:
   - Next.js 16.2+: search the bundled docs in `node_modules/next/dist/docs/` (start from `llms.txt`), and follow the managed block in `AGENTS.md` if present.
   - Next.js 16.1 and earlier: use the official docs for that major version. With the user's consent, `npx @next/codemod@canary agents-md` downloads them into `.next-docs/` (it writes files into the project).
3. Select references by task:

| Task | Reference |
| --- | --- |
| Rendering strategy, caching, security, app performance, Next.js 16 upgrade traps | `references/nextjs-official.md` |
| Preview/production workflow, runtime and region, cache layers, environment setup, deployment hardening | `references/vercel-official.md` |
| Full launch or production audit | Read both files |

4. Produce guidance in this order:
   - Critical reliability or security fixes first
   - Performance and cost optimizations second
   - Developer experience and maintainability improvements last
5. Attach an official source URL to every non-trivial recommendation.
6. When you recommend changes, end with a verification plan (`next build`, preview deployment checks, promotion or rollback criteria).

## Output Format

Use these sections for reviews, audits, and launch checklists, leaving out any the task does not touch. For a narrow question or an implementation task, answer directly and cite the official sources.

- `Findings`: concrete risks or gaps in the current implementation.
- `Recommended changes`: minimal patch plan, ordered by impact.
- `Performance plan`: baseline metrics (`LCP/INP/CLS/TTFB`), suspected bottleneck, concrete fix, expected metric impact.
- `Verification`: how to confirm behavior in preview and production.
- `Sources`: direct official links used for each recommendation.

## Guardrails

- When the version-matched docs and these references disagree, follow the docs and note the difference.
- Prefer Server Components and platform defaults before adding custom infrastructure.
- Keep secrets server-side and avoid client exposure of sensitive values.
- Use preview deployments for risky changes before production promotion.
- For deep, task-specific work, Next.js publishes official agent skills (`npx skills add vercel/next.js --skill <name>`, for example `next-bundle-optimizer` or `next-cache-components-adoption`). Suggest them; do not install them without the user's consent.
