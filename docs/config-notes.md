# Заметки по конфигам «ядра»

Конфиги сборки **ещё не менялись**. Здесь собраны настройки, которые понадобятся
дальше. Пути и значения по умолчанию взяты из файлов, которые моды создали при
запуске тестового сервера (`test-server/config/`), и из jar модов (2026-12-10).

Как менять: положить файл в `config/...` **в репозитории** (packwiz отдаст его
и серверу, и клиенту) → `packwiz refresh` → `pack-tester`. В NeoForge 1.21
серверные конфиги (`*-server.toml`) лежат в общей `config/`, а не в
`world/serverconfig/`.

## Уже применено в сборке

| Файл | Параметр | Было → стало | Почему |
|---|---|---|---|
| `config/railways-untold/config.toml` | `[features]` `minBranchSpacing` | 150 → **1000** | Просили 2500, но допустимый диапазон 50–1000: значение вне диапазона NeoForge молча сбрасывает на 150. 1000 — максимум |
| то же | `[features]` `maxActiveHeads` | 15 → 3 | |
| то же | `[features]` `maxBranchDepth` | 3 → 1 | |
| `config/sereneseasons/seasons.toml` | `[time_settings]` `starting_sub_season` | 1 → 11 (Mid Winter) | Зима с момента создания мира |
| `kubejs/data/` | датапак «вечная зима» | — | Генерируется `scripts/gen-winter-datapack.sh`, см. ниже |

Если веток всё ещё много при `minBranchSpacing = 1000`: `branchesEnabled = false`
(только магистрали) или `recursiveBranchingEnabled = false`.

## Датапак «вечная зима» — `kubejs/data/` (генерируется)

`scripts/gen-winter-datapack.sh` берёт JSON всех биомов overworld из ванили и
модов (Terralith переопределяет список биомов overworld через
`worldgen/multi_noise_biome_source_parameter_list/overworld.json`), ставит
`temperature = -0.5`, `has_precipitation = true`, пишет теги `c:is_snowy`,
`c:is_cold`, `minecraft:has_structure/village_snowy` (все, кроме водных) и
пустые `village_plains/desert/savanna/taiga`. **Перезапускать после
добавления/обновления модов с биомами** (Terralith и т.п.), затем `pack-tester`.
Проверка: `scripts/test-server.sh --script scripts/scenarios/winter-check.txt`
и `scripts/scenarios/winter-report.sh`.

Последствия: океаны и реки замерзают сверху (`freeze_top_layer`), осадки везде —
снег. Жители деревень выглядят по типу биома (тег
`lithostitched:has_villager_type/*`), хотя дома — снежной деревни.

**Cold Sweat не видит новую температуру ванильных биомов:** в
`config/coldsweat/world.toml` → `[Biomes]` → `"Biome Temperatures"` у него свои
значения для ванильных биомов (например, `["minecraft:plains", 52, 84, "F"]`),
они перекрывают температуру биома. Биомы Terralith там не перечислены — для них
Cold Sweat берёт температуру из нашего датапака. Чтобы холод был одинаковым
везде: очистить список (`"Biome Temperatures" = []`) или поставить свои значения.

## Terralith / Tectonic / Snow Under Trees / Chunky

- Terralith 2.6.2 (NeoForge, требует Lithostitched) **закреплён** (`pin`): packwiz
  иначе выбирает старую универсальную 2.5.8; переход между ними ломает мир.
  Опционально в Terralith: пакет `disable.skylands` (летающие острова выключены).
- Tectonic: конфиг появится после первого запуска клиента/сервера
  (`config/tectonic.json` — по данным исследователя, проверить). Не включать
  категорию Experimental (несовместима с аппаратным ускорением C2ME). Есть пресеты,
  в т.ч. «Frozen Wasteland» и опция `River Ice`.
- Snow Under Trees: опции `enable_biome_feature`, `enable_when_snowing`,
  `filtered_biomes` (файл проверить после запуска).
- Chunky (только сервер): прегенерация `chunky radius <блоки>`, `chunky start`;
  замеры — `docs/perf-notes.md`.

## Railways Untold — `config/railways-untold/config.toml`

Генерация путей начинается **при первом входе игрока** в мир (не при старте
сервера): тест без игрока её не покажет. В тестовом мире после входа поставлен
стартовый поезд, пути пошли на восток и запад от точки старта.

| Что | Секция → параметр | По умолчанию | Примечание |
|---|---|---|---|
| Колея | `[features]` → `gauge` | `"standard"` | `wide`/`narrow` требуют Steam 'n' Rails; «phantom tracks» — только standard |
| Чьи пути | `[features]` → `defaultTracks` | `"create"` | После первой генерации в мире backend закрепляется |
| Материал путей | датапак `data/railwaysuntold/railwaysuntold/biome_settings/*.json` → `track_material` | `"andesite"` | Там же блоки засыпки, тоннелей, освещения, мосты; можно разные настройки для разных биомов (`biome_filter`, `priority`) |
| Стартовый поезд | `[features]` → `startingTrain` | `true` | Поезд из датапака `.../trains/default_train.json` (`"schematic": "railwaysuntold:train"`) |
| Станция у старта | `[station_train]` → `stationAtStart` | `true` | Работает только при `startingTrain = true` |
| Частота станций | отдельного параметра нет | — | Станции ставятся у целевых структур: `[features]` → `structureTargeting` (`true`) + `structure_target_tags` в biome_settings (по умолчанию `["minecraft:village"]`). Плотность сети: `branchesEnabled`, `maxBranchDepth` (3), `maxActiveHeads` (15), `minBranchSpacing` (150). Явное расстояние между станциями есть только для LostCities: `[lostcities]` → `lostCitiesStationSpacing` |
| Свои станции | датапак `data/<ns>/railwaysuntold/stations/<имя>.json` | 2 станции мода | Формат: `{"schematic": "<ns>:<structure>", "weight": 10, "biome_whitelist": [...], "biome_blacklist": []}`, схема — `data/<ns>/structure/<имя>.nbt`. Можно положить в `kubejs/data/` (KubeJS грузит его как датапак) |
| Свой поезд | датапак `data/<ns>/railwaysuntold/trains/<имя>.json` | `default_train` | `{"schematic": ..., "front_facing": "auto"}`; ошибки импорта мод пишет в лог `[Railways Untold] Custom train import errors` |
| События вдоль путей | `[events]` → `customEvents` | `false` | `.nbt` в `config/railways-untold/events/` |
| Отладка | `[debug]` → `verboseLogging` | `false` | Очень много строк (`[SUPPORT]`, `[DISPATCH]`, `[PLACE-SEG]`) — только для разбора проблем |

Опционально: аддон `create-infinite-railways` (через него сгенерированные пути
могут быть путями/колеёй Steam 'n' Rails); он отключает большинство настроек
генерации Untold — сначала решить, нужен ли.

## Create: Steam 'n' Rails — `config/railways-server.toml`

| Что | Секция → параметр | По умолчанию |
|---|---|---|
| **Realistic Trains** (поезду нужно топливо: баки с жидким топливом или твёрдое топливо в сундуках/бочках поезда) | `[realism]` → `realisticTrains` | `false` |
| Баки принимают только настоящее топливо | `[realism]` → `realisticFuelTanks` | `true` |
| Взрывы ломают пути | `[misc]` → `creeperTrackDamage` | `false` |

`config/railways-common.toml` → `registerMissingTracks = false` — не
регистрировать пути для отсутствующих модов. Из-за таблиц лута этих путей в логе
276 строк `LootDataType ... railways:blocks/track_...` при загрузке — безвредный
шум, значение не менять (`true` добавит сотни лишних блоков).

## Cold Sweat — `config/coldsweat/`

| Что | Файл → секция → параметр | По умолчанию |
|---|---|---|
| Температура мира по измерению | `world.toml` → `[Dimensions]` → `"Dimension Temperatures"` | `[]`; формат `[["minecraft:overworld", t, "f"]]` |
| Сдвиг/замена температуры биомов | `world.toml` → `[Biomes]` → `"Biome Temperature Offsets"` / `"Biome Temperatures"` | `[]` / список ванильных биомов |
| Самое тёплое/холодное время суток | `world.toml` → `[General]` → `"Hottest Time"` / `"Coldest Time"` | `6000` / `18000` |
| **Влияние сезонов** (Serene Seasons) | `world.toml` → `[Compatibility.Seasons]` → `Winter` | `[-0.4, -0.6, -0.4]` (начало, середина, конец; единицы MC). При вечной MID_WINTER действует среднее значение `-0.6` |
| Порог выживания | `main.toml` → `[Difficulty]` → `"Minimum Habitable Temperature"` / `"Maximum Habitable Temperature"` | `0.4` / `1.511…` |
| Скорость изменения температуры тела | `main.toml` → `[Difficulty]` → `"Rate Multiplier"` | `1.0` |
| Урон от холода | `main.toml` → `[Difficulty]` → `"Temperature Damage"`, `"Temperature Hurt Interval"` | `2.0`, `40` |
| Топливо очага/бойлера/ледника | `item.toml` → `["Fuel Items"]` → `Hearth`, `Boiler`, `Icebox` | ванильные угли/брёвна и т.п. |
| Утепление одежды | `item.toml` → `[Insulation]` | |

`main.toml` → `[Builtin]` → `"Auto Update" = true`: мод сам переписывает свои
конфиги при обновлении — после `packwiz update cold-sweat` проверить diff.

**KubeJS:** поддержка встроена в Cold Sweat (`compat/kubejs`). Группа событий
`ColdSweatEvents`: `registries`, `gatherDefaultModifiers`,
`registerTempModifiers`, `addModifier`, `applyInsulation`,
`temperatureChanged`. Имена взяты из jar 2.4.5; сигнатуры и примеры — в вики
Cold Sweat, перед использованием проверить на тесте.

## Serene Seasons + Ethernal Season — вечная зима

- **Ethernal Season** (`config/ethernalseasons-common.toml` → `enabled = true`,
  других настроек нет): при входе игрока ставит MID_WINTER и выключает gamerule
  `doSeasonCycle`. Проверено в тестовом мире: в `level.dat` `doSeasonCycle = false`.
  Команды: `/season lock`, `/season cycle off`.
- Подстраховка средствами Serene Seasons — `config/sereneseasons/seasons.toml`:
  - `[time_settings]` → `starting_sub_season = 11` (11 = Mid Winter) — **применено**,
    мир зимний с самого создания, до первого входа;
  - `[weather_settings]` → `generate_snow_ice = true` (уже так);
  - `[[season_properties]]` с `season = "MID_WINTER"`: `melt_rolls = 0`,
    `melt_percent = 0.0` — снег не тает (уже так); `biome_temp_adjustment = -0.8`;
    `min_rain_time`/`max_rain_time` — частота снегопадов (12000/36000 тиков).
- Без аддона: `/gamerule doSeasonCycle false` + `/season set mid_winter`
  (не проверялось).

## Create — скорость поездов, `config/create-server.toml`

План: 12–15 блоков/с. Сейчас по умолчанию 28.

| Что | Секция → параметр | По умолчанию | Предложение |
|---|---|---|---|
| Макс. скорость | `[trains.trainStats]` → `trainTopSpeed` | `28.0` | `12.0`–`15.0` |
| Скорость в повороте | `[trains.trainStats]` → `trainTurningTopSpeed` | `14.0` | ≤ макс., напр. `8.0` |
| Ускорение | `[trains.trainStats]` → `trainAcceleration` | `3.0` | |
| Поезд с «усилением» (топка с Blaze) | `[trains.poweredTrainStats]` → `poweredTrainTopSpeed`, `poweredTrainTurningTopSpeed`, `poweredTrainAcceleration` | `40.0`, `20.0`, `3.0` | тоже ограничить, иначе потолок обходится: напр. `15.0`, `10.0` |
| Ручное управление относительно расписания | `[trains]` → `manualTrainSpeedModifier` | `0.75` | |
| Длина станции/кол-во тележек | `[trains]` → `maxAssemblyLength`, `maxBogeyCount` | `128`, `20` | |

## Comforts — `config/comforts-server.toml` (для чек-листа)

`sleepingBagUse = "NIGHT"`, `hammockUse = "DAY"`, `restrictSleeping = false`,
`sleepingBagBreakChance = 0`. Тёплый ли спальник — Cold Sweat (`item.toml`
`[Insulation]`) / список опций Comforts на его странице; файл и ключ не найдены.
