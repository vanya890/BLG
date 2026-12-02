extends SceneTree

const StudioScene = preload("res://tools/design_studio.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var studio := StudioScene.instantiate()
	root.add_child(studio)
	await process_frame
	await process_frame
	assert(studio.preview_instance != null, "default item preview must be created")
	studio.category_select.select(2)
	studio._on_category_selected(2)
	assert(studio.current_category == "enemy", "enemy category must be selectable")
	assert(studio.preview_instance != null, "enemy preview must be instantiated")
	studio.design_select.select(3)
	studio._on_design_selected(3)
	assert(studio.current_design == "boss", "boss design must be selectable")
	studio.scale_slider.value = 1.25
	studio.rotation_slider.value = 30.0
	studio.tint_picker.color = Color("#d6b36f")
	studio.notes_edit.text = "Check silhouette readability at 64px"
	studio.transparent_toggle.button_pressed = true
	studio._on_transparent_toggled(true)
	await process_frame
	await studio._export_design()
	assert(FileAccess.file_exists("user://design_exports/enemy_boss.json"), "editable JSON preset must be exported")
	assert(studio.status_label.text.contains("JSON preset") or FileAccess.file_exists("user://design_exports/enemy_boss.png"), "headless mode must report PNG renderer limitation or export the image")
	var file := FileAccess.open("user://design_exports/enemy_boss.json", FileAccess.READ)
	var preset: Dictionary = JSON.parse_string(file.get_as_text())
	file.close()
	assert(str(preset.get("id", "")) == "boss", "preset must preserve design identity")
	assert(is_equal_approx(float(preset.get("scale", 0.0)), 1.25), "preset must preserve preview scale")
	assert(bool(preset.get("transparent_background", false)), "preset must preserve transparent export mode")
	assert(str(preset.get("notes", "")).contains("silhouette"), "preset must preserve art-review notes")
	studio.category_select.select(1)
	studio._on_category_selected(1)
	assert(studio.design_select.item_count == 10, "Design Studio must expose all ten weapon families")
	studio.design_select.select(8)
	studio._on_design_selected(8)
	assert(studio.current_design == "boomerang", "Design Studio must preview the returning-blade weapon")
	studio.design_select.select(9)
	studio._on_design_selected(9)
	assert(studio.current_design == "scrap_blade", "Design Studio must preview the melee weapon")
	studio.queue_free()
	await process_frame
	print("DESIGN_STUDIO_TESTS_PASSED")
	quit(0)
