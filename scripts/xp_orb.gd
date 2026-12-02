extends Node2D

var value := 1
var target: Node2D
var elapsed := 0.0
var magnet_radius := 170.0
var _redraw_timer := 0.0

func setup(p_target: Node2D, p_magnet_radius: float = 170.0) -> void:
	target = p_target
	magnet_radius = p_magnet_radius

func _process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(target) and global_position.distance_squared_to(target.global_position) < magnet_radius * magnet_radius:
		global_position = global_position.move_toward(target.global_position, 420.0 * delta)
	_redraw_timer -= delta
	if _redraw_timer <= 0.0:
		queue_redraw()
		_redraw_timer = 0.08

func _draw() -> void:
	var bob := sin(elapsed * 4.0) * 2.0
	draw_circle(Vector2(0, bob+2), 9, Color("#68b6dd", 0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-8+bob),Vector2(7,-1+bob),Vector2(5,6+bob),Vector2(0,9+bob),Vector2(-6,4+bob),Vector2(-7,-2+bob)]), Color("#3c7f94"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-6+bob),Vector2(5,-1+bob),Vector2(3,4+bob),Vector2(0,6+bob),Vector2(-4,2+bob),Vector2(-5,-2+bob)]), Color("#87d3e2"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-6+bob),Vector2(5,-1+bob),Vector2(0,0+bob),Vector2(-5,-2+bob)]), Color("#d8f6df"))
