extends Node3D
## Both belts share the same pitch and speed. Only one pitch moves before the
## repeating treads pass behind the comb plates and the mesh wraps around.

const PITCH := 0.36
const SPEED := 0.9
const LANE := 0.79
const WALK_OFF := 1.52

var phase := 0.0

@onready var end: Vector3 = $Landing.position
@onready var slope := end.normalized()
@onready var period := PITCH / -slope.z


func _physics_process(dt: float) -> void:
	phase = fposmod(phase + SPEED * dt, period)
	$Up.position = Vector3.RIGHT * LANE + slope * phase
	$Down.position = Vector3.LEFT * LANE + slope * (period - phase)


func boarding(walker: Node3D, previous: Vector3, upstairs: bool) -> int:
	var point := to_local(walker.position)
	if absf(point.x) > 1.39:
		return 0
	var direction := -1 if upstairs else 1
	var entry := end.z if upstairs else 0.0
	if direction * (point.z - entry) >= 0 or direction * (to_local(previous).z - entry) < 0:
		return 0
	if direction * point.x < 0:
		# The other belt is coming towards us.
		point.z = entry
		walker.position = to_global(point)
		return 0
	return direction


func carry(walker: Node3D, direction: int, dt: float, pace: float) -> bool:
	var point := to_local(walker.position)
	var step := (SPEED + pace) * dt * direction
	point.x = move_toward(point.x, LANE * direction, dt * 1.2)
	point.z += slope.z * step
	point.y = end.y * clampf(point.z / end.z, 0.0, 1.0)
	walker.position = to_global(point)
	return point.z <= end.z - WALK_OFF if direction > 0 else point.z >= WALK_OFF
