extends Node2D
class_name WorldEvent

var event_kind := "supply"
var title := "Аварийный контейнер"
var remaining := 18.0
var pulse := 0.0
var consumed := false
signal resolved(kind: String, position: Vector2)

func setup(kind: String) -> void:
	event_kind = kind
	match kind:
		"shrine":
			title = "Алтарь эха"
			remaining = 22.0
		"meteor":
			title = "Метеоритный обломок"
			remaining = 24.0
		"rescue":
			title = "Медицинский дрон"
			remaining = 20.0
		_:
			title = "Контейнер снабжения"
			remaining = 18.0
	queue_redraw()

func _process(delta: float) -> void:
	pulse += delta
	remaining -= delta
	queue_redraw()
	if remaining <= 0.0:
		queue_free()

func _physics_process(_delta: float) -> void:
	if consumed:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var actor: Node2D = players[0]
	if global_position.distance_squared_to(actor.global_position) > 46.0 * 46.0:
		return
	consumed = true
	resolved.emit(event_kind, global_position)
	queue_free()

func _draw() -> void:
	var bob := sin(pulse * 3.0) * 2.0
	var tint := Color("#d6b36f")
	match event_kind:
		"shrine": tint = Color("#a991ca")
		"meteor": tint = Color("#e27c62")
		"rescue": tint = Color("#76c7b5")
	draw_colored_polygon(PackedVector2Array([Vector2(-17,5+bob),Vector2(-12,-12+bob),Vector2(0,-19+bob),Vector2(13,-11+bob),Vector2(17,5+bob),Vector2(0,16+bob)]), Color("#29363a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-13,3+bob),Vector2(-9,-9+bob),Vector2(0,-14+bob),Vector2(10,-8+bob),Vector2(13,3+bob),Vector2(0,12+bob)]), tint)
	draw_circle(Vector2(0,bob),4.0,Color("#fff0c8"))
	draw_arc(Vector2.ZERO,24.0+sin(pulse*3.0)*2.0,0.0,TAU,32,tint,1.6)
