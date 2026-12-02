extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const EnemyDirectorScript = preload("res://scripts/enemy_director.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const OrbScript = preload("res://scripts/xp_orb.gd")
const ItemCatalog = preload("res://scripts/item_catalog.gd")
const ArenaScript = preload("res://scripts/arena.gd")
const ItemIconScript = preload("res://scripts/item_icon.gd")
const WeaponScript = preload("res://scripts/weapon.gd")
const CharacterCatalog = preload("res://scripts/character_catalog.gd")
const WorldEventScript = preload("res://scripts/world_event.gd")
const TurretScript = preload("res://scripts/turret.gd")
const ImpactEffectScript = preload("res://scripts/impact_effect.gd")
const RuntimeProfilerScript = preload("res://scripts/runtime_profiler.gd")
const RUN_SAVE_PATH := "user://last_run.cfg"
const SETTINGS_PATH := "user://settings.cfg"

const UPGRADES: Array[Dictionary] = [
	{"id":"damage", "title":"Калибр побольше", "description":"+1.5 урона всем снарядам", "rarity":"Обычное"},
	{"id":"speed", "title":"Лёгкие ботинки", "description":"+15% скорость передвижения", "rarity":"Обычное"},
	{"id":"rate", "title":"Быстрый затвор", "description":"Атаки на 15% быстрее", "rarity":"Обычное"},
	{"id":"health", "title":"Запас прочности", "description":"+25 максимального здоровья", "rarity":"Обычное"},
	{"id":"magnet", "title":"Магнитный модуль", "description":"+45% радиус притяжения опыта", "rarity":"Редкое"},
	{"id":"dodge", "title":"Фазовый привод", "description":"+7% шанс уклонения от удара", "rarity":"Редкое"},
	{"id":"harvest", "title":"Экстрактор", "description":"+25% материалов с убийств и за досрочное завершение", "rarity":"Обычное"},
	{"id":"lifesteal", "title":"Кровавый контур", "description":"+0.5 здоровья за убийство", "rarity":"Эпическое"},
	{"id":"multishot", "title":"Раздвоенный ствол", "description":"+1 дополнительный снаряд", "rarity":"Редкое"},
	{"id":"armor", "title":"Бронепластины", "description":"Снижение контактного урона на 20%", "rarity":"Редкое"},
	{"id":"regen", "title":"Нанорегенерация", "description":"Восстановление 1 здоровья в секунду", "rarity":"Редкое"},
	{"id":"crit", "title":"Прицельный чип", "description":"+8% шанс критического урона", "rarity":"Редкое"},
	{"id":"drone", "title":"Боевой дрон", "description":"Автоматический дополнительный выстрел", "rarity":"Эпическое"}
]

var world: Node2D
var player: CharacterBody2D
var enemies: Node2D
var projectiles: Node2D
var orbs: Node2D
var canvas: CanvasLayer
var ui_root: Control
var hud_panel: PanelContainer
var inventory_hint_label: Label
var timer_label: Label
var stats_label: Label
var hp_label: Label
var xp_label: Label
var xp_bar: ProgressBar
var wave_label: Label
var weapon_label: Label
var wave_banner: Label

var elapsed := 0.0
var wave := 1
var wave_time := 0.0
var wave_duration := 35.0
var intermission := 0.0
var spawn_timer := 0.8
var attack_timer := 0.4
var contact_timer := 0.0
var player_hp := 100.0
var max_hp := 100.0
var damage := 1.0
var attack_interval := 0.7
var xp_magnet := 170.0
var armor := 0.0
var dodge_chance := 0.0
var harvest_multiplier := 1.0
var lifesteal := 0.0
var kill_heal_budget := 0.0
var regen := 0.0
var crit_chance := 0.05
var multishot := 1
var drone_level := 0
var level := 1
var xp := 0
var xp_to_next := 5
var kills := 0
var bosses_killed := 0
var level_up_active := false
var game_over := false
var boss_spawned_this_wave := false
var swarm_wave_active := false
var cursed_wave_active := false
var cursed_boss_pending := false
var selected_character := "mechanic"
var selected_map := "random"
var current_map := "scrapyard"
var event_timer := 24.0
var character_ability_timer := 12.0
var guardian_shield := 0.0
var world_events_spawned := 0
var world_events_resolved := 0
var world_event_counts: Dictionary = {}
var enemy_spawn_counts: Dictionary = {}
var active_event: Node2D
# Legacy save compatibility; gameplay no longer exposes weapon selection.
var weapon_mode := 0
var volley_index := 0
var wave_enemies_spawned := 0
var wave_kill_target := 0
var banner_timer := 0.0
var bot_enabled := false
var bot_random_mode := false
var bot_random_timer := 0.0
var bot_random_direction := Vector2.ZERO
var bot_report_timer := 0.0
var enemy_ai_ms := 0.0
var _enemy_ai_time_sum := 0.0
var _enemy_ai_sample_count := 0
var _enemy_ai_avg_ms := 0.0
var _enemy_ai_max_ms := 0.0
var _enemy_ai_last_max_ms := 0.0
var bot_run_started_at := ""
var bot_upgrade_history: Array[String] = []
var bot_damage_taken := 0.0
var bot_last_hp := 100.0
var bot_seed := 0
var materials := 0
var adaptive_difficulty := 1.0
var adaptive_target := 1.0
var difficulty_trend := 0.0
var previous_wave_hp := 100.0
var wave_start_kills := 0
var wave_damage_taken := 0.0
var active_artifact_cooldown := 0.0
var active_artifact_cooldowns: Dictionary = {}
var selected_active_artifact_id := ""
var active_artifact_activations: Dictionary = {}
var shop_active := false
var shop_panel: PanelContainer
var shop_summary_label: Label
var shop_reroll_button: Button
var shop_offers: Array[Dictionary] = []
var shop_offer_groups: Dictionary = {}
var shop_category := "artifact"
var shop_tab_buttons: Dictionary = {}
var shop_reroll_count := 0
var shop_reroll_cost := 3
var shop_pinned_offers: Dictionary = {}
var shop_free_reroll_used := false
var menu_active := false
var pause_active := false
var main_menu_panel: PanelContainer
var pause_panel: PanelContainer
var level_up_panel: PanelContainer
var game_over_panel: PanelContainer
var inventory_active := false
var inventory_panel: PanelContainer
var inventory_active_buttons: Array[Button] = []
var inventory: Dictionary = {}
var item_event_counts: Dictionary = {}
var item_cooldowns: Dictionary = {}
var item_kills_this_wave := 0
var item_low_health_used := false
var weapon_shot_event_count := 0
var projectile_spawn_event_count := 0
var artifact_damage_multiplier := 0.0
var artifact_attack_speed_multiplier := 0.0
var artifact_move_speed_multiplier := 0.0
var artifact_luck := 0.0
var artifact_crit_damage_multiplier := 0.0
var artifact_weapon_range_multiplier := 0.0
var artifact_projectile_size_multiplier := 0.0
var artifact_pierce_bonus := 0
var artifact_explosion_radius_multiplier := 0.0
var periodic_item_clock := 0.0
var player_base_move_speed := 260.0
var settings_panel: PanelContainer
var inventory_strip: HBoxContainer
var controls_label: Label
var master_volume := 0.8
var fullscreen_enabled := false
var _hud_last_timer_text := ""
var _hud_last_wave_text := ""
var _hud_last_stats_text := ""
var _hud_last_hp_text := ""
var _hud_last_xp_text := ""
var _hud_last_weapon_text := ""
var _perf_sample_elapsed := 0.0
var _perf_frame_count := 0
var _perf_frame_time_sum := 0.0
var _perf_min_fps := INF
var _perf_avg_fps := 0.0
var _perf_last_min_fps := 0.0
var _perf_avg_frame_ms := 0.0
var _perf_max_frame_ms := 0.0
var _perf_last_max_frame_ms := 0.0
var runtime_profiler: RefCounted
var profiler_snapshot: Dictionary = {}
var profiler_enabled := false
var benchmark_mode := false
var benchmark_weapon_id := ""
var benchmark_weapon_tier := 1

# Automated test harness configuration (provided by test_runner.ps1).
var test_enabled := false
var test_start_condition := "ready"
var test_end_condition := "duration"
var test_target_value := 30.0
var test_started := false
var test_start_elapsed := 0.0
var test_result_path := ""
var test_finish_guard := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	runtime_profiler = RuntimeProfilerScript.new()
	test_enabled = OS.get_environment("TEST_ENABLED") == "1"
	test_start_condition = OS.get_environment("TEST_START") if not OS.get_environment("TEST_START").is_empty() else "ready"
	test_end_condition = OS.get_environment("TEST_END") if not OS.get_environment("TEST_END").is_empty() else "duration"
	test_target_value = maxf(1.0, float(OS.get_environment("TEST_TARGET")) if not OS.get_environment("TEST_TARGET").is_empty() else 30.0)
	test_result_path = OS.get_environment("TEST_RESULT_PATH")
	var configured_seed := int(OS.get_environment("TEST_SEED"))
	if test_enabled and configured_seed > 0:
		seed(configured_seed)
		bot_seed = configured_seed
	else:
		randomize()
		bot_seed = randi()
	bot_run_started_at = Time.get_datetime_string_from_system()
	bot_random_mode = OS.get_cmdline_user_args().has("--bot-random") or OS.get_environment("BOT_RANDOM") == "1"
	bot_enabled = OS.get_cmdline_user_args().has("--bot") or bot_random_mode or OS.get_environment("BOT_ENABLED") == "1"
	profiler_enabled = OS.get_environment("PROFILER_ENABLED") == "1" or bot_enabled or test_enabled
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--character="):
			selected_character = argument.trim_prefix("--character=")
		if argument.begins_with("--map="):
			selected_map = argument.trim_prefix("--map=")
	_load_settings()
	_create_world()
	for weapon in player.weapon_nodes:
		inventory["weapon_" + str(weapon.weapon_id)] = 1
	benchmark_weapon_id = OS.get_environment("BENCH_WEAPON_ID")
	benchmark_weapon_tier = clampi(int(OS.get_environment("BENCH_WEAPON_TIER")), 1, 5)
	benchmark_mode = not benchmark_weapon_id.is_empty()
	if benchmark_mode:
		_configure_benchmark_loadout()
	_apply_character()
	current_map = selected_map if selected_map != "random" else ["scrapyard", "city", "laboratory"].pick_random()
	world.get_node("Arena").set_map_theme(current_map)
	_create_hud()
	_refresh_player_equipment()
	if bot_enabled:
		_start_wave()
	elif OS.get_cmdline_user_args().has("--continue") and _has_saved_run():
		_continue_saved_run()
	else:
		_show_main_menu()
	_update_hud()
	_mark_test_start("ready")


func _process(delta: float) -> void:
	if level_up_active or game_over or shop_active or menu_active or pause_active or inventory_active:
		return
	if is_instance_valid(player) and is_instance_valid(enemies):
		enemy_ai_ms = EnemyDirectorScript.update_group_steering(enemies.get_children(), player.global_position)
		if profiler_enabled:
			runtime_profiler.record_sample("enemy_director", enemy_ai_ms)
		_enemy_ai_time_sum += enemy_ai_ms
		_enemy_ai_sample_count += 1
		_enemy_ai_max_ms = maxf(_enemy_ai_max_ms, enemy_ai_ms)
	_perf_sample_elapsed += delta
	_perf_frame_count += 1
	_perf_frame_time_sum += delta
	_perf_min_fps = minf(_perf_min_fps, 1.0 / maxf(delta, 0.0001))
	_perf_max_frame_ms = maxf(_perf_max_frame_ms, delta * 1000.0)
	if profiler_enabled and runtime_profiler.advance(delta):
		profiler_snapshot = runtime_profiler.capture(world, {"enemy_count": enemies.get_child_count(), "projectile_count": projectiles.get_child_count(), "xp_orb_count": orbs.get_child_count()})
	if _perf_sample_elapsed >= 5.0:
		_perf_avg_fps = float(_perf_frame_count) / maxf(_perf_frame_time_sum, 0.0001)
		_perf_last_min_fps = _perf_min_fps
		_perf_avg_frame_ms = 1000.0 * _perf_frame_time_sum / maxf(float(_perf_frame_count), 1.0)
		_perf_last_max_frame_ms = _perf_max_frame_ms
		_enemy_ai_avg_ms = _enemy_ai_time_sum / maxf(float(_enemy_ai_sample_count), 1.0)
		_enemy_ai_last_max_ms = _enemy_ai_max_ms
		_enemy_ai_max_ms = 0.0
		_enemy_ai_time_sum = 0.0
		_enemy_ai_sample_count = 0
		_perf_max_frame_ms = 0.0
		_perf_sample_elapsed = 0.0
		_perf_frame_count = 0
		_perf_frame_time_sum = 0.0
		_perf_min_fps = INF
	elapsed += delta
	for artifact_id in active_artifact_cooldowns.keys():
		active_artifact_cooldowns[artifact_id] = maxf(0.0, float(active_artifact_cooldowns[artifact_id]) - delta)
	_sync_active_artifact_selection()
	if intermission > 0.0:
		intermission = maxf(0.0, intermission - delta)
		if bot_enabled:
			_bot_intermission_update()
		_collect_xp()
		if intermission <= 0.0:
			_start_wave()
		_update_hud(false)
		_check_test_end()
		return
	wave_time += delta
	banner_timer = maxf(0.0, banner_timer - delta)
	if is_instance_valid(wave_banner):
		wave_banner.visible = banner_timer > 0.0
	if bot_enabled:
		_bot_update(delta)
	if regen > 0.0:
		player_hp = minf(max_hp, player_hp + _get_effective_regen() * delta)
	_update_character_ability(delta)
	periodic_item_clock += delta
	_trigger_items("periodic", {"delta": delta})
	if not item_low_health_used and player_hp <= max_hp * 0.25:
		_trigger_items("low_health", {})
	spawn_timer -= delta
	attack_timer -= delta
	if spawn_timer <= 0.0 and wave_enemies_spawned < wave_kill_target:
		_spawn_enemy()
		spawn_timer = maxf(0.16, 0.62 - wave * 0.018)
	var arsenal_started_usec := Time.get_ticks_usec()
	_update_arsenal(delta)
	if profiler_enabled:
		runtime_profiler.record_sample("arsenal_targeting_and_fire", float(Time.get_ticks_usec() - arsenal_started_usec) / 1000.0)
	_update_world_events(delta)
	var contact_started_usec := Time.get_ticks_usec()
	_update_contact_damage(delta)
	if profiler_enabled:
		runtime_profiler.record_sample("contact_damage_scan", float(Time.get_ticks_usec() - contact_started_usec) / 1000.0)
	var frame_damage := maxf(0.0, bot_last_hp - player_hp)
	bot_damage_taken += frame_damage
	wave_damage_taken += frame_damage
	bot_last_hp = player_hp
	_collect_xp()
	if bot_enabled:
		bot_report_timer += delta
		if bot_report_timer >= 5.0:
			bot_report_timer = 0.0
			_write_bot_report(false)
	_check_wave_complete()
	_update_hud(false)
	_check_test_end()


func _create_world() -> void:
	world = Node2D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	var arena := ArenaScript.new()
	arena.name = "Arena"
	world.add_child(arena)
	enemies = Node2D.new()
	enemies.name = "Enemies"
	world.add_child(enemies)
	projectiles = Node2D.new()
	projectiles.name = "Projectiles"
	world.add_child(projectiles)
	orbs = Node2D.new()
	orbs.name = "Experience"
	world.add_child(orbs)
	player = PlayerScript.new()
	player_base_move_speed = player.move_speed
	player.name = "Player"
	player.collision_layer = 1
	player.collision_mask = 0
	world.add_child(player)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	player.add_child(camera)
	camera.make_current()


func _create_hud() -> void:
	canvas = CanvasLayer.new()
	canvas.name = "HUD"
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(canvas)
	ui_root = Control.new()
	ui_root.name = "UIRoot"
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = _build_game_theme()
	canvas.add_child(ui_root)
	hud_panel = PanelContainer.new()
	hud_panel.position = Vector2(24, 22)
	hud_panel.custom_minimum_size = Vector2(365, 236)
	var panel := hud_panel
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#26363a"), Color("#d5a85e")))
	ui_root.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "LAST STAND"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#f5ead5"))
	stack.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "WAVE SURVIVAL  /  EARLY BUILD"
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", Color("#e8b96d"))
	stack.add_child(subtitle)
	wave_label = Label.new()
	wave_label.add_theme_font_size_override("font_size", 19)
	wave_label.add_theme_color_override("font_color", Color("#f2c56f"))
	stack.add_child(wave_label)
	timer_label = Label.new()
	timer_label.add_theme_font_size_override("font_size", 18)
	stack.add_child(timer_label)
	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 12)
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.add_theme_color_override("font_color", Color("#d4d0bf"))
	stack.add_child(stats_label)
	hp_label = Label.new()
	hp_label.add_theme_font_size_override("font_size", 12)
	hp_label.add_theme_color_override("font_color", Color("#e78d79"))
	stack.add_child(hp_label)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(0, 12)
	xp_bar.show_percentage = false
	stack.add_child(xp_bar)
	xp_label = Label.new()
	xp_label.add_theme_font_size_override("font_size", 11)
	xp_label.add_theme_color_override("font_color", Color("#8ec9d3"))
	stack.add_child(xp_label)
	weapon_label = Label.new()
	weapon_label.add_theme_font_size_override("font_size", 11)
	weapon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_label.add_theme_color_override("font_color", Color("#9ed9c9"))
	stack.add_child(weapon_label)
	wave_banner = Label.new()
	wave_banner.position = Vector2(0, 45)
	wave_banner.size = Vector2(1280, 60)
	wave_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_banner.add_theme_font_size_override("font_size", 30)
	wave_banner.add_theme_color_override("font_color", Color("#f2c56f"))
	ui_root.add_child(wave_banner)
	controls_label = Label.new()
	controls_label.position = Vector2(26, 270)
	controls_label.add_theme_font_size_override("font_size", 11)
	controls_label.add_theme_color_override("font_color", Color("#a7ada2"))
	ui_root.add_child(controls_label)
	inventory_hint_label = Label.new()
	inventory_hint_label.text = "I  СНАРЯЖЕНИЕ"
	inventory_hint_label.position = Vector2(24, 610)
	inventory_hint_label.add_theme_font_size_override("font_size", 11)
	inventory_hint_label.add_theme_color_override("font_color", Color("#e5c27e"))
	ui_root.add_child(inventory_hint_label)
	inventory_strip = HBoxContainer.new()
	inventory_strip.position = Vector2(24, 632)
	inventory_strip.add_theme_constant_override("separation", 6)
	ui_root.add_child(inventory_strip)
	_refresh_inventory_strip()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()



func _fit_center_panel(panel: Control, desired_size: Vector2, viewport_override: Vector2 = Vector2.ZERO) -> void:
	var viewport_size := viewport_override if viewport_override.x > 0.0 and viewport_override.y > 0.0 else get_viewport_rect().size
	var available := Vector2(maxf(1.0, viewport_size.x - 20.0), maxf(1.0, viewport_size.y - 20.0))
	var fit_scale := minf(1.0, minf(available.x / desired_size.x, available.y / desired_size.y))
	# Scale around the center so fixed-content modals remain usable in embedded browser tabs.
	panel.custom_minimum_size = desired_size
	panel.size = desired_size
	panel.scale = Vector2.ONE * fit_scale
	panel.position = (viewport_size - desired_size * fit_scale) * 0.5


func _on_viewport_resized(viewport_override: Vector2 = Vector2.ZERO) -> void:
	var viewport_size := viewport_override if viewport_override.x > 0.0 and viewport_override.y > 0.0 else get_viewport_rect().size
	if is_instance_valid(hud_panel):
		hud_panel.position = Vector2(8.0, 8.0)
		hud_panel.custom_minimum_size = Vector2(clampf(viewport_size.x - 16.0, 120.0, 365.0), 0.0)
		var hud_stack := hud_panel.get_child(0) as VBoxContainer
		var compact_hud := viewport_size.x < 620.0 or viewport_size.y < 500.0
		if is_instance_valid(hud_stack) and hud_stack.get_child_count() >= 9:
			hud_stack.add_theme_constant_override("separation", 2 if compact_hud else 5)
			hud_stack.get_child(0).visible = viewport_size.x >= 300.0
			hud_stack.get_child(1).visible = viewport_size.x >= 560.0 and viewport_size.y >= 460.0
			hud_stack.get_child(4).visible = viewport_size.x >= 520.0
			hud_stack.get_child(8).visible = viewport_size.x >= 620.0 and viewport_size.y >= 500.0
			for index in [2, 3, 5, 7]:
				var hud_label := hud_stack.get_child(index) as Label
				if is_instance_valid(hud_label):
					hud_label.add_theme_font_size_override("font_size", 11 if compact_hud else (19 if index == 2 else 18 if index == 3 else 12))
	if is_instance_valid(wave_banner):
		wave_banner.position = Vector2(0.0, 12.0)
		wave_banner.size = Vector2(viewport_size.x, 54.0)
	if is_instance_valid(controls_label):
		controls_label.visible = viewport_size.x >= 520.0 and viewport_size.y >= 500.0
		controls_label.position = Vector2(8.0, maxf(220.0, viewport_size.y - 72.0))
		controls_label.size = Vector2(maxf(220.0, viewport_size.x - 24.0), 30.0)
		controls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_instance_valid(inventory_hint_label):
		inventory_hint_label.visible = viewport_size.y >= 320.0
		inventory_hint_label.position = Vector2(8.0, maxf(240.0, viewport_size.y - 74.0))
	if is_instance_valid(inventory_strip):
		inventory_strip.visible = viewport_size.y >= 320.0
		inventory_strip.position = Vector2(8.0, maxf(260.0, viewport_size.y - 50.0))
		inventory_strip.size = Vector2(maxf(120.0, viewport_size.x - 16.0), 22.0)
		inventory_strip.clip_contents = true
	if is_instance_valid(main_menu_panel):
		_fit_center_panel(main_menu_panel, Vector2(520.0, 600.0))
	if is_instance_valid(shop_panel):
		_fit_center_panel(shop_panel, Vector2(560.0, 490.0))
	if is_instance_valid(pause_panel):
		_fit_center_panel(pause_panel, Vector2(380.0, 300.0))
	if is_instance_valid(inventory_panel):
		_fit_center_panel(inventory_panel, Vector2(660.0, 500.0))
	if is_instance_valid(settings_panel):
		_fit_center_panel(settings_panel, Vector2(460.0, 320.0))
	if is_instance_valid(level_up_panel):
		_fit_center_panel(level_up_panel, Vector2(480.0, 380.0))
	if is_instance_valid(game_over_panel):
		_fit_center_panel(game_over_panel, Vector2(400.0, 250.0))


func _build_game_theme() -> Theme:
	var game_theme := Theme.new()
	game_theme.default_font_size = 14
	game_theme.set_color("font_color", "Label", Color("#f0e5cf"))
	game_theme.set_font_size("font_size", "Label", 14)
	game_theme.set_color("font_color", "Button", Color("#f8ecd5"))
	game_theme.set_color("font_hover_color", "Button", Color("#fff7e7"))
	game_theme.set_color("font_pressed_color", "Button", Color("#fff7e7"))
	game_theme.set_color("font_disabled_color", "Button", Color("#9b9b8e"))
	game_theme.set_stylebox("normal", "Button", _button_style(Color("#43534f"), Color("#75877a")))
	game_theme.set_stylebox("hover", "Button", _button_style(Color("#586a5d"), Color("#e4bd70")))
	game_theme.set_stylebox("pressed", "Button", _button_style(Color("#34433f"), Color("#e4bd70")))
	game_theme.set_stylebox("disabled", "Button", _button_style(Color("#303b3a"), Color("#53605b")))
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#28373a")
	bar_bg.set_corner_radius_all(6)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#d77c69")
	bar_fill.set_corner_radius_all(6)
	game_theme.set_stylebox("background", "ProgressBar", bar_bg)
	game_theme.set_stylebox("fill", "ProgressBar", bar_fill)
	return game_theme


func _button_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style


func _refresh_inventory_strip() -> void:
	if not is_instance_valid(inventory_strip):
		return
	for child in inventory_strip.get_children():
		child.queue_free()
	var keys: Array[String] = []
	for item_id in inventory.keys():
		if int(inventory[item_id]) > 0:
			keys.append(str(item_id))
	var start_index := maxi(0, keys.size() - 8)
	for index in range(start_index, keys.size()):
		var item_id := keys[index]
		var icon := ItemIconScript.new()
		icon.item_id = item_id
		icon.stack_count = int(inventory[item_id])
		icon.icon_size = 42.0
		icon.tooltip_text = str(_get_any_item_definition(item_id).get("title", item_id))
		inventory_strip.add_child(icon)
	if start_index > 0:
		var overflow := Label.new()
		overflow.text = "+%d" % start_index
		overflow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		inventory_strip.add_child(overflow)


func _refresh_player_equipment() -> void:
	if is_instance_valid(player) and player.has_method("set_equipment"):
		player.set_equipment(inventory)
	_refresh_inventory_strip()


func _toggle_inventory() -> void:
	if inventory_active:
		_close_inventory()
		return
	inventory_active = true
	inventory_active_buttons.clear()
	get_tree().paused = true
	inventory_panel = PanelContainer.new()
	inventory_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_fit_center_panel(inventory_panel, Vector2(660.0, 500.0))
	inventory_panel.custom_minimum_size = Vector2(660, 500)
	inventory_panel.add_theme_stylebox_override("panel", _panel_style(Color("#303b3a"), Color("#d6ad68")))
	ui_root.add_child(inventory_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	inventory_panel.add_child(stack)
	var heading := Label.new()
	heading.text = "РЮКЗАК МЕХАНИКА  •  %d ПРЕДМЕТОВ" % inventory.size()
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 21)
	heading.add_theme_color_override("font_color", Color("#f1c979"))
	stack.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.name = "InventoryScroll"
	scroll.custom_minimum_size = Vector2(0, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var inventory_content := VBoxContainer.new()
	inventory_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_content.add_theme_constant_override("separation", 12)
	scroll.add_child(inventory_content)
	var weapon_heading := Label.new()
	weapon_heading.text = "ОРУЖИЕ И ТИРЫ"
	weapon_heading.add_theme_font_size_override("font_size", 13)
	weapon_heading.add_theme_color_override("font_color", Color("#f0c979"))
	inventory_content.add_child(weapon_heading)
	var weapon_grid := GridContainer.new()
	weapon_grid.columns = 4
	weapon_grid.add_theme_constant_override("h_separation", 10)
	weapon_grid.add_theme_constant_override("v_separation", 10)
	inventory_content.add_child(weapon_grid)
	var items_heading := Label.new()
	items_heading.text = "АРТЕФАКТЫ И ПРЕДМЕТЫ"
	items_heading.add_theme_font_size_override("font_size", 13)
	items_heading.add_theme_color_override("font_color", Color("#9ed9c9"))
	inventory_content.add_child(items_heading)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	inventory_content.add_child(grid)
	var keys: Array[String] = []
	for item_id in inventory.keys():
		if int(inventory[item_id]) > 0:
			keys.append(str(item_id))
	keys.sort()
	for item_id in keys:
		var definition := _get_any_item_definition(item_id)
		var tile := VBoxContainer.new()
		tile.custom_minimum_size = Vector2(128, 150)
		tile.add_theme_constant_override("separation", 3)
		var icon := ItemIconScript.new()
		icon.item_id = item_id
		icon.stack_count = int(inventory[item_id])
		icon.icon_size = 44.0
		tile.add_child(icon)
		var name_label := Label.new()
		var category := str(definition.get("category", "passive"))
		var category_label := "ОРУЖИЕ" if category == "weapon" else ("АКТИВНЫЙ" if category == "active" else ("УНИКАЛЬНЫЙ" if category == "unique" else ("УЛУЧШЕНИЕ" if category == "upgrade" else "ПАССИВНЫЙ")))
		var weapon_detail := ""
		if item_id.begins_with("weapon_"):
			for owned_weapon in player.weapon_nodes:
				if is_instance_valid(owned_weapon) and str(owned_weapon.weapon_id) == item_id.trim_prefix("weapon_"):
					weapon_detail = "T%d · R%.0f" % [int(owned_weapon.weapon_tier), float(owned_weapon.weapon_range) * maxf(0.25, 1.0 + artifact_weapon_range_multiplier)]
					tile.tooltip_text = "%s\nТир %d · Урон ×%.2f · Скорость ×%.2f · Снаряд ×%.2f · Взрыв ×%.2f" % [str(definition.get("description", "")), int(owned_weapon.weapon_tier), float(owned_weapon.damage_scale), float(owned_weapon.base_fire_interval_value / maxf(owned_weapon.base_fire_interval, 0.01)), float(owned_weapon.projectile_size_scale), float(owned_weapon.explosion_radius_scale)]
					break
		name_label.text = "[%s%s] %s" % [category_label, " · " + weapon_detail if not weapon_detail.is_empty() else "", str(definition.get("title", item_id))]
		if not item_id.begins_with("weapon_"):
			tile.tooltip_text = str(definition.get("description", ""))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_font_size_override("font_size", 9)
		tile.add_child(name_label)
		if category == "active":
			var active_button := Button.new()
			active_button.custom_minimum_size = Vector2(116, 22)
			active_button.add_theme_font_size_override("font_size", 8)
			active_button.set_meta("inventory_item_id", item_id)
			active_button.pressed.connect(_select_active_artifact.bind(item_id))
			inventory_active_buttons.append(active_button)
			tile.add_child(active_button)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 3)
		var can_manage_item := item_id.begins_with("weapon_") or not _get_item_definition(item_id).is_empty()
		var sell_button := Button.new()
		sell_button.text = "Продать"
		sell_button.disabled = not can_manage_item
		sell_button.custom_minimum_size = Vector2(58, 24)
		sell_button.add_theme_font_size_override("font_size", 8)
		sell_button.pressed.connect(_remove_inventory_item.bind(item_id, true))
		actions.add_child(sell_button)
		if item_id.begins_with("weapon_") and _get_merge_pair(item_id.trim_prefix("weapon_")).size() == 2:
			var merge_button := Button.new()
			merge_button.text = "СЛИТЬ ×2"
			merge_button.tooltip_text = "Следующий тир: +48% урона, −9% интервала, +7,5% скорости, +4,5% дальности, +16% размера снаряда, +22% радиуса взрыва и +2 боеприпаса"
			merge_button.custom_minimum_size = Vector2(116, 24)
			merge_button.add_theme_font_size_override("font_size", 8)
			merge_button.pressed.connect(_merge_weapon.bind(item_id))
			tile.add_child(merge_button)
		var drop_button := Button.new()
		drop_button.text = "Выбросить"
		drop_button.disabled = not can_manage_item
		drop_button.custom_minimum_size = Vector2(58, 24)
		drop_button.add_theme_font_size_override("font_size", 8)
		drop_button.pressed.connect(_remove_inventory_item.bind(item_id, false))
		actions.add_child(drop_button)
		tile.add_child(actions)
		(weapon_grid if item_id.begins_with("weapon_") else grid).add_child(tile)
	weapon_heading.visible = not weapon_grid.get_children().is_empty()
	items_heading.visible = not grid.get_children().is_empty()
	if keys.is_empty():
		var empty := Label.new()
		empty.text = "Пока пусто. Даже карманы целы."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(empty)
	_refresh_inventory_active_buttons()
	var close_button := Button.new()
	close_button.text = "ЗАКРЫТЬ  [I]"
	close_button.custom_minimum_size = Vector2(0, 40)
	close_button.pressed.connect(_close_inventory)
	stack.add_child(close_button)

func _get_merge_pair(weapon_id: String) -> Array[Node2D]:
	var tier_groups: Dictionary = {}
	for weapon in player.weapon_nodes:
		if not is_instance_valid(weapon) or str(weapon.weapon_id) != weapon_id:
			continue
		var tier := int(weapon.weapon_tier)
		if tier >= 5:
			continue
		if not tier_groups.has(tier):
			tier_groups[tier] = []
		tier_groups[tier].append(weapon)
	var tiers: Array = tier_groups.keys()
	tiers.sort()
	for tier in tiers:
		var matching: Array = tier_groups[tier]
		if matching.size() >= 2:
			return [matching[0], matching[1]]
	return []


func _merge_weapon(inventory_id: String) -> void:
	if not inventory_id.begins_with("weapon_") or int(inventory.get(inventory_id, 0)) < 2:
		return
	var weapon_id := inventory_id.trim_prefix("weapon_")
	var pair := _get_merge_pair(weapon_id)
	if pair.size() != 2:
		return
	var target_tier := int(pair[0].weapon_tier) + 1
	for candidate in pair:
		player.weapon_nodes.erase(candidate)
		candidate.queue_free()
	if player.add_weapon(weapon_id):
		var upgraded: Node2D = player.weapon_nodes.back()
		upgraded.set_tier(target_tier)
		inventory[inventory_id] = int(inventory[inventory_id]) - 1
		if int(inventory[inventory_id]) <= 0:
			inventory.erase(inventory_id)
	player._rearrange_weapons()
	_refresh_player_equipment()
	if inventory_active:
		_close_inventory()
		_toggle_inventory()
	_update_hud()


func _close_inventory() -> void:
	if is_instance_valid(inventory_panel):
		inventory_panel.queue_free()
	inventory_active_buttons.clear()
	inventory_active = false
	get_tree().paused = false


func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.bg_color.a = 0.97
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	return style


func _is_boss_wave(wave_number: int) -> bool:
	return wave_number > 0 and wave_number % 5 == 0


func _is_swarm_wave(wave_number: int) -> bool:
	return wave_number % 4 == 0 and not _is_boss_wave(wave_number)


func _get_curse_level() -> int:
	var total := 0
	for definition in ItemCatalog.ITEMS:
		if bool(definition.get("cursed", false)):
			total += int(inventory.get(str(definition.get("id", "")), 0))
	return total


func _should_spawn_cursed_wave(wave_number: int, curse_level: int, roll: float) -> bool:
	if curse_level <= 0 or wave_number < 3 or _is_boss_wave(wave_number):
		return false
	var chance := clampf(0.10 + float(mini(wave_number, 20)) * 0.015 + float(curse_level - 1) * 0.12, 0.0, 0.65)
	return roll < chance


func _start_wave() -> void:
	_mark_test_start("first_wave")
	item_kills_this_wave = 0
	item_low_health_used = false
	for weapon in player.weapon_nodes:
		weapon.refill_ammo()
	wave_time = 0.0
	wave_start_kills = kills
	wave_damage_taken = 0.0
	bot_last_hp = player_hp
	spawn_timer = 0.65
	boss_spawned_this_wave = false
	wave_enemies_spawned = 0
	var wave_pressure := clampf(adaptive_difficulty, 0.78, 1.65)
	# Roughly 2.2x the previous population, with a faster spawn cadence.
	wave_kill_target = maxi(22, int(round((22 + wave * 8) * wave_pressure)))
	swarm_wave_active = _is_swarm_wave(wave)
	cursed_wave_active = false
	cursed_boss_pending = false
	var curse_level := _get_curse_level()
	if swarm_wave_active:
		wave_kill_target = int(ceil(float(wave_kill_target) * 1.65))
		spawn_timer = 0.18
	if _should_spawn_cursed_wave(wave, curse_level, randf()):
		cursed_wave_active = true
		wave_kill_target = int(ceil(float(wave_kill_target) * (1.0 + 0.24 * float(curse_level))))
		cursed_boss_pending = randf() < minf(0.45, 0.08 + 0.10 * float(curse_level))
	banner_timer = 3.0
	var wave_modifiers := ""
	if swarm_wave_active:
		wave_modifiers += "  •  РОЙ"
	if cursed_wave_active:
		wave_modifiers += "  •  ПРОКЛЯТИЕ"
	wave_banner.text = "ВОЛНА %d%s" % [wave, wave_modifiers]
	wave_banner.visible = true
	_save_run_checkpoint()
	if wave % 5 == 0:
		wave_banner.text += "  •  БОСС ПРИБЛИЖАЕТСЯ"
	if selected_character == "mechanic" and wave > 1 and (wave - 1) % 5 == 0:
		player_hp = minf(max_hp, player_hp + max_hp * 0.12)


func _spawn_enemy() -> void:
	var angle := randf() * TAU
	var spawn_position := player.global_position + Vector2.RIGHT.rotated(angle) * randf_range(540, 640)
	var kind := "grunt"
	if _is_boss_wave(wave) and not boss_spawned_this_wave:
		kind = "boss"
		boss_spawned_this_wave = true
	elif cursed_boss_pending and not boss_spawned_this_wave:
		kind = "boss"
		boss_spawned_this_wave = true
		cursed_boss_pending = false
	elif wave >= 4 and randf() < 0.13:
		kind = "summoner"
	elif wave >= 3 and randf() < 0.22:
		kind = "tank"
	elif wave >= 2 and randf() < 0.32:
		kind = "runner"
	elif wave >= 3 and randf() < 0.25:
		kind = ["zombie_girl", "nurse", "idol_zombie"].pick_random()
	var health_scale := _get_enemy_health_scale()
	var speed_scale := (1.0 + wave * 0.028) * lerpf(0.96, 1.16, clampf((adaptive_difficulty - 0.8) / 0.8, 0.0, 1.0))
	var hp := 3.0 * health_scale
	var speed := 78.0 * speed_scale
	if kind == "runner":
		hp *= 0.65
		speed *= 1.8
	elif kind == "tank":
		hp *= 3.8
		speed *= 0.58
	elif kind == "boss":
		hp *= 30.0
		speed *= 0.62
	elif kind == "summoner":
		hp *= 2.2
		speed *= 0.66
	elif kind == "zombie_girl":
		hp *= 1.25
		speed *= 0.9
	elif kind == "nurse":
		hp *= 1.6
		speed *= 0.72
	elif kind == "idol_zombie":
		hp *= 0.85
		speed *= 1.15
	if swarm_wave_active and kind != "boss":
		hp *= 0.62
		speed *= 1.14
	if cursed_wave_active:
		hp *= 1.35
		speed *= 1.08
		if kind == "boss":
			hp *= 1.45
	enemy_spawn_counts[kind] = int(enemy_spawn_counts.get(kind, 0)) + 1
	var enemy := EnemyScript.new()
	enemies.add_child(enemy)
	enemy.global_position = spawn_position
	enemy.setup(player, hp, speed, kind, wave)
	enemy.died.connect(_on_enemy_died)
	enemy.summon_requested.connect(_on_enemy_summon_requested)
	wave_enemies_spawned += 1
	if kind == "boss":
		_check_test_end("boss_spawn")


func _on_enemy_summon_requested(world_position: Vector2, amount: int) -> void:
	if game_over or shop_active:
		return
	call_deferred("_spawn_summoned_minions", world_position, amount)


func _spawn_summoned_minions(world_position: Vector2, amount: int) -> void:
	if game_over or shop_active:
		return
	for index in range(amount):
		var angle := TAU * float(index) / float(maxi(1, amount)) + randf_range(-0.2, 0.2)
		var minion := EnemyScript.new()
		enemies.add_child(minion)
		minion.global_position = world_position + Vector2.RIGHT.rotated(angle) * randf_range(24.0, 42.0)
		minion.setup(player, 2.0 * _get_enemy_health_scale() * 0.55, 92.0 * (1.0 + wave * 0.02), "runner", wave)
		minion.died.connect(_on_enemy_died)
		minion.summon_requested.connect(_on_enemy_summon_requested)
		wave_enemies_spawned += 1


func _get_weapon_ammo_state() -> Dictionary:
	var result: Dictionary = {}
	for weapon in player.weapon_nodes:
		result[str(weapon.weapon_id)] = {
			"ammo": int(weapon.ammo),
			"reload_remaining": float(weapon.reload_remaining)
		}
	return result


func _get_dodge_cap() -> float:
	match selected_character:
		"guardian": return 0.45
		"idol": return 0.55
		_: return 0.60


func _add_dodge_chance(amount: float) -> void:
	dodge_chance = clampf(dodge_chance + amount, 0.0, _get_dodge_cap())


func _get_nearest_enemy(max_range: float = INF) -> Node2D:
	var nearest: Node2D
	var nearest_distance := max_range * max_range
	for enemy in enemies.get_children():
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or bool(enemy.get("is_dead")):
			continue
		var distance := player.global_position.distance_squared_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest


func _update_arsenal(delta: float) -> void:
	var nearest := _get_nearest_enemy()
	if not is_instance_valid(nearest):
		for weapon in player.weapon_nodes:
			weapon.update_target(null)
		return
	var base_damage := damage * (1.0 + artifact_damage_multiplier)
	for weapon in player.weapon_nodes:
		var effective_weapon_range := float(weapon.weapon_range) * maxf(0.25, 1.0 + artifact_weapon_range_multiplier)
		var weapon_target := _get_nearest_enemy(effective_weapon_range)
		weapon.update_target(weapon_target)
		weapon.fire_interval = maxf(0.16, weapon.base_fire_interval * (attack_interval / 0.7) / maxf(0.25, 1.0 + artifact_attack_speed_multiplier))
		if not is_instance_valid(weapon_target):
			continue
		if weapon.tick(delta):
			var muzzle_position: Vector2 = weapon.get_muzzle_position()
			var direction: Vector2 = player.global_position.direction_to(weapon_target.global_position)
			if bool(weapon.get("is_melee")):
				_perform_melee_attack(weapon, direction, base_damage)
			else:
				var extra_shots := multishot if weapon.weapon_id == "sidearm" else 1
				for shot in weapon.build_volley(direction, extra_shots):
					var shot_direction: Vector2 = shot.get("direction", direction)
					var shot_damage: float = base_damage * float(weapon.damage_scale) * float(shot.get("damage_scale", 1.0))
					var shot_speed: float = float(weapon.projectile_speed) * float(shot.get("speed_scale", 1.0))
					var shot_pierce := int(shot.get("pierce", weapon.tier_pierce_bonus))
					if shot_pierce >= 0:
						shot_pierce += artifact_pierce_bonus
					_spawn_projectile(shot_direction, weapon.projectile_kind, shot_damage, muzzle_position, shot_speed, shot_pierce, float(shot.get("curve_rate", 0.0)), float(shot.get("size_scale", weapon.projectile_size_scale)) * (1.0 + artifact_projectile_size_multiplier), float(shot.get("explosion_scale", weapon.explosion_radius_scale)) * (1.0 + artifact_explosion_radius_multiplier), true, effective_weapon_range)
			weapon_shot_event_count += 1
			_trigger_items("on_weapon_shot", {"direction": direction, "weapon": weapon.weapon_id, "shot_index": weapon_shot_event_count})
			_trigger_items("on_volley", {"direction": direction, "weapon": weapon.weapon_id, "shot_index": weapon_shot_event_count})
	if drone_level > 0:
		var drone_target := _get_nearest_enemy(720.0)
		attack_timer -= delta
		if attack_timer <= 0.0 and is_instance_valid(drone_target):
			_spawn_projectile(player.global_position.direction_to(drone_target.global_position), "bullet", base_damage * 0.45, player.global_position, 720.0)
			attack_timer = maxf(0.2, 0.7 / float(drone_level))


func _perform_melee_attack(weapon: Node2D, direction: Vector2, base_damage: float) -> void:
	var hit_count := 0
	var attack_range := (float(weapon.weapon_range) + float(weapon.weapon_tier - 1) * 8.0) * maxf(0.25, 1.0 + artifact_weapon_range_multiplier)
	var half_arc := 1.12 + float(weapon.weapon_tier - 1) * 0.07
	for enemy in enemies.get_children():
		if not is_instance_valid(enemy) or bool(enemy.get("is_dead")):
			continue
		var offset: Vector2 = enemy.global_position - player.global_position
		var distance := offset.length()
		if distance > attack_range or distance < 0.01:
			continue
		if absf(wrapf(offset.angle() - direction.angle(), -PI, PI)) > half_arc:
			continue
		enemy.take_damage(base_damage * float(weapon.damage_scale))
		hit_count += 1
	weapon.muzzle_flash = 0.16 if hit_count > 0 else 0.08
	weapon.queue_redraw()


func _deploy_turret(position: Vector2, duration: float, power: float, interval: float, tint: Color, max_range: float = 430.0, support: bool = true) -> void:
	var turret: Node2D = TurretScript.new()
	world.add_child(turret)
	turret.global_position = position
	turret.max_range = max_range
	turret.configure(enemies, duration, power, interval, tint)
	turret.add_to_group("support_turret" if support else "active_turret")
	turret.fire_requested.connect(_on_turret_fire)


func _on_turret_fire(origin: Vector2, direction: Vector2, shot_damage: float, shot_speed: float, projectile_kind: String) -> void:
	_spawn_projectile(direction, projectile_kind, shot_damage, origin, shot_speed)


func _spawn_projectile(direction: Vector2, kind: String = "bullet", shot_damage: float = -1.0, origin: Variant = null, shot_speed: float = -1.0, pierce: int = 0, curve_rate: float = 0.0, size_scale: float = 1.0, explosion_scale: float = 1.0, trigger_spawn_event: bool = true, max_distance_override: float = -1.0) -> void:
	var spawn_started_usec := Time.get_ticks_usec()
	if direction.length_squared() < 0.0001 or not is_instance_valid(projectiles):
		return
	var projectile := ProjectileScript.new()
	projectile.top_level = true
	projectile.set_projectile_kind(kind)
	var spawn_origin: Vector2 = origin if origin is Vector2 else player.global_position
	projectile.global_position = spawn_origin
	var final_damage := shot_damage if shot_damage > 0.0 else damage * (1.0 + artifact_damage_multiplier)
	var critical_tier := _roll_critical_tier(crit_chance + artifact_luck * 0.01)
	var was_critical := critical_tier > 0
	if was_critical:
		final_damage *= (1.0 + float(critical_tier)) * maxf(0.1, 1.0 + artifact_crit_damage_multiplier)
	projectile.configure(direction, final_damage, was_critical, pierce, curve_rate)
	projectile.critical_tier = critical_tier
	projectile.projectile_size_scale = maxf(0.25, size_scale)
	projectile.explosion_radius_scale = maxf(0.25, explosion_scale)
	projectile.scale = Vector2.ONE * projectile.projectile_size_scale
	if shot_speed > 0.0:
		projectile.speed = shot_speed
	if max_distance_override > 0.0:
		projectile.max_distance = max_distance_override
	projectile.life = maxf(projectile.life, projectile.max_distance / maxf(1.0, projectile.speed) + 0.1)
	projectile.hit_enemy.connect(_on_projectile_hit)
	projectile.explosion_requested.connect(_on_projectile_explosion)
	if kind == "thrown":
		projectile.return_target = player
	# Enter the tree only after every simulation and visual field is initialized.
	projectiles.add_child(projectile)
	projectile_spawn_event_count += 1
	if trigger_spawn_event:
		_trigger_items("on_projectile_spawn", {"direction": direction.normalized(), "origin": spawn_origin, "kind": kind, "damage": final_damage, "speed": projectile.speed, "pierce": pierce, "spawn_index": projectile_spawn_event_count, "size_scale": projectile.projectile_size_scale, "explosion_scale": projectile.explosion_radius_scale, "max_distance": projectile.max_distance})
	if profiler_enabled:
		runtime_profiler.record_sample("projectile_spawn", float(Time.get_ticks_usec() - spawn_started_usec) / 1000.0)


func _roll_critical_tier(chance: float) -> int:
	var safe_chance := maxf(0.0, chance)
	var guaranteed_tier := int(floor(safe_chance))
	var fractional_tier := safe_chance - float(guaranteed_tier)
	return guaranteed_tier + (1 if randf() < fractional_tier else 0)


func _on_enemy_died(world_position: Vector2, xp_value: int) -> void:
	kills += 1
	var previous_kill_heal_budget := kill_heal_budget
	kill_heal_budget = max_hp * 0.015
	var material_reward := 1
	if xp_value >= 8:
		bosses_killed += 1
		material_reward = 12
	elif xp_value >= 3:
		material_reward = 2
	materials += maxi(1, int(round(float(material_reward) * harvest_multiplier)))
	item_kills_this_wave += 1
	_trigger_items("on_kill", {"position": world_position})
	if lifesteal > 0.0:
		_apply_kill_heal(lifesteal)
	kill_heal_budget = previous_kill_heal_budget
	var orb := OrbScript.new()
	orbs.add_child(orb)
	orb.global_position = world_position
	orb.value = xp_value
	orb.setup(player, xp_magnet)
	_mark_test_start("first_kill")
	_check_test_end("first_kill")


func _update_contact_damage(delta: float) -> void:
	contact_timer -= delta
	if contact_timer > 0.0:
		return
	for enemy in enemies.get_children():
		var radius := 1250.0 if enemy.get("enemy_kind") == "boss" else 850.0
		if player.global_position.distance_squared_to(enemy.global_position) < radius:
			if randf() < dodge_chance:
				_trigger_items("on_dodge", {"position": enemy.global_position})
				contact_timer = 0.25
				return
			var hit := _get_enemy_contact_damage() * (1.0 - armor)
			if guardian_shield > 0.0:
				hit *= 0.25
			if enemy.get("enemy_kind") == "boss":
				hit *= 1.8
			player_hp = maxf(0.0, player_hp - hit)
			contact_timer = 0.90
			if player_hp <= 0.0:
				_show_game_over()
			return


func _collect_xp() -> void:
	for orb in orbs.get_children():
		if not is_equal_approx(orb.magnet_radius, xp_magnet):
			orb.magnet_radius = xp_magnet
		if orb.global_position.distance_squared_to(player.global_position) <= 625.0:
			xp += orb.value
			orb.queue_free()
			if xp >= xp_to_next and not level_up_active:
				_show_level_up()
				return


func _update_character_ability(delta: float) -> void:
	if selected_character == "mechanic":
		return
	character_ability_timer -= delta
	guardian_shield = maxf(0.0, guardian_shield - delta)
	if character_ability_timer > 0.0:
		return
	match selected_character:
		"idol":
			for enemy in enemies.get_children():
				if enemy.global_position.distance_squared_to(player.global_position) <= 190.0 * 190.0:
					enemy.apply_stun(1.1)
					enemy.take_damage(damage * 1.4)
		"guardian":
			guardian_shield = 4.0
		"mechanic":
			player_hp = minf(max_hp, player_hp + max_hp * 0.12)
	character_ability_timer = 12.0 if selected_character == "idol" else 18.0


func _update_world_events(delta: float) -> void:
	event_timer -= delta
	if event_timer > 0.0 or is_instance_valid(active_event):
		return
	var kinds := ["supply", "shrine", "meteor", "rescue"]
	var event := WorldEventScript.new()
	event.setup(kinds.pick_random())
	var angle := randf() * TAU
	world.add_child(event)
	world_events_spawned += 1
	event.global_position = player.global_position + Vector2.RIGHT.rotated(angle) * randf_range(170.0, 260.0)
	event.resolved.connect(_on_world_event_resolved)
	active_event = event
	event_timer = randf_range(42.0, 58.0)


func _on_world_event_resolved(kind: String, _position: Vector2) -> void:
	world_events_resolved += 1
	world_event_counts[kind] = int(world_event_counts.get(kind, 0)) + 1
	match kind:
		"supply":
			materials += 8 + wave
			player_hp = minf(max_hp, player_hp + 12.0)
		"shrine":
			artifact_damage_multiplier += 0.12
			_trigger_items("on_event", {"kind": kind})
		"meteor":
			for enemy in enemies.get_children():
				if enemy.global_position.distance_squared_to(player.global_position) < 260.0 * 260.0:
					enemy.take_damage(damage * 5.0)
		"rescue":
			player_hp = minf(max_hp, player_hp + max_hp * 0.28)
	_update_hud()


func _get_effective_regen() -> float:
	# Diminishing returns keep stacked healing useful without making contact damage irrelevant.
	var soft_cap := maxf(2.0, max_hp * 0.045)
	return regen / (1.0 + regen / soft_cap)


func _apply_kill_heal(amount: float) -> void:
	var restored := minf(maxf(0.0, amount), kill_heal_budget)
	kill_heal_budget = maxf(0.0, kill_heal_budget - restored)
	player_hp = minf(max_hp, player_hp + restored)


func _get_enemy_health_scale() -> float:
	var geometric_late_pressure := pow(1.06, maxf(0.0, float(wave - 20)))
	return (1.0 + wave * 0.14) * clampf(adaptive_difficulty, 0.78, 1.65) * geometric_late_pressure


func _get_enemy_contact_damage() -> float:
	# Contact pressure continues to rise in long runs, but remains deterministic and readable.
	var early_pressure := 1.0 + minf(float(wave), 20.0) * 0.035
	var geometric_late_pressure := pow(1.035, maxf(0.0, float(wave - 20)))
	return 5.0 * clampf(adaptive_difficulty, 0.78, 1.65) * early_pressure * geometric_late_pressure


func _update_adaptive_difficulty() -> void:
	var health_ratio := clampf(player_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var cleared_kills := maxi(0, kills - wave_start_kills)
	var clear_ratio := clampf(float(cleared_kills) / maxf(float(wave_kill_target), 1.0), 0.0, 1.0)
	var health_score := clampf((health_ratio - 0.25) / 0.75, 0.0, 1.0)
	var damage_limit := maxf(20.0, max_hp * 0.55)
	var damage_score := 1.0 - clampf(wave_damage_taken / damage_limit, 0.0, 1.0)
	var performance_score := health_score * 0.45 + clear_ratio * 0.35 + damage_score * 0.20
	var fast_clear_bonus := 0.08 if wave_time < wave_duration * 0.55 and clear_ratio >= 0.95 else 0.0
	adaptive_target = clampf(0.82 + (performance_score - 0.50) * 0.85 + fast_clear_bonus, 0.75, 1.50)
	# A damped controller reacts to the completed round, not lifetime kill totals.
	difficulty_trend = lerpf(difficulty_trend, adaptive_target - adaptive_difficulty, 0.35)
	adaptive_difficulty = clampf(adaptive_difficulty + difficulty_trend * 0.35, 0.78, 1.65)
	previous_wave_hp = player_hp

func _check_wave_complete() -> void:
	var all_enemies_defeated := wave_enemies_spawned >= wave_kill_target and enemies.get_child_count() == 0
	if not all_enemies_defeated and wave_time < wave_duration:
		return
	_finish_wave()


func _finish_wave() -> void:
	if shop_active or game_over:
		return
	# Take the performance sample before advancing the wave counter or clearing its target.
	_update_adaptive_difficulty()
	for enemy in enemies.get_children():
		enemy.queue_free()
	for projectile in projectiles.get_children():
		projectile.queue_free()
	player.bot_direction = Vector2.ZERO
	wave_banner.text = "ВОЛНА ЗАВЕРШЕНА  •  ПЕРЕДЫШКА"
	wave_banner.visible = true
	banner_timer = 3.0
	player_hp = minf(max_hp, player_hp + 12.0)
	var harvest_bonus := maxi(0, int(ceil((wave_duration - wave_time) * 0.12 * harvest_multiplier)))
	materials += harvest_bonus
	wave += 1
	wave_enemies_spawned = 0
	wave_kill_target = 0
	intermission = 0.0
	if _check_test_end("wave"):
		return
	_open_shop(harvest_bonus)

func _open_shop(harvest_bonus: int) -> void:
	shop_active = true
	shop_reroll_count = 0
	shop_reroll_cost = 3
	shop_free_reroll_used = false
	shop_category = "artifact_passive"
	shop_offer_groups.clear()
	shop_tab_buttons.clear()
	for category in ["weapon", "upgrade", "artifact_passive", "artifact_active", "artifact_unique"]:
		shop_offer_groups[category] = _generate_shop_offers(category)
	shop_offers.clear()
	for offer in shop_offer_groups.get(shop_category, []):
		shop_offers.append(offer.duplicate(true))
	get_tree().paused = true
	shop_panel = PanelContainer.new()
	_fit_center_panel(shop_panel, Vector2(520.0, 450.0))
	shop_panel.custom_minimum_size = Vector2(520, 450)
	shop_panel.add_theme_stylebox_override("panel", _panel_style(Color("#303b3a"), Color("#e6b85c")))
	ui_root.add_child(shop_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	shop_panel.add_child(stack)
	var title := Label.new()
	title.text = "ЛАВКА МЕХАНИКА  •  ПОДГОТОВКА К ВОЛНЕ %d" % wave
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("#f2c56f"))
	stack.add_child(title)
	shop_summary_label = Label.new()
	shop_summary_label.text = "Материалы: %d   •   Бонус за раннее завершение: +%d" % [materials, harvest_bonus]
	shop_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_summary_label.add_theme_color_override("font_color", Color("#9ed9c9"))
	stack.add_child(shop_summary_label)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	stack.add_child(tabs)
	var tab_definitions := [
		{"id":"weapon", "title":"ОРУЖ."},
		{"id":"upgrade", "title":"СТАТЫ"},
		{"id":"artifact_passive", "title":"ПАСС."},
		{"id":"artifact_active", "title":"АКТИВ."},
		{"id":"artifact_unique", "title":"УНИК."}
	]
	for tab_data in tab_definitions:
		var category_id := str(tab_data.id)
		var tab_button := Button.new()
		tab_button.text = str(tab_data.title)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.custom_minimum_size = Vector2(0, 30)
		tab_button.add_theme_font_size_override("font_size", 8)
		tab_button.pressed.connect(_select_shop_category.bind(category_id))
		shop_tab_buttons[category_id] = tab_button
		tabs.add_child(tab_button)
	var offer_list := VBoxContainer.new()
	offer_list.name = "OfferList"
	offer_list.add_theme_constant_override("separation", 7)
	stack.add_child(offer_list)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	stack.add_child(footer)
	shop_reroll_button = Button.new()
	shop_reroll_button.custom_minimum_size = Vector2(180, 38)
	shop_reroll_button.pressed.connect(_reroll_shop)
	footer.add_child(shop_reroll_button)
	var continue_button := Button.new()
	continue_button.text = "НАЧАТЬ ВОЛНУ"
	continue_button.custom_minimum_size = Vector2(280, 38)
	continue_button.pressed.connect(_close_shop)
	footer.add_child(continue_button)
	_refresh_shop_ui()
	if bot_enabled:
		get_tree().create_timer(0.55, true, false, true).timeout.connect(_bot_shop_turn)
	_check_test_end("shop")

func _refresh_shop_ui() -> void:
	if not is_instance_valid(shop_panel):
		return
	var category_titles := {
		"weapon":"ОРУЖ.",
		"upgrade":"СТАТЫ",
		"artifact_passive":"ПАСС.",
		"artifact_active":"АКТИВ.",
		"artifact_unique":"УНИК."
	}
	var stack := shop_panel.get_child(0) as VBoxContainer
	shop_summary_label.text = "LVL %d · XP %d/%d   •   МАТЕРИАЛЫ %d" % [level, xp, xp_to_next, materials]
	for category in shop_tab_buttons.keys():
		var tab_button := shop_tab_buttons[category] as Button
		if is_instance_valid(tab_button):
			var category_offers: Array = shop_offer_groups.get(category, [])
			var available_count := 0
			for category_offer in category_offers:
				if not bool(category_offer.get("bought", false)):
					available_count += 1
			tab_button.text = "%s · %d" % [str(category_titles.get(category, category)), available_count]
			tab_button.disabled = str(category) == shop_category
	var offer_list := stack.get_node("OfferList") as VBoxContainer
	for child in offer_list.get_children():
		child.queue_free()
	for index in range(shop_offers.size()):
		var offer: Dictionary = shop_offers[index]
		var button := Button.new()
		var bought := bool(offer.get("bought", false))
		button.text = ""
		button.custom_minimum_size = Vector2(470, 64)
		button.disabled = bought or materials < int(offer["cost"])
		var rarity_color := Color("#d4b16d")
		match str(offer["rarity"]):
			"Редкое": rarity_color = Color("#82c7bb")
			"Эпическое": rarity_color = Color("#b39bd4")
			"Легендарное": rarity_color = Color("#ed9f77")
		button.add_theme_stylebox_override("normal", _button_style(Color("#3a4847"), rarity_color))
		button.add_theme_stylebox_override("hover", _button_style(Color("#4b5c55"), rarity_color.lightened(0.2)))
		button.add_theme_stylebox_override("disabled", _button_style(Color("#303a39"), Color("#59625c")))
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.offset_top = 3
		row.offset_bottom = -3
		row.add_theme_constant_override("separation", 12)
		button.add_child(row)
		var icon := ItemIconScript.new()
		icon.item_id = str(offer["id"])
		icon.icon_size = 44.0
		row.add_child(icon)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_constant_override("separation", 2)
		row.add_child(details)
		var title_label := Label.new()
		title_label.text = "%s  •  %s" % ["КУПЛЕНО" if bought else str(offer["rarity"]).to_upper(), str(offer["title"])]
		title_label.add_theme_color_override("font_color", rarity_color)
		title_label.add_theme_font_size_override("font_size", 13)
		details.add_child(title_label)
		var description_label := Label.new()
		description_label.text = str(offer["description"])
		description_label.add_theme_font_size_override("font_size", 10)
		description_label.add_theme_color_override("font_color", Color("#d1d1c2"))
		details.add_child(description_label)
		var cost_label := Label.new()
		cost_label.text = "%d МАТЕРИАЛОВ" % int(offer["cost"])
		cost_label.add_theme_color_override("font_color", Color("#f0c979"))
		cost_label.add_theme_font_size_override("font_size", 10)
		details.add_child(cost_label)
		var pin_button := Button.new()
		var is_pinned := _is_shop_offer_pinned(shop_category, index)
		pin_button.text = "📌" if is_pinned else "ЗАКРЕПИТЬ"
		pin_button.tooltip_text = "Оставить этот предмет в том же слоте следующего магазина" if not is_pinned else "Открепить предмет"
		pin_button.custom_minimum_size = Vector2(68, 34)
		pin_button.add_theme_font_size_override("font_size", 9)
		pin_button.disabled = bought
		pin_button.pressed.connect(_toggle_shop_pin.bind(shop_category, index))
		row.add_child(pin_button)
		button.pressed.connect(_buy_shop_item.bind(index))
		offer_list.add_child(button)
	shop_reroll_button.text = "ОБНОВИТЬ БЕСПЛАТНО" if not shop_free_reroll_used else "ОБНОВИТЬ  •  %d" % shop_reroll_cost
	shop_reroll_button.disabled = (shop_free_reroll_used and materials < shop_reroll_cost) or shop_offers.is_empty()

func _buy_shop_item(index: int) -> void:
	if index < 0 or index >= shop_offers.size():
		return
	var offer: Dictionary = shop_offers[index]
	var item_id := str(offer.get("id", ""))
	var cost := int(offer.get("cost", 0))
	if bool(offer.get("bought", false)) or materials < cost or not _can_purchase_shop_item(item_id):
		return
	materials -= cost
	offer["bought"] = true
	if _is_shop_offer_pinned(shop_category, index):
		_unpin_shop_offer(shop_category, index)
	shop_offers[index] = offer
	shop_offer_groups[shop_category] = shop_offers.duplicate(true)
	_apply_shop_upgrade(item_id)
	_refresh_shop_ui()
	_update_hud()

func _apply_shop_upgrade(upgrade_id: String) -> void:
	if upgrade_id.begins_with("weapon_"):
		var weapon_id := upgrade_id.trim_prefix("weapon_")
		if player.add_weapon(weapon_id):
			inventory[upgrade_id] = int(inventory.get(upgrade_id, 0)) + 1
			_refresh_player_equipment()
		return
	var artifact := _get_item_definition(upgrade_id)
	if not artifact.is_empty():
		var owned := int(inventory.get(upgrade_id, 0))
		if owned >= int(artifact.get("max_stack", 99)):
			return
		inventory[upgrade_id] = owned + 1
		bot_upgrade_history.append(upgrade_id)
		_sync_active_artifact_selection()
		_recalculate_artifact_bonuses()
		_refresh_player_equipment()
		return
	bot_upgrade_history.append(upgrade_id)
	inventory[upgrade_id] = int(inventory.get(upgrade_id, 0)) + 1
	match upgrade_id:
		"damage": damage += 1.0
		"speed":
			player_base_move_speed *= 1.10
			player.move_speed = player_base_move_speed * (1.0 + artifact_move_speed_multiplier)
		"rate": attack_interval *= 0.90
		"health":
			max_hp += 20.0
			player_hp = minf(max_hp, player_hp + 20.0)
		"magnet": xp_magnet *= 1.30
		"dodge": _add_dodge_chance(0.07)
		"harvest": harvest_multiplier *= 1.25
		"lifesteal": lifesteal += 0.5
		"multishot": multishot += 1
		"armor": armor = minf(0.65, armor + 0.12)
		"regen": regen += 0.7
		"crit": crit_chance = minf(5.0, crit_chance + 0.06)
		"drone": drone_level += 1
	_refresh_player_equipment()


func _reroll_shop() -> void:
	if shop_category.is_empty() or shop_offers.is_empty():
		return
	if shop_free_reroll_used:
		if materials < shop_reroll_cost:
			return
		materials -= shop_reroll_cost
		shop_reroll_cost += 2
	else:
		shop_free_reroll_used = true
	shop_reroll_count += 1
	shop_offers = _generate_shop_offers(shop_category)
	shop_offer_groups[shop_category] = shop_offers.duplicate(true)
	_refresh_shop_ui()
	_update_hud()


func _is_shop_offer_pinned(category: String, index: int) -> bool:
	var stored_pins: Variant = shop_pinned_offers.get(category, [])
	var pinned_entries: Array = stored_pins if stored_pins is Array else ([stored_pins] if stored_pins is Dictionary else [])
	for pinned_entry in pinned_entries:
		if pinned_entry is Dictionary and int(pinned_entry.get("index", -1)) == index:
			return true
	return false


func _unpin_shop_offer(category: String, index: int) -> void:
	var stored_pins: Variant = shop_pinned_offers.get(category, [])
	var pinned_entries: Array = stored_pins if stored_pins is Array else ([stored_pins] if stored_pins is Dictionary else [])
	var remaining_pins: Array[Dictionary] = []
	for pinned_entry in pinned_entries:
		if pinned_entry is Dictionary and int(pinned_entry.get("index", -1)) != index:
			remaining_pins.append(pinned_entry.duplicate(true))
	if remaining_pins.is_empty():
		shop_pinned_offers.erase(category)
	else:
		shop_pinned_offers[category] = remaining_pins


func _toggle_shop_pin(category: String, index: int) -> void:
	if category != shop_category or index < 0 or index >= shop_offers.size():
		return
	var offer: Dictionary = shop_offers[index]
	if bool(offer.get("bought", false)):
		return
	if _is_shop_offer_pinned(category, index):
		_unpin_shop_offer(category, index)
	else:
		var stored_pins: Variant = shop_pinned_offers.get(category, [])
		var pinned_entries: Array = stored_pins if stored_pins is Array else ([stored_pins] if stored_pins is Dictionary else [])
		if pinned_entries.size() >= 3:
			return
		pinned_entries.append({"index": index, "offer": offer.duplicate(true)})
		shop_pinned_offers[category] = pinned_entries
	_refresh_shop_ui()

func _configure_benchmark_loadout() -> void:
	for existing_weapon in player.weapon_nodes.duplicate():
		player.weapon_nodes.erase(existing_weapon)
		existing_weapon.queue_free()
	inventory.clear()
	if player.add_weapon(benchmark_weapon_id):
		var benchmark_weapon: Node2D = player.weapon_nodes.back()
		benchmark_weapon.set_tier(benchmark_weapon_tier)
		inventory["weapon_" + benchmark_weapon_id] = 1
	else:
		push_error("Unknown benchmark weapon id: " + benchmark_weapon_id)
	player._rearrange_weapons()
	_refresh_player_equipment()


func _bot_shop_turn() -> void:
	if not shop_active or not bot_enabled:
		return
	if benchmark_mode:
		_close_shop()
		return
	var previous_category := shop_category
	var purchases := 0
	if bot_random_mode:
		while purchases < 9:
			var affordable: Array[Dictionary] = []
			for category_value in shop_offer_groups.keys():
				var category_id := str(category_value)
				var offers: Array = shop_offer_groups[category_id]
				for index in range(offers.size()):
					var offer: Dictionary = offers[index]
					if not bool(offer.get("bought", false)) and materials >= int(offer.get("cost", 0)):
						affordable.append({"category": category_id, "index": index})
			if affordable.is_empty():
				break
			var selected: Dictionary = affordable.pick_random()
			_select_shop_category(str(selected.category))
			_buy_shop_item(int(selected.index))
			purchases += 1
		_select_shop_category(previous_category)
		_close_shop()
		return
	while purchases < 9:
		var best_category := ""
		var best_index := -1
		var best_score := -INF
		for category_value in shop_offer_groups.keys():
			var category_id := str(category_value)
			var offers: Array = shop_offer_groups[category_id]
			for index in range(offers.size()):
				var offer: Dictionary = offers[index]
				if bool(offer.get("bought", false)) or materials < int(offer.get("cost", 0)):
					continue
				var score := _bot_upgrade_score(offer) - float(offer.get("cost", 0)) * 0.22
				if score > best_score:
					best_score = score
					best_category = category_id
					best_index = index
		if best_index < 0:
			break
		_select_shop_category(best_category)
		_buy_shop_item(best_index)
		purchases += 1
	_select_shop_category(previous_category)
	_close_shop()

func _close_shop() -> void:
	if not shop_active:
		return
	shop_active = false
	if is_instance_valid(shop_panel):
		shop_panel.queue_free()
	get_tree().paused = false
	intermission = 0.0
	_start_wave()
	_update_hud()


func _bot_intermission_update() -> void:
	if bot_random_mode:
		bot_random_timer -= get_process_delta_time()
		if bot_random_timer <= 0.0:
			bot_random_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
			bot_random_timer = randf_range(0.35, 1.1)
		player.bot_enabled = true
		player.bot_direction = bot_random_direction
		return
	# Stay still during downtime unless there is nearby experience to collect.
	var nearest_orb: Node2D
	var nearest_distance := INF
	for orb in orbs.get_children():
		var distance := player.global_position.distance_squared_to(orb.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_orb = orb
	var movement := Vector2.ZERO
	if is_instance_valid(nearest_orb) and nearest_distance < pow(xp_magnet + 260.0, 2.0):
		movement = player.global_position.direction_to(nearest_orb.global_position)
	player.bot_enabled = true
	player.bot_direction = movement


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if menu_active or shop_active or level_up_active or game_over:
				return
			if pause_active:
				_resume_game()
			else:
				_pause_game()
			return
		if event.keycode == KEY_I:
			if not menu_active and not shop_active and not level_up_active and not game_over and not pause_active:
				_toggle_inventory()
			return
		if event.keycode == KEY_Q and not menu_active and not shop_active and not level_up_active and not game_over and not pause_active and not inventory_active:
			_activate_artifact()
			return
		if event.keycode == KEY_E and not menu_active and not shop_active and not level_up_active and not game_over and not pause_active and not inventory_active:
			_cycle_active_artifact()
			return
		if event.keycode == KEY_F6:
			bot_enabled = not bot_enabled
			player.bot_enabled = bot_enabled
			player.bot_direction = Vector2.ZERO
			_write_bot_report(false)
			_update_hud()
			return
	_update_hud()

func _show_main_menu() -> void:
	menu_active = true
	get_tree().paused = true
	main_menu_panel = PanelContainer.new()
	_fit_center_panel(main_menu_panel, Vector2(520.0, 600.0))
	main_menu_panel.custom_minimum_size = Vector2(520, 600)
	main_menu_panel.add_theme_stylebox_override("panel", _panel_style(Color("#26363a"), Color("#d5a85e")))
	ui_root.add_child(main_menu_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	main_menu_panel.add_child(stack)
	var title := Label.new()
	title.text = "LAST STAND"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#f5ead5"))
	stack.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "СОБИРАЙ РЕСУРСЫ  •  СОБИРАЙ СБОРКУ  •  ВЫЖИВАЙ"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("#e8b96d"))
	stack.add_child(subtitle)
	var separator := HSeparator.new()
	stack.add_child(separator)
	var description := Label.new()
	description.text = "Начни с пистолета, собирай арсенал и объединяй одинаковое оружие.\nВыбирай бойца и арену. Каждая пятая волна — босс."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", Color("#d4d0bf"))
	stack.add_child(description)
	var character_select := OptionButton.new()
	character_select.add_item("Механик — универсал", 0)
	character_select.add_item("Айдол-заражённая — скорость и импульс", 1)
	character_select.add_item("Страж — броня и стойкость", 2)
	character_select.item_selected.connect(_on_character_selected)
	stack.add_child(character_select)
	var map_select := OptionButton.new()
	map_select.add_item("Случайная арена", 0)
	map_select.add_item("Свалка", 1)
	map_select.add_item("Заражённый город", 2)
	map_select.add_item("Лаборатория", 3)
	map_select.item_selected.connect(_on_map_selected)
	stack.add_child(map_select)
	var controls := Label.new()
	controls.text = "WASD / стрелки — движение\nВсе установленные оружия наводятся автоматически\nQ — применить активный артефакт  •  E — сменить предмет  •  F6 — автопилот  •  ESC — пауза"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color("#a7ada2"))
	stack.add_child(controls)
	var start_button := Button.new()
	start_button.text = "НАЧАТЬ ЗАБЕГ"
	start_button.custom_minimum_size = Vector2(0, 52)
	start_button.add_theme_font_size_override("font_size", 18)
	start_button.pressed.connect(_start_game_from_menu)
	if _has_saved_run():
		var continue_button := Button.new()
		continue_button.text = "ПРОДОЛЖИТЬ ЗАБЕГ"
		continue_button.custom_minimum_size = Vector2(0, 46)
		continue_button.pressed.connect(_continue_saved_run)
		stack.add_child(continue_button)
	stack.add_child(start_button)
	var settings_button := Button.new()
	settings_button.text = "НАСТРОЙКИ"
	settings_button.custom_minimum_size = Vector2(0, 40)
	settings_button.pressed.connect(_show_settings)
	stack.add_child(settings_button)


func _on_character_selected(index: int) -> void:
	var ids := ["mechanic", "idol", "guardian"]
	selected_character = ids[clampi(index, 0, ids.size() - 1)]


func _on_map_selected(index: int) -> void:
	var ids := ["random", "scrapyard", "city", "laboratory"]
	selected_map = ids[clampi(index, 0, ids.size() - 1)]


func _apply_character() -> void:
	var character := CharacterCatalog.get_character(selected_character)
	selected_character = str(character.id)
	max_hp = float(character.hp)
	player_hp = max_hp
	player.move_speed = float(character.speed)
	player_base_move_speed = player.move_speed
	damage = float(character.damage)
	armor = float(character.armor)
	player.set_character_visual(selected_character)


func _start_game_from_menu() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))
	_apply_character()
	current_map = selected_map if selected_map != "random" else ["scrapyard", "city", "laboratory"].pick_random()
	var arena := world.get_node_or_null("Arena")
	if is_instance_valid(arena):
		arena.set_map_theme(current_map)
	if is_instance_valid(main_menu_panel):
		main_menu_panel.queue_free()
	menu_active = false
	get_tree().paused = false
	_start_wave()
	_update_hud()


func _pause_game() -> void:
	pause_active = true
	get_tree().paused = true
	pause_panel = PanelContainer.new()
	_fit_center_panel(pause_panel, Vector2(380.0, 300.0))
	pause_panel.custom_minimum_size = Vector2(380, 300)
	pause_panel.add_theme_stylebox_override("panel", _panel_style(Color("#303b3a"), Color("#84cbb7")))
	ui_root.add_child(pause_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	pause_panel.add_child(stack)
	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	stack.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "ПРОДОЛЖИТЬ  [ESC]"
	resume_button.custom_minimum_size = Vector2(0, 44)
	resume_button.pressed.connect(_resume_game)
	stack.add_child(resume_button)
	var settings_button := Button.new()
	settings_button.text = "НАСТРОЙКИ"
	settings_button.custom_minimum_size = Vector2(0, 40)
	settings_button.pressed.connect(_show_settings)
	stack.add_child(settings_button)
	var restart_button := Button.new()
	restart_button.text = "НАЧАТЬ ЗАНОВО"
	restart_button.custom_minimum_size = Vector2(0, 44)
	restart_button.pressed.connect(func(): get_tree().reload_current_scene())
	stack.add_child(restart_button)
	var menu_button := Button.new()
	menu_button.text = "В ГЛАВНОЕ МЕНЮ"
	menu_button.custom_minimum_size = Vector2(0, 44)
	menu_button.pressed.connect(func(): get_tree().reload_current_scene())
	stack.add_child(menu_button)


func _resume_game() -> void:
	if is_instance_valid(pause_panel):
		pause_panel.queue_free()
	pause_active = false
	get_tree().paused = false


func _show_level_up() -> void:
	level_up_active = true
	get_tree().paused = true
	level_up_panel = PanelContainer.new()
	var panel := level_up_panel
	_fit_center_panel(panel, Vector2(480.0, 380.0))
	panel.custom_minimum_size = Vector2(480, 380)
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#303b3a"), Color("#84cbb7")))
	ui_root.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 9)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "УРОВЕНЬ %d  •  ВЫБЕРИ УЛУЧШЕНИЕ" % (level + 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#e8fff9"))
	stack.add_child(title)
	var hint := Label.new()
	hint.text = "БЕСПЛАТНОЕ УЛУЧШЕНИЕ ЗА ОПЫТ  •  МАГАЗИН РАБОТАЕТ ОТДЕЛЬНО"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	stack.add_child(hint)
	var choices := UPGRADES.duplicate()
	choices.shuffle()
	for index in range(3):
		var upgrade: Dictionary = choices[index]
		var button := Button.new()
		button.text = ""
		button.custom_minimum_size = Vector2(430, 72)
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.offset_top = 3
		row.offset_bottom = -3
		row.add_theme_constant_override("separation", 12)
		button.add_child(row)
		var icon := ItemIconScript.new()
		icon.item_id = str(upgrade["id"])
		icon.icon_size = 52.0
		row.add_child(icon)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_constant_override("separation", 2)
		row.add_child(details)
		var upgrade_title := Label.new()
		upgrade_title.text = "[%s] %s" % [str(upgrade["rarity"]).to_upper(), str(upgrade["title"])]
		upgrade_title.add_theme_color_override("font_color", Color("#e9c477"))
		upgrade_title.add_theme_font_size_override("font_size", 13)
		details.add_child(upgrade_title)
		var upgrade_description := Label.new()
		upgrade_description.text = str(upgrade["description"])
		upgrade_description.add_theme_font_size_override("font_size", 10)
		upgrade_description.add_theme_color_override("font_color", Color("#d1d1c2"))
		details.add_child(upgrade_description)
		button.pressed.connect(_apply_upgrade.bind(upgrade, panel))
		stack.add_child(button)
	if bot_enabled and bot_random_mode:
		get_tree().create_timer(0.35, true, false, true).timeout.connect(_apply_upgrade.bind(choices.pick_random(), panel))
	elif bot_enabled:
		var best: Dictionary = choices[0]
		var best_score := -INF
		for candidate in choices:
			var candidate_score := _bot_upgrade_score(candidate)
			if candidate_score > best_score:
				best_score = candidate_score
				best = candidate
		get_tree().create_timer(0.35, true, false, true).timeout.connect(_apply_upgrade.bind(best, panel))


func _bot_upgrade_score(upgrade: Dictionary) -> float:
	var upgrade_id := str(upgrade["id"])
	var times_selected := bot_upgrade_history.count(upgrade_id)
	var score := 0.0
	match upgrade_id:
		"damage": score = 8.6 + wave * 0.18 - times_selected * 1.15
		"rate": score = 8.3 + wave * 0.16 - times_selected * 1.25
		"multishot": score = 9.2 + wave * 0.12 - times_selected * 2.4
		"armor": score = 7.4 + (max_hp - player_hp) * 0.055 - times_selected * 1.0
		"regen": score = 7.3 + (max_hp - player_hp) * 0.075 - times_selected * 1.1
		"health": score = 6.8 + (max_hp - player_hp) * 0.065 - times_selected * 0.9
		"drone": score = 8.7 + wave * 0.12 - times_selected * 1.55
		"crit": score = 7.0 + wave * 0.13 - times_selected * 0.85
		"speed": score = 6.6 - times_selected * 0.8
		"magnet": score = 6.1 - times_selected * 0.7
		"dodge": score = 7.8 + wave * 0.12 - times_selected * 1.0
		"harvest": score = 7.1 + wave * 0.15 - times_selected * 0.8
		"lifesteal": score = 7.5 + (max_hp - player_hp) * 0.045 - times_selected * 1.0
	# Small seeded-by-run variation breaks ties without making choices arbitrary.
	return score + randf_range(-1.35, 1.35)


func _apply_upgrade(upgrade: Dictionary, panel: PanelContainer) -> void:
	bot_upgrade_history.append(str(upgrade["id"]))
	var selected_upgrade_id := str(upgrade["id"])
	inventory[selected_upgrade_id] = int(inventory.get(selected_upgrade_id, 0)) + 1
	match upgrade["id"]:
		"damage":
			damage += 1.5
		"speed":
			player_base_move_speed *= 1.15
			player.move_speed = player_base_move_speed * (1.0 + artifact_move_speed_multiplier)
		"rate":
			attack_interval *= 0.85
		"health":
			max_hp += 25
			player_hp = minf(max_hp, player_hp + 25)
		"magnet":
			xp_magnet *= 1.45
		"dodge":
			_add_dodge_chance(0.07)
		"harvest":
			harvest_multiplier *= 1.25
		"lifesteal":
			lifesteal += 0.5
		"multishot":
			multishot += 1
		"armor":
			armor = minf(0.65, armor + 0.20)
		"regen":
			regen += 1.0
		"crit":
			crit_chance = minf(5.0, crit_chance + 0.08)
		"drone":
			drone_level += 1
	_refresh_player_equipment()
	panel.queue_free()
	xp -= xp_to_next
	xp_to_next = int(ceil(xp_to_next * 1.35)) + 2
	level += 1
	level_up_active = false
	get_tree().paused = false
	_update_hud()
	if xp >= xp_to_next:
		_show_level_up()


func _show_game_over() -> void:
	game_over = true
	if _check_test_end("death"):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))
	if bot_enabled:
		_write_bot_report(true)
	get_tree().paused = true
	game_over_panel = PanelContainer.new()
	var panel := game_over_panel
	_fit_center_panel(panel, Vector2(400.0, 250.0))
	panel.custom_minimum_size = Vector2(400, 250)
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#2b1d2b"), Color("#ff8b67")))
	ui_root.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "ЗАБЕГ ОКОНЧЕН"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	stack.add_child(title)
	var summary := Label.new()
	summary.text = "Волна: %d   Уровень: %d\nУбийств: %d   Боссов: %d" % [wave, level, kills, bosses_killed]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(summary)
	var restart := Button.new()
	restart.text = "Начать заново"
	restart.custom_minimum_size = Vector2(0, 42)
	restart.pressed.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	stack.add_child(restart)


func _update_hud(_force: bool = true) -> void:
	if not is_instance_valid(timer_label):
		return
	var seconds := int(elapsed)
	var run_clock := "%02d:%02d" % [int(float(seconds) / 60.0), seconds % 60]
	var timer_text: String
	if intermission > 0.0:
		timer_text = "ЗАБЕГ %s  •  ПЕРЕДЫШКА %02dс" % [run_clock, int(ceil(intermission))]
	else:
		var wave_seconds_left := maxi(0, int(ceil(wave_duration - wave_time)))
		timer_text = "ЗАБЕГ %s  •  ВОЛНА %02dс" % [run_clock, wave_seconds_left]
	if timer_text != _hud_last_timer_text:
		_hud_last_timer_text = timer_text
		timer_label.text = timer_text
	var wave_text := "ВОЛНА  %02d%s" % [wave, "  •  ПЕРЕДЫШКА" if intermission > 0.0 else ""]
	if wave_text != _hud_last_wave_text:
		_hud_last_wave_text = wave_text
		wave_label.text = wave_text
	var stats_text := "УРОВЕНЬ %d   УБИЙСТВ %d   БОССОВ %d   МАТЕРИАЛЫ %d   УГРОЗА x%.2f" % [level, kills, bosses_killed, materials, adaptive_difficulty]
	if stats_text != _hud_last_stats_text:
		_hud_last_stats_text = stats_text
		stats_label.text = stats_text
	var hp_text := "ЗДОРОВЬЕ  %d / %d" % [int(player_hp), int(max_hp)]
	if hp_text != _hud_last_hp_text:
		_hud_last_hp_text = hp_text
		hp_label.text = hp_text
	if not is_equal_approx(xp_bar.max_value, float(xp_to_next)):
		xp_bar.max_value = xp_to_next
	if not is_equal_approx(xp_bar.value, float(xp)):
		xp_bar.value = xp
	var xp_text := "ОПЫТ  %d / %d" % [xp, xp_to_next]
	if xp_text != _hud_last_xp_text:
		_hud_last_xp_text = xp_text
		xp_label.text = xp_text
	var ammo_summary := ""
	var short_weapon_names := {"sidearm":"Пист", "shotgun":"Дроб", "railgun":"Рельс", "orbital":"Эхо", "flamethrower":"Огонь", "tesla_coil":"Тесла", "grenade_launcher":"Гран", "artillery":"Арт", "boomerang":"Лезв", "scrap_blade":"Клин"}
	for weapon in player.weapon_nodes:
		var reload_mark := "↻" if float(weapon.reload_remaining) > 0.0 else ""
		var ammo_value := "∞" if bool(weapon.get("is_melee")) else "%d/%d" % [int(weapon.ammo), int(weapon.ammo_capacity)]
		var ammo_text := "%s T%d R%.0f %s%s" % [str(short_weapon_names.get(str(weapon.weapon_id), weapon.weapon_id)), int(weapon.weapon_tier), float(weapon.weapon_range), ammo_value, reload_mark]
		ammo_summary += ("  ·  " if not ammo_summary.is_empty() else "") + ammo_text
	var weapon_text := "АРСЕНАЛ: %d  •  УРОН %.1f  •  БОТ %s [F6]\nБОЕЗАПАС: %s" % [player.weapon_nodes.size(), damage, "ON" if bot_enabled else "OFF", ammo_summary]
	if weapon_text != _hud_last_weapon_text:
		_hud_last_weapon_text = weapon_text
		weapon_label.text = weapon_text
	if is_instance_valid(controls_label):
		var active_definition := _get_item_definition(selected_active_artifact_id)
		var active_name := str(active_definition.get("title", "не выбран")) if not active_definition.is_empty() else "не выбран"
		var active_cooldown := _get_selected_active_cooldown()
		var active_state := "готов" if active_cooldown <= 0.0 else "%dс" % int(ceil(active_cooldown))
		controls_label.text = "WASD / стрелки — движение  •  Q — применить  •  E — сменить активный артефакт (%s: %s)  •  I — инвентарь" % [active_name, active_state]



func _bot_random_activate_artifact() -> void:
	var available: Array[String] = []
	for definition in ItemCatalog.ITEMS:
		if str(definition.get("artifact_type", "passive")) != "active":
			continue
		var item_id := str(definition.get("id", ""))
		if int(inventory.get(item_id, 0)) > 0 and float(active_artifact_cooldowns.get(item_id, 0.0)) <= 0.0:
			available.append(item_id)
	if available.is_empty():
		return
	_select_active_artifact(available.pick_random())
	_activate_artifact()


func _bot_update(delta: float) -> void:
	if bot_random_mode:
		bot_random_timer -= delta
		if bot_random_timer <= 0.0:
			bot_random_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
			if bot_random_direction.length_squared() < 0.1:
				bot_random_direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
			bot_random_timer = randf_range(0.35, 1.1)
		player.bot_enabled = true
		player.bot_direction = bot_random_direction
		if randf() < delta * 0.35:
			_bot_random_activate_artifact()
		return
	var pos := player.global_position
	var danger := Vector2.ZERO
	var nearest_dist := INF
	var nearest: Node2D
	var boss_alive := false
	for enemy in enemies.get_children():
		if enemy.get("enemy_kind") == "boss":
			boss_alive = true
		var offset: Vector2 = pos - enemy.global_position
		var dist := offset.length()
		if dist < 190.0:
			var weight := 2.4 if enemy.get("enemy_kind") == "boss" else (1.35 if enemy.get("enemy_kind") == "runner" else 1.0)
			danger += offset.normalized() * ((190.0 - dist) / 190.0) * weight
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = enemy
	var orbit := Vector2.ZERO
	if is_instance_valid(nearest):
		var toward := (nearest.global_position - pos).normalized()
		orbit = Vector2(-toward.y, toward.x)
	var loot := Vector2.ZERO
	var loot_dist := INF
	for orb in orbs.get_children():
		var offset: Vector2 = orb.global_position - pos
		if offset.length() < loot_dist:
			loot_dist = offset.length()
			loot = offset.normalized()
	var direction := danger * 2.8 + orbit * 0.75
	# Melee-only loadouts must deliberately close distance instead of orbiting outside their hit arc.
	var melee_engage_range := INF
	for owned_weapon in player.weapon_nodes:
		if is_instance_valid(owned_weapon) and bool(owned_weapon.get("is_melee")):
			melee_engage_range = minf(melee_engage_range, float(owned_weapon.weapon_range) * 0.82)
	if is_instance_valid(nearest) and melee_engage_range < INF and nearest_dist > melee_engage_range:
		direction += (nearest.global_position - pos).normalized() * 2.4
	if is_instance_valid(active_event):
		var event_offset: Vector2 = active_event.global_position - pos
		if event_offset.length_squared() < 420.0 * 420.0 and danger.length() < 1.2:
			direction += event_offset.normalized() * 1.5
	if loot_dist < 330.0 and danger.length() < 0.65:
		direction += loot * 1.25
	if direction.length_squared() < 0.05:
		direction = Vector2(cos(elapsed * 0.55), sin(elapsed * 0.55))
	player.bot_enabled = true
	player.bot_direction = direction.normalized()
	# Every owned weapon fires automatically; the bot only controls movement.


func _mark_test_start(event_name: String) -> void:
	if not test_enabled or test_started or test_start_condition != event_name:
		return
	test_started = true
	test_start_elapsed = elapsed
	_check_test_end(event_name)


func _check_test_end(event_name: String = "") -> bool:
	if not test_enabled or test_finish_guard:
		return false
	if not test_started:
		return false
	var reached := false
	match test_end_condition:
		"startup": reached = event_name == "ready"
		"duration": reached = elapsed - test_start_elapsed >= test_target_value
		"wave": reached = wave >= int(test_target_value)
		"kills": reached = kills >= int(test_target_value)
		"death": reached = event_name == "death" or game_over
		"shop": reached = event_name == "shop"
		"boss_spawn": reached = event_name == "boss_spawn"
		"first_kill": reached = event_name == "first_kill"
		_:
			return false
	if not reached:
		return false
	_finish_test()
	return true


func _finish_test() -> void:
	if test_finish_guard:
		return
	test_finish_guard = true
	var result := {
		"status": "PASSED",
		"reason": test_end_condition,
		"started_at": bot_run_started_at,
		"finished_at": Time.get_datetime_string_from_system(),
		"elapsed_seconds": snappedf(elapsed - test_start_elapsed, 0.1),
		"wave": wave,
		"kills": kills,
		"bosses_killed": bosses_killed,
		"hp": snappedf(player_hp, 0.1),
		"level": level,
		"bot_enabled": bot_enabled,
		"bot_strategy": "random_baseline" if bot_random_mode else ("heuristic" if bot_enabled else "manual")
	}
	if not test_result_path.is_empty():
		var file := FileAccess.open(test_result_path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(result))
			file.close()
	if bot_enabled:
		_write_bot_report(true)
	get_tree().quit(0)


func _write_bot_report(final_report: bool) -> void:
	# Each automated run may provide its own report directory to avoid collisions
	# with the editor's live bot or another independent test process.
	var folder := OS.get_environment("BOT_REPORT_DIR").strip_edges()
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("res://reports")
	DirAccess.make_dir_recursive_absolute(folder)
	var report := {
		"started_at": bot_run_started_at,
		"reported_at": Time.get_datetime_string_from_system(),
		"final": final_report,
		"seed": bot_seed,
		"bot_strategy": "random_baseline" if bot_random_mode else "heuristic",
		"elapsed_seconds": snappedf(elapsed, 0.1),
		"wave": wave,
		"level": level,
		"kills": kills,
		"bosses_killed": bosses_killed,
		"hp": snappedf(player_hp, 0.1),
		"max_hp": max_hp,
		"damage_taken": snappedf(bot_damage_taken, 0.1),
		"effective_regen": snappedf(_get_effective_regen(), 0.1),
		"enemy_health_scale": snappedf(_get_enemy_health_scale(), 0.01),
		"enemy_contact_damage": snappedf(_get_enemy_contact_damage(), 0.1),
		"enemies_alive": enemies.get_child_count(),
		"projectiles_alive": projectiles.get_child_count(),
		"xp_orbs_alive": orbs.get_child_count(),
		"performance": {
			"avg_fps_5s": snappedf(_perf_avg_fps, 0.1),
			"min_fps_5s": snappedf(_perf_last_min_fps, 0.1),
			"avg_frame_ms_5s": snappedf(_perf_avg_frame_ms, 0.1),
			"max_frame_ms_5s": snappedf(_perf_last_max_frame_ms, 0.1),
			"enemy_group_ai_avg_ms_5s": snappedf(_enemy_ai_avg_ms, 0.01),
			"enemy_group_ai_max_ms_5s": snappedf(_enemy_ai_last_max_ms, 0.01),
			"runtime_profiler": profiler_snapshot if not profiler_snapshot.is_empty() else runtime_profiler.get_last_snapshot()
		},
		"damage": damage,
		"attack_interval": attack_interval,
		"armor": armor,
		"dodge_chance": dodge_chance,
		"harvest_multiplier": harvest_multiplier,
		"lifesteal": lifesteal,
		"regen": regen,
		"crit_chance": crit_chance,
		"multishot": multishot,
		"drone_level": drone_level,
		"character": selected_character,
		"map": current_map,
		"weapons_active": player.weapon_nodes.size(),
		"weapon_types": ["bullet", "pellet", "rail", "orb"],
		"weapon_ammo": _get_weapon_ammo_state(),
		"active_event": active_event.event_kind if is_instance_valid(active_event) else "",
		"world_events_spawned": world_events_spawned,
		"world_events_resolved": world_events_resolved,
		"world_event_counts": world_event_counts.duplicate(true),
		"enemy_spawn_counts": enemy_spawn_counts.duplicate(true),
		"character_ability_timer": snappedf(character_ability_timer, 0.1),
		"guardian_shield": snappedf(guardian_shield, 0.1),
		"upgrades": bot_upgrade_history.duplicate(),
		"inventory": inventory.duplicate(true),
		"materials": materials,
		"adaptive_difficulty": snappedf(adaptive_difficulty, 0.01),
		"curse_level": _get_curse_level(),
		"cursed_wave_active": cursed_wave_active,
		"cursed_boss_pending": cursed_boss_pending,
		"swarm_wave_active": swarm_wave_active,
		"active_artifact_cooldown": snappedf(active_artifact_cooldown, 0.1),
		"selected_active_artifact": selected_active_artifact_id,
		"active_artifact_cooldowns": active_artifact_cooldowns.duplicate(true),
		"active_artifact_activations": active_artifact_activations.duplicate(true),
		"wave_kills": maxi(0, kills - wave_start_kills),
		"wave_damage_taken": snappedf(wave_damage_taken, 0.1),
		"adaptive_target": snappedf(adaptive_target, 0.01),
		"weapon_loadout": player.weapon_nodes.map(func(weapon: Node2D) -> Dictionary: return {"id": str(weapon.weapon_id), "tier": int(weapon.weapon_tier)}),
		"shop_active": shop_active,
		"result": "defeat" if game_over else ("test_complete" if final_report and test_enabled else "running")
	}
	var latest_path := folder.path_join("bot_latest.json")
	var latest := FileAccess.open(latest_path, FileAccess.WRITE)
	if latest:
		latest.store_string(JSON.stringify(report, "\t"))
		latest.close()
	var history_path := folder.path_join("bot_history.jsonl")
	var history_mode := FileAccess.READ_WRITE if FileAccess.file_exists(history_path) else FileAccess.WRITE
	var history := FileAccess.open(history_path, history_mode)
	if history:
		history.seek_end()
		history.store_line(JSON.stringify(report))
		history.close()


func _draw() -> void:
	# Arena geometry is rendered by ArenaScript inside the camera-following world.
	pass


# --- Artifact catalog integration ------------------------------------------------


func _generate_shop_offers(category: String) -> Array[Dictionary]:
	var pool := _build_shop_pool(category)
	pool.shuffle()
	var offers: Array[Dictionary] = []
	var pinned_ids: Dictionary = {}
	var valid_pins: Array[Dictionary] = []
	var stored_pins: Variant = shop_pinned_offers.get(category, [])
	var pinned_entries: Array = stored_pins if stored_pins is Array else ([stored_pins] if stored_pins is Dictionary else [])
	for pinned_entry_variant in pinned_entries:
		if not pinned_entry_variant is Dictionary:
			continue
		var pinned_entry: Dictionary = pinned_entry_variant
		var pinned_offer: Dictionary = pinned_entry.get("offer", {}).duplicate(true)
		var pinned_id := str(pinned_offer.get("id", ""))
		if pinned_id.is_empty() or pinned_ids.has(pinned_id) or not _can_purchase_shop_item(pinned_id):
			continue
		var pinned_slot := clampi(int(pinned_entry.get("index", 0)), 0, 2)
		while offers.size() <= pinned_slot:
			offers.append({})
		if not offers[pinned_slot].is_empty():
			continue
		pinned_offer["category"] = category
		pinned_offer["bought"] = false
		offers[pinned_slot] = pinned_offer
		pinned_ids[pinned_id] = true
		valid_pins.append(pinned_entry.duplicate(true))
	if valid_pins.is_empty():
		shop_pinned_offers.erase(category)
	else:
		shop_pinned_offers[category] = valid_pins
	var next_index := 0
	for candidate in pool:
		if offers.size() >= 3:
			break
		if pinned_ids.has(str(candidate.get("id", ""))):
			continue
		var rarity_cost := 0
		match str(candidate.get("rarity", "Обычное")):
			"Редкое": rarity_cost = 3
			"Эпическое": rarity_cost = 6
			"Легендарное": rarity_cost = 10
		candidate["category"] = category
		candidate["cost"] = 5 + wave + rarity_cost + shop_reroll_count
		candidate["bought"] = false
		while next_index < offers.size() and not offers[next_index].is_empty():
			next_index += 1
		if next_index < offers.size():
			offers[next_index] = candidate
		else:
			offers.append(candidate)
		next_index += 1
	var compact_offers: Array[Dictionary] = []
	for offer in offers:
		if not offer.is_empty():
			compact_offers.append(offer)
	return compact_offers


func _select_shop_category(category: String) -> void:
	if not shop_offer_groups.has(category):
		return
	shop_category = category
	shop_offers.clear()
	for offer in shop_offer_groups[category]:
		shop_offers.append(offer.duplicate(true))
	_refresh_shop_ui()
	_update_hud()


func _can_purchase_shop_item(item_id: String) -> bool:
	if item_id.begins_with("weapon_"):
		return int(inventory.get(item_id, 0)) < 8
	var artifact := _get_item_definition(item_id)
	if not artifact.is_empty():
		return int(inventory.get(item_id, 0)) < int(artifact.get("max_stack", 1))
	for upgrade in UPGRADES:
		if str(upgrade.get("id", "")) == item_id:
			return true
	return false


func _get_owned_active_artifacts() -> Array[String]:
	var active_ids: Array[String] = []
	for definition in ItemCatalog.ITEMS:
		var item_id := str(definition.get("id", ""))
		if str(definition.get("artifact_type", "passive")) == "active" and int(inventory.get(item_id, 0)) > 0:
			active_ids.append(item_id)
	return active_ids


func _get_selected_active_cooldown() -> float:
	if selected_active_artifact_id.is_empty():
		return 0.0
	return maxf(0.0, float(active_artifact_cooldowns.get(selected_active_artifact_id, 0.0)))


func _sync_active_artifact_selection() -> void:
	var active_ids := _get_owned_active_artifacts()
	if active_ids.is_empty():
		selected_active_artifact_id = ""
		active_artifact_cooldown = 0.0
	else:
		if not active_ids.has(selected_active_artifact_id):
			selected_active_artifact_id = active_ids[0]
		active_artifact_cooldown = _get_selected_active_cooldown()
	_refresh_inventory_active_buttons()


func _select_active_artifact(item_id: String) -> void:
	if not _get_owned_active_artifacts().has(item_id):
		return
	selected_active_artifact_id = item_id
	_sync_active_artifact_selection()
	_update_hud()


func _cycle_active_artifact() -> void:
	var active_ids := _get_owned_active_artifacts()
	if active_ids.is_empty():
		selected_active_artifact_id = ""
		_update_hud()
		return
	var current_index := active_ids.find(selected_active_artifact_id)
	var next_index := (current_index + 1) % active_ids.size()
	selected_active_artifact_id = active_ids[next_index]
	_sync_active_artifact_selection()
	_update_hud()


func _refresh_inventory_active_buttons() -> void:
	for active_button in inventory_active_buttons:
		if not is_instance_valid(active_button):
			continue
		var item_id := str(active_button.get_meta("inventory_item_id", ""))
		var selected := item_id == selected_active_artifact_id
		active_button.text = "ВЫБРАН · Q" if selected else "ВЫБРАТЬ"
		active_button.disabled = selected

func _get_item_definition(item_id: String) -> Dictionary:
	for definition in ItemCatalog.ITEMS:
		if str(definition.get("id", "")) == item_id:
			return definition.duplicate(true)
	return {}


func _get_any_item_definition(item_id: String) -> Dictionary:
	if item_id.begins_with("weapon_"):
		var weapon_titles := {"weapon_sidearm":"Пистолет", "weapon_shotgun":"Дробовик", "weapon_railgun":"Рельсотрон", "weapon_orbital":"Эхо-излучатель", "weapon_flamethrower":"Огнемёт", "weapon_tesla_coil":"Катушка Теслы", "weapon_grenade_launcher":"Гранатомёт", "weapon_artillery":"Полевая артиллерия", "weapon_boomerang":"Возвращатель", "weapon_scrap_blade":"Самодельный клинок"}
		var weapon_description := "Ближний бой без боеприпасов" if item_id == "weapon_scrap_blade" else "Автоматическое оружие арсенала"
		return {"id": item_id, "title": str(weapon_titles.get(item_id, "Оружие")), "description": weapon_description, "rarity": "Обычное", "category": "weapon", "cost": 10}
	var definition := _get_item_definition(item_id)
	if not definition.is_empty():
		definition["category"] = str(definition.get("artifact_type", "passive"))
		return definition
	for upgrade in UPGRADES:
		if str(upgrade.get("id", "")) == item_id:
			var upgrade_definition := upgrade.duplicate(true)
			upgrade_definition["category"] = "upgrade"
			return upgrade_definition
	return {}

func _activate_artifact() -> void:
	_sync_active_artifact_selection()
	if selected_active_artifact_id.is_empty():
		return
	var definition := _get_item_definition(selected_active_artifact_id)
	var cooldown := float(active_artifact_cooldowns.get(selected_active_artifact_id, 0.0))
	if definition.is_empty() or cooldown > 0.0:
		return
	var stacks := int(inventory.get(selected_active_artifact_id, 0))
	if stacks <= 0:
		return
	var activated := false
	match str(definition.get("active_action", "")):
		"repair_burst":
			var heal_amount := minf(max_hp - player_hp, 22.0 * stacks)
			if heal_amount <= 0.01:
				return
			player_hp += heal_amount
			activated = true
		"deploy_turret":
			_deploy_turret(player.global_position + Vector2(0.0, 38.0), 30.0, damage * 3.2 * stacks, 0.36, Color("#e3bd70"), 520.0, false)
			activated = true
		"shockwave":
			var has_target := false
			var radius_squared := 230.0 * 230.0
			for enemy in enemies.get_children():
				if is_instance_valid(enemy) and player.global_position.distance_squared_to(enemy.global_position) <= radius_squared:
					has_target = true
					break
			if not has_target:
				return
			_damage_enemies_in_radius(player.global_position, 230.0, damage * 5.0 * stacks)
			activated = true
	if not activated:
		return
	active_artifact_cooldowns[selected_active_artifact_id] = float(definition.get("active_cooldown", 30.0))
	active_artifact_activations[selected_active_artifact_id] = int(active_artifact_activations.get(selected_active_artifact_id, 0)) + 1
	_sync_active_artifact_selection()
	_update_hud()

func _remove_inventory_item(item_id: String, sell: bool) -> void:
	if not item_id.begins_with("weapon_") and _get_item_definition(item_id).is_empty():
		return
	var owned := int(inventory.get(item_id, 0))
	if owned <= 0:
		return
	var inventory_was_open := inventory_active
	if item_id.begins_with("weapon_"):
		var weapon_id := item_id.trim_prefix("weapon_")
		for weapon in player.weapon_nodes.duplicate():
			if is_instance_valid(weapon) and str(weapon.weapon_id) == weapon_id:
				player.weapon_nodes.erase(weapon)
				weapon.queue_free()
				break
		player._rearrange_weapons()
		if sell:
			materials += 6
	else:
		var definition := _get_item_definition(item_id)
		if sell:
			materials += maxi(1, int(floor(float(definition.get("cost", 4)) * 0.5)))
	owned -= 1
	if owned <= 0:
		inventory.erase(item_id)
		var removed_definition := _get_item_definition(item_id)
		if str(removed_definition.get("artifact_type", "")) == "active":
			active_artifact_cooldowns.erase(item_id)
			if item_id == selected_active_artifact_id:
				selected_active_artifact_id = ""
	else:
		inventory[item_id] = owned
	_sync_active_artifact_selection()
	_recalculate_artifact_bonuses()
	_refresh_player_equipment()
	if inventory_was_open:
		_close_inventory()
		_toggle_inventory()
	_update_hud()

func _build_shop_pool(category: String = "all") -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var include_weapons := category == "all" or category == "weapon"
	var include_upgrades := category == "all" or category == "upgrade"
	var include_artifacts := category == "all" or category.begins_with("artifact_") or category == "artifact"
	if include_weapons:
		var weapon_stock := [
			{"id":"weapon_sidearm","title":"Пистолет","description":"Быстрое точное оружие","rarity":"Обычное","cost":10},
			{"id":"weapon_shotgun","title":"Дробовик","description":"Короткая очередь дроби с высоким уроном","rarity":"Редкое","cost":15},
			{"id":"weapon_railgun","title":"Рельсотрон","description":"Медленный пробивной энергетический выстрел","rarity":"Эпическое","cost":20},
			{"id":"weapon_orbital","title":"Эхо-излучатель","description":"Медленные искривлённые магические снаряды","rarity":"Эпическое","cost":18},
			{"id":"weapon_flamethrower","title":"Огнемёт","description":"Пять коротких огненных струй с поджиганием","rarity":"Редкое","cost":17},
			{"id":"weapon_tesla_coil","title":"Катушка Теслы","description":"Электрический разряд перескакивает на соседей","rarity":"Эпическое","cost":21},
			{"id":"weapon_grenade_launcher","title":"Гранатомёт","description":"Медленные гранаты взрываются по площади","rarity":"Редкое","cost":19},
			{"id":"weapon_artillery","title":"Полевая артиллерия","description":"Редкие тяжёлые снаряды с большим радиусом взрыва","rarity":"Легендарное","cost":27},
			{"id":"weapon_boomerang","title":"Возвращатель","description":"Два лезвия пролетают сквозь врагов и возвращаются","rarity":"Эпическое","cost":22},
			{"id":"weapon_scrap_blade","title":"Самодельный клинок","description":"Ближний бой: широкий быстрый взмах по нескольким врагам","rarity":"Обычное","cost":12}
		]
		for weapon_offer in weapon_stock:
			# Duplicate weapons are intentional: collecting copies enables tier fusion.
			if int(inventory.get(str(weapon_offer.id), 0)) < 8:
				pool.append(weapon_offer.duplicate(true))
	if include_upgrades:
		for upgrade in UPGRADES:
			pool.append(upgrade.duplicate(true))
	if include_artifacts:
		for definition in ItemCatalog.ITEMS:
			var item_id := str(definition.get("id", ""))
			var artifact_type := str(definition.get("artifact_type", "passive"))
			var item_category := "artifact_" + artifact_type
			var owned := int(inventory.get(item_id, 0))
			var matches_category := category == "all" or category == "artifact" or item_category == category
			if matches_category and owned < int(definition.get("max_stack", 1)):
				pool.append(definition.duplicate(true))
	return pool

func _recalculate_artifact_bonuses() -> void:
	# Remove the previous derived contribution before rebuilding it from inventory.
	var previous: Dictionary = item_cooldowns.get("_applied_stats", {})
	harvest_multiplier = maxf(0.1, harvest_multiplier - float(previous.get("harvest", 0.0)))
	xp_magnet = maxf(0.0, xp_magnet - float(previous.get("magnet", 0.0)))
	max_hp = maxf(1.0, max_hp - float(previous.get("max_hp", 0.0)))
	player_hp = minf(player_hp, max_hp)
	dodge_chance = clampf(dodge_chance - float(previous.get("dodge", 0.0)), 0.0, _get_dodge_cap())
	armor = clampf(armor - float(previous.get("armor", 0.0)), 0.0, 0.75)
	regen = maxf(0.0, regen - float(previous.get("regen", 0.0)))
	var applied := {"harvest": 0.0, "magnet": 0.0, "max_hp": 0.0, "dodge": 0.0, "armor": 0.0, "regen": 0.0, "move_speed": 0.0}
	artifact_damage_multiplier = 0.0
	artifact_attack_speed_multiplier = 0.0
	artifact_move_speed_multiplier = 0.0
	artifact_luck = 0.0
	artifact_crit_damage_multiplier = 0.0
	artifact_weapon_range_multiplier = 0.0
	artifact_projectile_size_multiplier = 0.0
	artifact_pierce_bonus = 0
	artifact_explosion_radius_multiplier = 0.0
	var armor_conversion := 0.0
	var drone_regen := 0.0
	for item_id in inventory:
		var definition := _get_item_definition(str(item_id))
		var stacks := int(inventory[item_id])
		for effect in definition.get("effects", []):
			var effect_type := str(effect.get("type", ""))
			match effect_type:
				"stat":
					var value := float(effect.get("value", 0.0)) * stacks
					match str(effect.get("stat", "")):
						"harvest_multiplier": applied["harvest"] += value
						"xp_magnet": applied["magnet"] += value
						"damage_multiplier": artifact_damage_multiplier += value
						"attack_speed_multiplier": artifact_attack_speed_multiplier += value
						"move_speed_multiplier": artifact_move_speed_multiplier += value
						"max_hp": applied["max_hp"] += value
						"crit_chance": artifact_luck += value * 100.0
						"crit_damage_multiplier": artifact_crit_damage_multiplier += value
						"weapon_range_multiplier": artifact_weapon_range_multiplier += value
						"projectile_size_multiplier": artifact_projectile_size_multiplier += value
						"pierce_bonus": artifact_pierce_bonus += int(round(value))
						"explosion_radius_multiplier": artifact_explosion_radius_multiplier += value
						"dodge_chance": applied["dodge"] += value
						"armor": applied["armor"] += value
						"regen": applied["regen"] += value
				"conversion":
					match str(effect.get("source", "")):
						"armor":
							armor_conversion += armor * float(effect.get("ratio", 0.0)) * stacks
						"drone_level":
							drone_regen += float(drone_level) * float(effect.get("ratio", 0.0)) * stacks
				"dynamic_stat":
					if str(effect.get("source", "")) == "bosses_killed" and str(effect.get("stat", "")) == "crit_chance":
						var dynamic_value := minf(float(effect.get("cap", 0.0)), float(bosses_killed) * float(effect.get("ratio", 0.0))) * stacks
						artifact_luck += dynamic_value * 100.0
	applied["regen"] = float(applied["regen"]) + drone_regen
	harvest_multiplier += float(applied["harvest"])
	xp_magnet += float(applied["magnet"])
	max_hp = maxf(1.0, max_hp + float(applied["max_hp"]))
	player_hp = minf(player_hp, max_hp)
	dodge_chance = clampf(dodge_chance + float(applied["dodge"]), 0.0, _get_dodge_cap())
	armor = clampf(armor + float(applied["armor"]), 0.0, 0.75)
	regen += float(applied["regen"])
	artifact_damage_multiplier += armor_conversion
	player.move_speed = player_base_move_speed * (1.0 + artifact_move_speed_multiplier)
	applied["move_speed"] = artifact_move_speed_multiplier
	item_cooldowns["_applied_stats"] = applied


func _trigger_items(event_name: String, context: Dictionary) -> void:
	for item_id in inventory:
		var stacks := int(inventory[item_id])
		if stacks <= 0:
			continue
		var definition := _get_item_definition(str(item_id))
		for effect in definition.get("effects", []):
			if str(effect.get("type", "")) != "trigger" or str(effect.get("event", "")) != event_name:
				continue
			var action := str(effect.get("action", ""))
			var interval := maxi(1, int(effect.get("interval", 1)))
			match action:
				"pulse_every_kills":
					if item_kills_this_wave > 0 and item_kills_this_wave % interval == 0:
						_damage_enemies_in_radius(context.get("position", player.global_position), float(effect.get("radius", 100.0)), float(effect.get("damage", 1.0)) * stacks)
				"heal":
					_apply_kill_heal(float(effect.get("value", 0.0)) * stacks)
				"chain_lightning":
					if bool(context.get("critical", false)):
						_chain_lightning(context.get("position", player.global_position), float(effect.get("damage", 1.0)) * stacks, int(effect.get("jumps", 1)), float(effect.get("range", 150.0)))
				"echo_shot":
					var shot_index := int(context.get("shot_index", volley_index))
					if shot_index > 0 and shot_index % interval == 0:
						_spawn_echo_shot(context.get("direction", Vector2.RIGHT), float(stacks))
				"duplicate_projectile":
					var spawn_index := int(context.get("spawn_index", 0))
					if spawn_index > 0 and spawn_index % interval == 0:
						_spawn_projectile(context.get("direction", Vector2.RIGHT), str(context.get("kind", "bullet")), float(context.get("damage", damage)) * float(effect.get("damage_scale", 0.65)) * float(stacks), context.get("origin", player.global_position), float(context.get("speed", 620.0)), int(context.get("pierce", 0)), 0.0, float(context.get("size_scale", 1.0)), float(context.get("explosion_scale", 1.0)), false, float(context.get("max_distance", -1.0)))
				"support_turret":
					var support_turret_key := "%s:%s" % [str(item_id), action]
					var support_turret_interval := float(effect.get("interval", 24.0))
					var support_turret_remaining := float(item_cooldowns.get(support_turret_key, support_turret_interval)) - float(context.get("delta", 0.0))
					if support_turret_remaining <= 0.0:
						if get_tree().get_nodes_in_group("support_turret").size() < maxi(1, stacks * 2):
							var angle := randf() * TAU
							var offset := Vector2.RIGHT.rotated(angle) * randf_range(42.0, 76.0)
							_deploy_turret(player.global_position + offset, float(effect.get("duration", 13.0)), float(effect.get("damage", 2.0)) * stacks, float(effect.get("shot_interval", 0.95)), Color("#7db9aa"), 340.0)
						item_cooldowns[support_turret_key] = support_turret_interval
					else:
						item_cooldowns[support_turret_key] = support_turret_remaining
				"nova", "orbit_strike":
					var cooldown_key := "%s:%s" % [str(item_id), action]
					var seconds := float(effect.get("interval", 10.0))
					var remaining := float(item_cooldowns.get(cooldown_key, seconds)) - float(context.get("delta", 0.0))
					if remaining <= 0.0:
						var radius := float(effect.get("radius", 150.0))
						_damage_enemies_in_radius(player.global_position, radius, float(effect.get("damage", 1.0)) * stacks)
						item_cooldowns[cooldown_key] = seconds
					else:
						item_cooldowns[cooldown_key] = remaining
				"wave_heal":
					if not item_low_health_used and player_hp <= max_hp * float(effect.get("threshold", 0.25)):
						player_hp = minf(max_hp, player_hp + float(effect.get("value", 0.0)) * stacks)
						item_low_health_used = true
				"retaliate":
					_damage_nearest_enemy(context.get("position", player.global_position), float(effect.get("range", 150.0)), float(effect.get("damage", 1.0)) * stacks)
				"bonus_material_every":
					if kills > 0 and kills % interval == 0:
						materials += int(effect.get("value", 1)) * stacks


func _on_projectile_hit(target: Node2D, hit_damage: float, was_critical: bool, projectile_kind: String = "") -> void:
	if not is_instance_valid(target):
		return
	if projectile_kind == "electric":
		_chain_lightning(target.global_position, hit_damage * 0.70, 3, 210.0, target)
	if not was_critical:
		return
	_trigger_items("on_crit", {
		"target": target,
		"position": target.global_position,
		"damage": hit_damage,
		"critical": true
	})


func _spawn_echo_shot(direction: Vector2, strength: float) -> void:
	_spawn_projectile(direction, "bullet", damage * (1.0 + artifact_damage_multiplier) * 0.65 * strength, player.global_position, 620.0, 0, 0.0, 1.0, 1.0, false)


func _on_projectile_explosion(position: Vector2, radius: float, explosion_damage: float) -> void:
	var impact: Node2D = ImpactEffectScript.new()
	world.add_child(impact)
	impact.global_position = position
	impact.configure(radius, "artillery" if radius > 80.0 else "explosive")
	_damage_enemies_in_radius(position, radius, explosion_damage)


func _chain_lightning(origin: Vector2, hit_damage: float, jumps: int, max_range: float, excluded_target: Node2D = null) -> void:
	var candidates: Array[Node2D] = []
	for enemy in enemies.get_children():
		if is_instance_valid(enemy) and enemy != excluded_target and not bool(enemy.get("is_dead")):
			candidates.append(enemy)
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position)
	)
	var current_position := origin
	var remaining := maxi(0, jumps)
	while remaining > 0 and not candidates.is_empty():
		var target: Node2D = candidates[0]
		if current_position.distance_to(target.global_position) > max_range:
			break
		candidates.pop_front()
		current_position = target.global_position
		target.take_damage(hit_damage)
		remaining -= 1


func _damage_enemies_in_radius(origin: Vector2, radius: float, hit_damage: float) -> void:
	for enemy in enemies.get_children():
		if is_instance_valid(enemy) and origin.distance_squared_to(enemy.global_position) <= radius * radius:
			enemy.take_damage(hit_damage)


func _damage_nearest_enemy(origin: Vector2, radius: float, hit_damage: float) -> void:
	var nearest: Node2D
	var nearest_distance := radius * radius
	for enemy in enemies.get_children():
		if not is_instance_valid(enemy):
			continue
		var distance := origin.distance_squared_to(enemy.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = enemy
	if is_instance_valid(nearest):
		nearest.take_damage(hit_damage)


# --- Persistent settings and safe wave checkpoints -------------------------------

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(config.get_value("audio", "master_volume", 0.8)), 0.0, 1.0)
		fullscreen_enabled = bool(config.get_value("video", "fullscreen", false))
	_apply_settings()


func _apply_settings() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(0.001, master_volume)))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("video", "fullscreen", fullscreen_enabled)
	config.save(SETTINGS_PATH)


func _set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_settings()
	_save_settings()


func _set_fullscreen(value: bool) -> void:
	fullscreen_enabled = value
	_apply_settings()
	_save_settings()


func _show_settings() -> void:
	if is_instance_valid(settings_panel):
		settings_panel.queue_free()
	settings_panel = PanelContainer.new()
	settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_fit_center_panel(settings_panel, Vector2(460.0, 320.0))
	settings_panel.custom_minimum_size = Vector2(460, 320)
	settings_panel.add_theme_stylebox_override("panel", _panel_style(Color("#303b3a"), Color("#84cbb7")))
	ui_root.add_child(settings_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	settings_panel.add_child(stack)
	var title := Label.new()
	title.text = "НАСТРОЙКИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	stack.add_child(title)
	var volume_label := Label.new()
	volume_label.text = "ГРОМКОСТЬ: %d%%" % int(master_volume * 100.0)
	stack.add_child(volume_label)
	var volume_slider := HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = master_volume
	volume_slider.value_changed.connect(func(value: float):
		volume_label.text = "ГРОМКОСТЬ: %d%%" % int(value * 100.0)
		_set_master_volume(value)
	)
	stack.add_child(volume_slider)
	var fullscreen_check := CheckBox.new()
	fullscreen_check.text = "Полноэкранный режим"
	fullscreen_check.button_pressed = fullscreen_enabled
	fullscreen_check.toggled.connect(_set_fullscreen)
	stack.add_child(fullscreen_check)
	var close_button := Button.new()
	close_button.text = "ЗАКРЫТЬ"
	close_button.custom_minimum_size = Vector2(0, 44)
	close_button.pressed.connect(func():
		if is_instance_valid(settings_panel):
			settings_panel.queue_free()
	)
	stack.add_child(close_button)


func _has_saved_run() -> bool:
	var config := ConfigFile.new()
	return config.load(RUN_SAVE_PATH) == OK and bool(config.get_value("run", "valid", false))


func _save_run_checkpoint() -> void:
	if not is_instance_valid(player) or game_over:
		return
	var state := {
		"wave": wave,
		"character": selected_character,
		"map": current_map,
		"elapsed": elapsed,
		"player_hp": player_hp,
		"max_hp": max_hp,
		"damage": damage,
		"attack_interval": attack_interval,
		"xp_magnet": xp_magnet,
		"armor": armor,
		"dodge_chance": dodge_chance,
		"harvest_multiplier": harvest_multiplier,
		"lifesteal": lifesteal,
		"regen": regen,
		"crit_chance": crit_chance,
		"multishot": multishot,
		"drone_level": drone_level,
		"level": level,
		"xp": xp,
		"xp_to_next": xp_to_next,
		"kills": kills,
		"bosses_killed": bosses_killed,
		"materials": materials,
		"weapon_mode": weapon_mode,
		"move_speed": player.move_speed,
		"base_move_speed": player_base_move_speed,
		"player_position": player.global_position,
		"bot_enabled": bot_enabled,
		"bot_seed": bot_seed,
		"bot_run_started_at": bot_run_started_at,
		"bot_upgrade_history": bot_upgrade_history.duplicate(),
		"bot_damage_taken": bot_damage_taken,
		"inventory": inventory.duplicate(true),
		"item_cooldowns": item_cooldowns.duplicate(true),
		"weapon_shot_event_count": weapon_shot_event_count,
		"projectile_spawn_event_count": projectile_spawn_event_count,
		"artifact_damage_multiplier": artifact_damage_multiplier,
		"artifact_attack_speed_multiplier": artifact_attack_speed_multiplier,
		"artifact_move_speed_multiplier": artifact_move_speed_multiplier,
		"artifact_luck": artifact_luck,
		"adaptive_difficulty": adaptive_difficulty,
		"adaptive_target": adaptive_target,
		"difficulty_trend": difficulty_trend,
		"wave_start_kills": wave_start_kills,
		"wave_damage_taken": wave_damage_taken,
		"selected_active_artifact": selected_active_artifact_id,
		"active_artifact_cooldowns": active_artifact_cooldowns.duplicate(true),
		"shop_pinned_offers": shop_pinned_offers.duplicate(true),
		"weapon_loadout": player.weapon_nodes.map(func(weapon: Node2D) -> Dictionary: return {"id": str(weapon.weapon_id), "tier": int(weapon.weapon_tier)}),
		"weapon_ammo": _get_weapon_ammo_state()
	}
	var config := ConfigFile.new()
	config.set_value("run", "valid", true)
	config.set_value("run", "state", state)
	var error := config.save(RUN_SAVE_PATH)
	if error != OK:
		push_warning("Не удалось сохранить контрольную точку забега: %s" % error)


func _continue_saved_run() -> void:
	var config := ConfigFile.new()
	if config.load(RUN_SAVE_PATH) != OK:
		return
	var state: Dictionary = config.get_value("run", "state", {})
	if state.is_empty():
		return
	selected_character = str(state.get("character", "mechanic"))
	current_map = str(state.get("map", "scrapyard"))
	player.set_character_visual(selected_character)
	world.get_node("Arena").set_map_theme(current_map)
	wave = int(state.get("wave", 1))
	elapsed = float(state.get("elapsed", 0.0))
	player_hp = float(state.get("player_hp", 100.0))
	max_hp = float(state.get("max_hp", 100.0))
	damage = float(state.get("damage", 1.0))
	attack_interval = float(state.get("attack_interval", 0.7))
	xp_magnet = float(state.get("xp_magnet", 170.0))
	armor = float(state.get("armor", 0.0))
	dodge_chance = clampf(float(state.get("dodge_chance", 0.0)), 0.0, _get_dodge_cap())
	harvest_multiplier = float(state.get("harvest_multiplier", 1.0))
	lifesteal = float(state.get("lifesteal", 0.0))
	regen = float(state.get("regen", 0.0))
	crit_chance = float(state.get("crit_chance", 0.05))
	multishot = int(state.get("multishot", 1))
	drone_level = int(state.get("drone_level", 0))
	level = int(state.get("level", 1))
	xp = int(state.get("xp", 0))
	xp_to_next = int(state.get("xp_to_next", 5))
	kills = int(state.get("kills", 0))
	bosses_killed = int(state.get("bosses_killed", 0))
	materials = int(state.get("materials", 0))
	weapon_mode = clampi(int(state.get("weapon_mode", 0)), 0, 2)
	player_base_move_speed = float(state.get("base_move_speed", state.get("move_speed", 260.0)))
	player.move_speed = player_base_move_speed * (1.0 + float(state.get("artifact_move_speed_multiplier", 0.0)))
	player.global_position = state.get("player_position", Vector2.ZERO)
	bot_enabled = bool(state.get("bot_enabled", false))
	bot_seed = int(state.get("bot_seed", randi()))
	bot_run_started_at = str(state.get("bot_run_started_at", Time.get_datetime_string_from_system()))
	bot_damage_taken = float(state.get("bot_damage_taken", 0.0))
	bot_last_hp = player_hp
	inventory = state.get("inventory", {}).duplicate(true)
	shop_pinned_offers = state.get("shop_pinned_offers", {}).duplicate(true)
	var saved_loadout: Array = state.get("weapon_loadout", [{"id":"sidearm", "tier":1}])
	for weapon in player.weapon_nodes.duplicate():
		player.weapon_nodes.erase(weapon)
		weapon.queue_free()
	for item_id in inventory.keys():
		if str(item_id).begins_with("weapon_"):
			inventory.erase(item_id)
	for weapon_entry in saved_loadout:
		var weapon_id := str(weapon_entry.get("id", "sidearm")) if weapon_entry is Dictionary else str(weapon_entry)
		if player.add_weapon(weapon_id):
			var restored_weapon: Node2D = player.weapon_nodes.back()
			var saved_tier := int(weapon_entry.get("tier", 1)) if weapon_entry is Dictionary else 1
			if saved_tier > 1:
				restored_weapon.set_tier(saved_tier)
		inventory["weapon_" + weapon_id] = int(inventory.get("weapon_" + weapon_id, 0)) + 1
	player._rearrange_weapons()
	var saved_ammo: Dictionary = state.get("weapon_ammo", {})
	for weapon in player.weapon_nodes:
		var ammo_state: Dictionary = saved_ammo.get(str(weapon.weapon_id), {})
		if not ammo_state.is_empty():
			weapon.ammo = clampi(int(ammo_state.get("ammo", weapon.ammo_capacity)), 0, weapon.ammo_capacity)
			weapon.reload_remaining = maxf(0.0, float(ammo_state.get("reload_remaining", 0.0)))
	adaptive_difficulty = clampf(float(state.get("adaptive_difficulty", 1.0)), 0.78, 1.65)
	adaptive_target = clampf(float(state.get("adaptive_target", adaptive_difficulty)), 0.78, 1.65)
	difficulty_trend = float(state.get("difficulty_trend", 0.0))
	wave_start_kills = int(state.get("wave_start_kills", kills))
	wave_damage_taken = float(state.get("wave_damage_taken", 0.0))
	active_artifact_cooldowns = state.get("active_artifact_cooldowns", {}).duplicate(true)
	selected_active_artifact_id = str(state.get("selected_active_artifact", ""))
	if active_artifact_cooldowns.is_empty() and float(state.get("active_artifact_cooldown", 0.0)) > 0.0:
		var old_active_ids := _get_owned_active_artifacts()
		if not old_active_ids.is_empty():
			active_artifact_cooldowns[old_active_ids[0]] = float(state.get("active_artifact_cooldown", 0.0))
	_sync_active_artifact_selection()
	_refresh_player_equipment()
	item_cooldowns = state.get("item_cooldowns", {}).duplicate(true)
	weapon_shot_event_count = int(state.get("weapon_shot_event_count", 0))
	projectile_spawn_event_count = int(state.get("projectile_spawn_event_count", 0))
	artifact_damage_multiplier = float(state.get("artifact_damage_multiplier", 0.0))
	artifact_attack_speed_multiplier = float(state.get("artifact_attack_speed_multiplier", 0.0))
	artifact_move_speed_multiplier = float(state.get("artifact_move_speed_multiplier", 0.0))
	artifact_luck = float(state.get("artifact_luck", 0.0))
	bot_upgrade_history.clear()
	for entry in state.get("bot_upgrade_history", []):
		bot_upgrade_history.append(str(entry))
	player.bot_enabled = bot_enabled
	if is_instance_valid(main_menu_panel):
		main_menu_panel.queue_free()
	menu_active = false
	get_tree().paused = false
	_start_wave()
	_update_hud()
