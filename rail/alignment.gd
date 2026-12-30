@tool
extends Node3D
## Fit the placed 100 m sections when a stretch opens in the editor or game.

const Route := preload("res://rail/line.gd")


func _ready() -> void:
	for lane in 2:
		var track := $East if lane == 0 else $West
		for section: Node3D in track.get_children():
			var x := section.position.x
			# Spur rooms are level, with the east entrances facing the opposite way.
			if not section.has_node("Trim"):
				section.position = Route.point(lane, x)
				continue
			section.transform = span(lane, x, 50.0)
			var local := section.transform.affine_inverse()
			var trim := section.get_node("Trim")
			for segment: Node3D in section.get_node("Track").get_children():
				var at := x + segment.position.x
				var piece := span(lane, at, 10.0)
				# Keep the gauge perpendicular to the track, including on diagonals.
				var slope := piece.basis.x.z
				piece.basis.z *= Vector2(1.0, slope).length()
				segment.transform = local * piece
				var sleepers: Node3D = segment.get_node("Sleepers")
				sleepers.basis.z = piece.basis.inverse() * Vector3(-slope, 0, 1).normalized()
				var bay: Node3D = trim.get_child(segment.get_index())
				if section.is_in_group("viaduct"):
					# Both tracks use the same railing scene. Share one drain between them.
					var drain: Node3D = bay.get_node("Drain")
					drain.visible = lane == 0
					if lane == 0:
						var west := span(1, at, 10.0)
						var middle := piece
						middle.origin = piece.origin.lerp(west.origin, 0.5)
						middle.basis.x = piece.basis.x.lerp(west.basis.x, 0.5)
						drain.transform = piece.affine_inverse() * middle
					else:
						piece.basis.z *= -1.0
				bay.transform = local * piece
	if has_node("Portals"):
		for portal: Node3D in $Portals.get_children():
			var x := portal.position.x
			var east := Route.point(0, x)
			var west := Route.point(1, x)
			var facing := signf(portal.basis.x.x)
			var across := (east - west) / Route.TRACK_SPACING
			portal.basis = Basis(Route.along(0, x) * facing, Vector3.UP, across * facing)
			portal.position = (east + west) * 0.5


# Adjacent pieces share a vertical end face, even on a curve or a grade.
func span(lane: int, x: float, half_width: float) -> Transform3D:
	var a := Route.point(lane, x - half_width)
	var b := Route.point(lane, x + half_width)
	var along := (b - a) / (2.0 * half_width)
	return Transform3D(Basis(along, Vector3.UP, Vector3.BACK), (a + b) * 0.5)
