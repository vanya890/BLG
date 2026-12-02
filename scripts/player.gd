extends CharacterBody2D

@export var move_speed: float = 260.0

var _pulse_time: float = 0.0
var bot_enabled := false
var bot_direction := Vector2.ZERO
var equipment: Dictionary = {}
var _visible_equipment: Array[String] = []
var _equipment_overflow := 0
var character_id := "mechanic"
var character_tint := Color("#d3a66c")
var weapon_nodes: Array[Node2D] = []
const WeaponScript = preload("res://scripts/weapon.gd")

func set_character_visual(id: String) -> void:
	character_id = id
	match id:
		"idol": character_tint = Color("#c985aa")
		"guardian": character_tint = Color("#83aaa1")
		_: character_tint = Color("#d3a66c")
	queue_redraw()

func set_equipment(value: Dictionary) -> void:
	equipment = value.duplicate(true)
	var owned: Array[String] = []
	for key in equipment.keys():
		if int(equipment[key]) > 0:
			owned.append(str(key))
	var start_index := maxi(0, owned.size() - 8)
	_visible_equipment.clear()
	for index in range(start_index, owned.size()):
		_visible_equipment.append(owned[index])
	_equipment_overflow = start_index
	queue_redraw()

func _ready() -> void:
	add_to_group("player")
	var hitbox := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	hitbox.shape = circle
	add_child(hitbox)
	_create_weapons()
	queue_redraw()

func _process(delta: float) -> void:
	_pulse_time += delta
	queue_redraw()

func _create_weapons() -> void:
	# A run starts with one dependable sidearm. The rest must be earned in the shop.
	add_weapon("sidearm")


func add_weapon(weapon_id: String) -> bool:
	var configs := {
		"sidearm": ["Пистолет", "bullet", 0.48, 2.8, 720.0, Color("#d6b36f"), 720.0],
		"shotgun": ["Дробовик", "pellet", 1.35, 1.8, 490.0, Color("#d88a68"), 460.0],
		"railgun": ["Рельсотрон", "rail", 1.85, 4.0, 1050.0, Color("#8bd5df"), 1120.0],
		"orbital": ["Эхо-излучатель", "orb", 1.25, 1.35, 600.0, Color("#ae9bd4"), 900.0],
		"flamethrower": ["Огнемёт", "fire", 0.95, 0.95, 420.0, Color("#e88c58"), 270.0],
		"tesla_coil": ["Катушка Теслы", "electric", 1.15, 2.1, 900.0, Color("#78d8e5"), 760.0],
		"grenade_launcher": ["Гранатомёт", "explosive", 2.4, 2.6, 390.0, Color("#b5a16e"), 640.0],
		"artillery": ["Полевая артиллерия", "artillery", 3.2, 3.8, 320.0, Color("#9b8872"), 980.0],
		"boomerang": ["Возвращатель", "thrown", 1.7, 1.4, 500.0, Color("#88c7a6"), 360.0],
		"scrap_blade": ["Самодельный клинок", "melee", 0.50, 2.0, 0.0, Color("#e5bd78"), 130.0]
	}
	if not configs.has(weapon_id):
		return false
	var config: Array = configs[weapon_id]
	var weapon: Node2D = WeaponScript.new()
	weapon.configure(weapon_id, str(config[0]), str(config[1]), float(config[2]), float(config[3]), float(config[4]), config[5], float(config[6]))
	add_child(weapon)
	weapon_nodes.append(weapon)
	_rearrange_weapons()
	return true


func _rearrange_weapons() -> void:
	var count := weapon_nodes.size()
	for index in range(count):
		var angle := -PI * 0.5 + TAU * float(index) / float(maxi(1, count))
		var radius := 25.0 + float(index % 2) * 5.0
		weapon_nodes[index].position = Vector2(cos(angle) * radius, sin(angle) * radius * 0.72)
		weapon_nodes[index].z_index = 4 + index

func _physics_process(_delta: float) -> void:
	var direction := bot_direction if bot_enabled else Vector2.ZERO
	if not bot_enabled and (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)):
		direction.x -= 1.0
	if not bot_enabled and (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)):
		direction.x += 1.0
	if not bot_enabled and (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)):
		direction.y -= 1.0
	if not bot_enabled and (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)):
		direction.y += 1.0
	velocity = direction.normalized() * move_speed
	move_and_slide()

func _draw() -> void:
	var bob := sin(_pulse_time * 4.0) * 1.2
	# Ground shadow and chunky boots.
	draw_colored_polygon(PackedVector2Array([Vector2(-19, 13), Vector2(-12, 8), Vector2(13, 8), Vector2(20, 14), Vector2(11, 20), Vector2(-12, 19)]), Color(0.0, 0.0, 0.0, 0.28))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 8 + bob), Vector2(-5, 8 + bob), Vector2(-7, 18), Vector2(-16, 17)]), Color("#4b5553"))
	draw_colored_polygon(PackedVector2Array([Vector2(5, 8 + bob), Vector2(14, 8 + bob), Vector2(16, 17), Vector2(7, 18)]), Color("#4b5553"))
	draw_line(Vector2(-14, 15 + bob), Vector2(-7, 15 + bob), Color("#e0b56d"), 2.0)
	draw_line(Vector2(8, 15 + bob), Vector2(15, 15 + bob), Color("#e0b56d"), 2.0)
	# Backpack, body armor and the little exposed belly plate.
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -7 + bob), Vector2(-22, -2 + bob), Vector2(-20, 12 + bob), Vector2(-11, 14 + bob), Vector2(-9, -5 + bob)]), Color("#b56f48"))
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -11 + bob), Vector2(11, -11 + bob), Vector2(16, 0 + bob), Vector2(11, 13 + bob), Vector2(-11, 13 + bob), Vector2(-16, 0 + bob)]), character_tint)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -8 + bob), Vector2(9, -8 + bob), Vector2(12, 1 + bob), Vector2(7, 9 + bob), Vector2(-7, 9 + bob), Vector2(-12, 1 + bob)]), Color("#f0c98b"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -8 + bob), Vector2(0, -13 + bob), Vector2(10, -8 + bob), Vector2(5, -2 + bob), Vector2(-7, -2 + bob)]), Color("#fff0c8"))
	draw_rect(Rect2(Vector2(-4, 1 + bob), Vector2(8, 6)), Color("#5d7970"))
	draw_line(Vector2(-9, 7 + bob), Vector2(9, 7 + bob), Color("#9b704d"), 2.0)
	# Helmet with a wide, slightly ridiculous visor.
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -13 + bob), Vector2(-10, -23 + bob), Vector2(-3, -28 + bob), Vector2(8, -26 + bob), Vector2(14, -17 + bob), Vector2(12, -9 + bob), Vector2(-12, -9 + bob)]), Color("#647d78"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -17 + bob), Vector2(-5, -24 + bob), Vector2(7, -23 + bob), Vector2(11, -16 + bob), Vector2(7, -12 + bob), Vector2(-8, -12 + bob)]), Color("#d6e0c6"))
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -17 + bob), Vector2(8, -17 + bob), Vector2(6, -13 + bob), Vector2(-7, -13 + bob)]), Color("#354b50"))
	draw_circle(Vector2(-4, -15 + bob), 1.4, Color("#f3c66e"))
	draw_circle(Vector2(4, -15 + bob), 1.4, Color("#f3c66e"))
	draw_line(Vector2(-9, -24 + bob), Vector2(5, -27 + bob), Color("#f2d18f"), 2.0)
	# Tiny warning badge: serious equipment, questionable operator.
	draw_circle(Vector2(0, 4 + bob), 3.2, Color("#d77d55"))
	draw_line(Vector2(0, 2 + bob), Vector2(0, 6 + bob), Color("#fff0c8"), 1.2)
	_draw_equipment()
	_draw_character_variant(bob)

func _draw_character_variant(bob: float) -> void:
	if character_id == "idol":
		draw_colored_polygon(PackedVector2Array([Vector2(-13,-10+bob),Vector2(12,-10+bob),Vector2(14,8+bob),Vector2(7,15+bob),Vector2(-9,14+bob),Vector2(-15,5+bob)]),Color("#a65d86"))
		draw_colored_polygon(PackedVector2Array([Vector2(-9,-16+bob),Vector2(-7,-25+bob),Vector2(4,-27+bob),Vector2(13,-18+bob),Vector2(10,-6+bob),Vector2(0,-3+bob),Vector2(-10,-7+bob)]),Color("#e8c9c4"))
		draw_colored_polygon(PackedVector2Array([Vector2(-12,-15+bob),Vector2(-8,-28+bob),Vector2(2,-31+bob),Vector2(13,-23+bob),Vector2(8,-18+bob),Vector2(0,-22+bob),Vector2(-7,-15+bob)]),Color("#c77ea8"))
		draw_circle(Vector2(-4,-12+bob),1.6,Color("#6d3d61"))
		draw_circle(Vector2(4,-12+bob),1.6,Color("#6d3d61"))
		draw_colored_polygon(PackedVector2Array([Vector2(0,-2+bob),Vector2(4,3+bob),Vector2(0,7+bob),Vector2(-4,3+bob)]),Color("#f4d28d"))
	elif character_id == "guardian":
		draw_colored_polygon(PackedVector2Array([Vector2(-18,-12+bob),Vector2(-13,-25+bob),Vector2(0,-30+bob),Vector2(14,-23+bob),Vector2(19,-8+bob),Vector2(13,13+bob),Vector2(-13,13+bob)]),Color("#688c85"))
		draw_colored_polygon(PackedVector2Array([Vector2(-12,-14+bob),Vector2(-8,-23+bob),Vector2(7,-23+bob),Vector2(13,-12+bob),Vector2(10,4+bob),Vector2(-10,4+bob)]),Color("#a9c5b5"))
		draw_colored_polygon(PackedVector2Array([Vector2(-10,-8+bob),Vector2(10,-8+bob),Vector2(14,8+bob),Vector2(8,15+bob),Vector2(-8,15+bob),Vector2(-14,8+bob)]),Color("#52746e"))
		draw_colored_polygon(PackedVector2Array([Vector2(-5,-17+bob),Vector2(5,-17+bob),Vector2(8,-12+bob),Vector2(-8,-12+bob)]),Color("#354c50"))

func _draw_equipment() -> void:
	var shown := _visible_equipment.size()
	for index in range(shown):
		var angle := -PI * 0.5 + TAU * float(index) / float(maxi(1, shown))
		var radius := 39.0 if index % 2 == 0 else 46.0
		var p := Vector2(cos(angle) * radius, sin(angle) * radius - 3.0)
		_draw_equipment_piece(_visible_equipment[index], p, 0.72)
	if _equipment_overflow > 0:
		draw_circle(Vector2(0, -52), 8, Color("#f0c56f"))
		draw_string(ThemeDB.fallback_font, Vector2(-4, -49), "+%d" % _equipment_overflow, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#303b3b"))

func _draw_equipment_piece(item_id: String, p: Vector2, s: float) -> void:
	var dark := Color("#3d4849")
	var gold := Color("#e9bd68")
	var cyan := Color("#75d4c3")
	var red := Color("#df866b")
	var purple := Color("#a991ca")
	draw_circle(p + Vector2(0, 2), 11.0 * s, Color(0.0, 0.0, 0.0, 0.2))
	match item_id:
		"ember_core", "reactor_heart":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0,-12)*s,p + Vector2(8,-3)*s,p + Vector2(5,8)*s,p + Vector2(0,12)*s,p + Vector2(-7,5)*s,p + Vector2(-8,-4)*s]), red)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0,-7)*s,p + Vector2(4,0)*s,p + Vector2(0,6)*s,p + Vector2(-4,0)*s]), gold)
		"blood_thread", "last_breath":
			draw_circle(p, 8*s, red)
			draw_circle(p + Vector2(-2,-2)*s, 2.5*s, Color("#ffd2ad"))
		"storm_capacitor", "living_battery":
			draw_rect(Rect2(p + Vector2(-7,-9)*s, Vector2(14,18)*s), purple if item_id == "storm_capacitor" else cyan)
			draw_rect(Rect2(p + Vector2(-3,-12)*s, Vector2(6,3)*s), gold)
			draw_line(p + Vector2(1,-5)*s, p + Vector2(-3,1)*s, Color.WHITE, 2*s)
			draw_line(p + Vector2(-3,1)*s, p + Vector2(3,1)*s, Color.WHITE, 2*s)
		"echo_chamber", "mirror_shard":
			draw_arc(p, 8*s, 0.0, TAU, 24, cyan, 2*s)
			draw_arc(p, 4*s, 0.0, TAU, 24, Color("#d9fff4"), 1.5*s)
		"scrap_compass", "lucky_die":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-10)*s,p+Vector2(9,0)*s,p+Vector2(0,10)*s,p+Vector2(-9,0)*s]), gold if item_id == "scrap_compass" else red)
			draw_line(p + Vector2(0,-5)*s, p + Vector2(3,4)*s, dark, 2*s)
		"void_lens", "hungry_orbit":
			draw_circle(p, 8*s, purple)
			draw_circle(p, 4*s, Color("#343c52"))
			draw_circle(p + Vector2(-1,-1)*s, 1.5*s, Color("#f4e3ff"))
		"glass_cannon", "overclocked_barrel":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-5)*s,p+Vector2(6,-7)*s,p+Vector2(11,0)*s,p+Vector2(6,7)*s,p+Vector2(-9,5)*s]), gold)
			draw_rect(Rect2(p + Vector2(3,-3)*s, Vector2(8,6)*s), dark)
		"kinetic_soles":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-8)*s,p+Vector2(5,-8)*s,p+Vector2(8,7)*s,p+Vector2(-5,9)*s]), cyan)
			draw_line(p + Vector2(-4,3)*s, p + Vector2(5,3)*s, Color.WHITE, 1.5*s)
		"rust_crown":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-10,6)*s,p+Vector2(-8,-7)*s,p+Vector2(-2,0)*s,p+Vector2(2,-10)*s,p+Vector2(7,0)*s,p+Vector2(10,-6)*s,p+Vector2(9,7)*s]), gold)
		"collector_mask":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-6)*s,p+Vector2(9,-6)*s,p+Vector2(7,8)*s,p+Vector2(0,11)*s,p+Vector2(-7,8)*s]), Color("#d9d0b4"))
			draw_circle(p + Vector2(-3,0)*s, 1.7*s, dark)
			draw_circle(p + Vector2(3,0)*s, 1.7*s, dark)
		"thunder_skin":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-11)*s,p+Vector2(4,-3)*s,p+Vector2(10,-4)*s,p+Vector2(5,2)*s,p+Vector2(8,9)*s,p+Vector2(0,5)*s,p+Vector2(-7,10)*s,p+Vector2(-4,2)*s,p+Vector2(-10,-3)*s,p+Vector2(-3,-3)*s]), gold)
		"hunters_mark":
			draw_arc(p, 9*s, 0.0, TAU, 24, red, 2*s)
			draw_arc(p, 4*s, 0.0, TAU, 24, red, 1.5*s)
			draw_line(p + Vector2(-12,0)*s, p + Vector2(12,0)*s, red, 1*s)
		"mossy_plating":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-11)*s,p+Vector2(9,-5)*s,p+Vector2(7,6)*s,p+Vector2(0,11)*s,p+Vector2(-7,6)*s,p+Vector2(-9,-5)*s]), Color("#83a77c"))
			draw_line(p + Vector2(-4,1)*s, p + Vector2(3,-4)*s, Color("#d5e5ad"), 2*s)
