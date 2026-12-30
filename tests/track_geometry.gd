extends RefCounted

const Route := preload("res://rail/line.gd")
# Cross sections in route order. Each point gives the transverse offset and soffit height.
const ISLAND := [Vector2(-18.4, 4.79), Vector2(-9.17, 7.0), Vector2(-4.0, 4.79)]
const CEILINGS := [
	ISLAND + [Vector2(0, 7.45), Vector2(11, 7.754)],
	ISLAND + [Vector2(0, 6.289)],
	[Vector2(-14, 4.62), Vector2(4.8, 5.023)],
	[Vector2(-14, 4.23), Vector2(-5, 6), Vector2(0, 6), Vector2(6, 6), Vector2(24, 6)],
	ISLAND + [Vector2(0, 7.45), Vector2(11, 6.87)],
]


static func ceiling_fits(building: Node3D, section: Vector2) -> bool:
	# Probe the rendered triangles every metre, including both ends of each canopy.
	var samples := PackedByteArray()
	samples.resize(120)
	var up := Vector3.UP * 0.025
	var origin := Vector3(-59.65, section.y, section.x)
	var local := building.global_transform.affine_inverse()
	for part: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		var pose := local * part.global_transform
		var bounds := (pose * part.get_aabb()).grow(up.y)
		if not bounds.has_point(Vector3(bounds.get_center().x, section.y, section.x)):
			continue
		var faces: PackedVector3Array = pose * part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := faces[i]
			var b := faces[i + 1]
			var c := faces[i + 2]
			var start := maxi(0, ceili(minf(a.x, minf(b.x, c.x)) - origin.x))
			var end := mini(samples.size(), floori(maxf(a.x, maxf(b.x, c.x)) - origin.x) + 1)
			for j in range(start, end):
				if samples[j]:
					continue
				var p := origin + Vector3.RIGHT * j
				if Geometry3D.segment_intersects_triangle(p - up, p + up, a, b, c) != null:
					samples[j] = 1
	return not samples.has(0)


static func passages_fit(platforms: Node3D, station: int) -> bool:
	var parts := platforms.find_children("*", "MeshInstance3D", true, false)
	var far := -3.70 if Route.is_island(station) else -8.16
	for x in [-36.0, 36.0]:
		for z in [far, 5.45]:
			var along := Vector3.BACK * signf(z)
			for offset in [-1.12, 0.0, 1.12]:
				var lip := platforms.to_global(Vector3(x + offset, -1.27, z))
				# The lintel closes the gap, and the track bed stays behind its face.
				if not _intersects(parts, lip - along * 0.2, lip + along * 0.1):
					return false
				if _intersects(parts, lip + along * 0.11, lip + along * 0.5):
					return false
	return true


static func coffers_fit(building: Node3D) -> bool:
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	for i in 30:
		var lamp: MeshInstance3D = building.get_node("Coffer%d" % i)
		var rim: MeshInstance3D = building.get_node("CofferRim%d" % i)
		var bounds := lamp.transform * lamp.get_aabb()
		var trim := rim.transform * rim.get_aabb()
		if absf(bounds.position.y - trim.end.y) > 0.001:
			return false
		# Check the full radius at the widest part of the neighbouring capitals.
		var center := building.to_global(Vector3(lamp.position.x, 6.24, lamp.position.z))
		var radius := maxf(bounds.size.z, trim.size.z) * 0.5
		for side: int in [-1, 1]:
			var end := center + Vector3.BACK * side * (radius + 0.03)
			if _intersects(parts, center, end, lamp):
				return false
	return true


static func hangers_fit(building: Node3D) -> bool:
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	var supports := building.get_node("Platforms").find_children("Hangers", "Node3D", true, false)
	for support in supports:
		if support.get_child_count() != 2:
			return false
		for rod: MeshInstance3D in support.get_children():
			var tip := rod.to_global(Vector3.UP * rod.get_aabb().end.y)
			var start := Vector3(tip.x, building.global_position.y + 3.5, tip.z)
			# The rod reaches the ceiling without passing through a lamp along the way.
			var below := tip - Vector3.UP * 0.03
			if _intersects(parts, start, below, rod):
				return false
			if not _intersects(parts, below, tip + Vector3.UP * 0.003, rod):
				return false
	return not supports.is_empty()


static func _intersects(parts: Array, a: Vector3, b: Vector3, skip: MeshInstance3D = null) -> bool:
	for part: MeshInstance3D in parts:
		if part == skip:
			continue
		var local := part.global_transform.affine_inverse()
		var start := local * a
		var end := local * b
		if part.get_aabb().intersects_segment(start, end) == null:
			continue
		if _blocked(part.mesh.get_faces(), start, end):
			return true
	return false


static func drain_fits(drain: MeshInstance3D, half_length: float) -> bool:
	var bounds := drain.get_aabb()
	if bounds.position.x != -half_length or bounds.end.x != half_length:
		return false
	for x in [-half_length, half_length]:
		var edge := drain.to_global(Vector3(x, 0, 0))
		var east := Route.point(0, edge.x)
		var west := Route.point(1, edge.x)
		if edge.distance_to(east.lerp(west, 0.5)) >= 0.001:
			return false
		# The concrete bed extends 2.3 m from each track center, measured across the grade.
		var half_width := 2.3 * drain.global_basis.z.length()
		if drain.to_global(Vector3(x, 0, bounds.end.z)).z < east.z - half_width:
			return false
		if drain.to_global(Vector3(x, 0, bounds.position.z)).z > west.z + half_width:
			return false
	return true


static func portal_fits(building: Node3D, z: float, side: int) -> bool:
	var portals: MeshInstance3D = building.get_node("Platforms/Portals")
	var faces: PackedVector3Array = portals.transform * portals.mesh.get_faces()
	var center := Vector3(60 * side, 0, z)
	var along := Vector3.RIGHT * 2.0
	for height: float in [0.9, 3.1, 4.3, 5.2]:
		var p := center + Vector3.UP * height
		if _blocked(faces, p - along, p + along) != (height > 3.92):
			return false
	# Both jambs and both shoulders must follow the same profile about the track.
	var front := center - Vector3.RIGHT * side * 0.45
	var depth := Vector3.RIGHT * 0.15
	for section: Vector2 in [Vector2(1.94, 0.9), Vector2(1.55, 3.1), Vector2(0.92, 3.6)]:
		for direction: int in [-1, 1]:
			var edge := front + Vector3(0, section.y, section.x * direction)
			var margin := Vector3.BACK * 0.04 * direction
			if _blocked(faces, edge - margin - depth, edge - margin + depth):
				return false
			if not _blocked(faces, edge + margin - depth, edge + margin + depth):
				return false
	# A separate end wall can mask a correctly shaped portal just above the railing.
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	for offset in [-1.6, 1.6]:
		var p := center + Vector3(0, 2.92, offset)
		if _intersects(parts, building.to_global(p - along), building.to_global(p + along)):
			return false
	return true


static func maps_fit(car: Node3D) -> bool:
	var maps := [0, 0]
	for panel: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if not panel.is_in_group("route_maps"):
			continue
		if panel.get_parent() != car or absf(panel.position.x) >= 6 or absf(panel.position.z) <= 1:
			return false
		var bounds := panel.transform * panel.get_aabb()
		if bounds.position.y < 2.0 or bounds.end.y > 2.42:
			return false
		maps[0 if panel.position.z < 0 else 1] += 1
	return maps == [2, 2]


static func gangways_fit(model: Node3D) -> bool:
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	for x in [-10, 10]:
		for z in [-0.46, 0, 0.46]:
			var p := model.to_global(Vector3(x, 0, z))
			if not _intersects(parts, p + Vector3.UP * 2.08, p + Vector3.UP * 2.2):
				return false
			if _intersects(parts, p + Vector3.UP * 0.1, p + Vector3.UP * 2.05):
				return false
	return true


static func _model_bounds(part: Node3D) -> AABB:
	var mesh := part.get_child(0) as MeshInstance3D
	return part.transform * mesh.transform * mesh.get_aabb()


static func seats_fit(car: Node3D) -> bool:
	var rows := car.find_children("*Seats*", "Node3D", false, false)
	for row in rows:
		var bounds := _model_bounds(row)
		# The poles flank each doorway at 0.96 m from its center.
		for door in [-6, 0, 6]:
			if bounds.position.x < door + 0.99 and bounds.end.x > door - 0.99:
				return false
	return rows.size() == 8


static func survey_fits(car: Node3D) -> bool:
	var interior := _model_bounds(car.get_node("Interior"))
	if interior.position.x < -8.4 or interior.end.x > 8.4:
		return false
	var consoles := 0
	for part in car.get_children():
		if part.scene_file_path == "res://rail/stock/Console.glb":
			var bounds := _model_bounds(part)
			if bounds.position.z < 0 and bounds.end.z > 0:
				return false
			consoles += 1
	return consoles == 10


static func _blocked(faces: PackedVector3Array, start: Vector3, end: Vector3) -> bool:
	for i in range(0, faces.size(), 3):
		if (
			Geometry3D.segment_intersects_triangle(start, end, faces[i], faces[i + 1], faces[i + 2])
			!= null
		):
			return true
	return false
