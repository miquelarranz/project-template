# project-template

Copier template that scaffolds and updates new projects.

## Use

```sh
pipx install copier
copier copy gh:miquelarranz/project-template my-project
```

It asks for `type` (`web-app` or `monorepo`), `example_app` and `mcp` (monorepo only), `name` (lowercase letters, digits and dashes; anything else is refused), `description`, `hosting` (`fly` or `none`) and, for `fly`, `app`, `domain`, `cheap_fly` and `backups`. With `hosting: none` there is no `fly.toml`, no deploy job and no Fly mention. Everyone also gets `postgres_version` (default 16 for `web-app`, 17 for `monorepo`), `tailwind` (default no: adds `css.parser.tailwindDirectives` to `biome.json`), `template_adrs` (default yes) and `adr_start` (default 1). Answers are saved in `.copier-answers.yml`.

Update an existing project later (it must be a git repo with a clean tree):

```sh
copier update
```

Copying into an existing non-empty directory asks before overwriting each differing file; nothing is overwritten silently.

## Adopting an existing repo

- `example_app` (monorepo only, default **no**) controls the sample notes feature: API handlers, service and store, the `notes` migration, the shared note schemas and the web proxy for `/notes`. With no, none of it is generated and `copier update` never adds it. `apps/api/drizzle/` is once-only, so the repo's own migrations are never rewritten. `mcp` needs `example_app: true`, because its example tool lists notes.
- `adr_start` numbers the template's ADRs (start from project-template, then database backups). If the repo already has ADRs up to 0005, answer `6`. `template_adrs: false` skips them; references in `docs/deploy.md` and `docs/backups.md` follow.
- `postgres_version` and `tailwind` let a repo keep its own Postgres image and Tailwind-aware `biome.json` instead of diverging from the template.

## Managed vs once-only files

| Kind | Files | On `copier update` |
|---|---|---|
| Managed (tooling) | `biome.json`, `scripts/check-readme.mjs`, `.gitleaks.toml`, `.nvmrc`, `.gitignore`, `.github/workflows/secret-scan.yml` | Re-applied; local edits are merged, conflicts shown inline |
| Once-only | `README.md`, `CLAUDE.md`, `docs/` (index, architecture, local-development, deploy, decisions with the template's ADRs); `apps/api/drizzle/` | Written on first copy, never overwritten (`_skip_if_exists`) |

## README standard

Generated READMEs follow a fixed section order, checked by `scripts/check-readme.mjs` in each project's CI. See [docs/readme-standard.md](docs/readme-standard.md).

## Layout

- `copier.yml`: questions and settings. Only `*.jinja` files are rendered (`_templates_suffix`), so GitHub `${{ }}` in workflows is left alone.
- `common/`: the layer every project gets (`_subdirectory`).
- `scripts/test-template.sh`: behaviour tests (copy, name validation, update, existing directory).
- `scripts/check-variant.sh <type>`: generates a variant, checks its README and runs its lint, typecheck, test and build.
- `.github/workflows/ci.yml`: runs both scripts; fails if any generated variant fails.

- `common/{% if type == 'web-app' %}.{% endif %}/`: the `web-app` layer (Astro SSR, Postgres, Fly), same mechanism.
- `common/{% if type == 'monorepo' %}.{% endif %}/`: the `monorepo` layer. Copier skips a path whose name renders empty, so this folder only exists for `type: monorepo`; when it renders to `.` its contents land at the project root.

## Monorepo layer

A pnpm and Turbo workspace: `apps/api` (Hono, Drizzle on Postgres; handlers → services → store), `apps/web` (React and Vite; `pnpm dev` runs it with the API and proxies `/health` and `/notes`; the Docker image builds it and the API serves it), `packages/shared` (Zod schemas shared with clients), `packages/core` (pure logic). Root scripts: `lint`, `typecheck`, `test`, `build`, `dev`. One workspace: `pnpm --filter @<name>/api test`. It also brings a `Dockerfile`, `fly.toml` (the migrations run as the Fly `release_command`; a failing one aborts the deploy and the old version keeps serving) and a CI workflow with a Postgres service.

A new project has no `pnpm-lock.yaml`: run `pnpm install` and commit it (the Dockerfile and CI install with `--frozen-lockfile`). The Postgres test in `apps/api` runs only when `DATABASE_URL` is set.

Optional module: `mcp` (asked only for `monorepo`, default off) adds `packages/mcp`, an MCP server over the API: `POST /mcp` lists one example tool, `list_notes`. Auth is not included; `docs/architecture.md` says how to add it. Needs `example_app: true`. Check it with `scripts/check-variant.sh monorepo-mcp`.

## Web-app layer

Astro SSR with Postgres (plain SQL migrations in `drizzle/`), a `Dockerfile` on `node:26-slim`, `fly.toml` and a CI workflow where `deploy` needs `check` and runs only on pushes to `main`. `cheap_fly` sets `auto_stop_machines` (`stop` or `off`) and `min_machines_running` (`0` or `1`). `pnpm-lock.yaml` is a template file: regenerate it in a generated project when dependencies change.

## Optional modules

- `i18n` (web-app only, asks `languages` and `default_language`): `src/i18n`, `src/pages/[lang]/` and a `/` redirect to the default language. An unknown prefix returns 404. With `i18n: false` none of these files exist.

- `backups` (default no) adds encrypted off-Fly backups: `scripts/backup-db.sh`, `scripts/restore-db.sh`, `scripts/backup-age-recipients.txt` (once-only: you paste your age public key), `.github/workflows/backup.yml` and `docs/backups.md`. ADR 0002 and `docs/deploy.md` say which applies; with no, Fly's backups are the only copy. Docs are once-only, so after changing the answer with `copier update`, the scripts and workflow appear or disappear but you edit the docs yourself.

Later tickets add more optional modules.

## Develop

```sh
pipx install copier
scripts/test-template.sh
scripts/check-variant.sh web-app
```
