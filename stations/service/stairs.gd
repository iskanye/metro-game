extends Node3D
## Profile of the model along -Z. A side exit stays level beyond the last turn.

@export var landings: PackedVector2Array
@export var corner := INF


func follow(walker: Node3D) -> bool:
	var point := to_local(walker.position)
	if absf(point.x) > 20.0 or point.z > 0.0:
		return false
	var height := landings[-1].y
	if point.x < corner:
		for i in range(1, landings.size()):
			var top := landings[i]
			if -point.z <= top.x:
				var base := landings[i - 1]
				height = remap(maxf(-point.z, base.x), base.x, top.x, base.y, top.y)
				break
	walker.position.y = global_position.y + height
	return true
