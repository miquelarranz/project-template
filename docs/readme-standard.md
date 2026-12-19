# README standard

Every repo built from the template has the same short README, and CI fails when it drifts. The example to copy is [week/README.md](https://github.com/miquelarranz/week/blob/main/README.md).

Sections, in this order:

1. **Title** (`# Name`) with a one-line description and at least one screenshot (`![alt](path)`), before the first `##`.
2. **Features**: a short bullet list.
3. **Quick start**: prerequisites and the commands to run it.
4. **Documentation**: a link to `docs/README.md` and what it covers.
5. **Decisions**: a link to `docs/decisions` and the main ADRs.
6. **Template**: that the repo follows project-template, and that `README.md`, `CLAUDE.md` and `docs/` are the repo's own.

Keep sections short and link into `docs/` for detail. There is **no top-level `## Layout`**: put the repo layout in a `docs/` page (for example `docs/layout.md`) and link it from Documentation.

## The check

`scripts/check-readme.mjs` (a managed file, refreshed by `copier update`) fails when a required heading is missing or out of order, when there is no screenshot before the first section, or when a `## Layout` exists. Headings inside code fences are ignored. Run it with `node scripts/check-readme.mjs [README.md]`.

It runs in the CI of every generated project, and the template's own CI generates every variant and runs it on each. `scripts/test-template.sh` also checks that it rejects a missing heading, a wrong order and a Layout section.

The README itself is once-only: copier writes it on the first copy and never overwrites it.
