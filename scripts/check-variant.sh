#!/usr/bin/env bash
# Generate one variant of the template and run the generated project's checks.
# Usage: scripts/check-variant.sh <type>
set -euo pipefail
type="${1:?usage: check-variant.sh <web-app|web-app-i18n|web-app-tailwind|monorepo|monorepo-example|monorepo-mcp>}"
data=(--data type="$type")
if [ "$type" = monorepo-mcp ]; then data=(--data type=monorepo --data example_app=true --data mcp=true); fi
if [ "$type" = monorepo-example ]; then data=(--data type=monorepo --data example_app=true --data postgres_version=16); fi
if [ "$type" = web-app-tailwind ]; then data=(--data type=web-app --data tailwind=true --data postgres_version=17); fi
if [ "$type" = web-app-i18n ]; then data=(--data type=web-app --data i18n=true --data languages=en,es); fi
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mktemp -d)/demo-app"
trap 'rm -rf "$(dirname "$out")"' EXIT

copier copy --defaults --trust --vcs-ref=HEAD \
  "${data[@]}" --data name=demo-app --data description="A demo." \
  "$root" "$out"

if grep -rIn -e '{{' -e '{%' "$out" --exclude-dir=.git --exclude-dir=.github --exclude='.copier-answers.yml'; then
  echo "leftover template syntax in generated project" >&2
  exit 1
fi
if grep -rIn '{{' "$out/.github" | grep -v '\${{'; then
  echo "leftover template syntax in generated workflows" >&2
  exit 1
fi

cd "$out"
node scripts/check-readme.mjs
if [ "$type" = web-app-tailwind ]; then
  # Tailwind directives must pass the generated biome config.
  printf '@import "tailwindcss";\n\n@theme {\n  --color-brand: #123456;\n}\n\n.btn {\n  @apply px-2 py-1;\n}\n' > src/styles.css
fi
git init -q && git add -A
run() { if [ -f package.json ] && node -e "process.exit(require('./package.json').scripts?.['$1']?0:1)"; then pnpm run "$1"; else echo "skip $1 (no script)"; fi; }
npx --yes @biomejs/biome@2 check --no-errors-on-unmatched .
if [ -f package.json ]; then
  # A fresh project has no lockfile yet; once it has one, the install must match it.
  if [ -f pnpm-lock.yaml ]; then pnpm install --frozen-lockfile; else pnpm install; fi
fi
for s in lint typecheck test build; do run "$s"; done
echo "variant $type OK"
