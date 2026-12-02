extends Control

const ItemIconScript = preload("res://scripts/item_icon.gd")
const WeaponScript = preload("res://scripts/weapon.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PlayerScript = preload("res://scripts/player.gd")
const ItemCatalog = preload("res://scripts/item_catalog.gd")

const EXPORT_DIRECTORY := "user://design_exports"
const WEAPON_IDS := ["sidearm", "shotgun", "railgun", "orbital", "flamethrower", "tesla_coil", "grenade_launcher", "artillery", "boomerang", "scrap_blade"]
const ENEMY_IDS := ["grunt", "runner", "tank", "boss", "zombie_girl", "nurse", "idol_zombie", "summoner"]
const CHARACTER_IDS := ["mechanic", "idol", "guardian"]
const ITEM_IDS := [
	"ember_core", "blood_thread", "storm_capacitor", "echo_chamber", "scrap_compass",
	"void_lens", "glass_cannon", "kinetic_soles", "reactor_heart", "mirror_shard",
	"rust_crown", "lucky_die", "living_battery", "last_breath", "thunder_skin",
	"collector_mask", "hunters_mark", "overclocked_barrel", "mossy_plating", "hungry_orbit",
	"field_repair", "pulse_bomb", "sentry_protocol", "last_contract", "scrap_turret", "cursed_heart", "cursed_trophy",
	"damage", "speed", "rate", "health", "magnet", "dodge", "harvest", "lifesteal",
	"multishot", "armor", "regen", "crit", "drone"
]

var category_select: OptionButton
var design_select: OptionButton
var preview_viewport: SubViewport
var preview_root: Control
var preview_layer: Node2D
var preview_container: SubViewportContainer
var scale_slider: HSlider
var rotation_slider: HSlider
var tint_picker: ColorPickerButton
var animation_toggle: CheckButton
var transparent_toggle: CheckButton
var preview_background: ColorRect
var status_label: Label
var notes_edit: TextEdit
var preview_instance: Node
var current_category := "item"
var current_design := "ember_core"
var preview_scale := 1.0


func _ready() -> void:
	_build_interface()
	_refresh_design_options()
	_refresh_preview()


func _build_interface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("#202b30")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	var heading := Label.new()
	heading.text = "МАСТЕРСКАЯ ДИЗАЙНА"
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color("#f0d7a2"))
	layout.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "Изолированный просмотр моделей, масштаба и анимации"
	subtitle.add_theme_color_override("font_color", Color("#aebbb5"))
	layout.add_child(subtitle)
	notes_edit = TextEdit.new()
	notes_edit.placeholder_text = "Заметки по силуэту, палитре, читаемости и анимации..."
	notes_edit.custom_minimum_size = Vector2(0, 54)
	notes_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	layout.add_child(notes_edit)

	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation", 10)
	layout.add_child(selectors)

	category_select = OptionButton.new()
	category_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for entry in [["item", "Предмет"], ["weapon", "Оружие"], ["enemy", "Противник"], ["character", "Персонаж"]]:
		category_select.add_item(entry[1])
		category_select.set_item_metadata(category_select.item_count - 1, entry[0])
	category_select.item_selected.connect(_on_category_selected)
	selectors.add_child(category_select)

	design_select = OptionButton.new()
	design_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	design_select.item_selected.connect(_on_design_selected)
	selectors.add_child(design_select)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = 1.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(aspect)

	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aspect.add_child(frame)

	preview_container = SubViewportContainer.new()
	preview_container.stretch = true
	preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(preview_container)

	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(768, 768)
	preview_viewport.transparent_bg = false
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_container.add_child(preview_viewport)

	preview_root = Control.new()
	preview_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_viewport.add_child(preview_root)
	preview_background = ColorRect.new()
	preview_background.color = Color("#354247")
	preview_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_root.add_child(preview_background)
	preview_layer = Node2D.new()
	preview_layer.position = Vector2(384, 384)
	preview_root.add_child(preview_layer)

	var transform_row := HFlowContainer.new()
	transform_row.add_theme_constant_override("separation", 10)
	layout.add_child(transform_row)
	var rotation_label := Label.new()
	rotation_label.text = "Поворот"
	transform_row.add_child(rotation_label)
	rotation_slider = HSlider.new()
	rotation_slider.min_value = -180.0
	rotation_slider.max_value = 180.0
	rotation_slider.step = 1.0
	rotation_slider.value_changed.connect(_on_rotation_changed)
	rotation_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	transform_row.add_child(rotation_slider)
	tint_picker = ColorPickerButton.new()
	tint_picker.color = Color.WHITE
	tint_picker.color_changed.connect(_on_tint_changed)
	transform_row.add_child(tint_picker)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("separation", 10)
	layout.add_child(actions)

	var zoom_label := Label.new()
	zoom_label.text = "Масштаб"
	actions.add_child(zoom_label)
	scale_slider = HSlider.new()
	scale_slider.min_value = 0.5
	scale_slider.max_value = 2.0
	scale_slider.step = 0.05
	scale_slider.value = 1.0
	scale_slider.custom_minimum_size = Vector2(120, 0)
	scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_slider.value_changed.connect(_on_scale_changed)
	actions.add_child(scale_slider)

	animation_toggle = CheckButton.new()
	animation_toggle.text = "Анимация"
	animation_toggle.button_pressed = true
	animation_toggle.toggled.connect(_on_animation_toggled)
	actions.add_child(animation_toggle)

	transparent_toggle = CheckButton.new()
	transparent_toggle.text = "Прозрачный фон"
	transparent_toggle.toggled.connect(_on_transparent_toggled)
	actions.add_child(transparent_toggle)
	var import_button := Button.new()
	import_button.text = "Загрузить preset"
	import_button.pressed.connect(_open_preset_dialog)
	actions.add_child(import_button)
	var export_button := Button.new()
	export_button.text = "Экспорт PNG + JSON"
	export_button.pressed.connect(_export_design)
	actions.add_child(export_button)

	status_label = Label.new()
	status_label.text = "Экспорт сохраняется в user://design_exports"
	status_label.add_theme_color_override("font_color", Color("#c4d0c8"))
	layout.add_child(status_label)


func _on_category_selected(index: int) -> void:
	current_category = str(category_select.get_item_metadata(index))
	_refresh_design_options()
	_refresh_preview()


func _on_design_selected(index: int) -> void:
	current_design = str(design_select.get_item_metadata(index))
	_refresh_preview()


func _on_scale_changed(value: float) -> void:
	preview_scale = value
	if is_instance_valid(preview_instance):
		preview_instance.scale = Vector2.ONE * preview_scale


func _on_animation_toggled(enabled: bool) -> void:
	if is_instance_valid(preview_instance):
		preview_instance.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED


func _on_transparent_toggled(enabled: bool) -> void:
	preview_viewport.transparent_bg = enabled
	preview_background.visible = not enabled


func _on_rotation_changed(value: float) -> void:
	if is_instance_valid(preview_instance):
		preview_instance.rotation = deg_to_rad(value)


func _on_tint_changed(value: Color) -> void:
	if is_instance_valid(preview_instance):
		preview_instance.modulate = value


func _open_preset_dialog() -> void:
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; Design presets"])
	dialog.file_selected.connect(_load_design_preset)
	add_child(dialog)
	dialog.popup_centered_ratio(0.7)


func _load_design_preset(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		status_label.text = "Не удалось открыть preset: %s" % error_string(FileAccess.get_open_error())
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not parsed.has("category") or not parsed.has("id"):
		status_label.text = "Некорректный preset: отсутствуют category или id"
		return
	var category_id := str(parsed.get("category", "item"))
	for index in range(category_select.item_count):
		if str(category_select.get_item_metadata(index)) == category_id:
			category_select.select(index)
			current_category = category_id
			break
	_refresh_design_options()
	var design_id := str(parsed.get("id", current_design))
	for index in range(design_select.item_count):
		if str(design_select.get_item_metadata(index)) == design_id:
			design_select.select(index)
			current_design = design_id
			break
	preview_scale = clampf(float(parsed.get("scale", 1.0)), 0.5, 2.0)
	scale_slider.value = preview_scale
	rotation_slider.value = clampf(float(parsed.get("rotation_degrees", 0.0)), -180.0, 180.0)
	tint_picker.color = Color.from_string(str(parsed.get("tint", "#ffffff")), Color.WHITE)
	animation_toggle.button_pressed = bool(parsed.get("animation_enabled", true))
	notes_edit.text = str(parsed.get("notes", ""))
	transparent_toggle.button_pressed = bool(parsed.get("transparent_background", false))
	_on_transparent_toggled(transparent_toggle.button_pressed)
	_refresh_preview()
	status_label.text = "Preset загружен: %s" % path


func _refresh_design_options() -> void:
	design_select.clear()
	var ids: Array = []
	match current_category:
		"weapon": ids = WEAPON_IDS
		"enemy": ids = ENEMY_IDS
		"character": ids = CHARACTER_IDS
		_: ids = ITEM_IDS
	for id in ids:
		design_select.add_item(_get_design_title(str(id)))
		design_select.set_item_metadata(design_select.item_count - 1, str(id))
	if design_select.item_count > 0:
		design_select.select(0)
		current_design = str(design_select.get_item_metadata(0))


func _get_design_title(id: String) -> String:
	for item in ItemCatalog.ITEMS:
		if str(item.get("id", "")) == id:
			return str(item.get("title", id))
	var names := {
		"sidearm":"Пистолет", "shotgun":"Дробовик", "railgun":"Рельсотрон", "orbital":"Эхо-излучатель",
		"flamethrower":"Огнемёт", "tesla_coil":"Катушка Теслы", "grenade_launcher":"Гранатомёт", "artillery":"Полевая артиллерия", "boomerang":"Возвращатель", "scrap_blade":"Самодельный клинок",
		"grunt":"Обычный заражённый", "runner":"Бегун", "tank":"Танк", "boss":"Босс",
		"zombie_girl":"Девушка-зомби", "nurse":"Медсестра", "idol_zombie":"Айдол-зомби", "summoner":"Призыватель",
		"mechanic":"Механик", "idol":"Айдол", "guardian":"Страж",
		"damage":"Урон", "speed":"Скорость", "rate":"Скорострельность", "health":"Здоровье",
		"magnet":"Магнит", "dodge":"Уклонение", "harvest":"Сбор", "lifesteal":"Вампиризм",
		"multishot":"Мультивыстрел", "armor":"Броня", "regen":"Регенерация", "crit":"Критический удар", "drone":"Дрон"
	}
	return str(names.get(id, id))


func _refresh_preview() -> void:
	for child in preview_layer.get_children():
		child.queue_free()
	for child in preview_root.get_children():
		if child != preview_root.get_child(0) and child != preview_layer:
			child.queue_free()
	preview_instance = null
	match current_category:
		"item":
			var icon: Control = ItemIconScript.new()
			icon.item_id = current_design
			icon.icon_size = 240.0
			icon.custom_minimum_size = Vector2(240, 240)
			icon.size = Vector2(240, 240)
			icon.position = Vector2(264, 264)
			preview_root.add_child(icon)
			preview_instance = icon
		"weapon":
			var weapon: Node2D = WeaponScript.new()
			weapon.configure(current_design, _get_design_title(current_design), str({"sidearm":"bullet","shotgun":"pellet","railgun":"rail","orbital":"orb","flamethrower":"fire","tesla_coil":"electric","grenade_launcher":"explosive","artillery":"artillery","boomerang":"thrown","scrap_blade":"melee"}.get(current_design, "bullet")), 1.0, 1.0, 600.0, Color("#d6b36f"), float({"sidearm":720.0,"shotgun":460.0,"railgun":1120.0,"orbital":900.0,"flamethrower":270.0,"tesla_coil":760.0,"grenade_launcher":640.0,"artillery":980.0,"boomerang":360.0,"scrap_blade":94.0}.get(current_design, 720.0)))
			weapon.position = Vector2(-30, 0)
			weapon.rotation = -0.18
			weapon.muzzle_flash = 0.1
			preview_layer.add_child(weapon)
			preview_instance = weapon
		"enemy":
			var enemy: CharacterBody2D = EnemyScript.new()
			enemy.setup(null, 80.0, 0.0, current_design, 10)
			preview_layer.add_child(enemy)
			enemy.position = Vector2.ZERO
			preview_instance = enemy
		"character":
			var character: CharacterBody2D = PlayerScript.new()
			preview_layer.add_child(character)
			character.position = Vector2.ZERO
			character.set_character_visual(current_design)
			preview_instance = character
	if is_instance_valid(preview_instance):
		preview_instance.scale = Vector2.ONE * preview_scale
		preview_instance.rotation = deg_to_rad(rotation_slider.value)
		preview_instance.modulate = tint_picker.color
		preview_instance.process_mode = Node.PROCESS_MODE_INHERIT if animation_toggle.button_pressed else Node.PROCESS_MODE_DISABLED


func _get_source_script() -> String:
	match current_category:
		"weapon": return "res://scripts/weapon.gd"
		"enemy": return "res://scripts/enemy.gd"
		"character": return "res://scripts/player.gd"
		_: return "res://scripts/item_icon.gd"


func _export_design() -> void:
	await get_tree().process_frame
	var absolute_dir := ProjectSettings.globalize_path(EXPORT_DIRECTORY)
	var error := DirAccess.make_dir_recursive_absolute(absolute_dir)
	if error != OK and error != ERR_ALREADY_EXISTS:
		status_label.text = "Не удалось создать каталог экспорта: %s" % error_string(error)
		return
	var safe_name := current_design.validate_filename()
	var stem := "%s_%s" % [current_category, safe_name]
	var preview_texture := preview_viewport.get_texture()
	var image: Image = null
	if DisplayServer.get_name() != "headless" and preview_texture != null:
		image = preview_texture.get_image()
	var png_error := ERR_UNAVAILABLE
	if image != null and not image.is_empty():
		var png_path := absolute_dir.path_join(stem + ".png")
		png_error = image.save_png(png_path)
	var metadata := {
		"schema_version": 1,
		"category": current_category,
		"id": current_design,
		"display_name": _get_design_title(current_design),
		"exported_at": Time.get_datetime_string_from_system(),
		"preview_size": [preview_viewport.size.x, preview_viewport.size.y],
		"scale": preview_scale,
		"rotation_degrees": rotation_slider.value,
		"tint": tint_picker.color.to_html(true),
		"animation_enabled": animation_toggle.button_pressed,
		"transparent_background": transparent_toggle.button_pressed,
		"notes": notes_edit.text,
		"source_script": _get_source_script(),
		"editable_presentation_fields": ["scale", "rotation_degrees", "tint", "animation_enabled", "transparent_background", "notes"],
		"source_scene": "res://tools/design_studio.tscn"
	}
	var json_path := absolute_dir.path_join(stem + ".json")
	var file := FileAccess.open(json_path, FileAccess.WRITE)
	if file == null:
		status_label.text = "Не удалось сохранить JSON: %s" % error_string(FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(metadata, "\t"))
	file.close()
	if png_error == ERR_UNAVAILABLE:
		status_label.text = "JSON preset сохранён. PNG будет доступен при запуске с графическим рендерером: %s" % absolute_dir
		return
	if png_error != OK:
		status_label.text = "PNG export failed: %s" % error_string(png_error)
		return
	status_label.text = "Экспортировано PNG + JSON: %s" % absolute_dir
