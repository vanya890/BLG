extends Area2D

signal hit_enemy(target: Node2D, hit_damage: float, was_critical: bool)

var direction := Vector2.RIGHT
var speed := 620.0
var damage := 1.0
var life := 2.0
var is_critical := false

func configure(p_direction: Vector2, p_damage: float, p_is_critical: bool = false) -> void:
	direction = p_direction.normalized()
	rotation = direction.angle()
	damage = p_damage
	is_critical = p_is_critical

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
	var axis := Vector2.RIGHT
	var tint := Color("#f2c66d") if is_critical else Color("#7ad6c2")
	var length := 12.0 if is_critical else 9.0
	draw_colored_polygon(PackedVector2Array([axis*length, Vector2(-2,-4), Vector2(-5,0), Vector2(-2,4)]), tint.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([axis*(length-2), Vector2(-1,-2.5), Vector2(-4,0), Vector2(-1,2.5)]), tint)
	draw_line(Vector2(-8,0), Vector2(-2,0), tint.lightened(0.25), 2.0)
