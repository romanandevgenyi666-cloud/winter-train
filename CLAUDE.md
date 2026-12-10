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
- `tools/` — `packwiz.exe` и `packwiz-installer-bootstrap.jar` (не в git)
- `test-server/` — тестовый сервер (не в git)
- `.packwizignore` — что не попадает в сборку (tools/, scripts/, CLAUDE.md…)

## Правила

- **Моды добавляем пачками по 10–20, после каждой пачки запускаем
  `scripts/test-server.sh`.** Коммитим только если итог «ПРОШЁЛ».
  Если упал — ищем виновника в этой пачке, а не в уже проверенных модах.
- Моды берём с Modrinth (`packwiz modrinth add`); CurseForge — только если на
  Modrinth мода нет.
- Клиентские моды (шейдеры, миникарты, UI) должны иметь `side = "client"`
  в `.pw.toml`, иначе скрипт теста поймает их на сервере.
- Версии модов только под NeoForge 1.21.1.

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
TEST_SERVER_MEMORY=6G scripts/test-server.sh
```

Скрипт ставит NeoForge в `test-server/`, ставит серверные моды через
packwiz-installer (через временный `packwiz serve` на порту 8089), запускает
сервер, ждёт `Done (`, останавливает его и проверяет логи: ошибки миксинов,
недостающие зависимости, клиентские классы на сервере, краш-репорты.
Код выхода 0 — ПРОШЁЛ, 1 — УПАЛ, 2 — ошибка подготовки.

## Установка packwiz (если tools/ пустая)

```bash
curl -fL -o tools/pw.zip "https://nightly.link/packwiz/packwiz/workflows/go/main/Windows%2064-bit.zip"
/c/Windows/System32/tar.exe -xf tools/pw.zip -C tools packwiz.exe && rm tools/pw.zip
# packwiz-installer-bootstrap.jar скрипт теста скачает сам
```
