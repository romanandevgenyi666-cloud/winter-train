# Winter Train — модпак

Модпак для игры с друзьями: зимняя тематика, поезд на бесконечных рельсах,
основа — Create. Сборка ведётся через [packwiz](https://packwiz.infra.link/).

## Версии

- Minecraft **1.21.1**
- NeoForge **21.1.268** (см. `pack.toml`)
- Create **6.x**
- Java 21
- Окружение: Windows, Git Bash. Окончания строк — LF (`.gitattributes`).

## Структура

- `pack.toml`, `index.toml` — метаданные packwiz (индекс обновляет `packwiz refresh`)
- `mods/*.pw.toml` — моды (ссылки на Modrinth/CurseForge, не сами jar)
- `config/`, `kubejs/` — конфиги и скрипты, которые попадают в сборку
- `scripts/test-server.sh` — тестовый запуск выделенного сервера
- `scripts/prism-instance.sh`, `scripts/prism-sync.sh` — инстанс Prism для
  ручной игры (см. «Ручная проверка в Prism»)
- `perf/history.csv` — история бенчмарков `test-server.sh`; `perf/profiles/` — профили spark (не в git)
- `tools/` — `packwiz.exe` и `packwiz-installer-bootstrap.jar` (не в git)
- `test-server/` — тестовый сервер (не в git)
- `.packwizignore` — что не попадает в сборку (tools/, scripts/, CLAUDE.md…)
- `README.md` — для игроков (установка, обновление); `release/` — шаблоны инстанса
  Prism и `обновить-сборку.bat`; `.github/workflows/release.yml` — сборка релиза

## Правила

- **Порядок добавления модов:** сначала агент `mod-researcher` проверяет
  пачку (версия под NeoForge 1.21.1, совместимость с Create, зависимости,
  side, известные краши) → потом `packwiz modrinth add` с проставленным
  `side` → потом агент `pack-tester` (он запускает `scripts/test-server.sh`
  и разбирает падение). Моды с вердиктом «не брать» не добавляем.
  Агенты лежат в `.claude/agents/`; `pack-tester` запускаем и после правок
  конфигов.
- **Моды добавляем пачками по 10–20, после каждой пачки запускаем
  `scripts/test-server.sh`.** Коммитим только если итог «ПРОШЁЛ».
  Если упал — ищем виновника в этой пачке, а не в уже проверенных модах.
- Моды берём с Modrinth (`packwiz modrinth add`); CurseForge — только если на
  Modrinth мода нет.
- Клиентские моды (шейдеры, миникарты, UI) должны иметь `side = "client"`
  в `.pw.toml`, иначе скрипт теста поймает их на сервере.
- Версии модов только под NeoForge 1.21.1.
- **Датапак «вечная зима»** (`kubejs/data/`) генерируется
  `scripts/gen-winter-datapack.sh` из jar в `test-server/mods` — после
  добавления/обновления модов с биомами: `scripts/test-server.sh` →
  `scripts/gen-winter-datapack.sh` → `pack-tester`. Вручную не править —
  кроме `kubejs/data/wintertrain/` (рукописные данные, например события-станции
  Railways Untold; генератор эту папку не трогает).
- Terralith закреплён (`pin`) на 2.6.2 NeoForge: без pin packwiz выбирает
  старую 2.5.8. Моды генерации (Terralith, Tectonic) нельзя менять/добавлять
  в уже сгенерированный мир — только новый мир.
- Конфиги в `config/` сборки — полные файлы, созданные модом; меняем только
  нужные ключи и проверяем диапазон в комментарии (значение вне диапазона
  NeoForge молча сбрасывает на значение по умолчанию).

## Команды packwiz

```bash
./tools/packwiz.exe modrinth add <slug|url>   # добавить мод (+ зависимости)
./tools/packwiz.exe curseforge add <slug|url> # добавить с CurseForge
./tools/packwiz.exe remove <name>             # удалить мод
./tools/packwiz.exe update <name>             # обновить мод
./tools/packwiz.exe update --all              # обновить все моды
./tools/packwiz.exe list                      # список модов
./tools/packwiz.exe pin <name> / unpin <name> # закрепить версию
./tools/packwiz.exe refresh                   # пересобрать index.toml после ручных правок
./tools/packwiz.exe serve                     # раздать сборку на http://localhost:8080/pack.toml
./tools/packwiz.exe modrinth export           # собрать .mrpack для лаунчера
```

Сторону мода меняют правкой `side = "client" | "server" | "both"` в
`mods/<name>.pw.toml` с последующим `packwiz refresh`.

## Тест сервера

```bash
scripts/test-server.sh                # чистый мир, таймаут 10 минут
scripts/test-server.sh --keep-world   # не удалять мир
scripts/test-server.sh --no-bench     # без бенчмарка (быстрее)
TEST_SERVER_MEMORY=6G scripts/test-server.sh   # по умолчанию 8G
```

**Бенчмарк** (по умолчанию, на новом мире): сид `BENCH_SEED` (20261210), Chunky
радиус 500 блоков от спавна + spark profiler только в файл (загрузка в интернет
заблокирована конфигом spark тестового сервера). Итог — строка в
`perf/history.csv` (в git), профиль — `perf/profiles/` (не в git). Падение
чанков/с больше 20 % от прошлого прогона с тем же сидом/радиусом/памятью —
предупреждение `[!] ПРЕДУПРЕЖДЕНИЕ`. С `--keep-world` бенчмарк пропускается.

Доп. флаги: `--linger СЕК` (сервер работает ещё N секунд после старта),
`--script ФАЙЛ` (команды в консоль после старта: `cmd`, `wait <таймаут> <regex>`,
`capture` — как wait с группами M1..M9 для `{M1+16}` в следующих `cmd`, `sleep`).
Готовые сценарии — `scripts/scenarios/`:
- `winter-check.txt` + `winter-report.sh` — только снежные деревни, снег на суше;
- `chunky-1000.txt` — замер прегенерации, запускать с `--no-bench` (результаты в `docs/perf-notes.md`).

Ограничение: Railways Untold начинает строить пути только при входе игрока —
на тестовом сервере без игроков его генерацию не видно; проверять в Prism.

Скрипт ставит NeoForge в `test-server/`, ставит серверные моды через
packwiz-installer (через временный `packwiz serve` на порту 8089), запускает
сервер, ждёт `Done (`, останавливает его и проверяет логи: ошибки миксинов,
недостающие зависимости, клиентские классы на сервере, краш-репорты.
Код выхода 0 — ПРОШЁЛ, 1 — УПАЛ, 2 — ошибка подготовки.

## Ручная проверка в Prism

Инстанс **Winter Train (dev)** в Prism Launcher
(`%APPDATA%\PrismLauncher\instances\Winter Train (dev)`): Minecraft и NeoForge
из `pack.toml`, 10 ГБ памяти, Java 21 (Temurin).

- Перед каждым запуском Prism выполняет pre-launch команду
  `"C:/Program Files/Git/bin/bash.exe" "<папка репозитория>/scripts/prism-sync.sh"`:
  она делает `packwiz refresh` и синхронизирует моды инстанса с **локальным**
  `pack.toml` через packwiz-installer (`-s client`, т.е. клиентские моды тоже).
  `packwiz serve` для этого **не нужен** — installer читает путь напрямую.
- Значит: правим сборку → жмём «Играть» в Prism → играем в текущую версию.
  Коммитить для этого не обязательно. Удалённые из сборки моды installer
  удаляет и из инстанса; вручную положенные jar не трогает.
- Если синхронизация не удалась (нет сети, битый `.pw.toml`), запуск игры
  отменяется — причина в логе Prism (строки `[prism-sync]`).
- **Сменилась версия NeoForge/Minecraft в pack.toml** → `prism-sync.sh`
  остановит запуск с подсказкой. Закройте Prism и выполните
  `scripts/prism-instance.sh` — он обновит инстанс (статистику и прочие
  настройки Prism сохранит). При открытом Prism скрипт откажется обновлять
  существующий инстанс: Prism перезаписал бы файлы из памяти.
- Пересоздать инстанс с нуля: закрыть Prism, удалить папку инстанса,
  `scripts/prism-instance.sh`. Переменные: `PRISM_DIR`, `PRISM_JAVA`,
  `PRISM_MEMORY_MB`.
- Prism тоже сам качает Minecraft/NeoForge/ассеты при первом запуске; если
  он падает на `resources.download.minecraft.net` («HTTP/2 protocol error»,
  «Remote host signaled shutdown») — это сеть/CDN Mojang, не сборка: повторить
  запуск или уменьшить число одновременных загрузок в настройках Prism.

## Релизы

Репозиторий: https://github.com/romanandevgenyi666-cloud/winter-train (публичный —
никаких локальных путей, секретов, логов и миров в коммитах).

Игроки получают **только релизы**: инстанс Prism и `обновить-сборку.bat` берут
`pack.toml` из ветки **`release`**, а её передвигает Actions при выпуске тега.
Пуш в `master` до друзей не доходит.

Как выпустить новую версию:

1. Изменения в `master` закоммичены, `pack-tester` — ПРОШЁЛ.
   **Перед каждым тегом:** обновить `CHANGELOG.md` (раздел `## X.Y.Z — дата`,
   3–6 пунктов простым языком для игрока, без имён классов и конфигов) и
   `TESTING.md` («Что проверить в версии X.Y.Z»: 2–5 задач — что сделать в
   игре, на что смотреть, что прислать), **показать текст пользователю и
   пушить тег только после его согласия**. Без раздела версии в CHANGELOG.md
   релиз упадёт (`scripts/release-notes.sh`). В ветках `exp/*` — свои
   CHANGELOG.md и TESTING.md под задачу эксперимента.
2. Поднять `version` в `pack.toml` (`0.1.0` → `0.1.1` — правки конфигов и
   модов без нового мира; `0.2.0` — нужен новый мир или крупная пачка модов),
   `./tools/packwiz.exe refresh`, коммит «Версия X.Y.Z».
3. `git push origin master && git tag vX.Y.Z && git push origin vX.Y.Z`.
4. Actions (`Release`) проверит, что тег = `version` и `index.toml` актуален,
   соберёт описание релиза (раздел версии из CHANGELOG.md + весь TESTING.md),
   соберёт `WinterTrain-X.Y.Z.mrpack`, `WinterTrain-Prism-X.Y.Z.zip`,
   `WinterTrain-updater.zip`, передвинет `release` на тег и создаст релиз с
   этим описанием. Следить: `gh run watch` / `gh release view vX.Y.Z`.
5. Если нужен новый мир — написать об этом в разделе версии CHANGELOG.md
   (до тега) и друзьям.

Обновить описание уже выпущенного релиза:
`scripts/release-notes.sh X.Y.Z > notes.md && gh release edit vX.Y.Z --notes-file notes.md`.
Экспериментальная ветка: файл `release/channel` с её именем → релиз prerelease,
инстанс и updater обновляются из этой ветки, `release` не трогается.
Проверить сборку файлов без релиза: `gh workflow run Release` (только
артефакт, `release` не трогает). Откатить друзей на прошлую версию:
`git push --force origin vX.Y.Z^{commit}:refs/heads/release`.
`gh` в Git Bash: `"/c/Program Files/GitHub CLI/gh.exe"` (если не в PATH).

## Установка packwiz (если tools/ пустая)

```bash
curl -fL -o tools/pw.zip "https://nightly.link/packwiz/packwiz/workflows/go/main/Windows%2064-bit.zip"
/c/Windows/System32/tar.exe -xf tools/pw.zip -C tools packwiz.exe && rm tools/pw.zip
# packwiz-installer-bootstrap.jar скрипт теста скачает сам
```
