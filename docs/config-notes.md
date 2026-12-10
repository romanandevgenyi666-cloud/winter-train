# Заметки по конфигам «ядра»

Конфиги сборки **ещё не менялись**. Здесь собраны настройки, которые понадобятся
дальше. Пути и значения по умолчанию взяты из файлов, которые моды создали при
запуске тестового сервера (`test-server/config/`), и из jar модов (2026-12-10).

Как менять: положить файл в `config/...` **в репозитории** (packwiz отдаст его
и серверу, и клиенту) → `packwiz refresh` → `pack-tester`. В NeoForge 1.21
серверные конфиги (`*-server.toml`) лежат в общей `config/`, а не в
`world/serverconfig/`.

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
  - `[time_settings]` → `starting_sub_season = 11` (11 = Mid Winter; сейчас `1` —
    Early Spring), чтобы мир был зимним с самого создания, до первого входа;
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
