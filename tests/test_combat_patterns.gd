extends SceneTree

const MainScript = preload("res://scripts/main.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const EnemyDirectorScript = preload("res://scripts/enemy_director.gd")

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("COMBAT TEST FAILED: " + label)


func _find_weapon(game: Node, id: String) -> Node:
	for weapon in game.player.weapon_nodes:
		if str(weapon.weapon_id) == id:
			return weapon
	return null


func _run() -> void:
	var game := MainScript.new()
	root.add_child(game)
	game.get_tree().paused = false
	await process_frame
	_check(game.player.weapon_nodes.size() == 1, "a new run starts with exactly one weapon")
	_check(game._is_boss_wave(5) and game._is_boss_wave(10) and game._is_boss_wave(15), "a boss is scheduled every fifth wave")
	_check(not game._is_boss_wave(4) and not game._is_boss_wave(6), "non-fifth waves do not schedule the guaranteed boss")
	_check(game._is_swarm_wave(4) and game._is_swarm_wave(8), "every fourth non-boss wave is a swarm wave")
	_check(not game._is_swarm_wave(5) and not game._is_swarm_wave(10), "boss waves are not replaced by swarm waves")

	var sidearm = _find_weapon(game, "sidearm")
	game.player.add_weapon("shotgun")
	game.player.add_weapon("railgun")
	game.player.add_weapon("orbital")
	var shotgun = _find_weapon(game, "shotgun")
	var railgun = _find_weapon(game, "railgun")
	var orbital = _find_weapon(game, "orbital")
	_check(is_instance_valid(sidearm) and sidearm.build_volley(Vector2.RIGHT, 1).size() == 1, "sidearm fires a single shot")
	_check(is_equal_approx(sidearm.weapon_range, 720.0) and is_equal_approx(shotgun.weapon_range, 460.0), "sidearm and shotgun expose distinct effective ranges")
	_check(is_equal_approx(railgun.weapon_range, 1120.0) and is_equal_approx(orbital.weapon_range, 900.0), "long-range weapon families expose their configured ranges")
	var visible_spread := false
	for shot_index in range(12):
		var sampled_shot: Dictionary = sidearm.build_volley(Vector2.RIGHT, 1)[0]
		var sampled_direction: Vector2 = sampled_shot.get("direction", Vector2.RIGHT)
		if absf(sampled_direction.angle()) > 0.02:
			visible_spread = true
	_check(visible_spread, "sidearm shots have real angular inaccuracy instead of guaranteed hits")
	_check(is_instance_valid(shotgun) and shotgun.build_volley(Vector2.RIGHT).size() == 7, "shotgun fires a seven-pellet fan")
	var rail_shots: Array = railgun.build_volley(Vector2.RIGHT)
	_check(rail_shots.size() == 1 and int(rail_shots[0].pierce) == -1, "railgun fires a straight shot with unlimited pierce")
	var rail_damage_t1: float = railgun.damage_scale
	var rail_interval_t1: float = railgun.base_fire_interval
	railgun.set_tier(5)
	_check(railgun.damage_scale > rail_damage_t1 * 4.0 and railgun.base_fire_interval < rail_interval_t1 * 0.75, "tier five dramatically increases railgun damage and firing cadence")
	_check(railgun.projectile_size_scale > 1.5 and railgun.projectile_speed > 1200.0 and railgun.weapon_range > 1300.0, "high railgun tiers improve projectile scale, speed and range")
	railgun.set_tier(2)
	_check(is_equal_approx(railgun.damage_scale, railgun.base_damage_scale * 1.48), "reapplying a lower tier recalculates from base stats without compounding")
	railgun.set_tier(1)
	shotgun.set_tier(5)
	_check(shotgun.build_volley(Vector2.RIGHT).size() == 15, "tier five shotgun fires a much wider fifteen-pellet volley")
	shotgun.set_tier(1)
	var orbital_shots: Array = orbital.build_volley(Vector2.RIGHT)
	var orbital_curves := 0
	for shot in orbital_shots:
		if absf(float(shot.curve_rate)) > 0.1:
			orbital_curves += 1
	_check(orbital_shots.size() == 5 and orbital_curves == 5, "orbital emitter fires a five-orb curved volley")
	for weapon_id in ["flamethrower", "tesla_coil", "grenade_launcher", "artillery", "boomerang", "scrap_blade"]:
		_check(game.player.add_weapon(weapon_id), "%s can be installed without replacing other weapons" % weapon_id)
	var flame = _find_weapon(game, "flamethrower")
	var tesla = _find_weapon(game, "tesla_coil")
	var grenade = _find_weapon(game, "grenade_launcher")
	var artillery = _find_weapon(game, "artillery")
	var boomerang = _find_weapon(game, "boomerang")
	var scrap_blade = _find_weapon(game, "scrap_blade")
	_check(is_instance_valid(scrap_blade) and scrap_blade.is_melee and scrap_blade.build_volley(Vector2.RIGHT).size() == 1, "scrap blade is a real melee weapon without ammunition")
	_check(game._roll_critical_tier(1.0) == 1, "100 percent critical chance guarantees a first-tier critical")
	var double_crit_count := 0
	for crit_roll in range(1000):
		if game._roll_critical_tier(1.5) == 2:
			double_crit_count += 1
	_check(double_crit_count > 430 and double_crit_count < 570, "150 percent critical chance guarantees one crit tier and grants roughly 50 percent chance for tier two")
	_check(flame.build_volley(Vector2.RIGHT).size() == 5, "fire weapon emits a short-range flame fan")
	_check(tesla.build_volley(Vector2.RIGHT).size() == 1, "electric weapon emits a focused arc bolt")
	_check(grenade.build_volley(Vector2.RIGHT).size() == 1 and artillery.build_volley(Vector2.RIGHT).size() == 1, "explosive and artillery weapons fire heavy shells")
	_check(boomerang.build_volley(Vector2.RIGHT).size() == 3, "thrown weapon releases a three-blade returning fan")
	shotgun.ammo = 0
	shotgun.tick(0.0)
	shotgun.tick(0.43)
	_check(shotgun.ammo == 1 and shotgun.reload_remaining > 0.0, "shotgun reloads one shell at a time instead of refilling the whole magazine")

	# Character-specific caps are enforced in the single stat mutation seam.
	game.selected_character = "mechanic"
	game.dodge_chance = 0.59
	game._add_dodge_chance(0.2)
	_check(is_equal_approx(game.dodge_chance, 0.60), "ordinary character dodge is capped at 60 percent")
	game.selected_character = "idol"
	game.dodge_chance = 0.0
	game._add_dodge_chance(1.0)
	_check(is_equal_approx(game.dodge_chance, 0.55), "idol dodge cap is character-specific")
	game.selected_character = "guardian"
	game.dodge_chance = 0.0
	game._add_dodge_chance(1.0)
	_check(is_equal_approx(game.dodge_chance, 0.45), "guardian dodge cap is character-specific")

	# Swept ray collision must hit at high speed, without tunnelling through the
	# enemy between physics frames. A miss must remain a miss.
	_check(sidearm.ammo_capacity == 12 and shotgun.ammo_capacity == 6, "sidearm and shotgun use different ammunition capacities")
	_check(railgun.ammo_capacity == 4 and orbital.ammo_capacity == 8, "energy and echo weapons have distinct ammunition reserves")
	var ammo_snapshot: Dictionary = game._get_weapon_ammo_state()
	_check(ammo_snapshot.has("boomerang") and ammo_snapshot.has("artillery"), "checkpoint ammo snapshot includes every installed weapon family")
	game.projectiles.position = Vector2(300.0, 180.0)
	game._spawn_projectile(Vector2.RIGHT, "bullet", 5.0, Vector2.ZERO, 500.0)
	var zero_origin_shot := game.projectiles.get_child(game.projectiles.get_child_count() - 1) as CharacterBody2D
	_check(zero_origin_shot.top_level and zero_origin_shot.spawn_initialized, "projectile is fully initialized and detached from parent transforms before entering the scene tree")
	_check(zero_origin_shot.global_position.is_zero_approx(), "an explicit world-origin muzzle position is not replaced by the player position")
	var projectile_count_before_invalid_direction := game.projectiles.get_child_count()
	game._spawn_projectile(Vector2.ZERO, "bullet", 5.0, Vector2.ZERO, 500.0)
	_check(game.projectiles.get_child_count() == projectile_count_before_invalid_direction, "zero-length aim vectors are rejected instead of creating stationary projectiles")
	zero_origin_shot.queue_free()
	game.projectiles.position = Vector2.ZERO
	game.inventory["echo_fragment"] = 1
	game.projectile_spawn_event_count = 5
	var projectile_count_before_echo := game.projectiles.get_child_count()
	game._spawn_projectile(Vector2.RIGHT, "bullet", 5.0, Vector2(30.0, 40.0), 500.0)
	_check(game.projectiles.get_child_count() == projectile_count_before_echo + 2, "every sixth projectile spawns one duplicate projectile without recursive duplication")
	for echo_projectile in game.projectiles.get_children():
		if echo_projectile.global_position.distance_to(Vector2(30.0, 40.0)) < 1.0:
			echo_projectile.queue_free()
	game.inventory.erase("echo_fragment")
	game._spawn_projectile(Vector2.RIGHT, "bullet", 5.0, Vector2(3000.0, 3000.0), 500.0, 0, 0.0, 1.0, 1.0, true, 250.0)
	var range_limited_projectile = game.projectiles.get_children().back()
	_check(is_equal_approx(range_limited_projectile.max_distance, 250.0) and range_limited_projectile.life >= 0.6, "effective weapon range controls projectile travel distance and guarantees enough lifetime to reach it")
	range_limited_projectile.queue_free()
	var summoner := EnemyScript.new()
	game.enemies.add_child(summoner)
	summoner.setup(game.player, 100.0, 0.0, "summoner", 4)
	var summon_state := [false]
	summoner.summon_requested.connect(func(_position: Vector2, _amount: int) -> void: summon_state[0] = true)
	summoner.attack_clock = 5.8
	summoner._physics_process(0.01)
	_check(bool(summon_state[0]), "summoner emits a minion-spawn request on its cadence")
	summoner.queue_free()
	var enemies_before_summon := game.enemies.get_child_count()
	game._on_enemy_summon_requested(Vector2(300.0, 300.0), 2)
	await process_frame
	_check(game.enemies.get_child_count() >= enemies_before_summon + 1, "summoned minions are created through a deferred safe-spawn path")
	var enemy := EnemyScript.new()
	game.enemies.add_child(enemy)
	enemy.setup(game.player, 100.0, 0.0, "grunt", 1)
	enemy.global_position = Vector2(90.0, 0.0)
	var melee_health_before := enemy.health
	game._perform_melee_attack(scrap_blade, Vector2.RIGHT, 1.0)
	_check(enemy.health < melee_health_before, "melee weapon deals damage in a directional arc")
	var crowd_member := EnemyScript.new()
	game.enemies.add_child(crowd_member)
	crowd_member.setup(game.player, 100.0, 0.0, "grunt", 1)
	crowd_member.global_position = Vector2(112.0, 18.0)
	EnemyDirectorScript.update_group_steering([enemy, crowd_member], Vector2(500.0, 0.0))
	_check(enemy.has_group_steering and crowd_member.has_group_steering, "enemy director assigns shared group steering")
	_check(enemy.steering_direction.length_squared() > 0.9 and crowd_member.steering_direction.length_squared() > 0.9, "group steering returns normalized movement vectors")
	crowd_member.queue_free()
	await physics_frame
	sidearm.update_target(enemy)
	sidearm.cooldown = 0.0
	sidearm.ammo = 1
	_check(sidearm.tick(0.0) and sidearm.ammo == 0, "sidearm consumes ammunition when firing")
	_check(not sidearm.tick(0.01) and sidearm.reload_remaining > 0.0, "empty magazine starts an automatic reload")
	sidearm.tick(sidearm.reload_duration + 0.01)
	_check(sidearm.ammo == sidearm.ammo_capacity, "automatic reload restores the magazine")
	var fast_shot := ProjectileScript.new()
	fast_shot.set_projectile_kind("rail")
	game.projectiles.add_child(fast_shot)
	fast_shot.global_position = Vector2(10.0, 0.0)
	fast_shot.speed = 5000.0
	fast_shot.configure(Vector2.RIGHT, 17.0, false, 0, 0.0)
	await physics_frame
	await physics_frame
	_check(enemy.health < 100.0, "swept projectile collision catches a fast shot crossing an enemy")
	_check(not is_instance_valid(fast_shot) or fast_shot.is_queued_for_deletion(), "non-piercing projectile is removed after impact")
	var pierce_target := EnemyScript.new()
	game.enemies.add_child(pierce_target)
	pierce_target.setup(game.player, 100.0, 0.0, "grunt", 1)
	pierce_target.global_position = Vector2(155.0, 0.0)
	var rail_shot := ProjectileScript.new()
	rail_shot.set_projectile_kind("rail")
	game.projectiles.add_child(rail_shot)
	rail_shot.global_position = Vector2(10.0, 0.0)
	rail_shot.speed = 12000.0
	rail_shot.configure(Vector2.RIGHT, 8.0, false, 2)
	await physics_frame
	await physics_frame
	_check(enemy.health < 90.0 and pierce_target.health < 100.0, "finite-pierce rail projectiles penetrate multiple enemies on one swept trajectory")
	var infinite_target := EnemyScript.new()
	game.enemies.add_child(infinite_target)
	infinite_target.setup(game.player, 100.0, 0.0, "grunt", 1)
	infinite_target.global_position = Vector2(220.0, 0.0)
	var infinite_rail := ProjectileScript.new()
	infinite_rail.set_projectile_kind("rail")
	game.projectiles.add_child(infinite_rail)
	infinite_rail.global_position = Vector2(10.0, 0.0)
	infinite_rail.speed = 12000.0
	infinite_rail.configure(Vector2.RIGHT, 8.0, false, -1)
	await physics_frame
	await physics_frame
	_check(infinite_rail.pierce_remaining == -1 and infinite_target.health < 100.0, "unlimited-pierce rail shots continue through additional targets without consuming pierce")
	_check(is_instance_valid(infinite_rail) and not infinite_rail.is_queued_for_deletion(), "unlimited-pierce rail shot remains alive until its range or lifetime ends")

	var fire_shot := ProjectileScript.new()
	fire_shot.set_projectile_kind("fire")
	game.projectiles.add_child(fire_shot)
	fire_shot.global_position = Vector2(10.0, 0.0)
	fire_shot.speed = 5000.0
	fire_shot.configure(Vector2.RIGHT, 5.0)
	await physics_frame
	await physics_frame
	_check(enemy.burn_remaining > 0.0, "fire projectiles apply a damage-over-time burn")
	var orb_health_before := enemy.health
	var orb_shot := ProjectileScript.new()
	orb_shot.set_projectile_kind("orb")
	game.projectiles.add_child(orb_shot)
	orb_shot.global_position = Vector2(10.0, 0.0)
	orb_shot.speed = 5000.0
	orb_shot.configure(Vector2.RIGHT, 5.0)
	await physics_frame
	await physics_frame
	_check(enemy.health < orb_health_before, "magic orb projectiles collide and damage enemies through the shared projectile pipeline")

	var electric_shot := ProjectileScript.new()
	electric_shot.set_projectile_kind("electric")
	game.projectiles.add_child(electric_shot)
	electric_shot.global_position = Vector2(10.0, 0.0)
	electric_shot.speed = 5000.0
	electric_shot.configure(Vector2.RIGHT, 5.0)
	await physics_frame
	await physics_frame
	_check(enemy.stun_time > 0.0, "electric projectiles briefly stun their direct target")

	var blast_neighbor := EnemyScript.new()
	game.enemies.add_child(blast_neighbor)
	blast_neighbor.setup(game.player, 100.0, 0.0, "grunt", 1)
	blast_neighbor.global_position = Vector2(112.0, 0.0)
	var explosion_state := [false, Vector2.ZERO, 0.0]
	var explosive_shot := ProjectileScript.new()
	explosive_shot.set_projectile_kind("explosive")
	explosive_shot.explosion_requested.connect(func(_position: Vector2, _radius: float, _power: float) -> void:
		explosion_state[0] = true
		explosion_state[1] = _position
		explosion_state[2] = _radius)
	explosive_shot.explosion_requested.connect(game._on_projectile_explosion)
	game.projectiles.add_child(explosive_shot)
	explosive_shot.global_position = Vector2(10.0, 0.0)
	explosive_shot.speed = 5000.0
	explosive_shot.configure(Vector2.RIGHT, 5.0)
	await physics_frame
	await physics_frame
	_check(bool(explosion_state[0]), "explosive projectiles request an area-damage detonation")
	_check(blast_neighbor.health < 100.0, "explosion damages nearby enemies, not only the direct collision target")

	var returning_blade := ProjectileScript.new()
	returning_blade.set_projectile_kind("thrown")
	game.projectiles.add_child(returning_blade)
	returning_blade.global_position = Vector2(220.0, 0.0)
	returning_blade.return_target = game.player
	returning_blade.traveled_distance = 190.0
	returning_blade.configure(Vector2.RIGHT, 5.0, false, 1, 0.0)
	await physics_frame
	_check(returning_blade.is_returning, "thrown blades switch to a return trajectory after reaching their outbound range")
	var temporary_owner := Node2D.new()
	game.add_child(temporary_owner)
	var orphaned_blade := ProjectileScript.new()
	orphaned_blade.set_projectile_kind("thrown")
	orphaned_blade.configure(Vector2.RIGHT, 5.0, false, 1)
	orphaned_blade.return_target = temporary_owner
	orphaned_blade.is_returning = true
	game.projectiles.add_child(orphaned_blade)
	temporary_owner.queue_free()
	await physics_frame
	_check(not is_instance_valid(orphaned_blade) or orphaned_blade.is_queued_for_deletion(), "returning projectiles despawn safely when their owner disappears")

	var miss := ProjectileScript.new()
	miss.set_projectile_kind("bullet")
	game.projectiles.add_child(miss)
	miss.global_position = Vector2(10.0, 40.0)
	miss.configure(Vector2.RIGHT, 9.0)
	await physics_frame
	var health_before_miss := enemy.health
	await physics_frame
	_check(is_equal_approx(enemy.health, health_before_miss), "projectile does not auto-hit a target outside its path")

	for remaining_enemy in game.enemies.get_children():
		remaining_enemy.queue_free()
	await process_frame
	var range_target := EnemyScript.new()
	game.enemies.add_child(range_target)
	range_target.setup(game.player, 100.0, 0.0, "grunt", 1)
	range_target.global_position = Vector2(500.0, 0.0)
	_check(not is_instance_valid(game._get_nearest_enemy(460.0)), "weapon targeting rejects enemies outside the selected weapon range")
	_check(game._get_nearest_enemy(720.0) == range_target, "weapon targeting accepts enemies inside the selected weapon range")
	_check(is_equal_approx(scrap_blade.weapon_range, 130.0), "melee weapon range is explicit and can scale with tier")

	game.get_tree().paused = false
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("COMBAT_PATTERN_TESTS_PASSED checks=", checks)
		quit(0)
	else:
		push_error("COMBAT_PATTERN_TESTS_FAILED checks=%d failures=%d: %s" % [checks, failures.size(), ", ".join(failures)])
		quit(1)
