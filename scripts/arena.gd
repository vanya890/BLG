extends Node2D

const TILE_SIZE := 128.0
const HALF_TILES := 28

func _ready() -> void:
	z_index = -100
	queue_redraw()

func _draw() -> void:
	var extent := TILE_SIZE * HALF_TILES
	draw_rect(Rect2(Vector2(-extent, -extent), Vector2(extent * 2.0, extent * 2.0)), Color("#26343a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 824731
	for y in range(-HALF_TILES, HALF_TILES):
		for x in range(-HALF_TILES, HALF_TILES):
			var p := Vector2(float(x) * TILE_SIZE, float(y) * TILE_SIZE)
			var shade := rng.randf_range(-0.035, 0.035)
			var tile_color := Color("#34464a")
			tile_color = tile_color.lightened(shade) if shade > 0.0 else tile_color.darkened(absf(shade))
			var inset := rng.randf_range(3.0, 7.0)
			var tile := PackedVector2Array([
				p + Vector2(inset, inset),
				p + Vector2(TILE_SIZE - inset, inset),
				p + Vector2(TILE_SIZE - inset, TILE_SIZE - inset),
				p + Vector2(inset, TILE_SIZE - inset)
			])
			draw_colored_polygon(tile, tile_color)
			draw_polyline(PackedVector2Array([tile[0], tile[1], tile[2], tile[3], tile[0]]), Color("#526267"), 1.2)
			# Small inset floor plates keep the surface readable without visual noise.
			if rng.randf() < 0.24:
				var plate_pos := p + Vector2(rng.randf_range(20.0, 76.0), rng.randf_range(20.0, 76.0))
				draw_rect(Rect2(plate_pos, Vector2(rng.randf_range(18.0, 36.0), 4.0)), Color("#718078", 0.32))
			# A few chunky pieces of arena junk create a lived-in scrapyard mood.
			if rng.randf() < 0.035:
				_draw_scrap(p + Vector2(rng.randf_range(22.0, 100.0), rng.randf_range(22.0, 100.0)), rng.randf_range(0.65, 1.25), rng.randi_range(0, 2))
			if rng.randf() < 0.045:
				var bolt := p + Vector2(rng.randf_range(12.0, 116.0), rng.randf_range(12.0, 116.0))
				draw_circle(bolt, 2.2, Color("#a6a18a", 0.55))
	# The old arena markings are now worn paint, not a bright neon grid.
	draw_arc(Vector2.ZERO, 520.0, 0.0, TAU, 128, Color("#d3ad69", 0.18), 4.0)
	draw_arc(Vector2.ZERO, 536.0, 0.0, TAU, 128, Color("#d3ad69", 0.08), 2.0)
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		var mark := Vector2.RIGHT.rotated(angle) * 528.0
		draw_line(mark - Vector2.RIGHT.rotated(angle) * 5.0, mark + Vector2.RIGHT.rotated(angle) * 5.0, Color("#e7c37e", 0.24), 2.0)

func _draw_scrap(origin: Vector2, scale_value: float, variant: int) -> void:
	var s := scale_value
	var points := PackedVector2Array([
		origin + Vector2(-13.0, -7.0) * s,
		origin + Vector2(-4.0, -15.0) * s,
		origin + Vector2(12.0, -10.0) * s,
		origin + Vector2(16.0, 4.0) * s,
		origin + Vector2(4.0, 13.0) * s,
		origin + Vector2(-12.0, 8.0) * s
	])
	var tint := Color("#ba8d5b") if variant == 0 else (Color("#748b86") if variant == 1 else Color("#887b9a"))
	draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.18))
	draw_colored_polygon(points, tint)
	draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2], origin + Vector2(2.0, 1.0) * s]), tint.lightened(0.22))
	draw_line(origin + Vector2(-8.0, 1.0) * s, origin + Vector2(8.0, -3.0) * s, tint.darkened(0.35), 2.0)
