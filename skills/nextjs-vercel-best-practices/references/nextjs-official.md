# Next.js Official Best Practices

Last reviewed: 2026-12-13 (Next.js 16.5)

Durable practices plus known version traps. For exact API signatures, read the version-matched docs (bundled at `node_modules/next/dist/docs/` from 16.2).

## Official Sources

- [Production Checklist](https://nextjs.org/docs/app/guides/production-checklist)
- [Upgrading to Version 16](https://nextjs.org/docs/app/guides/upgrading/version-16)
- [AI Coding Agents (bundled docs, AGENTS.md, skills)](https://nextjs.org/docs/app/guides/ai-agents)
- [Caching (Cache Components and revalidation)](https://nextjs.org/docs/app/getting-started/caching)
- [`use cache` directive](https://nextjs.org/docs/app/api-reference/directives/use-cache)
- [`revalidateTag`](https://nextjs.org/docs/app/api-reference/functions/revalidateTag) / [`updateTag`](https://nextjs.org/docs/app/api-reference/functions/updateTag)
- [Server and Client Components](https://nextjs.org/docs/app/getting-started/server-and-client-components)
- [Lazy Loading](https://nextjs.org/docs/app/guides/lazy-loading)
- [loading.js (Suspense boundary)](https://nextjs.org/docs/app/api-reference/file-conventions/loading)
- [Proxy (formerly Middleware)](https://nextjs.org/docs/app/api-reference/file-conventions/proxy)
- [useReportWebVitals](https://nextjs.org/docs/app/api-reference/functions/use-report-web-vitals)
- [Package Bundling](https://nextjs.org/docs/app/guides/package-bundling)
- [Data Security](https://nextjs.org/docs/app/guides/data-security)
- [How to Think About Security in Next.js](https://nextjs.org/blog/security-nextjs-server-components-actions)

## Performance Targets (Field Data)

Use these as baseline goals in production monitoring:

1. `LCP <= 2.5s`
2. `INP <= 200ms`
3. `CLS <= 0.1`
4. Monitor `TTFB` trend and investigate regressions release-by-release.

## Concrete Performance Workflow

### 1. Measure in production-like conditions first

1. Run local production mode before shipping:

```bash
next build
next start
```

2. Run Lighthouse in an incognito window and compare with field metrics.
3. Report field metrics with `useReportWebVitals` from a dedicated tiny Client Component, so the client boundary stays small:

```tsx
'use client'

import { useReportWebVitals } from 'next/web-vitals'

export function WebVitals() {
  useReportWebVitals((metric) => {
    // send metric to analytics endpoint
  })
  return null
}
```

### 2. Remove avoidable client JavaScript

1. Prefer Server Components by default.
2. Audit `"use client"` boundaries and move them deeper to interactive leaf components.
3. Lazy-load heavy Client Components or libraries with `next/dynamic`.

### 3. Stream and remove data waterfalls

1. Wrap slow data in `<Suspense>` or add `loading.tsx`, which wraps `page` and its children in a Suspense boundary.
2. Fetch in parallel where possible (`Promise.all`) instead of sequential awaits.
3. Do not call Route Handlers from Server Components (avoid an extra server hop).

### 4. Apply caching and revalidation intentionally

1. Check whether `cacheComponents: true` is set in `next.config.*`. `create-next-app` enables it for new apps from 16.4, and the Next.js team has announced it will become the default in Next.js 17.
2. With Cache Components: mark cacheable functions or components with `"use cache"`, and set lifetime and tags with `cacheLife` and `cacheTag`. Keep request-specific data outside cached scopes and stream it inside `<Suspense>`.
3. Without Cache Components: `fetch` is not cached by default. Opt in per request with `cache: 'force-cache'` or `next: { revalidate, tags }`.
4. Request-time APIs such as `cookies()`, `headers()`, and `searchParams` make the rendering that reads them dynamic.
5. Invalidate explicitly (Next.js 16+):
   - `revalidateTag(tag, profile)`: pass a `cacheLife` profile such as `'max'` as the second argument. The single-argument form is deprecated and fails type-checking.
   - `updateTag(tag)`: Server Actions only; expires and refreshes in the same request (read-your-writes).
   - `refresh()`: Server Actions only; refreshes uncached data without touching the cache.

```ts
'use server'
import { revalidateTag, updateTag } from 'next/cache'

export async function saveProduct(input: ProductInput) {
  // authorize + validate + write ...
  updateTag('products') // the user sees their own change immediately
}

export async function refreshCatalog() {
  revalidateTag('products', 'max') // stale-while-revalidate for everyone else
}
```

### 5. Optimize assets and script loading

1. Use `next/image` (layout stability + optimized formats).
2. Use `next/font` (self-hosted fonts, no external font request, reduced layout shift).
3. Use `next/script` for third-party scripts to control loading strategy.

### 6. Analyze and shrink bundles

1. Turbopack (default bundler in 16): run `pnpm next analyze`. Use `pnpm next analyze --output` to write a snapshot to `.next/diagnostics/analyze` for before/after comparison. Early 16.x releases named it `next experimental-analyze`; check `next --help` on the installed version.
2. Webpack builds (`--webpack`): use `@next/bundle-analyzer`.
3. If large "many-export" packages dominate bundle size, evaluate `optimizePackageImports` in `next.config.*`.

### 7. Release gate

1. Fail release if CWV regresses meaningfully in preview or production monitoring.
2. Require `next build` pass and no major bundle outlier after changes.
3. Keep a route-level rollback plan for high-traffic pages.

## Next.js 16 Traps (check during reviews and upgrades)

- Request APIs are async only: `await params`, `await searchParams`, `await cookies()`, `await headers()`, `await draftMode()`. Synchronous access was removed. Migrate with `npx @next/codemod@canary next-async-request-api .`.
- Generate route-aware types with `npx next typegen` (`PageProps<'/blog/[slug]'>`, `LayoutProps`, `RouteContext`) instead of hand-written `params` types.
- `middleware.ts` is deprecated: rename it to `proxy.ts` and the export to `proxy`. Proxy runs on the Node.js runtime, and setting `runtime` in a Proxy file throws an error.
- `experimental.ppr`, `experimental.dynamicIO`, and `experimental.useCache` were removed; use `cacheComponents`.
- Turbopack is the default for `next dev` and `next build`. A custom `webpack` config fails the build unless you pass `--webpack`. Turbopack options live under top-level `turbopack`.
- `next lint` was removed and `next build` no longer lints. Run the linter directly (codemod: `npx @next/codemod@canary next-lint-to-eslint-cli .`).
- `serverRuntimeConfig` and `publicRuntimeConfig` were removed; use environment variables (`NEXT_PUBLIC_` for client values).
- `images.domains` is deprecated; use `images.remotePatterns`. Image defaults changed (for example `minimumCacheTTL` is 4 hours, `qualities` is `[75]`, local IPs are blocked), so recheck image-heavy routes.
- Parallel route slots require an explicit `default.js`.
- AMP support was removed.
- Minimum versions: Node.js 20.9, TypeScript 5.1.
- Upgrade path: `npx @next/codemod@canary upgrade latest`, then read the upgrade guide for anything the codemod does not cover.

## Delivery and Validation

1. Run `next build` to catch type/build/runtime boundary issues before deploy.
2. Smoke test with `next start` (or a preview deployment) before production promotion.
3. Ensure route-level error boundaries and not-found behavior are present where needed.

## Security (Performance-Adjacent)

1. Keep secrets and sensitive business logic server-side only.
2. Treat every Server Action and Route Handler as a public endpoint: authenticate, authorize, and validate input inside it.
3. Prevent sensitive data leakage through serialized props or logs.
