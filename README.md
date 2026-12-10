# Winter Train ❄🚂 — эксперимент A: Create: Transcontinental

**[Что нового](CHANGELOG.md)** · **[Что сейчас тестируем](TESTING.md)**

> **Экспериментальная ветка `exp/transcontinental`** (версия 0.2.0-expA).
> Отличие от основной сборки: пути генерирует **Create: Transcontinental**
> (+ библиотека Architectury API) вместо Railways Untold. Terralith, Tectonic
> и снежный датапак — как в основной сборке. Ставится **отдельным инстансом**
> «Winter Train (эксп. A — Transcontinental)» и обновляется из этой ветки —
> основной сборке не мешает. Установка — из
> [релиза v0.2.0-expA](https://github.com/romanandevgenyi666-cloud/winter-train/releases/tag/v0.2.0-expA):
> файлы называются так же, как ниже, но с версией `0.2.0-expA` (updater —
> `WinterTrain-updater-0.2.0-expA.zip`). Нужен новый мир.
>
> - **Стартового поезда нет**: у Transcontinental его нет (ни в описании
>   мода, ни в его конфиге). Поезд у спавна не появится — его собирают сами
>   (или находят пути и строят поезд на станции).
> - Пути строятся сразу при генерации чанков — сетью с узлами примерно через
>   512 блоков (`config/createtranscontinental-server.toml` → `bondLength`),
>   не от точки появления. Ближайший путь может быть в стороне от спавна.
> - Остановки ставятся у деревень, а также у укреплённых деревень Terralith и
>   особняков (настройка мода по умолчанию, `haltStructures`).

Модпак для игры с друзьями: **вечная зима** и **поезд на бесконечных рельсах**.
Основа — Create.

- **Версии:** Minecraft **1.21.1**, NeoForge **21.1.268**, нужна Java 21.
- **Зима:** снег везде с первого чанка, только снежные деревни, сезон всегда
  «середина зимы» (Serene Seasons), холод и одежда (Cold Sweat), спальники.
- **Рельеф:** Terralith и Tectonic.
- **Поезд (в основной сборке):** Railways Untold сам прокладывает пути и ставит станции у деревень,
  у точки появления ждёт стартовый поезд. Используются поезда Create и
  Steam 'n' Rails.

Файлы для установки — на странице
[**последнего релиза**](https://github.com/romanandevgenyi666-cloud/winter-train/releases/latest).
Модов, которые надо качать вручную, в сборке **нет**: все 35 модов с Modrinth
и скачиваются автоматически.

## Установка

Памяти игре лучше дать **6 ГБ** и больше (в инстансе Prism уже 6 ГБ).

### Вариант 1. Prism Launcher — рекомендуется

Сборка будет **обновляться сама при каждом запуске**.

1. Установите [Prism Launcher](https://prismlauncher.org/download/).
2. Скачайте `WinterTrain-Prism-<версия>.zip` из релиза.
3. В Prism: **Добавить экземпляр** → **Импорт** → выберите этот zip → **OK**.
   Можно просто перетащить zip в окно Prism.
4. Нажмите **Играть**. Перед запуском откроется окно packwiz-installer и
   скачает моды. В первый раз это несколько минут, дальше — секунды.

Если Prism спросит про Java — согласитесь скачать Java 21: Настройки → Java →
«Автоматически загружать Java».

### Вариант 2. Modrinth App (.mrpack)

1. Скачайте `WinterTrain-<версия>.mrpack` из релиза.
2. В [Modrinth App](https://modrinth.com/app): **+** (создать профиль) →
   **Импорт из файла** → выберите `.mrpack`.

Сам `.mrpack` не обновляется: для новой версии скачайте новый `.mrpack` и
импортируйте его заново. Миры лежат в папке `saves` старого профиля — их можно
перенести.

Файл `.mrpack` понимают и другие лаунчеры: CurseForge App, ATLauncher, сам
Prism.

### Вариант 3. Любой другой лаунчер (updater)

1. В своём лаунчере создайте профиль **Minecraft 1.21.1 + NeoForge 21.1.268**
   и один раз запустите его до главного меню, чтобы появилась папка игры.
2. Скачайте `WinterTrain-updater.zip` и распакуйте его **в папку игры этого
   профиля**, туда, где папки `mods`, `config`, `saves`.
3. Запустите `обновить-сборку.bat`. Он скачает моды и конфиги и в конце
   напишет **«Сборка обновлена до версии X»**.
4. Запускайте игру из лаунчера как обычно.

Нужна Java 21 в системе: если `.bat` пишет «Не найдена Java», установите
[Temurin 21](https://adoptium.net/temurin/releases/?version=21).

## Как обновлять

| Способ установки | Что делать |
|---|---|
| Prism | Ничего: обновление при каждом нажатии «Играть» |
| Modrinth App | Импортировать новый `.mrpack` из релиза |
| Другой лаунчер | Запустить `обновить-сборку.bat` перед игрой |

Prism и updater получают только **выпущенные версии** (ветка `release`
репозитория), а не промежуточные правки.

Если на сервере обновили сборку, всем игрокам нужна та же версия: в Prism это
произойдёт само, в остальных случаях обновитесь вручную.

## Если что-то не так

- **Prism: «Pre-launch command failed», игра не запускается.** Обновление не
  скачалось — чаще всего это сеть или временный сбой Modrinth/GitHub. Нажмите
  «Играть» ещё раз. Подробности — во вкладке **Журнал** (Log) экземпляра.
- **Скачивание висит или обрывается** (`timeout`, `Connection reset`):
  повторите. Если не помогает — VPN выключить или включить, сменить сеть.
- **Prism падает на `resources.download.minecraft.net`** («HTTP/2 protocol
  error»): это загрузка самого Minecraft с серверов Mojang, не сборка. Повторите
  или в Настройки → Сеть уменьшите число одновременных загрузок.
- **Игра вылетает при запуске.** Проверьте, что выбрана Java 21 и дано не
  меньше 6 ГБ памяти (Prism: Изменить → Настройки → Java / Память). Потом
  пришлите файл `logs/latest.log` или `crash-reports/...` из папки игры.
- **«Mod … requires …» или несовпадение версий на сервере.** Версия сборки у вас
  и на сервере отличается: обновитесь (см. выше).
- **Свои моды.** Моды, которые вы положили в `mods/` сами,
  обновление не трогает. Если с ними игра падает — уберите их.
- **Начать с чистого листа.** Удалите экземпляр (миры сначала скопируйте из
  `saves`) и установите заново.

## Моды

| Где | Моды |
|---|---|
| Клиент и сервер | Create, Steam 'n' Rails, Railways Untold, Create: Compatible Storage, Terralith, Tectonic, Lithostitched, Snow Under Trees, Serene Seasons, Ethernal Season, GlitchCore, Cold Sweat, Farmer's Delight, Comforts, AppleSkin, JEI, Jade, Better Advanced Tooltips, KubeJS, Rhino, MezzConfig, C2ME, ModernFix, FerriteCore, Lithium, spark |
| Только клиент | Sodium, Iris, Iris & Oculus Flywheel Compat, ImmediatelyFast, Entity Culling, Xaero's Minimap, Xaero's World Map, Mouse Tweaks |
| Только сервер | Chunky (прегенерация мира) |

**Сервер.** Скопируйте папку сервера NeoForge 21.1.268, положите в неё
`packwiz-installer-bootstrap.jar` из `WinterTrain-updater.zip` и выполните
`java -jar packwiz-installer-bootstrap.jar -g -s server https://raw.githubusercontent.com/romanandevgenyi666-cloud/winter-train/release/pack.toml`.

Генерация мира рассчитана на новый мир: моды Terralith и Tectonic в старый
мир не добавляют.

---

Сборка собирается через [packwiz](https://packwiz.infra.link/). Заметки для
разработки — `CLAUDE.md` и `docs/`.
