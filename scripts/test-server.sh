#!/usr/bin/env bash
# Тестовый запуск выделенного сервера NeoForge со сборкой packwiz.
#
#   scripts/test-server.sh [--keep-world] [--timeout СЕК] [--linger СЕК] [--script ФАЙЛ]
#   --script: сценарий после "Done (" — строки:
#               cmd <команда>              отправить команду; {M1+16} — арифметика
#                                          с группами последнего capture (M1..M9)
#               wait <таймаут> <регулярка>  ждать строку в консоли после последней cmd
#               capture <таймаут> <регулярка>  как wait, плюс группы → M1..M9
#               sleep <сек>
#             (# — комментарий). Таймаут wait или падение сервера = УПАЛ.
#   --linger: сколько секунд серверу поработать после "Done (" до остановки
#             (для модов, которые что-то делают уже в запущенном мире)
#
# 1. Ставит NeoForge-сервер в test-server/ (если не стоит или сменилась версия).
# 2. Раздаёт сборку через `packwiz serve` и ставит серверные моды packwiz-installer'ом.
# 3. Запускает сервер (eula=true, nogui), ждёт "Done (", затем шлёт "stop".
# 4. Разбирает logs/latest.log и crash-reports/, печатает итог ПРОШЁЛ/УПАЛ.
#
# Код выхода: 0 — прошёл, 1 — упал, 2 — ошибка подготовки.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_DIR="$ROOT/test-server"
TOOLS_DIR="$ROOT/tools"
PACKWIZ="$TOOLS_DIR/packwiz.exe"
[[ -x "$PACKWIZ" ]] || PACKWIZ="$TOOLS_DIR/packwiz"
BOOTSTRAP="$TOOLS_DIR/packwiz-installer-bootstrap.jar"
BOOTSTRAP_URL="https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar"
SERVE_PORT=8089
GAME_PORT=25599
TIMEOUT=600          # 10 минут на "Done ("
STOP_TIMEOUT=90      # сколько ждать завершения после "stop"
KEEP_WORLD=0
LINGER=0
SCRIPT_FILE=""
SCRIPT_FAIL=0
MEMORY="${TEST_SERVER_MEMORY:-4G}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --keep-world) KEEP_WORLD=1 ;;
        --linger) LINGER="$2"; shift ;;
        --script) SCRIPT_FILE="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"; [[ -f "$SCRIPT_FILE" ]] || { echo "Нет файла $2" >&2; exit 2; }; shift ;;
        --timeout) TIMEOUT="$2"; shift ;;
        -h|--help) sed -n '2,21p' "$0"; exit 0 ;;
        *) echo "Неизвестный аргумент: $1" >&2; exit 2 ;;
    esac
    shift
done

if [[ -t 1 ]]; then
    RED=$'\e[31m'; GREEN=$'\e[32m'; YELLOW=$'\e[33m'; BOLD=$'\e[1m'; RESET=$'\e[0m'
else
    RED=; GREEN=; YELLOW=; BOLD=; RESET=
fi
step() { echo "${BOLD}==> $*${RESET}"; }
warn() { echo "${YELLOW}[!] $*${RESET}"; }
die()  { echo "${RED}[x] $*${RESET}" >&2; exit 2; }

IS_WINDOWS=0
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) IS_WINDOWS=1 ;; esac

# Убить процесс (включая нативный Windows-процесс, запущенный из Git Bash).
kill_tree() {
    local pid="$1"
    [[ -z "$pid" ]] && return
    if [[ $IS_WINDOWS -eq 1 && -r "/proc/$pid/winpid" ]]; then
        taskkill //F //T //PID "$(cat "/proc/$pid/winpid")" >/dev/null 2>&1
    fi
    kill "$pid" 2>/dev/null
}

SERVE_PID=""
JAVA_PID=""
cleanup() {
    [[ -n "$JAVA_PID" ]] && touch "$SERVER_DIR/.feeder-quit" 2>/dev/null
    kill_tree "$SERVE_PID"
    if [[ -n "$JAVA_PID" ]] && kill -0 "$JAVA_PID" 2>/dev/null; then kill_tree "$JAVA_PID"; fi
}
trap cleanup EXIT INT TERM

command -v java >/dev/null || die "java не найдена в PATH (нужна Java 21)"
[[ -x "$PACKWIZ" ]] || die "Нет $PACKWIZ — скачайте packwiz в tools/ (см. CLAUDE.md)"
[[ -f "$ROOT/pack.toml" ]] || die "Нет pack.toml в $ROOT"

NEO_VERSION="$(sed -n 's/^neoforge *= *"\(.*\)"/\1/p' "$ROOT/pack.toml")"
[[ -n "$NEO_VERSION" ]] || die "Не удалось прочитать версию neoforge из pack.toml"

TOTAL_START=$SECONDS
mkdir -p "$SERVER_DIR"

# ---------------------------------------------------------------- 1. NeoForge
MARKER="$SERVER_DIR/.neoforge-version"
if [[ "$(cat "$MARKER" 2>/dev/null)" != "$NEO_VERSION" ]]; then
    step "Установка NeoForge $NEO_VERSION в test-server/"
    INSTALLER="$SERVER_DIR/neoforge-$NEO_VERSION-installer.jar"
    curl -fsSL --retry 3 -o "$INSTALLER" \
        "https://maven.neoforged.net/releases/net/neoforged/neoforge/$NEO_VERSION/neoforge-$NEO_VERSION-installer.jar" \
        || die "Не удалось скачать установщик NeoForge"
    # Старые библиотеки другой версии не мешают, но args-файлы должны быть от нужной.
    (cd "$SERVER_DIR" && java -jar "$(basename "$INSTALLER")" --install-server . > neoforge-installer.out 2>&1) \
        || { tail -20 "$SERVER_DIR/neoforge-installer.out"; die "Установщик NeoForge завершился с ошибкой"; }
    rm -f "$INSTALLER" "$SERVER_DIR"/neoforge-*-installer.jar.log
    echo "$NEO_VERSION" > "$MARKER"
else
    step "NeoForge $NEO_VERSION уже установлен"
fi

# ---------------------------------------------------------------- 2. Моды
step "Обновление индекса packwiz"
(cd "$ROOT" && "$PACKWIZ" refresh >/dev/null) || die "packwiz refresh завершился с ошибкой"

if [[ ! -f "$BOOTSTRAP" ]]; then
    step "Скачивание packwiz-installer-bootstrap"
    curl -fsSL --retry 3 -o "$BOOTSTRAP" "$BOOTSTRAP_URL" || die "Не удалось скачать packwiz-installer-bootstrap"
fi

step "Установка серверных модов через packwiz-installer"
(cd "$ROOT" && exec "$PACKWIZ" serve --port "$SERVE_PORT" > "$SERVER_DIR/packwiz-serve.out" 2>&1) &
SERVE_PID=$!
for _ in $(seq 1 30); do
    curl -fs "http://localhost:$SERVE_PORT/pack.toml" >/dev/null 2>&1 && break
    sleep 1
done
curl -fs "http://localhost:$SERVE_PORT/pack.toml" >/dev/null 2>&1 \
    || { cat "$SERVER_DIR/packwiz-serve.out"; die "packwiz serve не поднялся на порту $SERVE_PORT"; }

(cd "$SERVER_DIR" && java -jar "$BOOTSTRAP" -g -s server "http://localhost:$SERVE_PORT/pack.toml") \
    > "$SERVER_DIR/packwiz-installer.out" 2>&1
PI_RC=$?
kill_tree "$SERVE_PID"; SERVE_PID=""
if [[ $PI_RC -ne 0 ]]; then
    tail -30 "$SERVER_DIR/packwiz-installer.out"
    die "packwiz-installer завершился с ошибкой ($PI_RC)"
fi
MOD_COUNT=$(find "$SERVER_DIR/mods" -maxdepth 1 -name '*.jar' 2>/dev/null | wc -l)
echo "    модов на сервере: $MOD_COUNT"

# ---------------------------------------------------------------- 3. Запуск
cd "$SERVER_DIR"
echo "eula=true" > eula.txt
if [[ ! -f server.properties ]]; then
    printf 'server-port=%s\nmotd=packwiz test server\nspawn-protection=0\n' "$GAME_PORT" > server.properties
fi
if ! grep -q -- '-Xmx' user_jvm_args.txt 2>/dev/null; then
    echo "-Xmx$MEMORY" >> user_jvm_args.txt
fi
if [[ $KEEP_WORLD -eq 0 && -d world ]]; then
    step "Удаление старого мира (флаг --keep-world, чтобы сохранить)"
    rm -rf world
fi

if [[ $IS_WINDOWS -eq 1 ]]; then ARGS_FILE="libraries/net/neoforged/neoforge/$NEO_VERSION/win_args.txt"
else ARGS_FILE="libraries/net/neoforged/neoforge/$NEO_VERSION/unix_args.txt"; fi
[[ -f "$ARGS_FILE" ]] || die "Нет $ARGS_FILE — удалите test-server/.neoforge-version и запустите снова"

START_MARK="$SERVER_DIR/.run-start"
touch "$START_MARK"
rm -f logs/latest.log .feeder-quit
CONSOLE="$SERVER_DIR/console.out"
CMD_QUEUE="$SERVER_DIR/.cmd-queue"
: > "$CMD_QUEUE"
send_cmd() { echo "$*" >> "$CMD_QUEUE"; }

# Сценарий --script: cmd / wait <таймаут> <регулярка> / sleep. wait ищет строку в
# консоли среди строк, появившихся после последней cmd. 1 — таймаут или падение.
run_script() {
    local line kind arg re to start hit from
    from=$(wc -l < "$CONSOLE")
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        [[ -z "${line// }" || "$line" == \#* ]] && continue
        kind="${line%% *}"; arg="${line#* }"
        # cmd: {выражение} → значение bash-арифметики; M1..M9 — группы последнего wait
        if [[ "$kind" == cmd ]]; then
            while [[ "$arg" =~ \{([^}]*)\} ]]; do
                arg="${arg/"${BASH_REMATCH[0]}"/$(( BASH_REMATCH[1] ))}"
            done
        fi
        case "$kind" in
            cmd)   from=$(wc -l < "$CONSOLE"); send_cmd "$arg"; echo "    > $arg" ;;
            sleep) sleep "$arg" ;;
            wait|capture)
                to="${arg%% *}"; re="${arg#* }"; start=$SECONDS
                [[ "$to" =~ ^[0-9]+$ ]] || { warn "wait: первым должен быть таймаут: $line"; return 1; }
                while :; do
                    hit="$(tail -n +"$((from + 1))" "$CONSOLE" | grep -a -m1 -E -- "$re")"
                    [[ -n "$hit" ]] && break
                    kill -0 "$JAVA_PID" 2>/dev/null || { warn "сервер завершился во время ожидания: $re"; return 1; }
                    (( SECONDS - start >= to )) && { warn "таймаут ${to}с в ожидании: $re"; return 1; }
                    sleep 0.5
                done
                if [[ "$kind" == capture && "$hit" =~ $re ]]; then
                    for k in 1 2 3 4 5 6 7 8 9; do printf -v "M$k" '%s' "${BASH_REMATCH[k]:-}"; done
                fi
                echo "    ✓ через $((SECONDS - start))с: $(tr -d '\r' <<< "$hit" | sed -E 's/^\[[^]]*\] \[[^]]*\]( \[[^]]*\])?: //' | cut -c1-220)" ;;
            *) warn "неизвестная строка сценария: $line" ;;
        esac
    done < "$1"
}

step "Запуск сервера (таймаут ${TIMEOUT}с)"
RUN_START=$SECONDS
# stdin сервера: построчно пересылает новые строки из .cmd-queue (send_cmd) и
# держит stdin открытым, пока скрипт не создаст .feeder-quit (иначе wait ждал
# бы этот процесс вечно).
( sent=0
  while [[ ! -f .feeder-quit ]]; do
      total=$(wc -l < .cmd-queue 2>/dev/null || echo 0)
      if (( total > sent )); then sed -n "$((sent + 1)),${total}p" .cmd-queue; sent=$total; fi
      sleep 0.5
  done ) \
    | java @user_jvm_args.txt "@$ARGS_FILE" nogui > "$CONSOLE" 2>&1 &
JAVA_PID=$!

STATUS=""   # done | exited | timeout
while true; do
    if grep -q 'Done (' "$CONSOLE" 2>/dev/null; then STATUS=done; break; fi
    if ! kill -0 "$JAVA_PID" 2>/dev/null; then STATUS=exited; break; fi
    if (( SECONDS - RUN_START >= TIMEOUT )); then STATUS=timeout; break; fi
    sleep 2
done
STARTUP_TIME=$((SECONDS - RUN_START))
DONE_LINE="$(grep -m1 -o 'Done ([0-9.,]*s)' "$CONSOLE" 2>/dev/null)"

if [[ $STATUS == done ]]; then
    step "Сервер запустился за ${STARTUP_TIME}с ($DONE_LINE)"
    if [[ -n "$SCRIPT_FILE" ]]; then
        step "Сценарий $(basename "$SCRIPT_FILE")"
        run_script "$SCRIPT_FILE" || SCRIPT_FAIL=1
    fi
    if (( LINGER > 0 )); then
        step "Сервер работает ещё ${LINGER}с (--linger)"
        for _ in $(seq 1 "$LINGER"); do kill -0 "$JAVA_PID" 2>/dev/null || break; sleep 1; done
    fi
    if kill -0 "$JAVA_PID" 2>/dev/null; then step "Останавливаю сервер"; else STATUS=exited; fi
    send_cmd stop
    for _ in $(seq 1 "$STOP_TIMEOUT"); do
        kill -0 "$JAVA_PID" 2>/dev/null || break
        sleep 1
    done
    if kill -0 "$JAVA_PID" 2>/dev/null; then
        warn "Сервер не остановился за ${STOP_TIMEOUT}с — убиваю процесс"
        kill_tree "$JAVA_PID"
    fi
else
    [[ $STATUS == timeout ]] && warn "Нет строки \"Done (\" за ${TIMEOUT}с — убиваю процесс"
    kill_tree "$JAVA_PID"
fi
touch .feeder-quit
wait "$JAVA_PID" 2>/dev/null
JAVA_PID=""
rm -f .feeder-quit "$CMD_QUEUE"

# ---------------------------------------------------------------- 4. Разбор логов
step "Разбор логов"
LOG="logs/latest.log"
[[ -f "$LOG" ]] || LOG="$CONSOLE"
FAIL=0
REPORT=""

section() {   # section "Заголовок" "regex" [fatal=1]
    local title="$1" re="$2" fatal="${3:-1}" hits
    hits="$(grep -E -- "$re" "$LOG" "$CONSOLE" 2>/dev/null | sed -E 's/^[^:]*://; s/^\[[^]]*\] \[[^]]*\] \[[^]]*\]: //; s/^[[:space:]]+//' | sort -u | head -15)"
    if [[ -n "$hits" ]]; then
        local n; n=$(printf '%s\n' "$hits" | wc -l)
        if [[ "$fatal" == 1 ]]; then FAIL=1; REPORT+="${RED}✗ $title ($n):${RESET}"$'\n'
        else REPORT+="${YELLOW}! $title ($n):${RESET}"$'\n'; fi
        REPORT+="$(printf '%s\n' "$hits" | cut -c1-300 | sed 's/^/    /')"$'\n'
    else
        REPORT+="${GREEN}✓ $title: нет${RESET}"$'\n'
    fi
}

section "Ошибки миксинов" \
    'MixinApplyError|InvalidMixinException|MixinTransformerError|InvalidInjectionException|Mixin (apply|prepare)[^ ]* .*failed|Critical injection failure|MixinTargetAlreadyLoadedException'
section "Недостающие/несовместимые зависимости" \
    'Missing or unsupported mandatory dependencies|requires .* (or above|or below|any version|between)|is not installed|is incompatible with|ModLoadingException|Mod loading (has )?failed|Found duplicate mods|DuplicateModsFound'
# Попытки загрузить клиентский класс на сервере. Если это миксин и Mixin тут же
# пишет "@Mixin target ... was not found ... from mod X" — цель штатно
# пропущена (например, клиентский модуль C2ME): только предупреждение.
# Любая другая попытка (код мода грузит клиентский класс) — падение.
DIST_EVENTS="$(awk '
    { line[NR] = $0 }
    END {
        for (i = 1; i <= NR; i++) {
            if (line[i] ~ /RuntimeDistCleaner.*invalid dist DEDICATED_SERVER/) {
                cls = line[i]; sub(/.*Attempted to load class /, "", cls); sub(/ for invalid dist.*/, "", cls)
            } else if (line[i] ~ /\[mixin\/\]: Error loading class: net\/minecraft\/client\//) {
                cls = line[i]; sub(/.*Error loading class: /, "", cls); sub(/ .*/, "", cls)
            } else continue
            mod = ""
            for (j = i + 1; j <= i + 3 && j <= NR; j++)
                if (match(line[j], /@Mixin target .* was not found .* from mod [^ ]+/)) {
                    mod = line[j]; sub(/.* from mod /, "", mod); sub(/[ \r].*/, "", mod); break
                }
            if (mod != "") print "SKIP " mod " " cls; else print "FATAL " cls
        }
    }' "$LOG" 2>/dev/null)"
DIST_FATAL="$(grep '^FATAL ' <<< "$DIST_EVENTS" | sed 's/^FATAL /Attempted to load class /' | sort -u)"
DIST_SKIP="$(grep '^SKIP ' <<< "$DIST_EVENTS" | sort -u | awk '{m[$2] = m[$2] (m[$2] ? ", " : "") $3} END {for (k in m) print k ": " m[k]}' | sort)"
CLIENT_HITS="$( { printf '%s\n' "$DIST_FATAL"; grep -h -E 'NoClassDefFoundError: net/minecraft/client|ClassNotFoundException: net\.minecraft\.client' "$LOG" "$CONSOLE" 2>/dev/null \
    | grep -v '\[mixin/\]: Error loading class: ' | tr -d '\r' | sed -E 's/^\[[^]]*\] \[[^]]*\] \[[^]]*\]: //; s/^[[:space:]]+//'; } | grep -v '^$' | sort -u | head -15)"
if [[ -n "$CLIENT_HITS" ]]; then
    FAIL=1
    REPORT+="${RED}✗ Клиентские моды/классы на сервере ($(wc -l <<< "$CLIENT_HITS")):${RESET}"$'\n'
    REPORT+="$(cut -c1-300 <<< "$CLIENT_HITS" | sed 's/^/    /')"$'\n'
else
    REPORT+="${GREEN}✓ Клиентские моды/классы на сервере: нет${RESET}"$'\n'
fi
if [[ -n "$DIST_SKIP" ]]; then
    REPORT+="${YELLOW}! Клиентские миксины пропущены на сервере (не критично):${RESET}"$'\n'
    REPORT+="$(sed 's/^/    /' <<< "$DIST_SKIP")"$'\n'
fi
section "Исключения в ERROR/FATAL" \
    '/(ERROR|FATAL)\].*(Exception|Error:)' 0

# Краш-репорты, появившиеся за этот запуск
CRASHES="$(find crash-reports -maxdepth 1 -name '*.txt' -newer "$START_MARK" 2>/dev/null)"
if [[ -n "$CRASHES" ]]; then
    FAIL=1
    REPORT+="${RED}✗ Краш-репорты:${RESET}"$'\n'
    while IFS= read -r f; do
        REPORT+="    test-server/$f"$'\n'
        REPORT+="      $(grep -m1 '^Description:' "$f")"$'\n'
        REPORT+="      $(grep -m1 -E '^[A-Za-z0-9_.$]+(Exception|Error)' "$f" | cut -c1-300)"$'\n'
    done <<< "$CRASHES"
else
    REPORT+="${GREEN}✓ Краш-репорты: нет${RESET}"$'\n'
fi
if grep -q -- '---- Minecraft Crash Report ----' "$CONSOLE" 2>/dev/null && [[ -z "$CRASHES" ]]; then
    FAIL=1; REPORT+="${RED}✗ В консоли есть краш-репорт (см. test-server/console.out)${RESET}"$'\n'
fi

case "$STATUS" in
    exited)  FAIL=1; REPORT+="${RED}✗ Сервер завершился до \"Done (\"${RESET}"$'\n'
             REPORT+="$(grep -v -E '^[[:space:]]+(at |\.\.\. [0-9]+ more)' "$CONSOLE" | tail -12 | cut -c1-300 | sed 's/^/    /')"$'\n' ;;
    timeout) FAIL=1; REPORT+="${RED}✗ Таймаут ${TIMEOUT}с без \"Done (\"${RESET}"$'\n' ;;
esac
if [[ $SCRIPT_FAIL -eq 1 ]]; then
    FAIL=1; REPORT+="${RED}✗ Сценарий --script не выполнен (см. вывод выше)${RESET}"$'\n'
fi

printf '%s' "$REPORT"
echo
echo "Моды: $MOD_COUNT | NeoForge $NEO_VERSION"
if [[ $STATUS == done ]]; then
    echo "Время запуска: ${STARTUP_TIME}с (сервер: $DONE_LINE), всего со сборкой: $((SECONDS - TOTAL_START))с"
else
    echo "Время до остановки: ${STARTUP_TIME}с, всего: $((SECONDS - TOTAL_START))с"
fi
echo "Логи: test-server/logs/latest.log, test-server/console.out"
echo
if [[ $FAIL -eq 0 ]]; then
    echo "${GREEN}${BOLD}ИТОГ: ПРОШЁЛ${RESET}"
    exit 0
else
    echo "${RED}${BOLD}ИТОГ: УПАЛ${RESET}"
    exit 1
fi
