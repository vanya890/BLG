extends Area2D

signal hit_enemy(target: Node2D, hit_damage: float, was_critical: bool)

var direction := Vector2.RIGHT
var speed := 620.0
var damage := 1.0
var life := 2.0
var is_critical := false
var projectile_kind := "bullet"

func configure(p_direction: Vector2, p_damage: float, p_is_critical: bool = false) -> void:
	direction = p_direction.normalized()
	rotation = direction.angle()
	damage = p_damage
	is_critical = p_is_critical

func set_projectile_kind(kind: String) -> void:
	projectile_kind = kind
	match kind:
		"pellet": speed = 490.0; life = 0.8
		"rail": speed = 980.0; life = 1.3
		"orb": speed = 560.0; life = 2.4
		_: speed = 680.0; life = 2.0
	queue_redraw()

func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)
	var hitbox := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	hitbox.shape = circle
	add_child(hitbox)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		hit_enemy.emit(body, damage, is_critical)
		body.take_damage(damage)
		queue_free()

func _draw() -> void:
	var tint := Color("#f2c66d") if is_critical else Color("#7ad6c2")
	match projectile_kind:
		"pellet":
			draw_circle(Vector2.ZERO, 4.5, Color("#d98a68"))
			draw_circle(Vector2.ZERO, 2.2, Color("#ffe1a1"))
			draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, Color("#f0b27e",0.7), 1.2)
		"rail":
			draw_colored_polygon(PackedVector2Array([Vector2(17,0),Vector2(-10,-3),Vector2(-17,0),Vector2(-10,3)]), Color("#5d8795"))
			draw_line(Vector2(-15,0),Vector2(15,0),Color("#b8f5ff"),3.2)
		"orb":
			draw_circle(Vector2.ZERO, 6.0, Color("#665d92"))
			draw_circle(Vector2.ZERO, 3.0, Color("#c8b7f4"))
			draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 20, Color("#9ce8dc"), 1.8)
		_:
			var length := 12.0 if is_critical else 9.0
			draw_colored_polygon(PackedVector2Array([Vector2(length,0),Vector2(-2,-4),Vector2(-5,0),Vector2(-2,4)]), tint.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(length-2,0),Vector2(-1,-2.5),Vector2(-4,0),Vector2(-1,2.5)]), tint)
			draw_line(Vector2(-8,0),Vector2(-2,0),tint.lightened(0.25),2.0)
