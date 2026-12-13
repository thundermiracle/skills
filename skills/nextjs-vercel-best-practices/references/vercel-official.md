# Vercel Official Best Practices

Last reviewed: 2026-12-13

## Official Sources

- [Next.js on Vercel](https://vercel.com/docs/frameworks/full-stack/nextjs)
- [Production Checklist](https://vercel.com/docs/production-checklist)
- [Environments (Preview, Production, Custom)](https://vercel.com/docs/deployments/environments)
- [Rolling Releases](https://vercel.com/docs/rolling-releases)
- [Skew Protection](https://vercel.com/docs/skew-protection)
- [Instant Rollback](https://vercel.com/docs/instant-rollback)
- [Fluid Compute](https://vercel.com/docs/fluid-compute)
- [Edge Runtime (migration guidance)](https://vercel.com/docs/functions/runtimes/edge)
- [CDN Cache](https://vercel.com/docs/caching/cdn-cache)
- [Runtime Cache](https://vercel.com/docs/runtime-cache)
- [Data Cache for Next.js](https://vercel.com/docs/runtime-cache/data-cache)
- [Framework Environment Variables](https://vercel.com/docs/environment-variables/framework-environment-variables)
- [Config and Secret Environment Variables](https://vercel.com/docs/environment-variables/sensitive-environment-variables)
- [Deployment Protection](https://vercel.com/docs/deployment-protection)
- [Vercel WAF](https://vercel.com/docs/vercel-firewall/vercel-waf)
- [Speed Insights Quickstart](https://vercel.com/docs/speed-insights/quickstart)
- [Speed Insights Metrics](https://vercel.com/docs/speed-insights/metrics)

## Deployment Workflow

1. Use Preview deployments on every pull request for product and QA validation.
2. Promote validated deployments to production instead of rebuilding a different artifact.
3. For high-risk releases (Pro/Enterprise), use Rolling Releases to send a small share of traffic to the new deployment before full promotion, and enable Skew Protection alongside it as Vercel recommends.
4. On Pro/Enterprise, keep Skew Protection on so clients and servers stay on the same deployment during rollouts (enabled by default for projects created after 2024-11-19 with a supported framework).
5. Keep Instant Rollback ready by identifying the last known-good deployment.

## Performance Targets (Speed Insights)

Use Vercel Speed Insights as the main field-data source and keep these values in the "good" range:

1. `LCP <= 2.5s`
2. `INP <= 200ms`
3. `CLS <= 0.1`
4. `FCP <= 1.8s`
5. `TTFB < 800ms`

## Concrete Vercel Performance Workflow

### 1. Measure in Preview and Production

1. Enable Speed Insights and monitor both Preview and Production environments.
2. Compare p75 values before/after each major change.
3. Track deployment-level regressions, not only local lab scores.

### 2. Runtime, compute, and region

1. Use the Node.js runtime. Vercel recommends migrating from Edge to Node.js for performance and reliability; both run on Fluid compute with Active CPU pricing. In Next.js 16, `proxy.ts` runs on Node.js (deployed as Vercel Routing Middleware).
2. Use Fluid compute (default for new projects since 2025-04-23; enable it on older projects). One function instance serves concurrent invocations, so do not keep request-specific mutable state at module scope.
3. Place function regions close to the primary database or origin API; treat cross-region DB calls as first-class latency risks and re-check when data architecture changes.
4. Review max duration and memory per function. Move work that exceeds function limits to a background or workflow mechanism instead of raising limits indefinitely.
5. Re-validate runtime assumptions when adding third-party SDKs or native modules.

### 3. Apply cache layers correctly

1. CDN Cache: cache full HTTP responses with `Cache-Control` headers (for example `s-maxage`) where responses are safe to share.
2. For the Next.js App Router, prefer framework caching APIs (`"use cache"`, `cacheTag`, `revalidateTag`/`updateTag`, `revalidatePath`) over ad-hoc cache logic.
3. Know where Next.js caches land on Vercel: it depends on the Next.js version and on the team, because Vercel is unifying Data Cache into Runtime Cache. Check the Runtime Cache and Data Cache docs before reasoning about persistence or invalidation.
   - Next.js 16+: `"use cache: remote"` (requires `cacheComponents`) stores entries in Runtime Cache.
   - `fetch` with `cache: 'force-cache'` and `unstable_cache` use Data Cache or Runtime Cache depending on the team.
   - Next.js 14 and below: Data Cache is the legacy approach.
4. For on-demand revalidation, confirm global invalidation propagation and verify on at least two regions.

### 4. Optimize media delivery

1. Keep `next/image` optimization enabled (Vercel optimizes on demand).
2. Avoid bypassing optimization unless there is a clear technical requirement.
3. Validate image-heavy routes separately in Speed Insights after layout/content updates.

### 5. Release gate and rollback

1. Require Preview verification for high-traffic routes before production promotion.
2. Block production promotion when CWV moves out of the "good" range.
3. Use Rolling Releases, promotion, and Instant Rollback to limit blast radius and restore service quickly.

## Environment and Secrets

1. Separate configuration across Development, Preview, Production, and Custom environments.
2. Expose only intentionally public values to the browser (`NEXT_PUBLIC_*` in Next.js); they are inlined into client bundles at build time.
3. Store passwords, API keys, and tokens as Secret environment variables (write-only after saving; legacy Sensitive variables are treated as Secret). Use Config only for non-sensitive values, and keep secrets server-side only.

## Security and Access Control

1. Enable Deployment Protection for non-public deployments and sensitive workflows.
2. Add a Content Security Policy and security headers.
3. Configure the Vercel WAF (custom rules, IP blocking, managed rulesets) and rate-limit sensitive endpoints.
4. Commit lockfiles, review team access roles, and gate production promotion with required checks and reviewers.

## Observability and Cost

1. Monitor Speed Insights, deployment logs, and runtime errors as part of release checks; add Log Drains or tracing when incidents need deeper diagnosis.
2. Review Core Web Vitals trends before and after caching or rendering changes.
3. Set spend management alerts and choose ISR revalidation times (or on-demand revalidation) deliberately to control cost.
