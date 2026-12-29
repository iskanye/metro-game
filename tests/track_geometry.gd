extends RefCounted

const Route := preload("res://rail/line.gd")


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
