#!/usr/bin/env bash
# Создаёт/обновляет инстанс Prism Launcher "Winter Train (dev)" для ручной
# проверки сборки: Minecraft и NeoForge из pack.toml, 10 ГБ памяти, Java 21,
# pre-launch команда scripts/prism-sync.sh (синхронизация модов перед запуском).
#
#   scripts/prism-instance.sh
#
# Переменные: PRISM_DIR (данные Prism, по умолчанию %APPDATA%/PrismLauncher),
#             PRISM_JAVA (java 21; по умолчанию java из PATH),
#             PRISM_MEMORY_MB (по умолчанию 10240).
# Существующий инстанс обновляется только при закрытом Prism (иначе Prism
# перезапишет файлы из памяти). Новый можно создавать при открытом Prism.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="Winter Train (dev)"
MEMORY_MB="${PRISM_MEMORY_MB:-10240}"
PRISM_DIR="${PRISM_DIR:-$(cygpath -u "$APPDATA")/PrismLauncher}"
GIT_BASH="C:/Program Files/Git/bin/bash.exe"

die() { echo "[x] $*" >&2; exit 1; }

[[ -f "$PRISM_DIR/prismlauncher.cfg" ]] || die "Не найден Prism Launcher в $PRISM_DIR (задайте PRISM_DIR)"
[[ -f "$GIT_BASH" ]] || die "Не найден $GIT_BASH"

# Папка инстансов: InstanceDir из настроек Prism (абсолютная или относительная).
INST_ROOT="$(tr -d '\r' < "$PRISM_DIR/prismlauncher.cfg" | sed -n 's/^InstanceDir=//p' | head -1)"
INST_ROOT="${INST_ROOT:-instances}"
INST_ROOT="$(cygpath -u "$INST_ROOT")"
[[ "$INST_ROOT" == /* ]] || INST_ROOT="$PRISM_DIR/$INST_ROOT"
DIR="$INST_ROOT/$NAME"

if [[ -d "$DIR" ]] && tasklist //FI "IMAGENAME eq prismlauncher.exe" 2>/dev/null | grep -qi prismlauncher.exe; then
    die "Инстанс уже существует, а Prism запущен — закройте Prism и повторите"
fi

# Версии из pack.toml
MC="$(sed -n 's/^minecraft *= *"\(.*\)"/\1/p' "$ROOT/pack.toml")"
NEO="$(sed -n 's/^neoforge *= *"\(.*\)"/\1/p' "$ROOT/pack.toml")"
[[ -n "$MC" && -n "$NEO" ]] || die "Не удалось прочитать версии из pack.toml"

# Java 21 (javaw.exe — так делает сам Prism; prism-sync.sh сам возьмёт java.exe)
JAVA="${PRISM_JAVA:-$(command -v java)}"
JAVA_VER="$("$JAVA" -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p' | head -1)"
[[ "$JAVA_VER" == 21 ]] || die "Нужна Java 21, а $JAVA — версии $JAVA_VER (задайте PRISM_JAVA)"
[[ -x "${JAVA%.exe}w.exe" ]] && JAVA="${JAVA%.exe}w.exe"
JAVA_WIN="$(cygpath -m "$JAVA")"
SYNC_WIN="$(cygpath -m "$ROOT/scripts/prism-sync.sh")"

# Новый инстанс собираем во временной папке и переносим одним mv: Prism
# сканирует папку инстансов при её изменении и пропустит папку без instance.cfg.
TARGET="$DIR"
if [[ ! -d "$DIR" ]]; then DIR="$INST_ROOT/.winter-train-tmp-$$"; rm -rf "$DIR"; fi
mkdir -p "$DIR/minecraft"

cat > "$DIR/mmc-pack.json" <<EOF
{
    "components": [
        {
            "important": true,
            "uid": "net.minecraft",
            "version": "$MC"
        },
        {
            "uid": "net.neoforged",
            "version": "$NEO"
        }
    ],
    "formatVersion": 1
}
EOF

# instance.cfg: управляемые ключи переписываем, остальные (статистика, UI) сохраняем.
MANAGED='^(ConfigVersion|InstanceType|name|OverrideMemory|MinMemAlloc|MaxMemAlloc|OverrideJavaLocation|JavaPath|AutomaticJava|OverrideCommands|PreLaunchCommand)='
CFG="$DIR/instance.cfg"
OLD=""
[[ -f "$CFG" ]] && OLD="$(tr -d '\r' < "$CFG" | grep -v -E "$MANAGED" | grep -v -x '\[General\]' || true)"
{
    echo "[General]"
    echo "ConfigVersion=1.3"
    echo "InstanceType=OneSix"
    echo "name=$NAME"
    echo "OverrideMemory=true"
    echo "MinMemAlloc=1024"
    echo "MaxMemAlloc=$MEMORY_MB"
    echo "OverrideJavaLocation=true"
    echo "AutomaticJava=false"
    echo "JavaPath=$JAVA_WIN"
    echo "OverrideCommands=true"
    # Формат, в котором Prism сам сохраняет команду: кавычки экранированы \".
    echo "PreLaunchCommand=\\\"$GIT_BASH\\\" \\\"$SYNC_WIN\\\""
    [[ -n "$OLD" ]] && echo "$OLD"
} > "$CFG"

[[ "$DIR" != "$TARGET" ]] && mv "$DIR" "$TARGET"
DIR="$TARGET"

echo "Инстанс: $(cygpath -w "$DIR")"
echo "  Minecraft $MC, NeoForge $NEO, память ${MEMORY_MB} МБ"
echo "  Java: $JAVA_WIN"
echo "  Pre-launch: \"$GIT_BASH\" \"$SYNC_WIN\""
