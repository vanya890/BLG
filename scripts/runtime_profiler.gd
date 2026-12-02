extends RefCounted
class_name RuntimeProfiler

const WINDOW_SECONDS := 5.0
const MAX_SCOPE_ROWS := 32
const MAX_SCRIPT_ROWS := 24

var _window_elapsed := 0.0
var _scope_samples: Dictionary = {}
var _last_snapshot: Dictionary = {}


func record_sample(scope_name: String, elapsed_ms: float) -> void:
	if scope_name.is_empty() or elapsed_ms < 0.0:
		return
	var row: Dictionary = _scope_samples.get(scope_name, {
		"calls": 0,
		"total_ms": 0.0,
		"max_ms": 0.0
	})
	row["calls"] = int(row["calls"]) + 1
	row["total_ms"] = float(row["total_ms"]) + elapsed_ms
	row["max_ms"] = maxf(float(row["max_ms"]), elapsed_ms)
	_scope_samples[scope_name] = row


func advance(delta: float) -> bool:
	_window_elapsed += maxf(0.0, delta)
	return _window_elapsed >= WINDOW_SECONDS


func capture(root: Node, extra_metrics: Dictionary = {}) -> Dictionary:
	var scopes: Array[Dictionary] = []
	for scope_name in _scope_samples.keys():
		var sample: Dictionary = _scope_samples[scope_name]
		var calls := maxi(1, int(sample.get("calls", 0)))
		scopes.append({
			"name": str(scope_name),
			"calls": calls,
			"total_ms": snappedf(float(sample.get("total_ms", 0.0)), 0.001),
			"avg_ms": snappedf(float(sample.get("total_ms", 0.0)) / float(calls), 0.001),
			"max_ms": snappedf(float(sample.get("max_ms", 0.0)), 0.001)
		})
	scopes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["total_ms"]) > float(b["total_ms"])
	)
	if scopes.size() > MAX_SCOPE_ROWS:
		scopes.resize(MAX_SCOPE_ROWS)

	var script_counts: Dictionary = {}
	var class_counts: Dictionary = {}
	var node_stack: Array[Node] = []
	if is_instance_valid(root):
		node_stack.append(root)
	while not node_stack.is_empty():
		var node: Node = node_stack.pop_back()
		class_counts[node.get_class()] = int(class_counts.get(node.get_class(), 0)) + 1
		var attached_script := node.get_script() as Script
		if attached_script != null:
			var script_name := attached_script.resource_path
			if script_name.is_empty():
				script_name = node.get_class()
			script_counts[script_name] = int(script_counts.get(script_name, 0)) + 1
		for child in node.get_children():
			node_stack.append(child)

	var script_rows: Array[Dictionary] = []
	for script_name in script_counts.keys():
		script_rows.append({"script": str(script_name), "instances": int(script_counts[script_name])})
	script_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["instances"]) > int(b["instances"])
	)
	if script_rows.size() > MAX_SCRIPT_ROWS:
		script_rows.resize(MAX_SCRIPT_ROWS)

	var class_rows: Array[Dictionary] = []
	for class_key in class_counts.keys():
		class_rows.append({"class": str(class_key), "instances": int(class_counts[class_key])})
	class_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["instances"]) > int(b["instances"])
	)
	if class_rows.size() > MAX_SCRIPT_ROWS:
		class_rows.resize(MAX_SCRIPT_ROWS)

	var engine_metrics := {
		"memory_static_bytes": Performance.get_monitor(Performance.MEMORY_STATIC),
		"object_count": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resource_count": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphan_node_count": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"physics_2d_active_objects": Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS),
		"render_objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"render_draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"render_texture_memory": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	}
	var snapshot := {
		"window_seconds": snappedf(_window_elapsed, 0.01),
		"scopes_top": scopes,
		"scripts_top": script_rows,
		"classes_top": class_rows,
		"engine": engine_metrics,
		"extra": extra_metrics.duplicate(true)
	}
	_scope_samples.clear()
	_window_elapsed = 0.0
	_last_snapshot = snapshot
	return snapshot


func get_last_snapshot() -> Dictionary:
	return _last_snapshot.duplicate(true)
