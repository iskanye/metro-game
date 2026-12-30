extends Node3D
## Through car. Only the doors on the landing side can open.

const DROP := 8.4
const SLIDE := 0.55
const TRAVEL := 4.0
const CYCLE := TRAVEL + SLIDE * 2.0

var downstairs := false
var travelling := false
var elapsed := 0.0

@onready var cab: Node3D = $Cab


func start(walker: Node3D) -> bool:
	var point := cab.to_local(walker.position)
	if absf(point.x) > 0.61 or absf(point.z) > 0.78 or absf(point.y) > 0.1:
		return false
	if not travelling:
		travelling = true
		elapsed = 0.0
		$Cab/Motor.play()
	return true


func follow(walker: Node3D) -> bool:
	var point := to_local(walker.position)
	if absf(point.x) > 1.1 or point.z > 0.0 or point.z < -5.56:
		return false
	# Keep the closed pair solid even while walking backwards.
	var stop := cab.position.z + (0.76 if downstairs else -0.76)
	point.z = minf(point.z, stop) if downstairs else maxf(point.z, stop)
	point.y = cab.position.y
	walker.position = to_global(point)
	return true


func carry(walker: Node3D, dt: float) -> void:
	elapsed = minf(elapsed + dt, CYCLE)
	var phase := CYCLE - elapsed if downstairs else elapsed
	var front := lerpf(1.01, 0.33, smoothstep(0.0, SLIDE, phase))
	var back := lerpf(0.33, 1.01, smoothstep(CYCLE - SLIDE, CYCLE, phase))
	$Cab/FrontLeft.position.x = -front
	$Cab/FrontRight.position.x = front
	$Cab/BackLeft.position.x = -back
	$Cab/BackRight.position.x = back
	var travel := smoothstep(SLIDE, SLIDE + TRAVEL, phase)
	cab.position.y = -DROP * travel
	$Cab/Indicator.position.x = lerpf(-0.172, 0.172, travel)
	walker.position.y = cab.global_position.y
	if elapsed >= CYCLE:
		$Cab/Motor.stop()
		travelling = false
		downstairs = not downstairs
