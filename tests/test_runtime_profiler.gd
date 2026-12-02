extends SceneTree

const ProfilerScript = preload("res://scripts/runtime_profiler.gd")
const PlayerScript = preload("res://scripts/player.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var profiler := ProfilerScript.new()
	profiler.record_sample("slow_system", 2.0)
	profiler.record_sample("fast_system", 0.5)
	profiler.record_sample("slow_system", 1.0)
	var root_node := Node2D.new()
	root.add_child(root_node)
	var player := PlayerScript.new()
	root_node.add_child(player)
	await process_frame
	var snapshot: Dictionary = profiler.capture(root_node, {"enemy_count": 12, "projectile_count": 7})
	var scopes: Array = snapshot.get("scopes_top", [])
	var scripts: Array = snapshot.get("scripts_top", [])
	var classes: Array = snapshot.get("classes_top", [])
	var failures: Array[String] = []
	if scopes.size() != 2 or str(scopes[0].get("name", "")) != "slow_system":
		failures.append("scope samples are not ranked by cumulative time")
	if int(scopes[0].get("calls", 0)) != 2 or not is_equal_approx(float(scopes[0].get("avg_ms", 0.0)), 1.5):
		failures.append("scope calls and average time are incorrect")
	if scripts.is_empty() or not str(scripts[0].get("script", "")).ends_with("player.gd"):
		failures.append("script instance census does not identify attached scripts")
	if classes.is_empty():
		failures.append("class instance census is empty")
	if int(snapshot.get("extra", {}).get("enemy_count", 0)) != 12:
		failures.append("extra runtime counters were not retained")
	if not snapshot.has("engine") or not snapshot.engine.has("memory_static_bytes"):
		failures.append("engine performance counters are missing")
	if not profiler.get_last_snapshot().has("scopes_top"):
		failures.append("last profiler snapshot is not retained")
	root_node.queue_free()
	await process_frame
	if failures.is_empty():
		print("RUNTIME_PROFILER_TESTS_PASSED")
		quit(0)
	else:
		push_error("RUNTIME_PROFILER_TESTS_FAILED: " + ", ".join(failures))
		quit(1)
