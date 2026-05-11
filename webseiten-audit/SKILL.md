---
name: webseiten-audit
description: >
  Comprehensive web project audit covering SEO/GEO, performance (Core Web Vitals), structured data,
  link health, navigation UX, accessibility, design consistency, and security headers.
  Framework-aware: Next.js App Router, Vite/SPA, Astro, SvelteKit, plain HTML.

  Trigger (German): SEO prüfen, Webseiten-Audit, Website-Audit, Performance prüfen, Ladezeit optimieren,
  Indexierungsproblem, Links prüfen, Broken Links, Menu-Check, Design-Konsistenz, AI-Optimierung,
  GSC, Google Search Console, hreflang, geo-targeting, barrierefreiheit, Zugänglichkeit,
  Website checken, Seite analysieren, SEO verbessern.

  Trigger (English): website audit, web audit, SEO audit, SEO check, SEO analysis, performance audit,
  Core Web Vitals, check website, analyze website, page speed, LCP, INP, CLS, structured data,
  broken links, link health, accessibility audit, WCAG, security headers, CSP, HSTS,
  llms.txt, AI discoverability, GEO, AEO, sitemap, robots.txt, meta tags, canonical.
---

# Webseiten-Audit (2025–2026)

A modular audit toolkit for any modern web project. The audit covers twelve orthogonal concerns.
Pick the modules relevant to the current task — references are loaded on-demand, not all at once.

## Module index

| # | Concern | Reference |
|---|---|---|
| 1 | Framework detection + render mode | inline (Step 1 below) |
| 2 | HTML head / meta tags | `references/seo-meta.md` |
| 3 | Crawlability (HTTP codes, robots, sitemap, internal links) | `references/seo-crawlability.md` |
| 4 | Structured data (JSON-LD: Organization, Article, Product, …) | `references/seo-structured-data.md` + `references/jsonld_schemas.md` |
| 5 | Performance / Core Web Vitals (LCP, INP, CLS) | `references/performance.md` |
| 6 | Google Search Console hygiene | `references/gsc-workflow.md` |
| 7 | AI agents / LLM discoverability (GEO/AEO) | `references/ai-agents-geo.md` + `references/llms_txt_template.md` |
| 8 | Link health (broken links, redirects, anchors) | `references/link-health.md` |
| 9 | Navigation & menu UX | `references/navigation-ux.md` |
| 10 | Accessibility (WCAG 2.2) | `references/accessibility.md` |
| 11 | Design consistency (colors, fonts, spacing, components) | `references/design-consistency.md` |
| 12 | Security headers (HSTS, CSP, Permissions-Policy, …) | `references/security-headers.md` |

When the user doesn't specify modules, run modules 1–8 as the default full audit.
Modules 9–12 are opt-in unless explicitly requested.

## What changed since 2024 (read first — affects every module)

- **INP replaced FID** as a Core Web Vital (March 2024). Target: < 200 ms.
- **Googlebot renders JavaScript reliably** since 2019. `<noscript>` fallback is now an accessibility / progressive-enhancement concern, not a critical SEO fix.
- **Helpful Content System** is core ranking since March 2024. Thin/low-quality content drags down whole sites.
- **E-E-A-T** signals (Experience/Expertise/Authoritativeness/Trust) require explicit author info on articles + real organization data.
- **FAQPage rich results** restricted to authoritative gov/health sites (August 2023). Schema still parsed by LLMs.
- **Product schema** expects `MerchantReturnPolicy` + `OfferShippingDetails` for shopping treatments (since 2023).
- **Site Reputation Abuse** policy (March 2024) penalizes parasitic third-party content.
- **AI Overviews / SGE**: structured data quality and clear factual content increase citation odds.
- **Mobile-first indexing** complete since July 2024 — desktop-only HTML is invisible.
- **WCAG 2.2** is the current accessibility standard (October 2023).

## Workflow

Run modules in this order — each builds on the previous. Skip any whose `applies?` is no for the current framework.

```
┌──────────────────────────────────────────────────────────────┐
│  1. Detect framework + render mode                          │
│  2. SEO (head/meta) ─→ Crawlability ─→ Structured Data       │
│  3. Performance audit (lab + field via PSI/CrUX)             │
│  4. GSC report review                                        │
│  5. AI agent / GEO check                                     │
│  6. Link health crawl (scripts/link_health_check.py)         │
│  7. Navigation UX heuristics + design-consistency check      │
│  8. Accessibility scan (Lighthouse a11y + manual keyboard)   │
│  9. Security headers check                                   │
│ 10. Verify all changes on the live deployed site             │
│ 11. Write the final audit report (see "Final report" below)  │
└──────────────────────────────────────────────────────────────┘
```

The audit is mostly AI-driven: read the codebase, walk representative pages, judge against the module references. Only one mechanical task is scripted — link-health checking — because parallel HEAD-requesting hundreds of URLs is what scripts do best.

## Step 1: Detect framework + render mode

Different frameworks need different fixes. Identify the project before applying any module.

| Framework | Tell-tale file | Metadata location | Render mode |
|---|---|---|---|
| **Next.js App Router** | `app/layout.tsx`, `app/**/page.tsx` | `generateMetadata()` per route | SSR / SSG / static export |
| **Next.js Pages Router** | `pages/_app.tsx`, `pages/_document.tsx` | `<Head>` from `next/head` | SSR / SSG / ISR |
| **Vite + React/Vue SPA** | `vite.config.{ts,js}`, single `client/index.html` | Static `index.html` + hook | Client-rendered |
| **Astro** | `astro.config.mjs`, `src/pages/**/*.astro` | Frontmatter `<head>` per page | Static + island hydration |
| **SvelteKit** | `svelte.config.js`, `src/routes/**/+page.svelte` | `<svelte:head>` per page | SSR / SSG |
| **Plain HTML / Eleventy / Hugo** | No JS framework | Per-template HTML | Static |
| **Laravel / PHP** | `artisan`, `resources/views/` | Blade templates, `<head>` | Server-rendered |
| **WordPress** | `wp-config.php`, `functions.php` | `wp_head()`, plugins | Dynamic |

## Step 2+: Module deep-dives

Each module's reference file follows the same structure:

1. **Why it matters** — ranking/UX impact
2. **What to check** — concrete checks with severity (CRITICAL / HIGH / MEDIUM / LOW)
3. **How to fix** — patterns, code snippets, framework-specific guidance
4. **Common bugs** — patterns the auditor has seen go wrong
5. **Verify** — commands or browser steps to confirm the fix lands

Open the reference for the module you're working on, not the whole skill.

## Scripts

| Script | Purpose | Output |
|---|---|---|
| `scripts/link_health_check.py` | Crawl + parallel HEAD-check every link found on the site | `link_health_report.md` |

Run the script with `python scripts/link_health_check.py <URL>`.

## Final report (always write at the end)

Every audit closes with a markdown report at the project root: `webseiten_audit_report_YYYY-MM-DD.md`.

### 1. Before / After table

| Item | Before | After | Severity |
|---|---|---|---|
| Performance Mobile (PSI) | 71 | 88 | 🟠 → ✅ |
| LCP Mobile | 5.1 s | 2.3 s | 🔴 → ✅ |
| Accessibility (Lighthouse) | 84 | 93 | 🟡 → ✅ |

Severity: 🔴 CRITICAL / 🟠 HIGH / 🟡 MEDIUM / 🟢 LOW / ✅ Fixed

### 2. Overall rating

| Module | Score | Rationale (1 line) |
|---|---|---|
| SEO Meta | 95 | All required tags present; canonical absolute. |
| Crawlability | 100 | Real 404, 308 redirects, sitemap submitted. |
| **Total (mean of scored)** | **87** | Summary sentence. |

Score scale: 90–100 Good / 70–89 Needs improvement / 0–69 Poor.

### 3. Open items / handover

- **Code-level next iteration**: tickets the developer can pick up
- **Content-level**: E-E-A-T, images, copy
- **Hosting / DNS / GSC**: actions the user must do outside the codebase
- **Watch-list**: items where the only fix is patience (Google re-crawl takes 2–8 weeks)

## What this skill does NOT cover

- Backlinks / off-site SEO (link-building, disavow)
- Keyword research / content strategy
- Google Business Profile management
- Paid search / AdWords
- A/B testing / conversion-rate optimization

## NAP consistency (cross-module)

Name, Address, Phone, Email must be byte-identical across site footer, JSON-LD, and directory listings.

```bash
# Find NAP references in codebase
rg -n "phone|email|adress|strasse|straße" --type-add 'web:*.{html,tsx,jsx,vue,php,blade.php}' -t web
```
