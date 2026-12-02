extends RefCounted
class_name EnemyDirector

const CELL_SIZE := 112.0
const NEIGHBOR_RADIUS_SQUARED := 19600.0


static func update_group_steering(enemies: Array, target_position: Vector2) -> float:
	var started_usec := Time.get_ticks_usec()
	if enemies.is_empty():
		return 0.0
	var cells: Dictionary = {}
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or bool(enemy.get("is_dead")):
			continue
		var cell := Vector2i(floori(enemy.global_position.x / CELL_SIZE), floori(enemy.global_position.y / CELL_SIZE))
		if not cells.has(cell):
			cells[cell] = {"position_sum": Vector2.ZERO, "heading_sum": Vector2.ZERO, "count": 0}
		var aggregate: Dictionary = cells[cell]
		aggregate["position_sum"] = aggregate["position_sum"] + enemy.global_position
		aggregate["heading_sum"] = aggregate["heading_sum"] + enemy.global_position.direction_to(target_position)
		aggregate["count"] = int(aggregate["count"]) + 1
		cells[cell] = aggregate

	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or bool(enemy.get("is_dead")):
			continue
		var toward_target: Vector2 = enemy.global_position.direction_to(target_position)
		var cell := Vector2i(floori(enemy.global_position.x / CELL_SIZE), floori(enemy.global_position.y / CELL_SIZE))
		var separation := Vector2.ZERO
		var alignment := Vector2.ZERO
		for x in range(-1, 2):
			for y in range(-1, 2):
				var neighbor_cell := cell + Vector2i(x, y)
				if not cells.has(neighbor_cell):
					continue
				var aggregate: Dictionary = cells[neighbor_cell]
				var count := int(aggregate["count"])
				var center: Vector2 = aggregate["position_sum"] / float(count)
				var offset: Vector2 = enemy.global_position - center
				var distance_squared := offset.length_squared()
				if distance_squared > 1.0 and distance_squared < NEIGHBOR_RADIUS_SQUARED:
					var distance := sqrt(distance_squared)
					separation += offset / maxf(distance, 1.0) * (float(count) / maxf(distance, 24.0))
				var heading_sum: Vector2 = aggregate["heading_sum"]
				alignment += heading_sum.normalized() * 0.12
		var steering: Vector2 = (toward_target + separation * 0.9 + alignment).normalized()
		if steering.length_squared() < 0.01:
			steering = toward_target
		enemy.set_group_steering(steering)
	return float(Time.get_ticks_usec() - started_usec) / 1000.0
