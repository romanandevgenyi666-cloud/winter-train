#!/usr/bin/env bash
# Тело релиза GitHub: раздел версии из CHANGELOG.md + весь TESTING.md.
#   scripts/release-notes.sh <версия>  > notes.md
# Раздел версии — от строки "## <версия>" (можно "## [<версия>]", после версии —
# что угодно, напр. " — 2026-12-10") до следующего "## ". Нет раздела или
# TESTING.md — код 1 и понятная ошибка (в GitHub Actions — ::error::).
# Используют release.yml и `gh release edit <тег> --notes-file`.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${1:?укажите версию, напр. 0.1.2}"
fail() {
    if [[ -n "${GITHUB_ACTIONS:-}" ]]; then echo "::error::$*" >&2; else echo "[x] $*" >&2; fi
    exit 1
}
[[ -f "$ROOT/CHANGELOG.md" ]] || fail "нет CHANGELOG.md"
[[ -f "$ROOT/TESTING.md" ]] || fail "нет TESTING.md"
SECTION="$(tr -d '\r' < "$ROOT/CHANGELOG.md" | awk -v v="$VERSION" '
    /^## / { if (f) exit; h = $2; gsub(/[][]/, "", h); f = (h == v) }
    f')"
[[ -n "$SECTION" ]] || fail "в CHANGELOG.md нет раздела «## $VERSION» — допишите, что изменилось в этой версии, и перевыпустите тег"
[[ -n "$(sed -n '2,$p' <<< "$SECTION" | tr -d '[:space:]')" ]] || fail "раздел «## $VERSION» в CHANGELOG.md пустой"
printf '%s\n\n---\n\n' "$SECTION"
tr -d '\r' < "$ROOT/TESTING.md"
