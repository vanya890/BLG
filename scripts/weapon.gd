extends Node2D
class_name AutoWeapon

var weapon_id := "sidearm"
var display_name := "Пистолет"
var projectile_kind := "bullet"
var fire_interval := 0.8
var base_fire_interval := 0.8
var damage_scale := 1.0
var projectile_speed := 620.0
var weapon_range := 720.0
var target: Node2D
var cooldown := 0.0
var muzzle_flash := 0.0
var barrel_length := 24.0
var weapon_color := Color("#d6b36f")
var volley_sequence := 0
var recoil_offset := 0.0
var ammo_type := "rounds"
var ammo_capacity := 12
var ammo := 12
var reload_duration := 1.0
var reload_remaining := 0.0
var reload_shell_by_shell := false
var weapon_tier := 1
var is_melee := false


func configure(id: String, title: String, shot_kind: String, interval: float, power: float, speed: float, tint: Color, effective_range: float) -> void:
	weapon_id = id
	display_name = title
	projectile_kind = shot_kind
	fire_interval = interval
	base_fire_interval = interval
	damage_scale = power
	projectile_speed = speed
	weapon_range = maxf(1.0, effective_range)
	weapon_color = tint
	is_melee = shot_kind == "melee"
	weapon_tier = 1
	match weapon_id:
		"shotgun":
			barrel_length = 29.0
			reload_shell_by_shell = true
			ammo_type = "shells"
			ammo_capacity = 6
			reload_duration = 1.45
		"railgun":
			barrel_length = 35.0
			ammo_type = "energy cells"
			ammo_capacity = 4
			reload_duration = 1.8
		"orbital":
			barrel_length = 19.0
			ammo_type = "echo charges"
			ammo_capacity = 8
			reload_duration = 1.25
		"flamethrower":
			barrel_length = 27.0
			ammo_type = "fuel cells"
			ammo_capacity = 10
			reload_duration = 1.4
		"tesla_coil":
			barrel_length = 24.0
			ammo_type = "charge cells"
			ammo_capacity = 5
			reload_duration = 1.6
		"grenade_launcher":
			barrel_length = 30.0
			ammo_type = "grenades"
			ammo_capacity = 4
			reload_duration = 2.0
		"artillery":
			barrel_length = 38.0
			ammo_type = "artillery shells"
			ammo_capacity = 3
			reload_duration = 2.4
		"boomerang":
			barrel_length = 20.0
			ammo_type = "returning blades"
			ammo_capacity = 2
			reload_duration = 1.2
		"scrap_blade":
			barrel_length = 23.0
			ammo_type = ""
			ammo_capacity = 0
			reload_duration = 0.0
		_:
			ammo_type = "light rounds"
			ammo_capacity = 12
			reload_duration = 1.05
	ammo = ammo_capacity
	reload_remaining = 0.0


func _process(delta: float) -> void:
	var previous_recoil := recoil_offset
	recoil_offset = move_toward(recoil_offset, 0.0, delta * 62.0)
	if not is_equal_approx(previous_recoil, recoil_offset):
		queue_redraw()


func update_target(value: Node2D) -> void:
	target = value
	if is_instance_valid(target):
		rotation = global_position.direction_to(target.global_position).angle()


func tick(delta: float) -> bool:
	cooldown = maxf(0.0, cooldown - delta)
	muzzle_flash = maxf(0.0, muzzle_flash - delta)
	if reload_remaining > 0.0:
		reload_remaining = maxf(0.0, reload_remaining - delta)
		if reload_remaining <= 0.0:
			if reload_shell_by_shell:
				ammo = mini(ammo_capacity, ammo + 1)
				if ammo < ammo_capacity:
					reload_remaining = 0.42
			else:
				ammo = ammo_capacity
		return false
	if not is_melee and ammo <= 0:
		reload_remaining = 0.42 if reload_shell_by_shell else reload_duration
		return false
	if cooldown > 0.0 or not is_instance_valid(target):
		return false
	if not is_melee:
		ammo -= 1
	cooldown = fire_interval
	muzzle_flash = 0.09
	recoil_offset = 7.0 if weapon_id == "railgun" else (5.0 if weapon_id == "shotgun" else 3.0)
	volley_sequence += 1
	queue_redraw()
	return true


# Returns shot descriptors in weapon-local angular space. No projectile homes
# after leaving the muzzle: aim is sampled once, then the projectile owns its path.
func build_volley(base_direction: Vector2, extra_shots: int = 1) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var aim_angle := base_direction.angle()
	match weapon_id:
		"shotgun":
			const PELLET_COUNT := 7
			for index in range(PELLET_COUNT):
				var t := float(index) / float(PELLET_COUNT - 1) - 0.5
				shots.append({
					"direction": Vector2.RIGHT.rotated(aim_angle + t * 0.72 + randf_range(-0.025, 0.025)),
					"damage_scale": 0.34,
					"speed_scale": randf_range(0.91, 1.04),
					"pierce": 0,
					"curve_rate": 0.0
				})
		"railgun":
			shots.append({
				"direction": Vector2.RIGHT.rotated(aim_angle + randf_range(-0.012, 0.012)),
				"damage_scale": 1.0,
				"speed_scale": 1.0,
				"pierce": 2,
				"curve_rate": 0.0
			})
		"flamethrower":
			for index in range(5):
				var t := float(index) / 4.0 - 0.5
				shots.append({"direction": Vector2.RIGHT.rotated(aim_angle + t * 0.48 + randf_range(-0.035, 0.035)), "damage_scale": 0.42, "speed_scale": 0.76, "pierce": 0, "curve_rate": randf_range(-0.25, 0.25)})
		"tesla_coil":
			shots.append({"direction": Vector2.RIGHT.rotated(aim_angle + randf_range(-0.025, 0.025)), "damage_scale": 0.9, "speed_scale": 1.2, "pierce": 0, "curve_rate": 0.0})
		"grenade_launcher":
			shots.append({"direction": Vector2.RIGHT.rotated(aim_angle + randf_range(-0.045, 0.045)), "damage_scale": 2.2, "speed_scale": 0.62, "pierce": 0, "curve_rate": 0.48})
		"artillery":
			shots.append({"direction": Vector2.RIGHT.rotated(aim_angle + randf_range(-0.018, 0.018)), "damage_scale": 3.0, "speed_scale": 0.52, "pierce": 0, "curve_rate": 0.22})
		"boomerang":
			for index in range(2):
				var side := -1.0 if index == 0 else 1.0
				shots.append({"direction": Vector2.RIGHT.rotated(aim_angle + side * 0.16), "damage_scale": 0.72, "speed_scale": 0.92, "pierce": 1, "curve_rate": side * 1.0})
		"orbital":
			for index in range(3):
				var t := float(index) - 1.0
				shots.append({
					"direction": Vector2.RIGHT.rotated(aim_angle + t * 0.24 + randf_range(-0.035, 0.035)),
					"damage_scale": 0.52,
					"speed_scale": 0.82,
					"pierce": 0,
					"curve_rate": 1.25 * (1.0 if index % 2 == 0 else -1.0)
				})
		_:
			var count := maxi(1, extra_shots)
			for index in range(count):
				var centered := float(index) - float(count - 1) * 0.5
				var inaccuracy := 0.065 if weapon_id == "sidearm" else 0.035
				var jitter := randf_range(-inaccuracy, inaccuracy)
				shots.append({
					"direction": Vector2.RIGHT.rotated(aim_angle + centered * 0.055 + jitter),
					"damage_scale": 1.0,
					"speed_scale": randf_range(0.98, 1.02),
					"pierce": 0,
					"curve_rate": 0.0
				})
	return shots


func refill_ammo() -> void:
	ammo = ammo_capacity
	reload_remaining = 0.0


func set_tier(value: int) -> void:
	weapon_tier = clampi(value, 1, 5)
	damage_scale *= pow(1.55, float(weapon_tier - 1))
	base_fire_interval *= pow(0.94, float(weapon_tier - 1))
	fire_interval = base_fire_interval
	ammo_capacity = 0 if is_melee else mini(24, ammo_capacity + (weapon_tier - 1) * 2)
	if not is_melee:
		ammo = ammo_capacity
	queue_redraw()


func get_ammo_status() -> String:
	if is_melee:
		return "∞"
	if reload_remaining > 0.0:
		return "перезарядка %.1fс" % reload_remaining
	return "%d/%d %s" % [ammo, ammo_capacity, ammo_type]


func get_muzzle_position() -> Vector2:
	return to_global(Vector2(barrel_length + 5.0, 0.0))


func _draw() -> void:
	draw_set_transform(Vector2(-recoil_offset, 0.0), 0.0, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-5),Vector2(5,-7),Vector2(12,-4),Vector2(12,4),Vector2(3,7),Vector2(-10,5)]), Color("#273237"))
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-4),Vector2(5,-5),Vector2(9,-2),Vector2(9,2),Vector2(3,4),Vector2(-8,3)]), weapon_color)
	draw_colored_polygon(PackedVector2Array([Vector2(2,3),Vector2(8,3),Vector2(5,15),Vector2(-1,14)]), Color("#48514e"))
	match weapon_id:
		"scrap_blade":
			draw_colored_polygon(PackedVector2Array([Vector2(1,-5),Vector2(20,-3),Vector2(30,0),Vector2(20,3),Vector2(1,5)]), Color("#d7e1d5"))
			draw_line(Vector2(4,0),Vector2(28,0),Color("#fff0bf"),1.5)
			draw_rect(Rect2(Vector2(-4,-7),Vector2(9,14)),Color("#7d6047"))
		"shotgun":
			draw_rect(Rect2(Vector2(5,-5),Vector2(25,10)), Color("#596c69"))
			draw_rect(Rect2(Vector2(23,-3),Vector2(12,6)), weapon_color.lightened(0.2))
			draw_rect(Rect2(Vector2(-7,6),Vector2(14,5)), Color("#8c604b"))
		"railgun":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-7),Vector2(28,-5),Vector2(37,0),Vector2(28,5),Vector2(0,7)]), Color("#687d86"))
			draw_line(Vector2(4,0),Vector2(34,0),Color("#8de2ed"),2.5)
			draw_rect(Rect2(Vector2(-5,-9),Vector2(12,18)), Color("#8a78ae"))
		"flamethrower":
			draw_rect(Rect2(Vector2(3,-7),Vector2(28,14)), Color("#59665e"))
			draw_colored_polygon(PackedVector2Array([Vector2(27,-5),Vector2(38,-2),Vector2(38,2),Vector2(27,5)]), Color("#e88c58"))
			draw_circle(Vector2(37,0),4,Color("#ffd17b"))
		"tesla_coil":
			draw_rect(Rect2(Vector2(0,-8),Vector2(22,16)), Color("#475b68"))
			for coil in range(3): draw_arc(Vector2(8 + coil * 6,0),6.0,0.0,TAU,16,Color("#8de8ef"),1.8)
		"grenade_launcher":
			draw_rect(Rect2(Vector2(2,-8),Vector2(28,16)), Color("#5d6656"))
			draw_circle(Vector2(28,0),6.0,Color("#c1a56c"))
			draw_line(Vector2(22,-6),Vector2(32,-10),Color("#f0d7a2"),2.0)
		"artillery":
			draw_colored_polygon(PackedVector2Array([Vector2(-2,-10),Vector2(25,-8),Vector2(39,-4),Vector2(39,4),Vector2(25,8),Vector2(-2,10)]), Color("#64706a"))
			draw_rect(Rect2(Vector2(-9,-12),Vector2(13,24)), Color("#48544e"))
		"boomerang":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(12,-5),Vector2(4,0),Vector2(13,7),Vector2(0,10),Vector2(-5,2)]), Color("#8bc5a4"))
			draw_colored_polygon(PackedVector2Array([Vector2(-2,-7),Vector2(7,-2),Vector2(1,1),Vector2(8,6),Vector2(-3,7)]), Color("#d6e5c4"))
		"orbital":
			draw_circle(Vector2(8,0),9,Color("#39465c"))
			draw_arc(Vector2(8,0),12,0.0,TAU,24,weapon_color,2.2)
			draw_circle(Vector2(8,0),4,Color("#8ee0d2"))
		_:
			draw_rect(Rect2(Vector2(6,-3),Vector2(19,6)), Color("#586a67"))
			draw_rect(Rect2(Vector2(19,-2),Vector2(8,4)), weapon_color)
	if muzzle_flash > 0.0:
		if is_melee:
			draw_arc(Vector2(17,0), 54.0, -0.95, 0.95, 20, Color("#fff0bf", clampf(muzzle_flash / 0.16, 0.0, 1.0)), 5.0)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(barrel_length,0),Vector2(barrel_length+8,-5),Vector2(barrel_length+15,0),Vector2(barrel_length+8,5)]), Color("#ffe39a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
