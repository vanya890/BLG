extends Node2D

const TILE_SIZE := 256.0
const HALF_TILES := 14
var map_theme := "scrapyard"

func set_map_theme(value: String) -> void:
	map_theme = value
	queue_redraw()

func _ready() -> void:
	z_index = -100
	queue_redraw()

func _draw() -> void:
	var extent := TILE_SIZE * HALF_TILES
	var background := Color("#26343a")
	var floor_color := Color("#34464a")
	match map_theme:
		"city":
			background = Color("#302f3a")
			floor_color = Color("#49434b")
		"laboratory":
			background = Color("#26383b")
			floor_color = Color("#3d5554")
	draw_rect(Rect2(Vector2(-extent, -extent), Vector2(extent * 2.0, extent * 2.0)), background)
	var rng := RandomNumberGenerator.new()
	rng.seed = 824731
	for y in range(-HALF_TILES, HALF_TILES):
		for x in range(-HALF_TILES, HALF_TILES):
			var p := Vector2(float(x) * TILE_SIZE, float(y) * TILE_SIZE)
			var shade := rng.randf_range(-0.035, 0.035)
			var tile_color := floor_color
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
			if rng.randf() < 0.16:
				var plate_pos := p + Vector2(rng.randf_range(20.0, 220.0), rng.randf_range(20.0, 220.0))
				draw_rect(Rect2(plate_pos, Vector2(rng.randf_range(18.0, 36.0), 4.0)), Color("#718078", 0.32))
			# A few chunky pieces of arena junk create a lived-in scrapyard mood.
			if rng.randf() < 0.018:
				_draw_scrap(p + Vector2(rng.randf_range(22.0, 230.0), rng.randf_range(22.0, 230.0)), rng.randf_range(0.65, 1.25), rng.randi_range(0, 2))
			if rng.randf() < 0.02:
				var bolt := p + Vector2(rng.randf_range(12.0, 244.0), rng.randf_range(12.0, 244.0))
				draw_circle(bolt, 2.2, Color("#a6a18a", 0.55))
	_draw_landmarks()
	# The old arena markings are now worn paint, not a bright neon grid.
	draw_arc(Vector2.ZERO, 520.0, 0.0, TAU, 64, Color("#d3ad69", 0.18), 4.0)
	draw_arc(Vector2.ZERO, 536.0, 0.0, TAU, 64, Color("#d3ad69", 0.08), 2.0)
	for i in range(12):
		var angle := TAU * float(i) / 12.0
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



func _draw_landmarks() -> void:
	# Fixed, readable landmarks make each arena recognizable and useful for navigation.
	match map_theme:
		"city":
			_draw_wreck(Vector2(-310,-190), Color("#667078"))
			_draw_lamp(Vector2(300,-250))
			_draw_wreck(Vector2(260,300), Color("#806b65"))
		"laboratory":
			_draw_lab_pod(Vector2(-290,-220))
			_draw_lab_pod(Vector2(300,220))
			draw_rect(Rect2(Vector2(-90,-330),Vector2(180,22)),Color("#6c9b91",0.55))
			_draw_lamp(Vector2(0,320))
		_:
			_draw_wreck(Vector2(-300,-230), Color("#9b7655"))
			_draw_wreck(Vector2(320,250), Color("#6c8580"))
			_draw_lab_pod(Vector2(280,-260))


func _draw_wreck(p: Vector2, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(-45,-15),p+Vector2(-30,-32),p+Vector2(28,-29),p+Vector2(48,-8),p+Vector2(40,22),p+Vector2(-38,25)]),Color("#202b30"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-40,-17),p+Vector2(-25,-27),p+Vector2(24,-23),p+Vector2(40,-5),p+Vector2(33,15),p+Vector2(-34,18)]),tint)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-22,-19),p+Vector2(0,-24),p+Vector2(8,-5),p+Vector2(-18,-4)]),tint.lightened(0.28))
	draw_line(p+Vector2(-30,7),p+Vector2(30,7),Color("#303c40"),3.0)


func _draw_lamp(p: Vector2) -> void:
	draw_rect(Rect2(p+Vector2(-3,-34),Vector2(6,54)),Color("#343e42"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-13,-37),p+Vector2(13,-37),p+Vector2(9,-27),p+Vector2(-9,-27)]),Color("#d4b77a"))
	draw_circle(p+Vector2(0,-30),9,Color("#e8d39b",0.25))


func _draw_lab_pod(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(-22,20),p+Vector2(-18,-28),p+Vector2(0,-38),p+Vector2(18,-28),p+Vector2(22,20)]),Color("#293b40"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-16,14),p+Vector2(-13,-24),p+Vector2(0,-31),p+Vector2(13,-24),p+Vector2(16,14)]),Color("#79b8b2",0.55))
	draw_line(p+Vector2(-11,7),p+Vector2(11,7),Color("#b7e5d7"),2.0)
