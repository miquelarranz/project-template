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
# 6. i18n module: only when asked, with the given languages and default
[ ! -e w-true/src/i18n ] || fail "i18n files without i18n"
[ ! -e "w-true/src/pages/[lang]" ] || fail "[lang] routes without i18n"
[ ! -e w-true/src/pages/index.astro ] || fail "root redirect without i18n"
copier copy "${D[@]}" --data type=web-app --data i18n=true --data languages=en,ca --data default_language=ca "$tmp/tpl" w-i18n >/dev/null
grep -q 'defaultLocale: Locale = "ca"' w-i18n/src/i18n/i18n.ts || fail "default language"
grep -q 'locales = \["en", "ca"\]' w-i18n/src/i18n/i18n.ts || fail "language list"
[ -f "w-i18n/src/pages/[lang]/index.astro" ] && [ -f w-i18n/src/pages/index.astro ] && [ -f w-i18n/src/i18n/i18n.test.ts ] || fail "i18n files missing"
! copier copy "${D[@]}" --data type=web-app --data i18n=true --data languages=en,es --data default_language=fr "$tmp/tpl" bad-i18n >/dev/null 2>&1 || fail "default outside languages accepted"
copier copy "${D[@]}" --data type=monorepo --data i18n=true "$tmp/tpl" mono-i18n >/dev/null
[ ! -e mono-i18n/src ] || fail "monorepo got i18n files"

# 7. backups module: off by default, on adds scripts/workflow/docs, update toggles them
BK=(scripts/backup-db.sh scripts/restore-db.sh scripts/backup-age-recipients.txt .github/workflows/backup.yml docs/backups.md)
copier copy "${D[@]}" --data type=web-app "$tmp/tpl" bk-no >/dev/null
for f in "${BK[@]}"; do [ ! -e "bk-no/$f" ] || fail "backups=no generated $f"; done
grep -q "only copy" bk-no/docs/deploy.md || fail "deploy.md must say Fly backups are the only copy"
grep -q "only copy" bk-no/docs/decisions/0002-database-backups.md || fail "ADR must say Fly backups are the only copy"
copier copy "${D[@]}" --data type=web-app --data backups=true "$tmp/tpl" bk-yes >/dev/null
for f in "${BK[@]}"; do [ -e "bk-yes/$f" ] || fail "backups=yes missing $f"; done
[ -x bk-yes/scripts/backup-db.sh ] && [ -x bk-yes/scripts/restore-db.sh ] || fail "scripts not executable"
grep -q 'secrets.BACKUP_S3_BUCKET' bk-yes/.github/workflows/backup.yml || fail "workflow secrets syntax lost"
! grep -rIEn 'AGE-SECRET-KEY|BEGIN [A-Z ]*PRIVATE KEY' bk-yes --exclude-dir=.git || fail "private key in output"
! grep -q 'only copy' bk-yes/docs/deploy.md || fail "yes: deploy.md still says only copy"
bash -n bk-yes/scripts/backup-db.sh
# update toggles files (managed files only; once-only docs are the project's)
(cd bk-no && git init -q -b main && git config user.email t@t && git config user.name t && git add -A && git commit -qm init)
(cd bk-no && copier update "${D[@]}" --vcs-ref=HEAD --data backups=true >/dev/null 2>"$tmp/err" || { cat "$tmp/err" >&2; exit 1; })
for f in scripts/backup-db.sh scripts/restore-db.sh .github/workflows/backup.yml; do [ -e "bk-no/$f" ] || fail "update to yes did not add $f"; done
(cd bk-no && git add -A && git commit -qm yes && copier update "${D[@]}" --vcs-ref=HEAD --data backups=false >/dev/null 2>"$tmp/err" || { cat "$tmp/err" >&2; exit 1; })
for f in scripts/backup-db.sh scripts/restore-db.sh .github/workflows/backup.yml; do [ ! -e "bk-no/$f" ] || fail "update to no did not remove $f"; done
copier copy "${D[@]}" --data type=monorepo --data backups=true "$tmp/tpl" bk-mono >/dev/null
for f in "${BK[@]}"; do [ -e "bk-mono/$f" ] || fail "monorepo backups=yes missing $f"; done
grep -q "backups.md" bk-mono/docs/deploy.md || fail "monorepo deploy.md must mention backups"

# 8. hosting: none removes everything Fly, hosting: fly keeps it
for t in web-app monorepo; do
  copier copy "${D[@]}" --data type=$t --data hosting=none "$tmp/tpl" "n-$t" >/dev/null
  [ ! -e "n-$t/fly.toml" ] || fail "$t hosting=none: fly.toml present"
  ! grep -rIniE 'fly|deploy:' "n-$t" --exclude-dir=.git --exclude=pnpm-lock.yaml --exclude=.copier-answers.yml | grep -v 'docs/deploy.md' || fail "$t hosting=none: Fly mention"
  grep -q 'not deployed' "n-$t/docs/deploy.md" || fail "$t hosting=none: deploy.md"
  ! grep -q 'deploy' "n-$t/.github/workflows/ci.yml" || fail "$t hosting=none: deploy job"
done
[ -f mono/fly.toml ] && [ -f w-true/fly.toml ] || fail "hosting=fly lost fly.toml"
grep -q 'fly-access-token' w-true/.gitleaks.toml || fail "fly gitleaks rule lost"
echo "all template tests passed"
