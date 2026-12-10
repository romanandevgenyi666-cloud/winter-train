# Заметки по конфигам сборки

Что уже изменено — таблица «Уже применено в сборке». Остальное — настройки,
которые понадобятся дальше. Пути и значения по умолчанию взяты из файлов, которые моды создали при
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
| то же | `[features]` `structureTargeting` | true → **false** | Фризы: поиск деревень (`VillagePredictor`, блокирующий `getChunk`) — см. `docs/perf-notes.md` |
| то же | `[events]` `customEvents`, `eventSeparationMinDistance` | false, 500 → **true, 5000** | Станции событиями вдоль пути; определения — `kubejs/data/wintertrain/railwaysuntold/events/` |
| то же | `[track_clearing]` `horizontalExpansion` | 3 → **4** | Расчистка шире: по 4 блока с каждой стороны пути (диапазон 1–16), меньше нависающих пластов над путями и станциями. `verticalExpansion` оставлен 6 (диапазон 2–32). Влияет и на двойной путь `sideBySideTracks` (у нас выключен): расстояние между путями = horizontalExpansion × 2 |
| `config/tectonic.json` | см. раздел Tectonic | — | Ниже горы, шире хребты, больше равнин, океаны мельче и реже, холоднее |
| `kubejs/data/minecraft/worldgen/structure_set/villages.json` | `spacing` / `separation` | 34 / 8 → **64 / 24** (чанки) | Деревень и станций Untold у них примерно в 3,5 раза меньше; генерируется `gen-winter-datapack.sh` |
| `config/sereneseasons/seasons.toml` | `[time_settings]` `starting_sub_season` | 1 → 11 (Mid Winter) | Зима с момента создания мира |
| `kubejs/data/` | датапак «вечная зима» | — | Генерируется `scripts/gen-winter-datapack.sh`, см. ниже |

**`minBranchSpacing` у Railways Untold — максимум 1000** (диапазон в
комментарии конфига: 50 ~ 1000). Больше поставить нельзя: значение вне
диапазона NeoForge молча заменит на значение по умолчанию (150).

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
- Tectonic — `config/tectonic.json` (JSON с комментариями; диапазонов в нём не
  указано). Не включать категорию `experimental` (несовместима с аппаратным
  ускорением C2ME).
- Snow Under Trees: опции `enable_biome_feature`, `enable_when_snowing`,
  `filtered_biomes` (файл проверить после запуска).
- Chunky (только сервер): прегенерация `chunky radius <блоки>`, `chunky start`;
  замеры — `docs/perf-notes.md`.

## Tectonic — что поменяли и почему (нужен новый мир)

| Параметр | Было → стало | Что делает / зачем |
|---|---|---|
| `global_terrain.vertical_scale` | 1.125 → **0.85** | Рельеф над уровнем моря ниже: меньше виадуков и глубоких выемок у путей |
| `continents.erosion_scale` | 0.25 → **0.18** | Меньше = хребты толще, но реже, а равнинные участки между ними шире |
| `continents.flat_terrain_skew` | 0.1 → **0.3** | Плато чаще становятся ровной местностью |
| `continents.ocean_offset` | -0.8 → **-0.35** | Меньше океанов (ближе к -0.2 океанов нет вовсе). **Выше -0.45 глубокие океаны не генерируются** (комментарий в конфиге) — мостов через бездонную воду меньше, но и глубоких океанов в мире нет |
| `continents.river_ice` | false → **true** | Подземные реки в холодных биомах — со льдом |
| `biomes.temperature_offset` | 0.0 → **-0.4** | Шум температуры сдвинут к холоду — генератор чаще выбирает холодные/снежные биомы (по-настоящему снежные, а не «перекрашенные» датапаком: ели, лёд, снежные склоны). Датапак с температурой −0.5 и снежными тегами оставлен как есть |

Подбирать дальше по новому миру: доля снежных биомов (`temperature_offset`
ниже — ещё холоднее, но меньше разнообразия), высота виадуков
(`vertical_scale`).

## Деревни реже — `structure_set minecraft:villages`

Railways Untold ставит станции у деревень: ищет их через набор
`minecraft:villages` и тег структур `minecraft:village`. Поэтому реже деревни —
реже станции. `gen-winter-datapack.sh` пишет копию ванильного набора с
`spacing 64` / `separation 24` (переменные `VILLAGE_SPACING`,
`VILLAGE_SEPARATION`): одна деревня-кандидат на квадрат 64×64 чанка
(1024×1024 блока), минимум 24 чанка между ними. Реально деревень ещё меньше —
кандидат пропускается, если биом не подходит (вода).

Другие наборы деревень в модах сборки: только Terralith `terralith:rare_village`
(укреплённые деревни `fortified_village` в равнинах/лугах/нагорьях и
`fortified_desert_village` в пустынях; spacing 46, separation 18, не ближе
8 чанков к обычным деревням). В тег `minecraft:village` они не входят —
**станций Untold у них нет**, поэтому их не трогали. Но теперь они встречаются
чаще обычных деревень, и стиль у них не зимний. Farmer's Delight только
добавляет домики в пулы обычных деревень.

## Идея на будущее: станция-галерея для горных биомов

Сейчас станция в склоне — выемка, расчищенная по `[track_clearing]`; над ней
иногда висит пласт земли без опоры. Идея: своя станция (датапак
`data/<ns>/railwaysuntold/stations/<имя>.json` + `.nbt`, `biome_whitelist` —
горные биомы, в т.ч. Terralith) в виде **галереи**: крыша во всю ширину
выемки и подпорные стены по бокам, чтобы земля над станцией лежала на
конструкции, а не висела в воздухе. Проверить: как Untold вписывает схему в
рельеф (`[STATION-FIT]` в логе), очищает ли он объём над схемой (тогда крыша
будет «под открытым небом»), и ширину схемы относительно `horizontalExpansion`.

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
