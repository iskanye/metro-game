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


static func portal_fits(portals: MeshInstance3D, z: float, side: int) -> bool:
	var faces: PackedVector3Array = portals.transform * portals.mesh.get_faces()
	for height in [0.9, 3.1, 4.3, 5.2]:
		var start := Vector3(58 * side, height, z)
		var end := Vector3(62 * side, height, z)
		var blocked := false
		for i in range(0, faces.size(), 3):
			var hit = Geometry3D.segment_intersects_triangle(
				start, end, faces[i], faces[i + 1], faces[i + 2]
			)
			if hit != null:
				blocked = true
				break
		# The bore is open for the train and sealed above the crown.
		if blocked != (height > 3.92):
			return false
	return true
