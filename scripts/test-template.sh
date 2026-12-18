#!/usr/bin/env bash
# Behaviour tests for the template itself (copy, update, validation, conflicts).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
cd "$tmp"

# Work on a throwaway git copy so we can tag versions for `copier update`.
cp -r "$root" tpl && cd tpl && rm -rf .git && git init -q -b main \
  && git config user.email t@t && git config user.name t && git add -A && git commit -qm v1 && git tag v1.0.0
cd "$tmp"
D=(--defaults --trust --data name=demo --data description=Demo)

# 1. copy, no leftover syntax
copier copy "${D[@]}" "$tmp/tpl" proj >/dev/null
! grep -rIn -e '{%' -e '{{ ' proj --exclude-dir=.git --exclude-dir=.github || fail "leftover syntax"
grep -q 'name: Secret scan' proj/.github/workflows/secret-scan.yml || fail "workflow missing"

# 1b. the monorepo layer only appears for type=monorepo
[ ! -e proj/apps ] || fail "monorepo layer in a web-app project"
copier copy "${D[@]}" --data type=monorepo "$tmp/tpl" mono >/dev/null
for f in apps/api/src/app.ts packages/shared/src/index.ts packages/core/src/index.ts pnpm-workspace.yaml turbo.json Dockerfile fly.toml .github/workflows/ci.yml; do
  [ -f "mono/$f" ] || fail "monorepo layer missing $f"
done
grep -q '"name": "@demo/api"' mono/apps/api/package.json || fail "package scope not rendered"

# 1c. the mcp module: present with mcp=true, no trace with mcp=false, never asked for web-app
[ ! -e mono/packages/mcp ] || fail "mcp package without mcp=true"
! grep -rIil mcp mono proj --exclude-dir=.git --exclude=.copier-answers.yml --exclude=pnpm-lock.yaml || fail "mcp reference with mcp=false"
copier copy "${D[@]}" --data type=monorepo --data mcp=true "$tmp/tpl" monomcp >/dev/null
for f in packages/mcp/package.json packages/mcp/src/tools.ts packages/mcp/src/app.test.ts; do
  [ -f "monomcp/$f" ] || fail "mcp module missing $f"
done
grep -q '"name": "@demo/mcp"' monomcp/packages/mcp/package.json || fail "mcp scope not rendered"
grep -q 'packages/mcp' monomcp/docs/architecture.md || fail "mcp docs missing"

# 2. invalid names refused with a message
for bad in "Bad_Name" "-x" "a--b" "UPPER" "a b"; do
  out="$(copier copy "${D[@]/name=demo/name=$bad}" "$tmp/tpl" "bad" 2>&1 || true)"
  echo "$out" | grep -q 'lowercase letters, digits and dashes' || fail "name '$bad' not refused: $out"
  [ ! -e bad ] || fail "dir created for '$bad'"
done

# 3. update: managed re-applied, once-only kept
cd proj && git init -q -b main && git config user.email t@t && git config user.name t && git add -A && git commit -qm init
echo "mine" > README.md; echo "# edited managed" >> biome.json
git add -A && git commit -qm edit; cd ..
(cd tpl && sed -i 's/"indentWidth": 2/"indentWidth": 4/' common/biome.json && echo "new" >> common/README.md.jinja \
  && git add -A && git commit -qm v2 && git tag v2.0.0)
(cd proj && copier update "${D[@]}" >/dev/null 2>"$tmp/err" || { cat "$tmp/err" >&2; exit 1; })
grep -q '"indentWidth": 4' proj/biome.json || fail "managed file not updated"
[ "$(cat proj/README.md)" = "mine" ] || fail "once-only README overwritten"

# 4. existing non-empty dir: files not overwritten without --overwrite
mkdir exist && echo keep > exist/README.md && echo keep > exist/biome.json
copier copy --defaults --trust --data name=demo --data description=Demo "$tmp/tpl" exist >/dev/null 2>&1 || true
[ "$(cat exist/README.md)" = keep ] || fail "README overwritten silently"
[ "$(cat exist/biome.json)" = keep ] || fail "biome.json overwritten silently"
# 5. web-app layer: cheap_fly mapping, monorepo gets no web files, deploy only after check on main
for pair in "true:stop:0" "false:off:1"; do
  IFS=: read -r cheap stop min <<<"$pair"
  copier copy "${D[@]}" --data type=web-app --data cheap_fly=$cheap "$tmp/tpl" "w-$cheap" >/dev/null
  grep -q "auto_stop_machines = \"$stop\"" "w-$cheap/fly.toml" || fail "cheap_fly=$cheap: auto_stop_machines"
  grep -q "min_machines_running = $min" "w-$cheap/fly.toml" || fail "cheap_fly=$cheap: min_machines_running"
done
grep -q 'needs: check' w-true/.github/workflows/ci.yml || fail "deploy must need check"
grep -q "github.ref == 'refs/heads/main'" w-true/.github/workflows/ci.yml || fail "deploy must be main only"
grep -q 'node:26-slim' w-true/Dockerfile || fail "Dockerfile base image"
[ -f w-true/pnpm-lock.yaml ] || fail "lockfile missing"
for f in src drizzle astro.config.mjs docker-compose.yml; do
  [ ! -e "mono/$f" ] || fail "monorepo got web-app file $f"
done
[ ! -e w-true/apps ] || fail "web-app got monorepo files"
echo "all template tests passed"
