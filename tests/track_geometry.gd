extends RefCounted

const Route := preload("res://rail/line.gd")
# Cross sections in route order. Each point gives the transverse offset and soffit height.
const ISLAND := [Vector2(-18.4, 4.79), Vector2(-9.17, 7.0), Vector2(-4.0, 4.79), Vector2(0, 4.79)]
const CEILINGS := [
	ISLAND,
	ISLAND,
	[Vector2(-14, 4.62), Vector2(4.8, 5.023)],
	[Vector2(-14, 4.23), Vector2(-5, 6), Vector2(0, 6), Vector2(6, 6)],
	ISLAND,
]


static func ceiling_fits(building: Node3D, section: Vector2) -> bool:
	if section == Vector2(-14, 4.23):
		# The north flight at Pool opens through the lower canopy.
		return (
			_ceiling_span(building, section, -60, -14)
			and _ceiling_span(building, Vector2(-14, 7), -14, -10)
			and _ceiling_span(building, section, -10, 60)
		)
	return _ceiling_span(building, section, -60, 60)


static func _ceiling_span(building: Node3D, section: Vector2, left: int, right: int) -> bool:
	# Probe the rendered triangles every metre, including both ends of each canopy.
	var samples := PackedByteArray()
	samples.resize(right - left)
	var up := Vector3.UP * 0.025
	var origin := Vector3(left + 0.35, section.y, section.x)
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


static func _headroom(building: Node3D, flight: Node3D) -> bool:
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	var landing: Vector3 = flight.get_node("Landing").position
	var lanes := [-0.79, 0.79] if flight.is_in_group("escalators") else [-1.12, 0.0, 1.12]
	var steps := roundi(-landing.z / 0.3)
	for step in steps + 1:
		for x in lanes:
			var feet := flight.to_global(landing * (float(step) / steps) + Vector3.RIGHT * x)
			if _intersects(parts, feet + Vector3.UP * 0.24, feet + Vector3.UP * 1.93):
				return false
	return true


static func passages_fit(building: Node3D, station: int) -> bool:
	var tree := building.get_tree()
	for flight in tree.get_nodes_in_group("upper_stairs") + tree.get_nodes_in_group("escalators"):
		if building.is_ancestor_of(flight) and not _headroom(building, flight):
			return false
	var platforms: Node3D = building.get_node("Platforms")
	var parts := platforms.find_children("*", "MeshInstance3D", true, false)
	if station == Route.POOL:
		return _pool_passages_fit(platforms, parts)
	if Route.is_island(station):
		return true
	for x in [-36.0, 36.0]:
		for z in [-8.16, 5.45]:
			var along := Vector3.BACK * signf(z)
			for offset in [-1.12, 0.0, 1.12]:
				var lip := platforms.to_global(Vector3(x + offset, -1.27, z))
				# The lintel closes the gap, and the track bed stays behind its face.
				if not _intersects(parts, lip - along * 0.2, lip + along * 0.1):
					return false
				if _intersects(parts, lip + along * 0.11, lip + along * 0.5):
					return false
	return true


static func _pool_passages_fit(platforms: Node3D, parts: Array) -> bool:
	for x in [-36, 36]:
		for z in [-12, 9]:
			var foot := platforms.to_global(Vector3(x, 0, z))
			if not _intersects(parts, foot + Vector3.UP, foot + Vector3.DOWN):
				return false
	# Clear path from the railings to the exit doors, across the full deck.
	var hall := platforms.to_global(Vector3(-12, 4.6, -1.7))
	if _intersects(parts, hall + Vector3.LEFT * 4.2, hall + Vector3.RIGHT * 3.8):
		return false
	# Clearance for the highest cab and its fittings below the footbridge.
	for z in [-6.2, 0.0]:
		for offset in [-1.45, 0.0, 1.45]:
			for i in range(-36, -11):
				var p := platforms.to_global(Vector3(i * 0.5, 0, z + offset))
				if _intersects(parts, p + Vector3.UP * 0.04, p + Vector3.UP * 3.16):
					return false
	return true


static func service_clearance(access: Node3D, feet: Vector3) -> bool:
	var parts := access.find_children("*", "MeshInstance3D", true, false)
	var low := feet + Vector3.UP * 0.24
	var high := feet + Vector3.UP * 1.94
	return (
		_intersects(parts, low, feet + Vector3.DOWN * 0.24)
		and not _intersects(parts, low, high)
		and _intersects(parts, high, high + Vector3.UP * 1.5)
	)


static func stair_clearance(steps: Node3D, landings: PackedVector2Array) -> bool:
	var start := Vector2.ZERO
	for end in landings:
		var count := ceili((end.x - start.x) / 0.12)
		for i in count:
			var at := start.lerp(end, (i + 0.5) / count)
			if not service_clearance(steps, steps.to_global(Vector3(0, at.y, -at.x))):
				return false
		start = end
	return true


static func room_enclosed(room: Node3D, eye: Vector3) -> bool:
	# Cast from the working position against the actual walls, floor, glass and ceiling.
	var shell := room.get_node("Architecture").get_child(0) as MeshInstance3D
	var geometry := shell.mesh.generate_triangle_mesh()
	var origin := shell.to_local(eye)
	for i in 1024:
		var y := 1.0 - (i + 0.5) / 512.0
		var radius := sqrt(1.0 - y * y)
		var azimuth := TAU * i * 0.61803398875
		var ray := Vector3(radius * cos(azimuth), y, radius * sin(azimuth))
		if geometry.intersect_segment(origin, origin + ray * 10.0) != null:
			continue
		# The only opening is the door at local Z = 0.
		if ray.z <= 0.0:
			return false
		var door := origin - ray * origin.z / ray.z
		if absf(door.x) > 0.71 or door.y < -0.01 or door.y > 2.25:
			return false
	return true


static func catwalk_fits(building: Node3D, station: int) -> bool:
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	var end := Route.workshop_end(station)
	var side := Route.platform_side(station, 0)
	for step in range(118, 150):
		var x := 0.5 * step
		var point := building.to_global(Vector3(end * x, 0, side * 2.34))
		if not _intersects(parts, point + Vector3.UP * 0.06, point + Vector3.DOWN * 0.06):
			return false
		for offset in [-0.24, 0.24]:
			var foot: Vector3 = point + Vector3.BACK * offset
			if _intersects(parts, foot + Vector3.UP * 0.1, foot + Vector3.UP * 1.94):
				return false
		# No wall between the walkway and the passing train above the handrail.
		var eye := point + Vector3.UP * 1.58
		if (
			station != Route.ORIGIN
			and x >= 61
			and not _intersects(parts, eye, eye + Vector3.UP * 3.0)
		):
			return false
		if _intersects(parts, eye, eye + Vector3.FORWARD * side * 2.34):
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
	var portals := building.get_node("Platforms/Portals")
	var center := Vector3(60 * side, 0.9, z)
	var along := Vector3.RIGHT * 0.64
	var key := ("West" if side < 0 else "East") + ("1" if z == 0 else "2")
	var portal: Node3D = portals.get_node(key)
	var rim := portal.get_child(0) as MeshInstance3D
	var faces: PackedVector3Array = portal.transform * rim.transform * rim.mesh.get_faces()
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	# Probe the inside and outside of every facet, including the ring below rail level.
	for i in 40:
		var angle := TAU * (i + 0.5) / 40.0
		var radial := Vector3(0, sin(angle), cos(angle))
		var inside := center + radial * 2.84
		var outside := center + radial * 2.92
		if _blocked(faces, inside - along, inside + along):
			return false
		if not _blocked(faces, outside - along, outside + along):
			return false
		# Neither the station wall nor the lining may cut into the clear opening.
		if inside.y > 0.12:
			if _intersects(
				parts, building.to_global(inside - along), building.to_global(inside + along)
			):
				return false
	for height in [0.9, 3.1, 4.3, 5.2]:
		var p := Vector3(center.x, height, z)
		if _blocked(faces, p - along, p + along) != (height > 3.8):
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


static func platform_spans(station: Node3D, z: float) -> Array[Vector2]:
	# Check the rendered lip, including the narrower slabs at the stairs.
	var building := station.get_node("Building")
	var spans: Array[Vector2] = []
	for part in building.get_children() + building.get_node("Platforms").get_children():
		if not part is MeshInstance3D:
			continue
		var bounds: AABB = part.transform * part.get_aabb()
		if bounds.position.y > 0.001 or bounds.end.y < -0.001:
			continue
		var faces: PackedVector3Array = part.transform * part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			if maxf(absf(faces[i].y), maxf(absf(faces[i + 1].y), absf(faces[i + 2].y))) > 0.001:
				continue
			for j in 3:
				var a := faces[i + j]
				var b := faces[i + (j + 1) % 3]
				# Short edges belong to the end barriers.
				if absf(a.z - z) < 0.001 and absf(b.z - z) < 0.001 and absf(a.x - b.x) > 1:
					spans.append(Vector2(minf(a.x, b.x), maxf(a.x, b.x)))
	spans.sort()
	return spans


static func benches_fit(building: Node3D) -> bool:
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	var count := 0
	for seat: Node3D in building.get_tree().get_nodes_in_group("bench_seats"):
		if not building.is_ancestor_of(seat):
			continue
		var pair := seat.get_parent()
		var north := pair.get_node("North") as Marker3D
		var south := pair.get_node("South") as Marker3D
		if not north.is_in_group("bench_seats") or not south.is_in_group("bench_seats"):
			return false
		if north.basis.z.dot(south.basis.z) > -0.99 or seat.position.dot(seat.basis.z) >= 0:
			return false
		var eye := seat.global_position + Vector3.UP * 1.15
		if _intersects(parts, eye, eye - seat.global_basis.z * 0.97):
			return false
		count += 1
	return count > 0 and count % 2 == 0


static func enclosed(building: Node3D, island: bool) -> bool:
	var parts := building.find_children("*", "MeshInstance3D", true, false)
	if building.has_node("GalleryWall"):
		return false
	for x in range(-59, 60, 2):
		for y in [0.2, 1.6, 3.26]:
			var p := building.to_global(Vector3(x, y, 3.145 if island else 15))
			if not _intersects(parts, p + Vector3.FORWARD, p + Vector3.BACK):
				return false
	return true


static func supports_fit(platforms: Node3D, index: int) -> bool:
	var pattern := {0: "Truss*", 1: "Vault*", 4: "Rib*"}
	var heights := {0: Vector2(3.67, 4.742), 1: Vector2(4.79, 7), 4: Vector2(3.45, 7.045)}
	var supports := platforms.find_children(pattern[index], "Node3D", false, false)
	if supports.size() != 15:
		return false
	for support: Node3D in supports:
		var mesh: MeshInstance3D = support if support is MeshInstance3D else support.get_child(0)
		var bounds := mesh.transform * mesh.get_aabb()
		var ends := Vector2(bounds.position.y, bounds.end.y)
		if ends.distance_to(heights[index]) > 0.001:
			return false
	if index == 0:
		var parts := platforms.find_children("*", "MeshInstance3D", true, false)
		for x in range(-56, 57, 8):
			var axis := platforms.to_global(Vector3(x, 2, -9.2))
			if not _intersects(parts, axis, axis + Vector3.BACK):
				return false
			for side in [-1, 1]:
				var clear: Vector3 = axis + Vector3.BACK * 3 * side
				if _intersects(parts, clear + Vector3.UP, clear + Vector3.DOWN):
					return false
	return true


static func textured(machine: Node3D) -> bool:
	for part: MeshInstance3D in machine.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var mat := part.get_active_material(i)
			# Water, projections, the conveyor and instruments have custom shaders.
			if mat is ShaderMaterial:
				continue
			if not mat is StandardMaterial3D:
				return false
			if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or mat.transparency:
				continue
			var flags: int = part.mesh.surface_get_format(i)
			if not (flags & Mesh.ARRAY_FORMAT_TEX_UV and flags & Mesh.ARRAY_FORMAT_TANGENT):
				return false
			if not (mat.albedo_texture and mat.normal_enabled and mat.normal_texture):
				return false
			if not mat.roughness_texture:
				return false
	return true


static func chamber_fits(chamber: Node3D) -> bool:
	var parts := chamber.find_children("*", "MeshInstance3D", true, false)
	for end in [-10, 10]:
		for side in [-1, 1]:
			# Outside the circular lining but below the lintel.
			var corner := chamber.to_global(Vector3(end, 3.12, side * 2.34))
			if not _intersects(parts, corner + Vector3.LEFT, corner + Vector3.RIGHT):
				return false
			var clearance := chamber.to_global(Vector3(end, 2.7, side * 1.6))
			if _intersects(parts, clearance + Vector3.LEFT, clearance + Vector3.RIGHT):
				return false
	return true


static func bore_fits(wall: Mesh) -> bool:
	var faces := wall.get_faces()
	for i in range(0, faces.size(), 3):
		for j in 3:
			var a := faces[i + j].slide(Vector3.UP)
			var b := faces[i + (j + 1) % 3].slide(Vector3.UP)
			if Geometry3D.get_closest_point_to_segment(Vector3.ZERO, a, b).length() < 3:
				return false
	return not faces.is_empty()
