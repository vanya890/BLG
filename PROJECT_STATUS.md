# Last Stand — Project Status

## Последний инженерный проход — projectile lifecycle и runtime profiler
- Spawn projectile теперь инициализирует все параметры до SceneTree, использует `top_level`, корректно принимает явную позицию `Vector2.ZERO`, отклоняет нулевое направление на spawn API и безопасно удаляет возвращающийся снаряд при потере владельца.
- Каждому из 10 семейств оружия задан отдельный effective range; targeting не выбирает цели за пределами дальности, HUD показывает `R<range>`, Design Studio включает melee preview.
- Добавлен диагностический контроль скачков траектории.
- Новый `scripts/runtime_profiler.gd`: 5-секундные окна, hot-scope timing (calls/total/avg/max), script/class instance census, Godot memory/object/physics/render counters и дополнительные live entity counts. Включается для bot/test runs или `PROFILER_ENABLED=1`.
- Инструментированы EnemyDirector, arsenal targeting/fire, contact damage и projectile spawn. Автоматический профайлинг всех GDScript функций пока не реализован.
- Godot editor scan PASS; combat 54 assertions PASS; profiler tests PASS; shop 63 assertions PASS; Design Studio PASS (10 weapon families). Bot 60s seed 42122: wave 3, 69 kills, level 5, HP 120/120. Bot 60s seed 42121: wave 3, 76 kills, level 5, HP 120/120.
- GUI/browser replay projectile families всё ещё требуется; не заявлять окончательное устранение всех визуальных телепортаций до такого теста.
- Отчёт: `reports/PROJECTILE_PROFILER_PASS_2026-12-02.md`.

## Единый backlog требований
- Все текущие идеи и незакрытые задачи зафиксированы в `ROADMAP_BACKLOG.md` (2026-12-02). Документ разделяет уже реализованное, известные ограничения, P0/P1/P2 и критерии готовности.
- Следующий технический этап начинается с аудита жизненного цикла снарядов и построения профайлера; массовое расширение эффектов/ECS до измерения baseline не начинать.

## Текущая версия: Wave Survival Prototype 0.7 — Visual Foundation & Art Direction

### Реализовано ранее
- Арена, камера, WASD / стрелки, автоматическая стрельба.
- Волны с растущей сложностью и лимитом 35 секунд. После волны открывается магазин с четырьмя случайными улучшениями; материалы выпадают с врагов, а за быстрое завершение начисляется бонус.
- Обычные, быстрые и бронированные враги; босс на каждой пятой волне с телеграфируемым рывком каждые 4,2 секунды.
- Три режима оружия, тринадцать улучшений, опыт, уровни, HUD, экономика материалов и магазин между волнами.

### Игровой бот — добавлен
- Включение / выключение клавишей F6.
- При запуске с аргументом `--bot` бот включается до первого игрового кадра; проверено запуском Godot CLI с `-- --bot`.
- Уклоняется от ближайших врагов, сильнее учитывает боссов и быстрых противников.
- Держится на орбите вокруг ближайшей цели, собирает близкий опыт, если рядом нет серьёзной угрозы.
- Во время магазина останавливается; вне боя не блуждает по арене.
- Автоматически переключает режим оружия по ходу забега; при появлении босса переключается на тяжёлый режим и выбирает босса приоритетной целью.
- Сам выбирает улучшения при повышении уровня с убывающим приоритетом повторных выборов и небольшой случайной вариацией оценки.
- Каждые 5 секунд сохраняет телеметрию: длительность, волну, уровень, убийства, боссов, здоровье, полученный урон, характеристики и историю улучшений.
- При поражении пишет финальный отчёт.

### Отчёты
- reports/bot_latest.json — последний снимок / итоговый отчёт.
- reports/bot_history.jsonl — история всех снимков и завершённых забегов.

### Управление
- F6 — включить / выключить автопилот.
- WASD / стрелки — ручное управление, когда бот выключен.
- 1 / 2 / 3 — ручное переключение оружия.
- I — открыть или закрыть рюкзак предметов во время забега.
- ESC — открыть или закрыть паузу.

### Изменённые файлы
- scripts/main.gd — логика автопилота, выбор улучшений, телеметрия и тяжёлый режим против боссов.
- scripts/player.gd — переключаемый источник направления движения.
- scripts/enemy.gd — защита от повторной обработки смерти и корректные размеры хитбоксов для типов врагов.
- scripts/projectile.gd — увеличенный радиус снаряда и явное включение мониторинга столкновений.

### Проверка
- Godot 4.7.2: актуальная GUI-игра запущена постоянной сессией MA Commander PID 3920 с аргументами `-- --bot`; вывод запуска без ошибок.
- Последний GUI-запуск с ботом: 90 секунд, волна 3, 45 убийств, уровень 4, здоровье 120/120, материалы 12; активны вампиризм и бонус к сбору, процесс работает без ошибок.
- Предыдущий автопилотный забег дошёл до волны 3: 51 убийство, уровень 4, здоровье 100/100, полученный урон 0 на отметке 99,8 секунды.
- Для `enemy.gd` выполнен runtime-тест: два последовательных вызова `take_damage()` после смертельного попадания вызвали ровно один сигнал `died` (`DEATH_SIGNAL_COUNT 1`).
- После исправления новый забег прошёл первую волну с ровно 17 убийствами (цель волны — 17). На отметке 78,3 секунды: волна 2, 37 убийств и 2 оставшихся врага (всего 39 созданных врагов за первые две волны), здоровье 100/100, уровень 4. Счётчик убийств больше не завышается.
- Автоматический выбор улучшений сработал: трижды выбран мультивыстрел.
- Создаются и обновляются reports/bot_latest.json и reports/bot_history.jsonl; в телеметрию добавлены материалы и состояние магазина.
- Headless-проверка загрузки проекта проходит с кодом выхода 0. В GDScript исправлено предупреждение о целочисленном делении в расчёте угла снаряда.
- Актуальный headless-забег с магазином, новыми характеристиками и рывком босса: 190,6 секунды, волна 6, 136 убийств, 1 убитый босс, уровень 7, здоровье 120/120, полученный урон 0, материалы 97; процесс завершился с кодом 0 без ошибок.
- Проверка обычного запуска с главным меню: 300 кадров, код выхода 0 без ошибок. Повторное сканирование и разбор проекта после добавления меню и босса: код выхода 0.
- Контролируемый тест босса пятой волны ранее пройден: автопилот выбрал тяжёлый режим (weapon_mode=2), убил босса и перешёл на волну 6.
- Новая проверка таймера: после 52,1 секунды отчёт уже находился на волне 2; переход по таймеру сработал, здоровье осталось 100/100.
- После убийства босса игровой процесс продолжил работу на волне 6.
- Runtime-проверка хитбоксов: boss=28, tank=19, runner=13 единиц радиуса.
- Runtime-проверка чётного мультивыстрела: при двух снарядах один летит точно по линии прицеливания (`EVEN_VOLLEY_HAS_CENTER=true`).
- Runtime-проверка Area2D: снаряд реально вызвал смерть босса (`BOSS_PROJECTILE_COLLISION=true`).
- Runtime-проверка передышки без сфер опыта: направление бота нулевое; при наличии опыта бот может двигаться к сфере.
- Таймер волны принудительно проверен: при достижении 35 секунд волна завершается, открывается магазин, затем запускается следующая волна.
- Последний GUI-запуск с `--bot` создал первый отчёт через 5 секунд: wave=1, HP=100/100, result=running.

## Новый этап: экономика и магазин
- За обычного врага начисляется 1 материал, за бронированного — 2, за босса — 12.
- За досрочное завершение волны начисляется бонус к материалам; «Экстрактор» повышает весь доход материалов.
- Добавлены уклонение от контактного урона и вампиризм за убийства.
- Между волнами открывается магазин с четырьмя случайными улучшениями, ценами, покупкой и платным обновлением предложений.
- Бот автоматически покупает доступные улучшения по эвристической оценке и запускает следующую волну.
- Добавлены главное меню с кратким объяснением цикла игры и пауза по ESC с продолжением, перезапуском и возвратом в меню.
- В пул улучшений добавлены уклонение, повышенный сбор материалов и вампиризм за убийства.

## Этап 3 — артефакты, настройки и сохранение (0.6)
- Восстановлены отсутствовавшие обработчики каталога предметов: подбор пула магазина, пересчёт пассивных бонусов, обработка событий убийства/критов/залпов/уклонения и периодических эффектов.
- Реализованы эффекты 20 артефактов из `scripts/item_catalog.gd`, включая цепную молнию, импульс по убийствам, эхо-залп, периодическую волну урона, лечение, контратаку и преобразование характеристик.
- Исправлен таймер периодических артефактов: эффекты запускаются по собственным кулдаунам, а не каждый кадр после достижения интервала.
- Добавлены настройки громкости Master и полноэкранного режима с сохранением в `user://settings.cfg`.
- Добавлено сохранение контрольной точки на старте каждой волны в `user://last_run.cfg`; главное меню показывает «Продолжить забег», также поддержан аргумент `--continue`.
- После поражения сохранение забега удаляется; новый забег начинает новую контрольную точку.
- Телеметрия бота теперь содержит инвентарь артефактов.

### Проверки этапа 3
- Headless-сканирование/проверка GDScript на Godot 4.7.2: код выхода 0, ошибок разбора нет.
- Бот-тест 115,1 секунды: волна 4, 74 убийства, уровень 5, 100/100 HP; куплены `collector_mask` и `mirror_shard`, ошибок выполнения не зарегистрировано.
- Проверен обычный запуск меню и запуск с `--continue`; оба завершились без ошибок, сохранённое состояние восстановлено и автопилот продолжил забег.
- Проверка сохранения: `last_run.cfg` создан в каталоге пользовательских данных Godot и содержит состояние забега.

## Следующий этап
1. Довести анимации движения, попаданий и смерти до законченного качества.
2. Добавить отдельные визуальные модели предметов, оружия и боссов.
3. Провести GUI-проверку меню, магазина, рюкзака и масштабирования интерфейса.
4. Продолжить балансировку экономики и волн на основе длительных автопрогонов.

## Этап 4 — визуальное направление и первый арт-проход (0.7)
- Зафиксировано художественное направление в `ART_DIRECTION.md`: весёлый stylized low-poly с «несерьёзной серьёзностью», приглушённой палитрой и строгим ограничением визуального шума.
- Добавлена процедурная арена в стиле потёртой мастерской/складской площадки: плиты, металлические вставки, болты, обломки и сдержанная разметка.
- Перерисован механик: многогранная броня, шлем, визор, рюкзак, ботинки и небольшие выразительные детали.
- Артефакты теперь визуально отображаются на персонаже: до шести отдельных предметных деталей вокруг силуэта, дополнительные предметы обозначаются компактным счётчиком.
- Перерисованы враги: отдельные силуэты обычного, быстрого, бронированного и босса; сохранены размеры хитбоксов и логика поведения.
- Перерисованы снаряды и сферы опыта в общей стилистике.
- Добавлены собственные предметные пиктограммы для артефактов и базовых улучшений.
- Магазин переработан в карточки с иконкой, редкостью, описанием и стоимостью; введена единая тёплая тема интерфейса.
- Добавлена полоса подобранных артефактов и окно рюкзака по клавише `I`.

### Проверки этапа 4
- Godot 4.7.2 headless editor scan после добавления графических скриптов: код выхода 0.
- Первый smoke-test обнаружил неверное назначение `Theme` объекту `CanvasLayer`; исправлено через отдельный полноэкранный `Control`-корень интерфейса.
- Повторный headless smoke-test с автопилотом на 300 кадрах: код выхода 0, ошибок GDScript/runtime нет.
- GUI-запуск с автопилотом остаётся активным; на отметке 30 игровых секунд: волна 1, 6 убийств, 100/100 HP, ошибок в выводе нет.
- Полноценная визуальная проверка окна игры пока не подтверждена: снимок виртуального рабочего стола не вывел окно Godot на передний план.

## Следующий визуальный проход
1. Добавить короткие, сдержанные анимации движения, попаданий и смерти врагов.
2. Разработать отдельные визуальные модели-пиктограммы для всех предметов, а не только процедурные общие формы.
3. Доработать меню, экран повышения уровня, паузу и магазин до единого визуального качества.
4. Проверить читаемость арены и интерфейса в реальном окне игры, затем настроить масштабирование под разные разрешения.
### Дополнительные целевые тесты визуального этапа
- `20261202-130016-5b70816c`: пользовательский сценарий `first_wave → shop`, Godot завершился с кодом 0, `PASSED`; магазин создан на 35-й секунде, HP 100/100, 7 убийств, 2-й уровень.
- `20261202-130138-99896aec`: повторный `first_wave → shop` после добавления учёта базовых улучшений в рюкзак, `PASSED`; телеметрия подтвердила `inventory: { rate: 1 }` и отсутствие ошибок в stderr.
- `20261202-130042-dcbd30cb` и `20261202-130145-1994b22d`: два запуска сценария `startup`, оба `PASSED`, код выхода 0, stderr пустой.
- Короткие headless smoke-тесты на 300 и 1800 кадров завершились с кодом 0. Более длинный smoke-run подтвердил активную волну, работу автопилота и обновление телеметрии.
- GUI-проверка изображения пока заблокирована особенностью текущего удалённого рабочего стола: скриншот не показал окно Godot. Поэтому визуальное качество в реальном окне ещё требует отдельной проверки.

## Web build and GitHub Pages (2026-12-02)
- Published the current 0.7 project source to the public repository: https://github.com/vanya890/BLG
- Added a Web export preset using Godot 4.7.2 stable, Compatibility renderer, and single-threaded Web export for browser compatibility.
- Added a GitHub Actions workflow at `.github/workflows/deploy-web.yml`: it downloads the matching official editor and export templates, verifies their SHA-512 checksums, imports/validates the project, exports the Web build, and deploys it to GitHub Pages.
- Added a lightweight Russian-language landing page at `site/index.html`; the exported game is published under `/game/`.
- First successful CI build and Pages deployment: run `46858592986`, commit `c5d8849159b368384a2e1109414336355923933a`.
- Verified the landing page and all core Web artifacts over HTTPS: HTTP 200 for `/`, `/game/`, `index.js`, `index.wasm`, and `index.pck`.
- Local Godot 4.7.2 headless editor scan and 180-frame startup smoke test both passed. Browser runtime gameplay has not yet been visually inspected in a real browser.
- Public links:
  - Landing page: https://vanya890.github.io/BLG/
  - Direct game: https://vanya890.github.io/BLG/game/


## Web performance pass (2026-12-02)
- Reduced static arena geometry from 56×56 (3,136 tiles) to 28×28 (784 tiles), preserving the same world extent. This earlier change reduces static scene geometry while preserving arena dimensions.
- Added five-second frame-time telemetry to bot reports: average/minimum FPS, average/maximum frame time, and live entity counts. Headless measurements describe simulation timing only, not browser rendering.
- The initial pass used redraw and gameplay-update throttles. These were subsequently removed in the render correction below; they are not considered a final optimization strategy.
- The 180-second survival scenario had passed before the render correction (wave 6, 89 kills, 1 boss defeated, 92 HP, no runtime errors).


## Render correction and genuine frame-work optimization (2026-12-02)
- Removed all artificial redraw limits from the player, enemies and experience orbs. Their visual animation now follows the available render frames; gameplay movement remains in the physics loop.
- Enabled Godot physics interpolation to smooth rendered transforms between physics ticks without reducing simulation quality.
- Kept 2D MSAA disabled because Godot 4.7 Compatibility renderer does not support it; setting 2x here would be ineffective. Prefer antialiased variants of supported line/arc/polyline draw calls where visual value justifies their geometry cost.
- Corrected projectile presentation: each projectile's local geometry is rotated to match its actual travel direction.
- Cached the player's visible equipment list when inventory changes, instead of rebuilding and filtering the dictionary during every draw.
- Removed the 20 Hz XP pickup throttle. Pickup checks now run every game frame, use squared distance, and update an orb's magnet radius only when that value changes.
- Removed the 10 Hz periodic-artifact throttle. Cooldowns receive the actual frame delta on each game update.
- Removed the HUD update-rate throttle. HUD strings and values are still checked each frame, but Control properties are assigned only when their displayed values actually change.
- Validation after these changes: Godot 4.7.2 editor scan PASS; startup scenario PASS; 60-second bot survival PASS (wave 2, 30 kills, level 4, 120 HP). The 180-second survival scenario also passed: wave 6, 151 kills, 1 boss defeated, level 7, 92 HP, exit code 0.
- No real browser FPS claim is made. Web runtime profiling remains necessary to quantify rendering performance on actual browsers and devices.


## Gameplay expansion: auto arsenal, characters, arenas and events (2026-12-02)
- Replaced selected weapon modes with four simultaneously active weapon nodes: sidearm, shotgun, railgun and echo emitter. Each has a distinct drawn weapon model, independent cooldown, muzzle position, projectile type, speed and damage multiplier.
- Weapon aim tracks the nearest living enemy. Launch direction is calculated from each weapon's muzzle to its target; projectile visuals are oriented to the normalized direction vector.
- Removed weapon switching from input and bot behavior. The legacy weapon_mode field remains only to load older save files.
- Added three playable characters and menu selection: Mechanic (wave repair), Idol-infected (periodic damage/stun pulse), Guardian (armor and timed shield). Each has separate stats and visual treatment.
- Added three arena themes plus random selection: scrapyard, infected city and laboratory. Themes have separate palettes and recognizable large landmarks.
- Added zombie girl, nurse and infected idol enemy types with distinct stylized anime-inspired low-poly silhouettes, stats and collision radii.
- Added timed proximity events: supply crate, echo shrine, meteor fragment and medical drone. Event objects animate, expire and apply rewards/effects on interaction.
- Added CLI selectors for deterministic validation: --character=mechanic|idol|guardian and --map=random|scrapyard|city|laboratory.
- Extended bot telemetry with character, map, active arsenal count, projectile types, event state and character ability state.
- Detailed implementation report: reports/FEATURE_IMPLEMENTATION_2026-12-02.md.
- Validation: editor scan PASS after type correction; startup PASS (20261202-134035-28f3454b); first-wave-to-shop PASS (20261202-134045-96ec9d81); 180-second survival PASS (20261202-134415-383ab4f4: wave 6, 142 kills, level 7, 92 HP, no stderr errors).
- Validation: 180-second survival PASS for Mechanic + random/default scrapyard (20261202-134747-7a280234: 160 kills, 1 boss, 132 HP; 4/4 events resolved); Idol-infected + city (reports/feature_validation/idol_city_survival: 174 kills, 1 boss, 114 HP; 4/4 events resolved); Guardian + laboratory (reports/feature_validation/guardian_lab: 177 kills, 1 boss, 129 HP; 4/4 events resolved). All runs reached wave 6–7 and confirmed all four weapons/projectile types.
- Spawn telemetry confirms the three added anime-inspired enemy variants appear in sustained runs. The bot now actively approaches nearby event objects, allowing automated verification of event completion.
- Browser runtime visual QA is not yet confirmed; procedural character art still needs review in a real window/browser.

- Final regression after correcting aim vector to originate at each weapon muzzle: editor scan PASS; startup PASS (20261202-135030-2590d652); first-wave-to-shop PASS (20261202-135040-9037569b); 180-second survival PASS (20261202-135051-bcc4bf36: wave 6, 166 kills, one boss, 100 HP, 3/3 spawned events resolved, no stderr errors).
- Published commit 9d85d67 to main. GitHub Actions build and GitHub Pages deployment PASS (run 46865456360); /game/, index.js, index.wasm and index.pck all return HTTP 200. Public game URL: https://vanya890.github.io/BLG/game/.


## Этап — адаптивная сложность, экипировка и расширенный каталог предметов (2026-12-02)
- Добавлена сглаженная адаптивная сложность: оценка остатка здоровья и темпа убийств изменяет коэффициент угрозы в диапазоне 0.78–1.65. Коэффициент влияет на количество противников, здоровье, скорость и контактный урон.
- Коэффициент сложности и его тренд сохраняются в контрольной точке; телеметрия бота фиксирует текущую угрозу.
- Стартовые четыре вида оружия теперь являются отдельными позициями инвентаря. Их можно продать или выбросить; оружие снимается с персонажа. Отсутствующее оружие можно повторно купить в магазине.
- Состав оружия сохраняется и восстанавливается при продолжении забега.
- Каталог расширен активными артефактами (ремонтный модуль и импульсная бомба, активация Q) и уникальным артефактом с бонусами и штрафом.
- Инвентарь показывает категории оружия, активных, пассивных и уникальных артефактов, а также базовых улучшений. Продажа/выбрасывание базовых улучшений намеренно заблокированы, поскольку их бонусы не реализованы как обратимые модификаторы.
- Проверки: Godot 4.7.2 headless editor scan PASS; bot smoke PASS; переход на волну 2 PASS (17 убийств, adaptive difficulty 1.04); магазин после первой волны PASS (shop_active=true); git diff --check PASS.
- Подробный отчёт и ограничения GUI-проверки: reports/FEATURE_ADAPTIVE_DIFFICULTY_INVENTORY_2026-12-02.md.

## Этап — разделение магазина, полноценный активный инвентарь и адаптивная угроза (2026-12-02)
- Магазин между волнами разделён на пять вкладок: оружие, базовые улучшения, пассивные артефакты, активные артефакты и уникальные артефакты. На каждой вкладке собственный набор предложений; переброс обновляет только выбранную категорию.
- Инвентарь переработан в прокручиваемую сетку. Для оружия и артефактов доступны продажа и выбрасывание; снятие артефакта пересчитывает пассивные характеристики. Для активных артефактов добавлен выбор прямо из инвентаря.
- Активные артефакты переключаются клавишей E и применяются клавишей Q. У каждого независимый кулдаун; ремонт не тратится при полном здоровье, импульсная бомба — при отсутствии врагов в радиусе.
- Адаптивная сложность теперь оценивает конкретный завершённый раунд по доле убитых врагов, остаточному здоровью, полученному за волну урону и быстроте зачистки. Коэффициент применяется до инкремента номера следующей волны и меняется плавно в диапазоне 0.78–1.65.
- Добавлена постоянная регрессионная проверка `tests/test_shop_inventory.gd`: 38 assertions для категорий магазина, приобретения предметов, использования активных артефактов, независимых кулдаунов, продажи/повторной покупки оружия и адаптивной сложности.
- Устранено двойное начисление регенерации от связки боевых дронов и артефакта `living_battery`.
- Проверка: тест взаимодействий `SHOP_INVENTORY_TESTS_PASSED checks=38`; переход первой волны в магазин `20261202-141915-e5793dde` — `PASSED`, 17 убийств, 100 HP, без stderr ошибок; финальный headless editor scan и `git diff --check` — `PASS`.
- Реальное визуальное подтверждение интерфейса в браузере или окне Godot не заявляется: сделан снимок рабочего стола, но доступная автоматизация не предоставляет подтверждённый разбор нужного окна. Подтверждение действий выполнено через сигналы UI и игровые методы в тесте.
- Полный отчёт: `reports/FEATURE_SHOP_CATEGORIES_ACTIVE_ARTIFACTS_2026-12-02.md`.


## Этап — баланс длительных забегов (2026-12-02)
- Длительная бот-сессия выявила чрезмерное накопление лечения к 61-й волне: 139.8 HP/с регенерации при 276 HP, 60% критического шанса и 55% уклонения. Причина — мягкая кривая адаптивной угрозы и линейный рост здоровья врагов, которые не успевают за сборкой.
- Введена убывающая отдача фактической регенерации: `regen / (1 + regen / soft_cap)`, где soft_cap = 4.5% максимального HP в секунду, минимум 2 HP/с. Все предметы и источники регенерации остаются в игре.
- Суммарное лечение от lifesteal и kill-trigger артефактов ограничено 1.5% максимального HP на одно убийство.
- После 20-й волны здоровье противников получает дополнительный нелинейный множитель `pow(1 + (wave - 20) * 0.018, 1.35)`; контактный урон плавно увеличивается до 80-й волны.
- В bot telemetry добавлены effective_regen, enemy_health_scale и enemy_contact_damage.
- Тест `tests/test_shop_inventory.gd`: 44 assertions PASS; добавлены проверки убывающей отдачи регенерации и позднего масштабирования врагов.
- Godot headless editor scan PASS; `git diff --check` PASS; тест взаимодействий — 44 assertions PASS; 180-секундный bot survival PASS (wave 6, 163 kills, boss 1, HP 140/140, 4/4 events, stderr пустой).
- Длительный headless bot run до wave 61 PASS (`20261202-143339-9e4eddbe`): 2 079.8 игровых секунд, 5 549 kills, 11 bosses, HP 301/301; effective_regen 7.6 при regen 17.5, enemy_health_scale 30.03, enemy_contact_damage 31.4 до брони, adaptive_difficulty 1.25, stderr пустой. Полученный урон — 0, поэтому проверена стабильность и достижимость 61-й волны, но не полноценное давление столкновений.
- Полный отчёт: `reports/LONG_RUN_BALANCE_PASS_2026-12-02.md`.
- Отдельная 60+ волновая проверка новой кривой ещё не выполнена; активную GUI-сессию не останавливали и не считали доказательством новой версии.


## Combat, projectile reliability and design tooling — 2026-12-02

- Four weapons now use distinct firing patterns: sidearm single/fan, shotgun seven-pellet cone, railgun piercing line, echo emitter triple curved volley. Projectiles do not home after launch.
- Projectiles now use swept `CharacterBody2D.move_and_collide` collision instead of relying on Area2D overlap events, preventing high-speed tunnelling during long frames.
- Weapon recoil, enemy hit squash and enemy death fade/shrink/spin animations added.
- Dodge caps are character-specific: mechanic 60%, idol 55%, guardian 45%; enforced during upgrades, artifact bonus recalculation and save restore.
- HUD and common modal panels now recalculate their layout/fit against viewport size changes.
- Added Design Studio at `tools/design_studio.tscn`; previews items, weapons, enemies and characters, supports scale/rotation/tint/animation pause and PNG + JSON presentation preset export. Instructions: `DESIGN_STUDIO.md`.
- Validation: combat patterns 11 assertions PASS; design studio preset test PASS; shop/inventory 44 assertions PASS; Godot 4.7.2 editor scan PASS; Design Studio headless launch PASS.
- Visual PNG export requires graphical renderer; headless export validates JSON preset only. Full GUI/browser aspect-ratio review remains pending.
- The 15-wave average target for a deliberately random baseline bot is not yet validated. Remaining systems: summoners, collective horde steering, swarm waves, curses, ammunition and deployable turrets.
- Detailed report: `reports/COMBAT_DESIGN_PASS_2026-12-02.md`.

- Дополнительно добавлены независимые боеприпасы и перезарядка для каждого оружия: пистолет 12 патронов, дробовик 6 зарядов, рельсотрон 4 энергоячейки, эхо-излучатель 8 зарядов. Перезарядка разная; боезапас сохраняется в контрольной точке и пополняется между волнами.
- Добавлен `scripts/enemy_director.gd`: единый spatial-grid проход агрегирует позиции и направления толпы и раздаёт врагам steering vectors с локальным разделением/выравниванием.
- Добавлен режим проверки `--bot-random`: случайное движение, случайный выбор улучшений и случайные покупки. Он нужен для калибровки цели средней выживаемости около 15-й волны.

- Арсенал расширен до девяти покупаемых семейств: пистолет, дробовик, рельсотрон, эхо-излучатель, огнемёт, катушка Теслы, гранатомёт, артиллерия и возвращатель. Все установленные образцы работают одновременно.
- Добавлены новые типы поведения снарядов: огонь с периодическим уроном, электричество с оглушением/цепной дугой, взрыв и артиллерийский разрыв, возвращающиеся метательные лезвия. Плазма, кинетика и магия остаются отдельными типами.
- Боезапас теперь различается по оружию; дробовик перезаряжается по одному патрону, остальные используют магазинную перезарядку. Боезапас сохраняется и пополняется между волнами.
- Добавлен враг-призыватель, создающий двух бегунов после телеграфируемого каста.
- Каждая четвёртая волна, не являющаяся пятой волной босса, превращается в рой с увеличенным количеством более слабых и быстрых врагов. Гарантированный босс каждой пятой волны сохранён.
- Добавлены проклятые артефакты с повышенными бонусами и шансом усиленных волн/дополнительных боссов.
- Добавлены активная мощная турель и слабая периодическая турель от пассивного артефакта.
- Снижена агрессивность раннего масштабирования и контактного урона; выполняется калибровка random-baseline бота для средней выживаемости около 15 волн.


## Combat expansion and design tools — validation update
- Godot 4.7.2 headless editor scan: PASS.
- `tests/test_combat_patterns.gd`: 42 assertions PASS. Includes weapon patterns, sidearm inaccuracy, high-speed swept hits/misses, rail piercing, fire burn, electric stun/chain, explosive area damage, returning blades, summoner deferred spawn, fifth-wave boss schedule and swarm schedule.
- `tests/test_shop_inventory.gd`: 52 assertions PASS. Includes active/passive turrets, cursed items, random active-artifact use, stat caps, ammo state and portrait/landscape modal fitting.
- `tests/test_design_studio.gd`: PASS. Includes preset round-trip, notes, transparent background and all ten weapon previews, including melee.
- Random baseline at 600 simulated seconds: seed 42103 (city) and seed 42104 (random map) both reached wave 18. Two-seed mean = 18.0 waves, above the requested 15-wave benchmark. These are fixed-duration reachability tests, not death-wave averages.
- Group steering telemetry at wave 18: approximately 0.06 ms average per update over the latest 5-second sample. Headless CPU timing only; not a browser FPS claim.
- GUI visual QA at phone/tablet/desktop resolutions remains pending; headless tests validate responsive layout math and preset serialization, not final rendered appearance.
- Final 180-second heuristic bot smoke, seed 42155: PASS, wave 6, 167 kills, 1 boss defeated, HP 100/100, level 7. Group steering at wave 6 measured 0.05 ms average / 0.13 ms maximum per update over the 5-second sample (headless timing only).


## Этап 2026-12-02 — адаптивный UI, развитие арсенала и плотность боя
- Новый забег начинается с одного пистолета; все остальные семейства, включая ближний бой, приобретаются в магазине. Повторные экземпляры одного оружия разрешены.
- В инвентаре доступно слияние двух экземпляров одного типа и одинакового тира в один экземпляр следующего тира (максимум T5). Тиры сохраняются в контрольной точке.
- Добавлен ближний бой: самодельный клинок наносит урон нескольким врагам в направленной дуге, не использует боеприпасы.
- Плотность врагов увеличена примерно в 2,2 раза, spawn cadence ускорен; рои усиливают плотность, быстрые враги получили телеграфируемый рывок.
- HUD и магазин уплотнены; предусмотрены компактные ветки для portrait, короткого landscape и desktop viewport. В магазине показан независимый прогресс XP, обычный level-up остаётся бесплатным выбором, а покупки статов идут за материалы.
- Headless editor scan PASS; combat tests 45/45, shop/inventory/responsive/XP progression tests 63/63, Design Studio tests PASS. Локальный Web export заблокирован отсутствующими export templates; CI workflow устанавливает их самостоятельно. 180-секундный bot smoke seed 42081: wave 6, 278 kills, 1 boss defeated, level 8, HP 160.
- Ручная GUI-проверка в реальном браузере остаётся незавершённой; игровая сборка опубликована через GitHub Actions run 46891021492, landing page обновлён отдельным коммитом f3e4ccb; GitHub Actions run 46891300763 успешно завершил Web export и Pages deploy. Последняя фиксация статуса — 361145c.
- Подробный отчёт: `reports/UI_EQUIPMENT_COMBAT_PASS_2026-12-02.md`.


## Последний проход — магазин, тиры, пробивание и баланс оружия (2026-12-02)
- Магазин: отдельное закрепление карточки с сохранением того же слота/цены между обновлениями и следующими визитами; остальные слоты случайно перегенерируются. Покупка снимает закрепление; если предмет стал недоступен, pin сбрасывается. Первое обновление каждого посещения бесплатно, последующие платные.
- Тиры T1–T5: пересчёт от immutable base stats; за тир +48% damage, −9% fire interval, +7.5% projectile speed, +4.5% range, +16% projectile size, +22% explosion radius, −6% reload duration, +2 ammo; модель увеличивается на 5.5%. Семейства получают дополнительные pellets/flames/orbs/shells/blades.
- Пробивание: 0 — первое попадание, N — N дополнительных целей, −1 — бесконечно. Railgun использует unlimited pierce. Rail/orb получили увеличенную collision width.
- Крит: overflow теперь образует уровни: 100% = crit tier 1 ×2, 150% = гарантированный tier1 и 50% tier2 ×3. Крит-урон умножается отдельно; normal upgrade cap повышен до 500%.
- Добавлены предметы на дальность ±, crit damage, размер снарядов, радиус взрыва, pierce; Echo Fragment дублирует каждый шестой projectile. События on_weapon_shot и on_projectile_spawn разведены.
- Инвентарь разделён на секции оружия и предметов; оружие показывает тир/эффективную дальность и tooltip текущих параметров, merge tooltip показывает следующий tier.
- После волны 20 здоровье врагов растёт геометрически ×1.06/волну, контактный урон ×1.035/волну.
- Создан parallel benchmark harness `scripts/weapon_benchmark.ps1` + worker. Изолированные тесты всех 10 семейств, одинаковые seeds, T1 и T5, 3 seeds × 45s, parallelism 3. Все 60 прогонов PASSED. T5 улучшил медиану убийств у всех 10 семейств. Диапазон бонуса median kills: +8% у sidearm до +194% у artillery.
- Median kills T1 → T5: sidearm 47→53, shotgun 29→49, railgun 44→42, orbital 26→58, flamethrower 13→47, Tesla 36→59, grenade 20→45, artillery 25→51, boomerang 20→40, scrap blade 41→56. Короткие 45s тесты wave1–2, не финальная long-run balance сертификация.
- Проверки: editor scan PASS; combat 64 assertions PASS; shop/inventory 75 PASS; runtime profiler PASS; Design Studio PASS; git diff --check PASS.
- Отчёт: `reports/WEAPON_TIER_SHOP_BALANCE_2026-12-02.md`; инструкция: `WEAPON_BENCHMARKS.md`.
- Остаются открытыми: elemental matchups/reactions, ground zones, полная матрица предметов всех статов, damage-by-weapon attribution, GUI/browser visual QA.

- Закрепление поддерживает до трёх предложений в одной категории одновременно; снятие одной закреплённой карточки не затрагивает остальные. Миграция старого checkpoint с одиночным pin поддерживается.
- Effective range синхронизирован с max projectile travel distance и временем жизни снаряда; увеличение/уменьшение дальности теперь влияет на фактическую дистанцию полёта, а не только на выбор цели.
- После всех изменений heuristic bot smoke 60s seed 42175: PASS, wave 3, 73 kills, level 5, HP 140/140, stderr пустой.
