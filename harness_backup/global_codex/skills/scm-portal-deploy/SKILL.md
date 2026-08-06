---
name: scm-portal-deploy
description: Use when deploying or updating the AX-SCM / SCM Portal Streamlit app from the local workspace to GitHub and Streamlit Community Cloud, including pre-push validation, GitHub commit/push, CI checks, deployment URL verification, and avoiding known path/authentication pitfalls.
---

# SCM Portal Deploy

Use this skill for `/Users/greeme/Codex/SCM Portal`, GitHub repo `greeme99/AX-SCM`, and the Streamlit app entrypoint `scm-portal/app.py`.

## Deploy Contract

- GitHub repository: `greeme99/AX-SCM`
- Main branch: `main`
- Streamlit entrypoint: `scm-portal/app.py`
- Python version for cloud: `3.12`
- Preferred Streamlit Cloud URL: `https://ax-scm.streamlit.app`
- Root deployment config: `.streamlit/config.toml`
- Dependency file: `scm-portal/requirements.txt`

## Pre-Commit Checks

Run from the repository root unless noted:

```bash
cd "/Users/greeme/Codex/SCM Portal"
(cd scm-portal && .venv/bin/python -m unittest discover -s tests -v)
python -m compileall scm-portal/app.py scm-portal/pages scm-portal/src scm-portal/tests
```

Do not compile all of `scm-portal/`; that walks `.venv` and wastes time.

For a local Streamlit smoke check:

```bash
scm-portal/.venv/bin/streamlit run scm-portal/app.py --server.headless true --server.port 8503
curl -fsS http://localhost:8503/_stcore/health
```

If port binding fails with `Operation not permitted`, rerun the Streamlit command with escalated permissions. A healthy app returns `ok`.

## Commit And Push

1. Inspect changes:

```bash
git status --short
git diff --stat
```

2. Stage only intentional project files. Keep runtime state out of git:

```bash
git add <files>
```

Ignored runtime files include:

- `scm-portal/.streamlit/supply_exception_status.json`
- `scm-portal/.streamlit/supply_exception_history.json`
- `scm-portal/.streamlit/mps_adjustment_history.json`

3. Commit:

```bash
git commit -m "<clear deployment or feature message>"
```

4. Push:

```bash
git push
```

If push fails with `could not read Username for 'https://github.com'`, the local terminal lacks GitHub credential access. Ask the user to run `git push` in their authenticated terminal; do not ask them to paste tokens into chat.

If SSH fails with `Permission denied (publickey)`, the machine's SSH key is not connected to the GitHub account. Prefer the user's authenticated HTTPS terminal unless they explicitly want SSH setup.

## Streamlit Cloud Deploy

For first deploy or redeploy, use Streamlit Community Cloud with:

- Repository: `greeme99/AX-SCM`
- Branch: `main`
- Main file path: `scm-portal/app.py`
- Python version: `3.12`
- Optional app URL: `ax-scm`

After deployment, verify:

```bash
curl -fsS https://ax-scm.streamlit.app/_stcore/health
```

If the custom subdomain is unavailable, Streamlit assigns a repository/path-based URL. Record that URL in the final response and, if useful, in `DEPLOYMENT.md`.

## Known Pitfalls

- Streamlit Community Cloud runs from the repository root, so root-level `.streamlit/config.toml` is needed for shared config.
- Tests must run from `scm-portal`; running `python -m unittest discover -s scm-portal/tests` from repo root breaks `src` imports and page smoke relative paths.
- App execution should be checked from repo root with `streamlit run scm-portal/app.py` because that matches Community Cloud.
- GitHub connector write APIs may return `403 Resource not accessible by integration`; fall back to authenticated local `git push`.
- Keep `.venv`, caches, and runtime JSON state out of commits.

## Final Response Checklist

Report:

- Commit hash and message.
- Tests and smoke checks performed.
- Push status.
- Streamlit URL and health result.
- Any manual step the user had to do because of local GitHub authentication.
