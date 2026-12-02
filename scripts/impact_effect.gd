extends Node2D
class_name CombatImpactEffect

var elapsed := 0.0
var duration := 0.34
var radius := 68.0
var tint := Color("#e88c58")
var fragment_count := 8


func configure(effect_radius: float, effect_kind: String) -> void:
	radius = effect_radius
	match effect_kind:
		"artillery":
			duration = 0.48
			tint = Color("#e5b878")
			fragment_count = 12
		"electric":
			duration = 0.22
			tint = Color("#8de8ef")
			fragment_count = 6
		_:
			duration = 0.34
			tint = Color("#ed9460")
			fragment_count = 8


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
	if elapsed >= duration:
		queue_free()


func _draw() -> void:
	var progress := clampf(elapsed / duration, 0.0, 1.0)
	var fade := 1.0 - progress
	var ring_radius := radius * (0.25 + progress * 0.75)
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 48, Color(tint, fade), maxf(1.0, 5.0 * fade))
	draw_circle(Vector2.ZERO, radius * (0.12 + (1.0 - progress) * 0.12), Color(tint, 0.18 * fade))
	for index in range(fragment_count):
		var angle := TAU * float(index) / float(fragment_count) + progress * 0.35
		var inner := radius * (0.12 + progress * 0.25)
		var outer := radius * (0.3 + progress * 0.65)
		var start := Vector2.RIGHT.rotated(angle) * inner
		var finish := Vector2.RIGHT.rotated(angle) * outer
		draw_line(start, finish, Color(tint.lightened(0.18), fade), maxf(1.0, 2.8 * fade))
