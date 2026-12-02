extends Node2D
class_name DeployableTurret

signal fire_requested(origin: Vector2, direction: Vector2, shot_damage: float, shot_speed: float, projectile_kind: String)

var target_root: Node2D
var lifetime := 20.0
var max_range := 430.0
var shot_interval := 0.8
var shot_damage := 2.0
var shot_speed := 640.0
var projectile_kind := "bullet"
var retarget_timer := 0.0
var cooldown := 0.0
var target: Node2D
var turret_color := Color("#83b9aa")
var _barrel_recoil := 0.0


func configure(root: Node2D, duration: float, power: float, interval: float, tint: Color) -> void:
	target_root = root
	lifetime = duration
	shot_damage = power
	shot_interval = interval
	turret_color = tint


func _process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	retarget_timer -= delta
	if retarget_timer <= 0.0:
		retarget_timer = 0.18
		_find_target()
	cooldown = maxf(0.0, cooldown - delta)
	_barrel_recoil = move_toward(_barrel_recoil, 0.0, delta * 55.0)
	if is_instance_valid(target) and cooldown <= 0.0:
		var direction := global_position.direction_to(target.global_position)
		rotation = direction.angle()
		fire_requested.emit(to_global(Vector2(24.0 - _barrel_recoil, 0.0)), direction, shot_damage, shot_speed, projectile_kind)
		cooldown = shot_interval
		_barrel_recoil = 5.0
	queue_redraw()


func _find_target() -> void:
	target = null
	if not is_instance_valid(target_root):
		return
	var best_distance := max_range * max_range
	for candidate in target_root.get_children():
		if not is_instance_valid(candidate) or candidate.is_queued_for_deletion() or bool(candidate.get("is_dead")):
			continue
		var distance := global_position.distance_squared_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			target = candidate


func _draw() -> void:
	draw_circle(Vector2(0, 5), 18.0, Color(0.0, 0.0, 0.0, 0.24))
	draw_colored_polygon(PackedVector2Array([Vector2(-16,4),Vector2(-11,-9),Vector2(8,-12),Vector2(17,0),Vector2(12,13),Vector2(-10,13)]), Color("#27383b"))
	draw_colored_polygon(PackedVector2Array([Vector2(-12,1),Vector2(-8,-7),Vector2(7,-9),Vector2(12,0),Vector2(8,9),Vector2(-8,9)]), turret_color)
	draw_circle(Vector2.ZERO, 6.0, Color("#d9c18a"))
	draw_rect(Rect2(Vector2(0,-5),Vector2(24 - _barrel_recoil,10)), Color("#39494c"))
	draw_rect(Rect2(Vector2(16 - _barrel_recoil,-3),Vector2(10,6)), turret_color.lightened(0.2))
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, Color(turret_color, 0.55), 1.4)
