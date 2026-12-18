# project-template

Copier template that scaffolds and updates new projects.

## Use

```sh
pipx install copier
copier copy gh:miquelarranz/project-template my-project
```

It asks for `type` (`web-app` or `monorepo`), `name` (lowercase letters, digits and dashes; anything else is refused), `description`, `app`, `domain` and `cheap_fly`. Answers are saved in `.copier-answers.yml`.

Update an existing project later (it must be a git repo with a clean tree):

```sh
copier update
```

Copying into an existing non-empty directory asks before overwriting each differing file; nothing is overwritten silently.

## Managed vs once-only files

| Kind | Files | On `copier update` |
|---|---|---|
| Managed (tooling) | `biome.json`, `.gitleaks.toml`, `.nvmrc`, `.gitignore`, `.github/workflows/secret-scan.yml` | Re-applied; local edits are merged, conflicts shown inline |
| Once-only | `README.md`, `CLAUDE.md`, `docs/` (index, architecture, local-development, deploy, decisions with ADR 0001) | Written on first copy, never overwritten (`_skip_if_exists`) |

## Layout

- `copier.yml`: questions and settings. Only `*.jinja` files are rendered (`_templates_suffix`), so GitHub `${{ }}` in workflows is left alone.
- `common/`: the layer every project gets (`_subdirectory`).
- `scripts/test-template.sh`: behaviour tests (copy, name validation, update, existing directory).
- `scripts/check-variant.sh <type>`: generates a variant and runs its lint, typecheck, test and build.
- `.github/workflows/ci.yml`: runs both scripts; fails if any generated variant fails.

Later tickets add the type layers and optional modules.

## Develop

```sh
pipx install copier
scripts/test-template.sh
scripts/check-variant.sh web-app
```
