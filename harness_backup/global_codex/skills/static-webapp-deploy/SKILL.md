---
name: static-webapp-deploy
description: End-to-end deployment workflow for static web projects across common hosts such as GitHub Pages, Netlify, Vercel static export, and Cloudflare Pages. Use when the user asks to validate a frontend, pick a hosting target, commit and push changes, configure deployment, fix publish failures, and verify the live URL for a static site or exportable web app.
---

# Static Webapp Deploy

## Overview

Use this skill to take a static web project from local workspace state to a verified public deployment without skipping validation. Follow it for plain HTML/CSS/JS sites, exportable Next.js apps, Vite builds, Astro static sites, and similar frontend-only deployments.

## Required Stance

- Treat deployment as a production side effect. Be explicit about commits, pushes, host configuration, reruns, and public URLs.
- Do not commit secrets, `.env`, build outputs, caches, lockfile noise you did not intend, `node_modules`, or local state.
- Preserve user work. Never discard unrelated changes.
- Prefer the repo's own build scripts and existing deployment patterns over inventing a new path.
- If the user has not chosen a host and the choice changes URL shape, pricing, preview behavior, or ownership requirements, pause and surface the tradeoff briefly.

## Host Selection

Use the smallest suitable platform:

1. Use GitHub Pages when the site is static, repository-backed, and the user wants a free repo-native URL such as `owner.github.io/repo`.
2. Use Netlify or Cloudflare Pages when the site is static and the user wants easy dragless CI deployment, branch previews, redirects, headers, or better asset handling.
3. Use Vercel when the project is already a Vercel-style frontend or the repo already contains Vercel configuration.
4. Do not force a static-only host if the app depends on server routes, edge functions, authentication callbacks, or backend runtime code.

If the app is not actually static-exportable, stop and tell the user that a static deployment target is the wrong fit.

## Workflow

### 1. Inspect The Project Contract

Run from the repository root:

```bash
pwd
git status --short --branch
git remote -v
rg --files -g 'package.json' -g 'pnpm-workspace.yaml' -g 'next.config.*' -g 'vite.config.*' -g 'astro.config.*' -g 'vercel.json' -g 'netlify.toml' -g 'wrangler.toml' -g '.github/**' -g '.gitignore' -g 'README*'
```

Determine:

- framework
- package manager
- build command
- output directory
- existing deployment config
- whether the site is truly static

If the folder is not a Git repository, infer or confirm the target repository before initializing anything.

### 2. Add Git Hygiene Before Staging

Ensure common local and generated paths are ignored:

```gitignore
node_modules/
.pnpm-store/
.next/
out/
dist/
build/
coverage/
.turbo/
.vercel/
.netlify/
.wrangler/
.env
.env.*
!.env.example
*.log
*.tsbuildinfo
.DS_Store
.agents/
.codex/
~$*
```

Check staged content before commit:

```bash
git status --short --ignored
git diff --cached --name-only | rg '(^|/)node_modules/|(^|/)\\.next/|(^|/)out/|(^|/)dist/|(^|/)build/|^\\.env$|\\.DS_Store|~\\$'
```

The second command should return no matches.

### 3. Validate Locally Before Deploying

Use repo-native scripts first. Common examples:

```bash
CI=true pnpm run build
CI=true npm run build
CI=true yarn build
```

Framework-specific expectations:

- plain static site: output may already be repo-root HTML files
- Vite: expect `dist/`
- Astro static: expect `dist/`
- Next.js static export: expect `output: "export"` and exported `out/`

For Next.js static deployments:

```ts
import type { NextConfig } from "next";

const isStaticDeploy = process.env.GITHUB_ACTIONS === "true";

const nextConfig: NextConfig = {
  output: "export",
  images: {
    unoptimized: true,
  },
  ...(isStaticDeploy
    ? {
        basePath: "/<repo>",
        assetPrefix: "/<repo>/",
      }
    : {}),
};

export default nextConfig;
```

Avoid remote font fetching in static export builds when it can break CI. Prefer system fonts or bundled local fonts.

Verify with the host-specific environment when needed, for example:

```bash
GITHUB_ACTIONS=true CI=true pnpm --filter web build
```

### 4. Create Or Update Host Configuration

#### GitHub Pages

Add a workflow such as `.github/workflows/deploy-web.yml` and upload the static output directory as the Pages artifact.

Use GitHub Pages when:

- repo-backed URL is acceptable
- static export is clean
- no server runtime is needed

#### Netlify

Prefer `netlify.toml` when absent:

```toml
[build]
command = "pnpm build"
publish = "dist"
```

Adjust `publish` to `out`, `dist`, or another framework output directory.

#### Cloudflare Pages

Prefer `wrangler.toml` or project settings that point to the static output directory.

#### Vercel

Use existing project config if present. If the app is a static export, confirm the build still produces the expected output and does not rely on server features.

### 5. Commit And Push

Use focused commit messages:

```bash
git add <intentional files>
git diff --cached --stat
git commit -m "<message>"
git push -u origin main
```

If the branch already tracks origin, `git push` is enough.

### 6. Handle Platform Activation

For GitHub Pages:

1. Open `https://github.com/<owner>/<repo>/settings/pages`.
2. Under `Build and deployment`, set `Source` to `GitHub Actions` if needed.
3. If the first deploy run failed before Pages was enabled, rerun the failed jobs from the workflow page.

For other platforms:

- confirm the site is connected to the correct repository or branch
- confirm the publish directory matches the local build output
- confirm build command and environment settings are aligned with the local passing build

If the settings page returns 404 or access is blocked, ask the user to sign in with sufficient repository or platform permissions.

### 7. Monitor And Verify

Use the platform's strongest available signal:

- GitHub Pages: Actions run status and public URL
- Netlify: deploy status and assigned site URL
- Cloudflare Pages: deployment status and production URL
- Vercel: deployment status and assigned domain

For GitHub Pages, useful checks are:

```bash
curl -fsS 'https://api.github.com/repos/<owner>/<repo>/actions/runs?per_page=3'
curl -fsS 'https://api.github.com/repos/<owner>/<repo>/actions/runs/<run_id>/jobs'
curl -fsSL 'https://<owner>.github.io/<repo>/'
```

For any host, verify:

- page title matches the product
- expected product text is visible
- starter-template text is gone
- broken image count is zero
- the canonical URL works without a cache-busting query

If the deployment shows an old starter page, fix the real app entrypoint, rebuild, push again, and verify with a temporary cache-busting query such as `?v=<commit>`.

## Final Report

Report concisely:

- selected host and why
- commit hash and message
- validation commands and results
- push target
- deployment run or job URL and conclusion
- live production URL
- any manual sign-in or settings step the user completed
