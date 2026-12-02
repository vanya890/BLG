extends Node2D
class_name AutoWeapon

var weapon_id := "sidearm"
var display_name := "Пистолет"
var projectile_kind := "bullet"
var fire_interval := 0.8
var base_fire_interval := 0.8
var damage_scale := 1.0
var projectile_speed := 620.0
var target: Node2D
var cooldown := 0.0
var muzzle_flash := 0.0
var barrel_length := 24.0
var weapon_color := Color("#d6b36f")

func configure(id: String, title: String, shot_kind: String, interval: float, power: float, speed: float, tint: Color) -> void:
	weapon_id = id
	display_name = title
	projectile_kind = shot_kind
	fire_interval = interval
	base_fire_interval = interval
	damage_scale = power
	projectile_speed = speed
	weapon_color = tint
	match weapon_id:
		"shotgun": barrel_length = 29.0
		"railgun": barrel_length = 35.0
		"orbital": barrel_length = 19.0

func update_target(value: Node2D) -> void:
	target = value
	if is_instance_valid(target):
		var aim := global_position.direction_to(target.global_position)
		rotation = aim.angle()

func tick(delta: float) -> bool:
	cooldown = maxf(0.0, cooldown - delta)
	muzzle_flash = maxf(0.0, muzzle_flash - delta)
	if cooldown > 0.0 or not is_instance_valid(target):
		return false
	cooldown = fire_interval
	muzzle_flash = 0.09
	queue_redraw()
	return true

func get_muzzle_position() -> Vector2:
	return to_global(Vector2(barrel_length + 5.0, 0.0))

func _draw() -> void:
	# Readable low-poly weapon silhouettes, not inventory tokens.
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-5),Vector2(5,-7),Vector2(12,-4),Vector2(12,4),Vector2(3,7),Vector2(-10,5)]), Color("#273237"))
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-4),Vector2(5,-5),Vector2(9,-2),Vector2(9,2),Vector2(3,4),Vector2(-8,3)]), weapon_color)
	draw_colored_polygon(PackedVector2Array([Vector2(2,3),Vector2(8,3),Vector2(5,15),Vector2(-1,14)]), Color("#48514e"))
	match weapon_id:
		"shotgun":
			draw_rect(Rect2(Vector2(5,-5),Vector2(25,10)), Color("#596c69"))
			draw_rect(Rect2(Vector2(23,-3),Vector2(12,6)), weapon_color.lightened(0.2))
			draw_rect(Rect2(Vector2(-7,6),Vector2(14,5)), Color("#8c604b"))
		"railgun":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-7),Vector2(28,-5),Vector2(37,0),Vector2(28,5),Vector2(0,7)]), Color("#687d86"))
			draw_line(Vector2(4,0),Vector2(34,0),Color("#8de2ed"),2.5)
			draw_rect(Rect2(Vector2(-5,-9),Vector2(12,18)), Color("#8a78ae"))
		"orbital":
			draw_circle(Vector2(8,0),9,Color("#39465c"))
			draw_arc(Vector2(8,0),12,0.0,TAU,24,weapon_color,2.2)
			draw_circle(Vector2(8,0),4,Color("#8ee0d2"))
		_:
			draw_rect(Rect2(Vector2(6,-3),Vector2(19,6)), Color("#586a67"))
			draw_rect(Rect2(Vector2(19,-2),Vector2(8,4)), weapon_color)
	if muzzle_flash > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(barrel_length,0),Vector2(barrel_length+8,-5),Vector2(barrel_length+15,0),Vector2(barrel_length+8,5)]), Color("#ffe39a"))
