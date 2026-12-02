extends CharacterBody2D

signal hit_enemy(target: Node2D, hit_damage: float, was_critical: bool, projectile_kind: String)
signal explosion_requested(position: Vector2, radius: float, explosion_damage: float)

var direction := Vector2.RIGHT
var speed := 620.0
var damage := 1.0
var life := 2.0
var is_critical := false
var projectile_kind := "bullet"
var pierce_remaining := 0
var projectile_size_scale := 1.0
var explosion_radius_scale := 1.0
var critical_tier := 0
var curve_rate := 0.0
var traveled_distance := 0.0
var max_distance := 1800.0
var _trail_phase := 0.0
var return_target: Node2D
var is_returning := false
var spawn_initialized := false
var spawn_position := Vector2.ZERO
var debug_trajectory := false
var last_physics_position := Vector2.ZERO


func configure(p_direction: Vector2, p_damage: float, p_is_critical: bool = false, p_pierce: int = 0, p_curve_rate: float = 0.0) -> void:
	direction = p_direction.normalized()
	if direction.length_squared() < 0.0001:
		direction = Vector2.RIGHT
	rotation = direction.angle()
	damage = p_damage
	is_critical = p_is_critical
	pierce_remaining = p_pierce
	curve_rate = p_curve_rate
	spawn_initialized = true
	spawn_position = global_position


func set_projectile_kind(kind: String) -> void:
	projectile_kind = kind
	match kind:
		"pellet":
			speed = 490.0
			life = 0.8
			max_distance = 390.0
		"rail":
			speed = 980.0
			life = 1.3
			max_distance = 1120.0
		"orb":
			speed = 560.0
			life = 2.4
			max_distance = 900.0
		"fire":
			speed = 390.0
			life = 0.7
			max_distance = 270.0
		"electric":
			speed = 900.0
			life = 1.4
			max_distance = 900.0
		"explosive":
			speed = 360.0
			life = 2.2
			max_distance = 760.0
		"artillery":
			speed = 310.0
			life = 2.8
			max_distance = 980.0
		"thrown":
			speed = 500.0
			life = 1.9
			max_distance = 360.0
		_:
			speed = 680.0
			life = 2.0
			max_distance = 1100.0
	queue_redraw()


func _ready() -> void:
	# Projectiles are detached from parent transforms and fully initialized before
	# entering the SceneTree. This prevents a one-frame spawn at the parent's origin.
	top_level = true
	last_physics_position = global_position
	# CharacterBody2D.move_and_collide performs a swept shape query, so fast
	# projectiles cannot tunnel through enemies when frame time spikes.
	collision_layer = 0
	collision_mask = 2
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var hitbox := CollisionShape2D.new()
	hitbox.name = "ProjectileHitbox"
	var circle := CircleShape2D.new()
	circle.radius = 7.0 if projectile_kind == "rail" else (4.5 if projectile_kind == "orb" else 3.0)
	hitbox.shape = circle
	add_child(hitbox)


func _physics_process(delta: float) -> void:
	if not spawn_initialized or delta <= 0.0 or is_queued_for_deletion():
		return
	_trail_phase += delta
	if projectile_kind == "orb":
		queue_redraw()
	if projectile_kind == "thrown" and not is_returning and traveled_distance >= max_distance * 0.5:
		is_returning = true
	if is_returning and not is_instance_valid(return_target):
		queue_free()
		return
	if is_returning and is_instance_valid(return_target):
		direction = global_position.direction_to(return_target.global_position)
		if global_position.distance_squared_to(return_target.global_position) < 24.0 * 24.0:
			queue_free()
			return
	elif absf(curve_rate) > 0.001:
		direction = direction.rotated(curve_rate * delta).normalized()
	rotation = direction.angle()
	var remaining_distance := speed * delta
	var safety := 0
	while remaining_distance > 0.5 and safety < 4:
		safety += 1
		var collision := move_and_collide(direction * remaining_distance)
		if collision == null:
			traveled_distance += remaining_distance
			remaining_distance = 0.0
			break
		var collider := collision.get_collider()
		if not (collider is Node2D and collider.has_method("take_damage")):
			queue_free()
			return
		if collider is Node2D and collider.has_method("take_damage"):
			var enemy := collider as Node2D
			hit_enemy.emit(enemy, damage, is_critical, projectile_kind)
			if projectile_kind == "explosive" or projectile_kind == "artillery":
				var blast_radius := (92.0 if projectile_kind == "artillery" else 68.0) * explosion_radius_scale
				explosion_requested.emit(enemy.global_position, blast_radius, damage)
			else:
				enemy.take_damage(damage)
				if projectile_kind == "fire" and enemy.has_method("apply_burn"):
					enemy.apply_burn(damage * 0.28, 1.6)
				elif projectile_kind == "electric" and enemy.has_method("apply_stun"):
					enemy.apply_stun(0.28)
			if pierce_remaining == 0:
				queue_free()
				return
			if pierce_remaining > 0:
				pierce_remaining -= 1
			if collider is PhysicsBody2D:
				add_collision_exception_with(collider as PhysicsBody2D)
		var travelled := collision.get_travel().length()
		traveled_distance += travelled
		remaining_distance = maxf(0.0, remaining_distance - travelled - 2.0)
		global_position += direction * 2.0
		traveled_distance += 2.0
	life -= delta
	if life <= 0.0 or traveled_distance >= max_distance:
		queue_free()
	if debug_trajectory and is_inside_tree():
		var step_distance := last_physics_position.distance_to(global_position)
		var expected_step := speed * delta + 4.0
		if step_distance > expected_step:
			push_warning("Projectile trajectory discontinuity: %.2f px > %.2f px (kind=%s, spawn=%s, now=%s)" % [step_distance, expected_step, projectile_kind, spawn_position, global_position])
		last_physics_position = global_position


func _draw() -> void:
	var tint := Color("#fff0a3") if critical_tier >= 2 else (Color("#f2c66d") if is_critical else Color("#7ad6c2"))
	match projectile_kind:
		"pellet":
			draw_circle(Vector2.ZERO, 4.5, Color("#d98a68"))
			draw_circle(Vector2.ZERO, 2.2, Color("#ffe1a1"))
			draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, Color("#f0b27e",0.7), 1.2)
		"rail":
			draw_colored_polygon(PackedVector2Array([Vector2(17,0),Vector2(-10,-3),Vector2(-17,0),Vector2(-10,3)]), Color("#5d8795"))
			draw_line(Vector2(-15,0),Vector2(15,0),Color("#b8f5ff"),3.2)
			draw_line(Vector2(-18,0),Vector2(-29,0),Color("#7bd6e7",0.55),1.2)
		"fire":
			draw_colored_polygon(PackedVector2Array([Vector2(12,0),Vector2(3,-5),Vector2(-7,-3),Vector2(-11,0),Vector2(-4,4)]), Color("#e87d4e"))
			draw_colored_polygon(PackedVector2Array([Vector2(7,0),Vector2(1,-2),Vector2(-5,0),Vector2(1,2)]), Color("#ffd27a"))
		"electric":
			draw_line(Vector2(-12,0),Vector2(-4,-5),Color("#8ce9f2"),2.4)
			draw_line(Vector2(-4,-5),Vector2(1,3),Color("#d5fbff"),2.4)
			draw_line(Vector2(1,3),Vector2(12,-2),Color("#8ce9f2"),2.4)
			draw_circle(Vector2.ZERO,2.4,Color.WHITE)
		"explosive":
			draw_circle(Vector2.ZERO,6.0,Color("#8e8461"))
			draw_arc(Vector2.ZERO,8.0,0.0,TAU,20,Color("#d8c28c"),1.8)
			draw_line(Vector2(2,-5),Vector2(8,-10),Color("#f0d7a2"),1.6)
		"artillery":
			draw_circle(Vector2.ZERO,7.0,Color("#6b665b"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(7,0),Vector2(0,8),Vector2(-7,0)]),Color("#c6a879"))
			draw_arc(Vector2.ZERO,10.0,0.0,TAU,20,Color("#f1d59c",0.7),1.2)
		"thrown":
			draw_colored_polygon(PackedVector2Array([Vector2(12,0),Vector2(-6,-7),Vector2(-1,0),Vector2(-6,7)]),Color("#83c6a6"))
			draw_line(Vector2(-4,0),Vector2(7,0),Color("#e3f5d6"),1.5)
		"orb":
			draw_circle(Vector2.ZERO, 6.0, Color("#665d92"))
			draw_circle(Vector2.ZERO, 3.0, Color("#c8b7f4"))
			draw_arc(Vector2.ZERO, 9.0, _trail_phase * 2.0, _trail_phase * 2.0 + TAU * 0.72, 20, Color("#9ce8dc"), 1.8)
		_:
			var length := 12.0 if is_critical else 9.0
			draw_colored_polygon(PackedVector2Array([Vector2(length,0),Vector2(-2,-4),Vector2(-5,0),Vector2(-2,4)]), tint.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(length-2,0),Vector2(-1,-2.5),Vector2(-4,0),Vector2(-1,2.5)]), tint)
			draw_line(Vector2(-8,0),Vector2(-2,0),tint.lightened(0.25),2.0)
