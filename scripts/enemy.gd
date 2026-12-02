extends CharacterBody2D

signal died(world_position: Vector2, xp_value: int)
signal summon_requested(world_position: Vector2, amount: int)

var target: Node2D
var health := 3.0
var max_health := 3.0
var move_speed := 72.0
var enemy_kind := "grunt"
var wave_number := 1
var flash_time := 0.0
var attack_clock := 0.0
var charge_time := 0.0
var is_dead := false
var hitbox: CollisionShape2D
var wobble := 0.0
var stun_time := 0.0
var steering_direction := Vector2.ZERO
var has_group_steering := false
var hit_reaction := 0.0
var death_time := 0.0
var burn_damage_per_tick := 0.0
var burn_remaining := 0.0
var burn_tick_timer := 0.0
const DEATH_ANIMATION_DURATION := 0.24

func setup(p_target: Node2D, p_health: float, p_speed: float, p_kind: String = "grunt", p_wave: int = 1) -> void:
	target = p_target
	health = p_health
	max_health = p_health
	move_speed = p_speed
	enemy_kind = p_kind
	wave_number = p_wave
	_update_hitbox_size()

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	hitbox = CollisionShape2D.new()
	hitbox.name = "Hitbox"
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	hitbox.shape = circle
	add_child(hitbox)
	_update_hitbox_size()

func _update_hitbox_size() -> void:
	if not is_instance_valid(hitbox):
		return
	var circle := hitbox.shape as CircleShape2D
	if circle == null:
		circle = CircleShape2D.new()
		hitbox.shape = circle
	match enemy_kind:
		"boss": circle.radius = 28.0
		"tank": circle.radius = 19.0
		"runner", "idol_zombie": circle.radius = 13.0
		"zombie_girl", "nurse": circle.radius = 16.0
		"summoner": circle.radius = 18.0
		_: circle.radius = 15.0

func _process(delta: float) -> void:
	if is_dead:
		death_time = maxf(0.0, death_time - delta)
		var progress := 1.0 - death_time / DEATH_ANIMATION_DURATION
		scale = Vector2.ONE * maxf(0.02, 1.0 - progress * 0.92)
		rotation += delta * (2.5 if enemy_kind == "boss" else 5.0)
		modulate.a = 1.0 - progress
		queue_redraw()
		if death_time <= 0.0:
			queue_free()
		return
	if burn_remaining > 0.0:
		burn_remaining = maxf(0.0, burn_remaining - delta)
		burn_tick_timer -= delta
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 0.5
			take_damage(burn_damage_per_tick)
		if is_dead:
			return
	wobble += delta * (5.0 if enemy_kind == "runner" else 2.5)
	hit_reaction = maxf(0.0, hit_reaction - delta)
	var squash := hit_reaction / 0.10
	scale = Vector2(1.0 + squash * 0.12, 1.0 - squash * 0.10)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_clock += delta
	stun_time = maxf(0.0, stun_time - delta)
	if stun_time > 0.0:
		velocity = Vector2.ZERO
		return
	if enemy_kind == "boss" and attack_clock >= 4.2:
		attack_clock = 0.0
		charge_time = 0.7
	elif enemy_kind == "runner" and attack_clock >= 2.8:
		attack_clock = 0.0
		charge_time = 0.32
	elif enemy_kind == "summoner" and attack_clock >= 5.8:
		attack_clock = 0.0
		summon_requested.emit(global_position, 2)
	if is_instance_valid(target):
		var direction := steering_direction if has_group_steering else global_position.direction_to(target.global_position)
		if charge_time > 0.0:
			charge_time = maxf(0.0, charge_time - delta)
			velocity = direction * move_speed * 2.25
		elif enemy_kind == "runner":
			velocity = direction * move_speed * (1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.12)
		elif enemy_kind == "summoner":
			velocity = direction * move_speed * 0.68
		else:
			velocity = direction * move_speed
		move_and_slide()
	var previous_flash_time := flash_time
	flash_time = maxf(0.0, flash_time - delta)
	if flash_time != previous_flash_time:
		queue_redraw()

func apply_burn(damage_per_tick: float, duration: float) -> void:
	burn_damage_per_tick = maxf(burn_damage_per_tick, damage_per_tick)
	burn_remaining = maxf(burn_remaining, duration)
	burn_tick_timer = minf(burn_tick_timer if burn_tick_timer > 0.0 else 0.5, 0.5)


func set_group_steering(value: Vector2) -> void:
	steering_direction = value.normalized()
	has_group_steering = true


func apply_stun(duration: float) -> void:
	stun_time = maxf(stun_time, duration)
	velocity = Vector2.ZERO

func take_damage(amount: float) -> void:
	if is_dead:
		return
	health -= amount
	hit_reaction = 0.10
	flash_time = 0.12
	queue_redraw()
	if health <= 0.0:
		is_dead = true
		var reward := 1
		if enemy_kind == "tank":
			reward = 3
		elif enemy_kind == "boss":
			reward = 15
		died.emit(global_position, reward)
		death_time = DEATH_ANIMATION_DURATION
		collision_layer = 0
		collision_mask = 0
		if is_instance_valid(hitbox):
			hitbox.set_deferred("disabled", true)
		queue_redraw()

func _draw() -> void:
	var bob := sin(wobble) * (1.5 if enemy_kind != "boss" else 0.8)
	var base := Color("#d77c65")
	var radius := 12.0
	match enemy_kind:
		"runner":
			base = Color("#e5b65e")
			radius = 10.0
		"tank":
			base = Color("#8c86ae")
			radius = 18.0
		"boss":
			base = Color("#b96c79")
			radius = 26.0
	var body := Color("#fff1d7") if flash_time > 0.0 else base
	draw_colored_polygon(PackedVector2Array([Vector2(-radius, 5), Vector2(-radius*0.65, radius+7), Vector2(radius*0.7, radius+7), Vector2(radius+5, 4), Vector2(radius*0.7, -radius*0.55), Vector2(-radius*0.7, -radius*0.55)]), Color(0.0,0.0,0.0,0.24))
	if enemy_kind == "runner":
		draw_colored_polygon(PackedVector2Array([Vector2(-radius-4, 3+bob), Vector2(0,-radius-5+bob), Vector2(radius+7, 3+bob), Vector2(2,radius+4+bob)]), base.darkened(0.25))
		draw_colored_polygon(PackedVector2Array([Vector2(-radius, 1+bob), Vector2(-3,-radius+bob), Vector2(radius+3, 0+bob), Vector2(0,radius+bob)]), body)
	elif enemy_kind == "tank":
		draw_colored_polygon(PackedVector2Array([Vector2(-radius,-radius*0.55+bob), Vector2(-radius*0.5,-radius-4+bob), Vector2(radius*0.65,-radius+bob), Vector2(radius+3,-radius*0.15+bob), Vector2(radius,radius*0.7+bob), Vector2(0,radius+4+bob), Vector2(-radius-3,radius*0.45+bob)]), base.darkened(0.35))
		draw_colored_polygon(PackedVector2Array([Vector2(-radius+3,-radius*0.5+bob), Vector2(-radius*0.4,-radius+1+bob), Vector2(radius*0.5,-radius*0.75+bob), Vector2(radius-2,-radius*0.1+bob), Vector2(radius*0.6,radius*0.55+bob), Vector2(0,radius-1+bob), Vector2(-radius+1,radius*0.35+bob)]), body)
		draw_rect(Rect2(Vector2(-5,-5+bob), Vector2(10,10)), Color("#d4c8ad"))
	elif enemy_kind == "summoner":
		draw_colored_polygon(PackedVector2Array([Vector2(-18,-8+bob),Vector2(-11,-17+bob),Vector2(3,-19+bob),Vector2(17,-8+bob),Vector2(14,12+bob),Vector2(0,19+bob),Vector2(-16,10+bob)]), Color("#4c526f"))
		draw_colored_polygon(PackedVector2Array([Vector2(-13,-7+bob),Vector2(-7,-13+bob),Vector2(4,-14+bob),Vector2(12,-5+bob),Vector2(10,9+bob),Vector2(0,14+bob),Vector2(-12,7+bob)]), Color("#9b83b9"))
		draw_arc(Vector2(0,-19+bob), 9.0, 0.0, TAU, 24, Color("#d5a7ed"), 2.0)
		var summon_charge := clampf((attack_clock - 4.2) / 1.6, 0.0, 1.0)
		draw_arc(Vector2(0,-19+bob), 12.0 + summon_charge * 8.0, -PI * 0.5, TAU * summon_charge - PI * 0.5, 24, Color("#e8b6ff", 0.4 + summon_charge * 0.5), 2.0)
		draw_line(Vector2(8,3+bob),Vector2(23,-16+bob),Color("#d9c6ef"),3.0)
		draw_circle(Vector2(23,-16+bob),3.0,Color("#f1d58a"))
	elif enemy_kind == "boss":
		draw_colored_polygon(PackedVector2Array([Vector2(-24,-12+bob),Vector2(-32,-29+bob),Vector2(-12,-22+bob),Vector2(0,-30+bob),Vector2(13,-22+bob),Vector2(32,-29+bob),Vector2(24,-9+bob),Vector2(28,15+bob),Vector2(0,31+bob),Vector2(-28,15+bob)]), base.darkened(0.38))
		draw_colored_polygon(PackedVector2Array([Vector2(-22,-12+bob),Vector2(-11,-22+bob),Vector2(0,-17+bob),Vector2(13,-22+bob),Vector2(22,-10+bob),Vector2(20,13+bob),Vector2(0,25+bob),Vector2(-20,13+bob)]), body)
		draw_colored_polygon(PackedVector2Array([Vector2(-13,-5+bob),Vector2(0,-13+bob),Vector2(13,-5+bob),Vector2(9,8+bob),Vector2(0,13+bob),Vector2(-9,8+bob)]), Color("#e8b96d"))
	else:
		var points := PackedVector2Array()
		for i in range(10):
			var angle := -PI * 0.5 + TAU * float(i) / 10.0
			var r := radius if i % 2 == 0 else radius * 0.78
			points.append(Vector2(cos(angle)*r, sin(angle)*r + bob))
		draw_colored_polygon(points, base.darkened(0.38))
		var inner := PackedVector2Array()
		for i in range(10):
			var angle := -PI * 0.5 + TAU * float(i) / 10.0
			var r := (radius-3.0) if i % 2 == 0 else (radius-5.0)
			inner.append(Vector2(cos(angle)*r, sin(angle)*r + bob))
		draw_colored_polygon(inner, body)
	# A little face makes the horde threatening, but not joyless.
	var eye_color := Color("#342f38")
	draw_circle(Vector2(-radius*0.28,-radius*0.08+bob), maxf(1.7,radius*0.12), eye_color)
	draw_circle(Vector2(radius*0.28,-radius*0.08+bob), maxf(1.7,radius*0.12), eye_color)
	draw_line(Vector2(-radius*0.22,radius*0.28+bob), Vector2(radius*0.22,radius*0.28+bob), Color("#744d50"), 1.5)
	if enemy_kind == "runner" and charge_time > 0.0:
		draw_arc(Vector2.ZERO, radius + 7.0, 0.0, TAU, 24, Color("#ffb56f", 0.9), 2.2)
	if enemy_kind == "boss":
		var ring_color := Color("#f2c56f") if charge_time > 0.0 else Color("#d9a0a1")
		draw_arc(Vector2.ZERO, radius + 8.0, 0.0, TAU, 64, ring_color, 2.5)
		draw_rect(Rect2(Vector2(-radius,-radius-13), Vector2(radius*2.0*clampf(health/max_health,0.0,1.0),4)), Color("#f2c56f"))

	if enemy_kind == "zombie_girl" or enemy_kind == "nurse" or enemy_kind == "idol_zombie":
		# Anime-inspired undead silhouettes: hair, face, outfit and readable accessories.
		var skin := Color("#d8c6b5") if enemy_kind != "idol_zombie" else Color("#e2b9c9")
		var hair := Color("#51445e") if enemy_kind == "zombie_girl" else (Color("#d8d0b6") if enemy_kind == "nurse" else Color("#784e78"))
		var outfit := Color("#6c747f") if enemy_kind == "zombie_girl" else (Color("#e6dfd0") if enemy_kind == "nurse" else Color("#a65d86"))
		# Long hair and side locks form the silhouette.
		draw_colored_polygon(PackedVector2Array([Vector2(-16,-9+bob),Vector2(-13,-22+bob),Vector2(-4,-27+bob),Vector2(9,-23+bob),Vector2(17,-12+bob),Vector2(13,13+bob),Vector2(8,19+bob),Vector2(4,4+bob),Vector2(-8,17+bob),Vector2(-12,3+bob)]), hair.darkened(0.18))
		# Shoulders and layered skirt / coat.
		draw_colored_polygon(PackedVector2Array([Vector2(-10,-5+bob),Vector2(10,-5+bob),Vector2(15,9+bob),Vector2(10,17+bob),Vector2(-12,17+bob),Vector2(-16,8+bob)]), outfit.darkened(0.22))
		draw_colored_polygon(PackedVector2Array([Vector2(-8,-5+bob),Vector2(8,-5+bob),Vector2(10,8+bob),Vector2(5,14+bob),Vector2(-8,13+bob),Vector2(-11,7+bob)]), outfit)
		# Face, large stylized eyes and undead marks.
		draw_colored_polygon(PackedVector2Array([Vector2(-9,-17+bob),Vector2(-5,-24+bob),Vector2(5,-24+bob),Vector2(10,-17+bob),Vector2(8,-7+bob),Vector2(0,-3+bob),Vector2(-8,-7+bob)]), skin)
		draw_circle(Vector2(-4,-13+bob),2.0,Color("#633c55"))
		draw_circle(Vector2(4,-13+bob),2.0,Color("#633c55"))
		draw_line(Vector2(-2,-6+bob),Vector2(3,-5+bob),Color("#8c5967"),1.2)
		draw_colored_polygon(PackedVector2Array([Vector2(-15,-18+bob),Vector2(-12,-29+bob),Vector2(-4,-25+bob),Vector2(-8,-17+bob)]), hair)
		draw_colored_polygon(PackedVector2Array([Vector2(9,-21+bob),Vector2(17,-27+bob),Vector2(15,-13+bob),Vector2(9,-10+bob)]), hair)
		if enemy_kind == "nurse":
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-25+bob),Vector2(7,-25+bob),Vector2(9,-29+bob),Vector2(-8,-29+bob)]), Color("#f0e9dc"))
			draw_rect(Rect2(Vector2(-1,-29+bob),Vector2(2,5)),Color("#c66e75"))
		elif enemy_kind == "idol_zombie":
			draw_colored_polygon(PackedVector2Array([Vector2(-12,-25+bob),Vector2(-5,-29+bob),Vector2(0,-25+bob),Vector2(7,-29+bob),Vector2(13,-23+bob),Vector2(6,-21+bob),Vector2(-7,-21+bob)]), Color("#e8a7c7"))
		draw_line(Vector2(-8,5+bob),Vector2(8,5+bob),Color("#f0d9c6"),1.0)
		draw_circle(Vector2(0,0+bob),1.2,Color("#d77d55"))
	if burn_remaining > 0.0:
		var flame_pulse := 1.0 + sin(wobble * 5.0) * 0.12
		draw_arc(Vector2(0,0), radius + 5.0 * flame_pulse, -PI * 0.2, PI * 1.2, 24, Color("#ef8953", 0.8), 2.2)
		draw_circle(Vector2(-radius * 0.65, -radius * 0.55 + bob), 2.5 * flame_pulse, Color("#ffc16f"))
		draw_circle(Vector2(radius * 0.55, radius * 0.4 + bob), 2.0 * flame_pulse, Color("#e66c49"))
	if stun_time > 0.0:
		draw_arc(Vector2.ZERO, radius + 9.0, wobble, wobble + PI * 1.65, 24, Color("#8de8ef", 0.85), 2.0)
