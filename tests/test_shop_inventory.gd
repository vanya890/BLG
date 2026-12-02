extends SceneTree

const MainScript = preload("res://scripts/main.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("TEST FAILED: " + label)


func _run() -> void:
	var game := MainScript.new()
	root.add_child(game)
	await process_frame
	var responsive_panel := PanelContainer.new()
	game.ui_root.add_child(responsive_panel)
	game._fit_center_panel(responsive_panel, Vector2(520.0, 600.0), Vector2(390.0, 844.0))
	_check(responsive_panel.scale.x < 1.0 and responsive_panel.position.x >= 0.0 and responsive_panel.position.y >= 0.0, "modal panels fit inside a narrow portrait viewport")
	game._fit_center_panel(responsive_panel, Vector2(560.0, 490.0), Vector2(960.0, 540.0))
	_check(responsive_panel.scale.x <= 1.0 and responsive_panel.position.x >= 0.0 and responsive_panel.position.y >= 0.0, "modal panels fit inside a short landscape viewport")
	game._on_viewport_resized(Vector2(390.0, 844.0))
	var hud_stack := game.hud_panel.get_child(0) as VBoxContainer
	_check(not hud_stack.get_child(8).visible and not game.controls_label.visible, "portrait browser layout hides secondary HUD rows to preserve play space")
	_check(game.hud_panel.position.x >= 0.0 and game.hud_panel.position.y >= 0.0, "compact portrait HUD remains inside the viewport")
	game._on_viewport_resized(Vector2(844.0, 390.0))
	_check(not game.controls_label.visible and game.inventory_strip.visible and game.inventory_strip.position.y + game.inventory_strip.size.y <= 390.0, "short landscape browser layout keeps the inventory strip inside the viewport")
	game._on_viewport_resized(Vector2(1280.0, 720.0))
	_check(hud_stack.get_child(8).visible and game.controls_label.visible, "wide desktop layout restores detailed HUD rows")
	_check(game.menu_active, "main menu initialized")
	_check(game.player.weapon_nodes.size() == 1, "a new run starts with one sidearm only")
	var passive_catalog := game._build_shop_pool("artifact_passive")
	var active_catalog := game._build_shop_pool("artifact_active")
	var unique_catalog := game._build_shop_pool("artifact_unique")
	var passive_only := true
	for item in passive_catalog:
		passive_only = passive_only and str(game._get_item_definition(str(item.id)).get("artifact_type", "passive")) == "passive"
	var active_only := true
	for item in active_catalog:
		active_only = active_only and str(game._get_item_definition(str(item.id)).get("artifact_type", "")) == "active"
	var unique_only := true
	for item in unique_catalog:
		unique_only = unique_only and str(game._get_item_definition(str(item.id)).get("artifact_type", "")) == "unique"
	_check(not passive_catalog.is_empty() and passive_only, "passive shop pool contains only passive artifacts")
	_check(active_catalog.size() == 3 and active_only, "active shop pool contains only active artifacts")
	_check(unique_catalog.size() == 1 and unique_only, "unique shop pool contains only the unique artifact")
	game.inventory["cursed_heart"] = 1
	game.inventory["cursed_trophy"] = 1
	_check(game._get_curse_level() == 2, "curse intensity is the sum of owned cursed item stacks")
	_check(game._should_spawn_cursed_wave(8, 2, 0.0), "cursed items can trigger an enhanced non-boss wave")
	_check(not game._should_spawn_cursed_wave(10, 2, 0.0), "curses do not replace the scheduled fifth-wave boss")

	# Two active items must have independent selection and cooldown state.
	game.inventory["field_repair"] = 1
	game.inventory["pulse_bomb"] = 1
	game._sync_active_artifact_selection()
	_check(game.selected_active_artifact_id == "field_repair", "first owned active artifact is selected")
	game.player_hp = game.max_hp - 30.0
	game._activate_artifact()
	_check(is_equal_approx(game.player_hp, game.max_hp - 8.0), "repair artifact heals the player")
	_check(is_equal_approx(float(game.active_artifact_cooldowns.get("field_repair", 0.0)), 30.0), "repair cooldown is stored separately")
	_check(int(game.active_artifact_activations.get("field_repair", 0)) == 1, "repair activation counter increments")

	game._cycle_active_artifact()
	_check(game.selected_active_artifact_id == "pulse_bomb", "E cycles to the next active artifact")
	var target = EnemyScript.new()
	game.enemies.add_child(target)
	target.setup(game.player, 100.0, 0.0, "grunt", 1)
	target.global_position = game.player.global_position + Vector2(12.0, 0.0)
	game._activate_artifact()
	_check(target.health < 100.0, "pulse bomb damages an enemy in range")
	_check(is_equal_approx(float(game.active_artifact_cooldowns.get("pulse_bomb", 0.0)), 38.0), "pulse cooldown is independent from repair cooldown")
	game.inventory["sentry_protocol"] = 1
	game._sync_active_artifact_selection()
	game._select_active_artifact("sentry_protocol")
	game._activate_artifact()
	_check(game.get_tree().get_nodes_in_group("active_turret").size() == 1, "active artifact deploys a strong temporary turret")
	game.inventory["scrap_turret"] = 1
	game._trigger_items("periodic", {"delta":24.0})
	_check(game.get_tree().get_nodes_in_group("support_turret").size() == 1, "passive artifact periodically deploys a weaker support turret")
	_check(float(game.active_artifact_cooldowns.get("field_repair", 0.0)) > 0.0, "repair cooldown remains active after pulse")

	# Inventory must scroll and active cards must select the correct item.
	game._toggle_inventory()
	_check(game.inventory_active, "inventory opens")
	_check(game.inventory_panel.find_child("InventoryScroll", true, false) != null, "inventory contains a scroll container")
	var repair_button: Button
	for button in game.inventory_active_buttons:
		if str(button.get_meta("inventory_item_id", "")) == "field_repair":
			repair_button = button
			break
	_check(is_instance_valid(repair_button), "active artifact has a selection button")
	if is_instance_valid(repair_button):
		repair_button.pressed.emit()
	_check(game.selected_active_artifact_id == "field_repair", "inventory button selects its own active artifact")
	var materials_before_sale := game.materials
	game._remove_inventory_item("field_repair", true)
	_check(not game.inventory.has("field_repair"), "sold active artifact is removed from inventory")
	_check(not game.active_artifact_cooldowns.has("field_repair"), "sold active artifact cooldown is removed")
	_check(game.selected_active_artifact_id == "pulse_bomb", "another owned active artifact becomes selected")
	_check(game.materials > materials_before_sale, "selling active artifact grants materials")
	_check(game.inventory_active, "inventory remains open after item management")
	game._close_inventory()

	# Free XP level-ups remain a separate progression track from paid shop upgrades.
	var level_before_free_pick := game.level
	var damage_before_free_pick := game.damage
	game.xp = 0
	game.xp_to_next = 5
	game._show_level_up()
	_check(game.level_up_active and game.get_tree().paused, "normal XP level-up pauses the wave for a free choice")
	game._apply_upgrade({"id":"damage"}, game.level_up_panel)
	_check(game.level == level_before_free_pick + 1 and game.damage > damage_before_free_pick, "free level-up applies its own upgrade and advances the XP level")
	_check(not game.level_up_active and not game.get_tree().paused, "free level-up returns control to the active run")

	# Duplicate copies fuse into a higher-tier weapon rather than being rejected.
	game._apply_shop_upgrade("weapon_sidearm")
	_check(int(game.inventory.get("weapon_sidearm", 0)) == 2, "duplicate weapon copies are tracked as separate inventory instances")
	game._merge_weapon("weapon_sidearm")
	_check(int(game.inventory.get("weapon_sidearm", 0)) == 1, "fusion consumes two copies and leaves one upgraded weapon")
	_check(game.player.weapon_nodes.size() == 1 and int(game.player.weapon_nodes[0].weapon_tier) == 2, "two matching weapons fuse into tier two")
	# Selling a weapon removes its live node, and the shop can restore it.
	var materials_before_weapon_sale := game.materials
	game._remove_inventory_item("weapon_sidearm", true)
	_check(not game.inventory.has("weapon_sidearm"), "sold weapon is removed from inventory")
	_check(game.materials == materials_before_weapon_sale + 6, "selling weapon grants six materials")
	var sidearm_count := 0
	for weapon in game.player.weapon_nodes:
		if is_instance_valid(weapon) and str(weapon.weapon_id) == "sidearm":
			sidearm_count += 1
	_check(sidearm_count == 0, "sold weapon is removed from the live arsenal")

	game.materials = 100
	game._open_shop(0)
	_check(game.shop_tab_buttons.size() == 5, "shop exposes three category tabs")
	_check(not game.shop_free_reroll_used and game.shop_reroll_button.text == "ОБНОВИТЬ БЕСПЛАТНО", "each shop visit starts with one free reroll")
	game._select_shop_category("artifact_passive")
	var pinned_test_offer: Dictionary = game.shop_offers[1]
	var pinned_test_id := str(pinned_test_offer.id)
	game._toggle_shop_pin("artifact_passive", 1)
	var second_pinned_id := str(game.shop_offers[0].id)
	game._toggle_shop_pin("artifact_passive", 0)
	var pinned_regenerated := game._generate_shop_offers("artifact_passive")
	_check(pinned_regenerated.size() == 3 and str(pinned_regenerated[1].id) == pinned_test_id and str(pinned_regenerated[0].id) == second_pinned_id, "multiple pinned offers remain in their original slots while other offers are regenerated")
	var materials_before_free_reroll := game.materials
	game._reroll_shop()
	_check(game.materials == materials_before_free_reroll and game.shop_free_reroll_used, "first shop reroll is free")
	var materials_before_paid_reroll := game.materials
	game._reroll_shop()
	_check(game.materials == materials_before_paid_reroll - 3, "second shop reroll charges the configured material cost")
	_check(str(game.shop_offers[1].id) == pinned_test_id and str(game.shop_offers[0].id) == second_pinned_id, "multiple pinned offers survive both free and paid rerolls")
	game._toggle_shop_pin("artifact_passive", 1)
	_check(game.shop_pinned_offers.has("artifact_passive") and not game._is_shop_offer_pinned("artifact_passive", 1), "one pinned offer can be unpinned without releasing other pins")
	game._toggle_shop_pin("artifact_passive", 0)
	_check(not game.shop_pinned_offers.has("artifact_passive"), "all pins are released when each pinned offer is unpinned")
	_check(game.shop_offer_groups.has("weapon") and game.shop_offer_groups.has("upgrade") and game.shop_offer_groups.has("artifact_passive") and game.shop_offer_groups.has("artifact_active") and game.shop_offer_groups.has("artifact_unique"), "shop builds weapon, upgrade and artifact pools")

	game.shop_offer_groups["weapon"] = [{
		"id":"weapon_sidearm", "title":"Пистолет", "description":"Тестовая покупка",
		"rarity":"Обычное", "cost":1, "bought":false, "category":"weapon"
	}]
	game._select_shop_category("weapon")
	_check(game.shop_offers.size() == 1 and str(game.shop_offers[0].id) == "weapon_sidearm", "weapon tab shows weapon stock")
	game._buy_shop_item(0)
	sidearm_count = 0
	for weapon in game.player.weapon_nodes:
		if is_instance_valid(weapon) and str(weapon.weapon_id) == "sidearm":
			sidearm_count += 1
	_check(sidearm_count == 1, "repurchased weapon returns to the live arsenal")
	game._apply_shop_upgrade("weapon_scrap_blade")
	var melee_count := 0
	for owned_weapon in game.player.weapon_nodes:
		if bool(owned_weapon.get("is_melee")):
			melee_count += 1
	_check(melee_count == 1, "melee weapon can be acquired independently from ranged weapons")
	game.inventory["rangefinder_array"] = 2
	game.inventory["compact_barrel"] = 1
	game.inventory["deadeye_lens"] = 1
	game.inventory["oversized_payload"] = 1
	game.inventory["needle_core"] = 1
	game._recalculate_artifact_bonuses()
	_check(is_equal_approx(game.artifact_weapon_range_multiplier, 0.18), "range bonuses and range penalties combine additively")
	_check(is_equal_approx(game.artifact_crit_damage_multiplier, 0.25), "critical damage item modifies critical damage independently")
	_check(is_equal_approx(game.artifact_projectile_size_multiplier, 0.15) and game.artifact_pierce_bonus == 1, "projectile size and pierce items update their dedicated weapon stats")
	_check(is_equal_approx(game.artifact_explosion_radius_multiplier, 0.12), "explosion radius item updates area scaling")
	_check(bool(game.shop_offers[0].bought), "purchased shop card is marked as bought")

	game.shop_offer_groups["upgrade"] = [{
		"id":"damage", "title":"Урон", "description":"Тестовое улучшение",
		"rarity":"Обычное", "cost":1, "bought":false, "category":"upgrade"
	}]
	game._select_shop_category("upgrade")
	var damage_before := game.damage
	game._buy_shop_item(0)
	_check(game.damage > damage_before, "base upgrade is applied from upgrade category")

	game.shop_offer_groups["artifact_active"] = [{
		"id":"pulse_bomb", "title":"Импульсная бомба", "description":"Активный предмет",
		"rarity":"Эпическое", "cost":1, "bought":false, "category":"artifact_active"
	}]
	game._select_shop_category("artifact_active")
	game._buy_shop_item(0)
	_check(int(game.inventory.get("pulse_bomb", 0)) == 2, "active artifact can be acquired from its own shop category")

	game.shop_offer_groups["artifact_passive"] = [{
		"id":"blood_thread", "title":"Нить кровопийцы", "description":"Пассивный предмет",
		"rarity":"Обычное", "cost":1, "bought":false, "category":"artifact_passive"
	}]
	game._select_shop_category("artifact_passive")
	game._buy_shop_item(0)
	_check(int(game.inventory.get("blood_thread", 0)) == 1, "passive artifact can be acquired from its own shop category")

	game.shop_offer_groups["artifact_unique"] = [{
		"id":"last_contract", "title":"Контракт последнего шанса", "description":"Уникальный предмет",
		"rarity":"Легендарное", "cost":1, "bought":false, "category":"artifact"
	}]
	game._select_shop_category("artifact_unique")
	game._buy_shop_item(0)
	_check(int(game.inventory.get("last_contract", 0)) == 1, "unique artifact is acquired from artifact category")
	_check(game.max_hp < 100.0, "unique artifact applies its health trade-off")
	_check(game.shop_category == "artifact_unique", "shop category state remains synchronized")

	# The random baseline uses active items without a heuristic priority list.
	game.inventory.erase("pulse_bomb")
	game.player_hp = game.max_hp * 0.5
	for active_id in game.active_artifact_cooldowns.keys():
		game.active_artifact_cooldowns[active_id] = 0.0
	var activations_before: Dictionary = game.active_artifact_activations.duplicate()
	game._bot_random_activate_artifact()
	var random_active_used := false
	for active_id in game.active_artifact_activations.keys():
		if int(game.active_artifact_activations[active_id]) > int(activations_before.get(active_id, 0)):
			random_active_used = true
	_check(random_active_used, "random baseline bot also uses an available active artifact")

	# Adaptive difficulty must react to a single completed wave, including a weak one.
	game.wave_start_kills = 100
	game.kills = 117
	game.wave_kill_target = 17
	game.wave_damage_taken = 0.0
	game.player_hp = game.max_hp
	game.wave_time = 10.0
	game.wave_duration = 35.0
	game.adaptive_difficulty = 1.0
	game.difficulty_trend = 0.0
	game._update_adaptive_difficulty()
	var strong_target := game.adaptive_target
	var strong_difficulty := game.adaptive_difficulty
	_check(strong_target > 1.2 and strong_difficulty > 1.0, "strong wave raises adaptive threat without overreacting")
	game.kills = 117
	game.player_hp = 1.0
	game.wave_damage_taken = 200.0
	game.wave_time = game.wave_duration
	game.difficulty_trend = 0.0
	game._update_adaptive_difficulty()
	_check(game.adaptive_target < strong_target and game.adaptive_difficulty < strong_difficulty, "weak wave lowers adaptive threat")
	game.adaptive_difficulty = 1.0
	game.wave = 20
	var wave_20_health_scale := game._get_enemy_health_scale()
	game.wave = 30
	var wave_30_health_scale := game._get_enemy_health_scale()
	game.wave = 40
	var wave_40_health_scale := game._get_enemy_health_scale()
	_check(wave_30_health_scale > wave_20_health_scale * 2.0, "enemy health switches to a clearly geometric growth curve after wave twenty")
	_check(wave_40_health_scale > wave_30_health_scale * 1.6, "late-wave geometric pressure continues compounding beyond wave thirty")

	# Long-run scaling: stacked healing has diminishing returns, while enemy pressure
	# continues to increase after the early/mid-game.
	game.max_hp = 200.0
	game.regen = 200.0
	var regen_at_200 := game._get_effective_regen()
	game.regen = 400.0
	var regen_at_400 := game._get_effective_regen()
	_check(regen_at_400 > regen_at_200, "additional regeneration remains useful")
	_check(regen_at_400 < regen_at_200 * 1.5, "stacked regeneration has strong diminishing returns")
	game.player_hp = 100.0
	game.kill_heal_budget = game.max_hp * 0.015
	game._apply_kill_heal(20.0)
	game._apply_kill_heal(20.0)
	_check(is_equal_approx(game.player_hp, 103.0), "lifesteal and kill-trigger healing share a per-kill budget")
	_check(is_zero_approx(game.kill_heal_budget), "per-kill healing budget cannot be reused")
	game.adaptive_difficulty = 1.0
	game.wave = 20
	var enemy_health_wave_20 := game._get_enemy_health_scale()
	var contact_damage_wave_20 := game._get_enemy_contact_damage()
	game.wave = 60
	var enemy_health_wave_60 := game._get_enemy_health_scale()
	var contact_damage_wave_60 := game._get_enemy_contact_damage()
	_check(enemy_health_wave_60 > enemy_health_wave_20 * 1.5, "late-wave enemy health scales beyond linear progression")
	_check(contact_damage_wave_60 > contact_damage_wave_20, "late-wave contact damage increases")

	# Do not call _close_shop(): it starts a real wave and writes the player's save.
	game.shop_active = false
	if is_instance_valid(game.shop_panel):
		game.shop_panel.queue_free()
	game.get_tree().paused = false
	game.queue_free()
	await process_frame

	if failures.is_empty():
		print("SHOP_INVENTORY_TESTS_PASSED checks=", checks)
		quit(0)
	else:
		push_error("SHOP_INVENTORY_TESTS_FAILED checks=%d failures=%d: %s" % [checks, failures.size(), ", ".join(failures)])
		quit(1)
