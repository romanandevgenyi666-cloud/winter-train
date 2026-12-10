#!/usr/bin/env bash
# Pre-launch команда инстанса Prism "Winter Train (dev)".
# Синхронизирует моды инстанса с рабочей копией сборки (локальный pack.toml,
# без packwiz serve). Prism передаёт INST_MC_DIR / INST_DIR / INST_JAVA через
# переменные окружения. Ненулевой код выхода отменяет запуск игры.
#
# Ручной запуск: INST_MC_DIR=... INST_DIR=... scripts/prism-sync.sh

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKWIZ="$ROOT/tools/packwiz.exe"
BOOTSTRAP="$ROOT/tools/packwiz-installer-bootstrap.jar"
BOOTSTRAP_URL="https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar"

fail() { echo "[prism-sync] ОШИБКА: $*" >&2; exit 1; }
log()  { echo "[prism-sync] $*"; }

[[ -n "${INST_MC_DIR:-}" && -n "${INST_DIR:-}" ]] || fail "не заданы INST_MC_DIR/INST_DIR (скрипт запускается из Prism)"
MC_DIR="$(cygpath -u "$INST_MC_DIR")"
INST="$(cygpath -u "$INST_DIR")"

# Java: java.exe вместо javaw.exe, чтобы вывод попадал в лог Prism.
JAVA="${INST_JAVA:-java}"
JAVA="$(cygpath -u "$JAVA" 2>/dev/null || echo "$JAVA")"
[[ "$JAVA" == *javaw.exe && -x "${JAVA%w.exe}.exe" ]] && JAVA="${JAVA%w.exe}.exe"

# 1. Версия NeoForge инстанса должна совпадать с pack.toml.
PACK_NEO="$(sed -n 's/^neoforge *= *"\(.*\)"/\1/p' "$ROOT/pack.toml")"
INST_NEO="$(tr -d ' \t\r\n' < "$INST/mmc-pack.json" \
    | grep -o '"uid":"net.neoforged"[^}]*' | sed -n 's/.*"version":"\([^"]*\)".*/\1/p' | head -1)"
if [[ "$PACK_NEO" != "$INST_NEO" ]]; then
    fail "NeoForge в инстансе ($INST_NEO) не совпадает с pack.toml ($PACK_NEO).
Закройте Prism и выполните: scripts/prism-instance.sh"
fi

# 2. Обновить index.toml (на случай ручных правок без packwiz refresh).
log "packwiz refresh"
(cd "$ROOT" && "$PACKWIZ" refresh >/dev/null) || fail "packwiz refresh завершился с ошибкой"

# 3. Синхронизация модов.
if [[ ! -f "$BOOTSTRAP" ]]; then
    log "скачивание packwiz-installer-bootstrap"
    curl -fsSL --retry 3 -o "$BOOTSTRAP" "$BOOTSTRAP_URL" || fail "не удалось скачать packwiz-installer-bootstrap"
fi

log "синхронизация модов из $ROOT/pack.toml"
cd "$MC_DIR" || fail "нет папки $MC_DIR"
OUT="$("$JAVA" -jar "$(cygpath -w "$BOOTSTRAP")" -g -s client "$(cygpath -w "$ROOT/pack.toml")" 2>&1)"
RC=$?
echo "$OUT" | grep -v -E '^\s+at ' | tail -25
if [[ $RC -ne 0 ]] || ! grep -q -E 'Finished successfully|Modpack is already up to date' <<< "$OUT"; then
    fail "packwiz-installer не завершил синхронизацию — запуск отменён"
fi
log "готово"
