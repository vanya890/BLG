extends Control

var item_id := ""
var stack_count := 1
var icon_size := 48.0

const COLORS := {
	"ember_core": Color("#e48b61"), "blood_thread": Color("#d96e78"),
	"storm_capacitor": Color("#9d91ce"), "echo_chamber": Color("#7bcfc2"),
	"scrap_compass": Color("#d7ad62"), "void_lens": Color("#9588c4"),
	"glass_cannon": Color("#e4b66b"), "kinetic_soles": Color("#79c7b5"),
	"reactor_heart": Color("#df825f"), "mirror_shard": Color("#8bd8d2"),
	"rust_crown": Color("#c59b5c"), "lucky_die": Color("#d27b68"),
	"living_battery": Color("#8cbf87"), "last_breath": Color("#d98a9c"),
	"thunder_skin": Color("#e3c36f"), "collector_mask": Color("#c9bea0"),
	"hunters_mark": Color("#d77e75"), "overclocked_barrel": Color("#d69b65"),
	"mossy_plating": Color("#8eb087"), "hungry_orbit": Color("#a58bc7"), "scrap_turret": Color("#7db9aa"), "sentry_protocol": Color("#e3bd70"), "cursed_heart": Color("#9b75ba"), "cursed_trophy": Color("#c58c69"),
	"damage": Color("#d77e68"), "speed": Color("#79c7b5"), "rate": Color("#d8b46c"),
	"health": Color("#d87979"), "magnet": Color("#8c9bc8"), "dodge": Color("#a58bc7"),
	"harvest": Color("#c5a36d"), "lifesteal": Color("#d96e78"), "multishot": Color("#7bcfc2"),
	"armor": Color("#9a9e9a"), "regen": Color("#8cbf87"), "crit": Color("#e3c36f"), "drone": Color("#8babc5")
}

func _ready() -> void:
	custom_minimum_size = Vector2(icon_size, icon_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.34
	var tint: Color = COLORS.get(item_id, Color("#d2b37c"))
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r-6),c+Vector2(r+6,0),c+Vector2(0,r+6),c+Vector2(-r-6,0)]), Color("#202d31"))
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r),c+Vector2(r,0),c+Vector2(0,r),c+Vector2(-r,0)]), tint.darkened(0.24))
	var cream := Color("#fff0c8")
	var dark := Color("#38464a")
	match item_id:
		"ember_core":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.9),c+Vector2(r*0.5,-r*0.1),c+Vector2(r*0.25,r*0.7),c+Vector2(0,r*0.9),c+Vector2(-r*0.5,r*0.15),c+Vector2(-r*0.35,-r*0.4)]), cream)
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.35),c+Vector2(r*0.2,r*0.1),c+Vector2(0,r*0.55),c+Vector2(-r*0.2,r*0.1)]), Color("#dc7957"))
		"blood_thread":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.95),c+Vector2(r*0.65,-r*0.1),c+Vector2(r*0.5,r*0.55),c+Vector2(0,r*0.85),c+Vector2(-r*0.5,r*0.55),c+Vector2(-r*0.65,-r*0.1)]), cream)
			draw_line(c+Vector2(0,-r*0.4),c+Vector2(0,r*0.45),tint,2.0)
		"storm_capacitor":
			draw_rect(Rect2(c+Vector2(-r*0.45,-r*0.65),Vector2(r*0.9,r*1.3)), dark)
			draw_rect(Rect2(c+Vector2(-r*0.18,-r*0.82),Vector2(r*0.36,r*0.18)), cream)
			draw_line(c+Vector2(r*0.12,-r*0.4),c+Vector2(-r*0.18,0),cream,2.5)
			draw_line(c+Vector2(-r*0.18,0),c+Vector2(r*0.2,r*0.4),cream,2.5)
		"echo_chamber":
			for ring in range(3):
				draw_arc(c,r*(0.25+float(ring)*0.22),-1.0,2.4,24,cream,2.0)
		"scrap_compass":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.8),c+Vector2(r*0.6,0),c+Vector2(0,r*0.8),c+Vector2(-r*0.6,0)]), cream)
			draw_line(c+Vector2(0,r*0.45),c+Vector2(r*0.28,-r*0.4),Color("#c46f56"),2.5)
		"void_lens":
			draw_arc(c,r*0.7,0.0,TAU,32,cream,2.0)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.6,0),c+Vector2(0,-r*0.38),c+Vector2(r*0.6,0),c+Vector2(0,r*0.38)]), dark)
			draw_circle(c,r*0.19,cream)
		"glass_cannon":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.75,-r*0.3),c+Vector2(r*0.35,-r*0.48),c+Vector2(r*0.72,0),c+Vector2(r*0.35,r*0.48),c+Vector2(-r*0.75,r*0.3)]), cream)
			draw_circle(c+Vector2(r*0.5,0),r*0.16,dark)
		"kinetic_soles":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.45,-r*0.75),c+Vector2(r*0.35,-r*0.55),c+Vector2(r*0.55,r*0.55),c+Vector2(-r*0.25,r*0.75)]), cream)
			draw_line(c+Vector2(-r*0.1,-r*0.2),c+Vector2(r*0.25,r*0.35),tint,2.0)
		"reactor_heart":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.65),c+Vector2(r*0.6,-r*0.25),c+Vector2(r*0.5,r*0.45),c+Vector2(0,r*0.75),c+Vector2(-r*0.5,r*0.45),c+Vector2(-r*0.6,-r*0.25)]), cream)
			draw_circle(c,r*0.23,tint)
		"mirror_shard":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.9),c+Vector2(r*0.35,-r*0.15),c+Vector2(-r*0.1,r*0.75),c+Vector2(-r*0.55,r*0.15)]), cream)
			draw_line(c+Vector2(-r*0.35,r*0.1),c+Vector2(r*0.2,-r*0.45),Color.WHITE,1.5)
		"rust_crown":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.75,r*0.55),c+Vector2(-r*0.6,-r*0.55),c+Vector2(-r*0.15,0),c+Vector2(0,-r*0.8),c+Vector2(r*0.22,0),c+Vector2(r*0.68,-r*0.55),c+Vector2(r*0.75,r*0.55)]), cream)
		"lucky_die":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.5,-r*0.5),c+Vector2(r*0.35,-r*0.65),c+Vector2(r*0.65,r*0.25),c+Vector2(-r*0.2,r*0.65)]), cream)
			for dot in [Vector2(-0.2,-0.25),Vector2(0.25,0.0),Vector2(-0.05,0.3)]:
				draw_circle(c+dot*r*1.4,r*0.07,dark)
		"living_battery":
			draw_rect(Rect2(c+Vector2(-r*0.42,-r*0.55),Vector2(r*0.84,r*1.1)), dark)
			draw_rect(Rect2(c+Vector2(-r*0.2,-r*0.72),Vector2(r*0.4,r*0.18)), cream)
			draw_rect(Rect2(c+Vector2(-r*0.22,-r*0.25),Vector2(r*0.44,r*0.65)), tint)
		"last_breath":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,r*0.72),c+Vector2(-r*0.65,0),c+Vector2(-r*0.55,-r*0.45),c+Vector2(-r*0.15,-r*0.5),c+Vector2(0,-r*0.18),c+Vector2(r*0.15,-r*0.5),c+Vector2(r*0.55,-r*0.45),c+Vector2(r*0.65,0)]), cream)
		"thunder_skin":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.8),c+Vector2(r*0.55,-r*0.2),c+Vector2(r*0.2,-r*0.05),c+Vector2(r*0.45,r*0.65),c+Vector2(-r*0.5,r*0.1),c+Vector2(-r*0.15,-r*0.05)]), cream)
		"collector_mask":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.65,-r*0.45),c+Vector2(r*0.65,-r*0.45),c+Vector2(r*0.45,r*0.45),c+Vector2(0,r*0.75),c+Vector2(-r*0.45,r*0.45)]), cream)
			draw_circle(c+Vector2(-r*0.25,0),r*0.1,dark)
			draw_circle(c+Vector2(r*0.25,0),r*0.1,dark)
		"hunters_mark":
			draw_arc(c,r*0.72,0.0,TAU,32,cream,2.0)
			draw_arc(c,r*0.35,0.0,TAU,32,cream,2.0)
			draw_line(c+Vector2(-r*0.85,0),c+Vector2(r*0.85,0),cream,1.5)
			draw_line(c+Vector2(0,-r*0.85),c+Vector2(0,r*0.85),cream,1.5)
		"overclocked_barrel":
			draw_rect(Rect2(c+Vector2(-r*0.7,-r*0.35),Vector2(r*1.25,r*0.7)), cream)
			draw_rect(Rect2(c+Vector2(r*0.35,-r*0.22),Vector2(r*0.35,r*0.44)), dark)
			draw_line(c+Vector2(-r*0.55,-r*0.5),c+Vector2(r*0.35,-r*0.5),Color("#fff8df"),2.0)
		"mossy_plating":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r*0.8),c+Vector2(r*0.65,-r*0.35),c+Vector2(r*0.45,r*0.42),c+Vector2(0,r*0.8),c+Vector2(-r*0.45,r*0.42),c+Vector2(-r*0.65,-r*0.35)]), cream)
			draw_line(c+Vector2(-r*0.3,r*0.15),c+Vector2(r*0.25,-r*0.25),tint,2.5)
		"hungry_orbit":
			draw_set_transform(c, -0.45, Vector2.ONE)
			draw_arc(Vector2.ZERO,r*0.65,0.0,TAU,32,cream,2.0)
			draw_circle(Vector2(r*0.55,0),r*0.18,cream)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"scrap_turret", "sentry_protocol":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.7,r*0.5),c+Vector2(-r*0.55,-r*0.25),c+Vector2(r*0.35,-r*0.35),c+Vector2(r*0.7,r*0.45)]), cream)
			draw_rect(Rect2(c+Vector2(-r*0.05,-r*0.3),Vector2(r*0.95,r*0.28)), tint)
			draw_circle(c+Vector2(-r*0.05,-r*0.15),r*0.25,dark)
		_:
			_draw_basic_upgrade(c,r,cream,dark,tint)
	if stack_count > 1:
		draw_circle(Vector2(size.x-8,size.y-8),9,Color("#253238"))
		draw_string(ThemeDB.fallback_font,Vector2(size.x-11,size.y-5),str(stack_count),HORIZONTAL_ALIGNMENT_CENTER,18,10,Color("#fff1d5"))

func _draw_basic_upgrade(c: Vector2, r: float, cream: Color, dark: Color, tint: Color) -> void:
	match item_id:
		"damage", "multishot":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.7,-r*0.25),c+Vector2(r*0.45,-r*0.4),c+Vector2(r*0.75,0),c+Vector2(r*0.45,r*0.4),c+Vector2(-r*0.7,r*0.25)]),cream)
		"speed", "dodge":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.4,-r*0.7),c+Vector2(r*0.4,-r*0.7),c+Vector2(r*0.6,r*0.4),c+Vector2(0,r*0.75),c+Vector2(-r*0.6,r*0.4)]),cream)
		"health", "lifesteal":
			draw_circle(c+Vector2(-r*0.2,-r*0.1),r*0.35,cream)
			draw_circle(c+Vector2(r*0.2,-r*0.1),r*0.35,cream)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.52,0),c+Vector2(r*0.52,0),c+Vector2(0,r*0.72)]),cream)
		"rate", "crit":
			draw_line(c+Vector2(-r*0.55,r*0.45),c+Vector2(r*0.5,-r*0.5),cream,3.0)
			draw_circle(c+Vector2(r*0.5,-r*0.5),r*0.13,cream)
		_:
			draw_circle(c,r*0.38,cream)
			draw_circle(c,r*0.14,tint)
