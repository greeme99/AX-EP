---
name: github-pages-deploy
description: End-to-end GitHub deployment workflow for web projects, especially Next.js or static frontends hosted on GitHub Pages. Use when the user asks to check a project, commit/push to GitHub, configure GitHub Pages with GitHub Actions, rerun failed deploy jobs, verify the live URL, or create a repeatable deploy flow for repositories such as owner/repo.
---

# GitHub Pages Deploy

## Overview

Use this skill to take a local web project from workspace state to a verified GitHub Pages URL without skipping safety checks. It codifies a reusable deployment path: inspect, validate, commit, push, configure Pages to use GitHub Actions, monitor Actions, and verify the public site.

## Required Stance

- Treat deployment as a production side effect. Be explicit about commits, pushes, workflow reruns, Pages source changes, and public URLs.
- Do not commit secrets, `.env`, build outputs, caches, `node_modules`, local agent state, or OS files.
- Preserve user work. Never reset or discard unrelated changes.
- Prefer repo-native scripts and package managers.
- If GitHub UI configuration is required, use the browser skill and ask the user to sign in if Settings shows 404 or access is blocked.

## Workflow

### 1. Identify The Project Contract

Run from the intended repository root:

```bash
pwd
git status --short --branch
git remote -v
rg --files -g 'package.json' -g 'pnpm-workspace.yaml' -g 'next.config.*' -g 'vite.config.*' -g '.github/**' -g '.gitignore' -g 'README*'
```

If the directory is not a Git repo:

1. Confirm the user supplied the target GitHub repository or infer it from the request.
2. Check whether the remote exists with `git ls-remote https://github.com/<owner>/<repo>.git`.
3. Initialize `main` only if the target remote is empty or the user explicitly wants a new initial commit.

### 2. Add Basic Git Hygiene

Before staging, ensure ignored files cover common local and generated paths:

```gitignore
node_modules/
.pnpm-store/
.next/
out/
dist/
build/
coverage/
.turbo/
.env
.env.*
!.env.example
.vercel/
*.log
*.tsbuildinfo
.DS_Store
.agents/
.codex/
~$*
```

Check the staged set for accidental files:

```bash
git status --short --ignored
git diff --cached --name-only | rg '(^|/)node_modules/|(^|/)\\.next/|(^|/)out/|(^|/)dist/|^\\.env$|\\.DS_Store|~\\$'
```

The second command should return no matches.

### 3. Validate Before Commit

Use project scripts. For pnpm monorepos, useful checks are:

```bash
CI=true pnpm run build
CI=true pnpm --filter web build
CI=true pnpm --filter api test
CI=true pnpm --filter api build
CI=true pnpm --filter db generate
```

If pnpm v11 blocks lifecycle scripts:

```bash
pnpm approve-builds --all
```

Then commit the resulting `pnpm-workspace.yaml` approval state if appropriate.

For Prisma monorepos, prefer default Prisma Client output. If generated enums are missing from `@prisma/client`, check for a custom `generator client output = ...` path and remove it unless the repo has a deliberate reason.

### 4. Configure Next.js For GitHub Pages

For a Next.js app under a repo path such as `https://<owner>.github.io/<repo>/`, set static export and repo base path:

```ts
import type { NextConfig } from "next";

const isGithubPages = process.env.GITHUB_ACTIONS === "true";

const nextConfig: NextConfig = {
  output: "export",
  images: {
    unoptimized: true,
  },
  ...(isGithubPages
    ? {
        basePath: "/<repo>",
        assetPrefix: "/<repo>/",
      }
    : {}),
};

export default nextConfig;
```

Avoid `next/font/google` for static GitHub Pages builds if local or CI network access may fail. Use system fonts or bundled local fonts.

Verify with:

```bash
GITHUB_ACTIONS=true CI=true pnpm --filter web build
```

### 5. Add GitHub Pages Workflow

Create `.github/workflows/deploy-web.yml` for the frontend. Adjust package manager, node version, app path, and build command to match the repo.

```yaml
name: Deploy Web to GitHub Pages

on:
  push:
    branches:
      - main
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: pages
  cancel-in-progress: false

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Enable Corepack
        run: corepack enable

      - name: Setup Node
        uses: actions/setup-node@v4
        with:
          node-version: 22
          cache: pnpm

      - name: Install dependencies
        run: pnpm install --frozen-lockfile

      - name: Generate Prisma Client
        if: hashFiles('packages/db/prisma/schema.prisma') != ''
        run: pnpm --filter db generate

      - name: Build web
        run: pnpm --filter web build

      - name: Upload Pages artifact
        uses: actions/upload-pages-artifact@v3
        with:
          path: apps/web/out

  deploy:
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    runs-on: ubuntu-latest
    needs: build
    steps:
      - name: Deploy to GitHub Pages
        id: deployment
        uses: actions/deploy-pages@v4
```

If the project is not Next.js, replace the build command and artifact path with the framework's static output directory.

### 6. Commit And Push

Use focused commit messages:

```bash
git add <intentional files>
git diff --cached --stat
git commit -m "<message>"
git push -u origin main
```

If the repo was already tracking origin, `git push` is enough.

### 7. Enable GitHub Pages Source

If the deploy job fails with `Ensure GitHub Pages has been enabled`, open:

```text
https://github.com/<owner>/<repo>/settings/pages
```

In GitHub UI:

1. Go to `Build and deployment`.
2. Set `Source` to `GitHub Actions`.
3. Confirm the settings page shows that the source change was saved successfully.
4. Return to the failed workflow run.
5. Choose `Re-run jobs` then `Re-run failed jobs`.

If Settings shows 404, the browser session is not signed in or lacks repository admin permissions. Ask the user to sign in as the repository owner/admin.

### 8. Monitor And Verify

Use GitHub API when possible:

```bash
curl -fsS 'https://api.github.com/repos/<owner>/<repo>/actions/runs?per_page=3'
curl -fsS 'https://api.github.com/repos/<owner>/<repo>/actions/runs/<run_id>/jobs'
```

Successful Pages URL is usually:

```text
https://<owner>.github.io/<repo>/
```

Verify both source HTML and browser rendering:

```bash
curl -fsSL 'https://<owner>.github.io/<repo>/' | rg '<expected product text>|Create Next App|To get started'
```

If the deployed page still shows a starter screen, update the real app entry file, commonly `apps/web/src/app/page.tsx`, commit, push, and wait for the new workflow. Use a cache-busting query such as `?v=<commit>` for final browser verification.

In browser verification, check:

- Page title matches the product.
- Expected product text is visible.
- Broken image count is zero.
- The URL works without the cache-busting query.

## Final Report

Report concisely:

- Commit hash and message.
- Validation commands and results.
- Push target.
- Workflow run URL and conclusion.
- Live Pages URL.
- Any manual GitHub UI step the user completed.
