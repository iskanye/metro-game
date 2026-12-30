extends CharacterBody3D

signal interact
signal pause_requested
signal gamepad_changed(active: bool)

const Route := preload("res://rail/line.gd")
const Train := preload("res://rail/schedule.gd")
const Touch := preload("res://player/touch.gd")
const Gamepad := preload("res://player/gamepad.gd")
const Escalator := preload("res://stations/escalator.gd")
const ServiceSteps := preload("res://stations/service/stairs.gd")
const Hoist := preload("res://stations/service/hoist.gd")
const PLATFORM_MASK := 1
const TRACK_MASK := 2
const STAIR_MASK := 4
const UPPER_MASK := 8
const PACE := 2.12
const FAST_PACE := 4.8

var station := Route.ORIGIN
var seated := false
var space_held := false
var sway_time := 0.0
var stride := 0.0
var foot := 0.0
var riding: Train
var track := -1
var stair := 0.0
var escalator: Escalator
var lift_direction := 0
var stand_position := Vector3.ZERO

@onready var eyes: Camera3D = $Eyes
@onready var touch: Touch = $Touch
@onready var gamepad: Gamepad = $Gamepad
@onready var seats := (
	get_tree().get_nodes_in_group("bench_seats") + get_tree().get_nodes_in_group("cinema_seats")
)
@onready var drives := get_tree().get_nodes_in_group("escalators")
@onready var stairways := get_tree().get_nodes_in_group("service_stairs")
@onready var hoist: Hoist = get_tree().get_first_node_in_group("service_lifts")
@onready var flights := get_tree().get_nodes_in_group("upper_stairs")


func _ready() -> void:
	# Connections from nested scene children to the world are lost on export.
	touch.pause_requested.connect(pause_requested.emit)
	gamepad.pause_requested.connect(pause_requested.emit)
	gamepad.active_changed.connect(gamepad_changed.emit)


func _notification(what: int) -> void:
	if (
		what
		in [
			NOTIFICATION_PAUSED,
			NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED,
		]
	):
		space_held = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * 0.0024)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			space_held = event.pressed
		if not event.pressed:
			return
		match event.physical_keycode:
			KEY_F:
				sit()
			KEY_L:
				toggle_torch()
			KEY_E:
				use()


func look(delta: Vector2) -> void:
	delta *= eyes.fov / 73.0
	rotate_y(-delta.x)
	eyes.rotation.x = clampf(eyes.rotation.x - delta.y, -1.47, 1.47)


func toggle_torch() -> void:
	$Eyes/Torch.visible = not $Eyes/Torch.visible


func use() -> void:
	if not riding and track < 0 and hoist.start(self):
		return
	interact.emit()


func sit() -> void:
	if seated:
		position = (
			riding.carriage_at(position).to_global(stand_position) if riding else stand_position
		)
		seated = false
		return
	if collision_mask != PLATFORM_MASK:
		return
	var spot := position
	var yaw := rotation.y
	if riding:
		var car := riding.carriage_at(spot)
		var local := car.to_local(spot)
		var seat_offset := absf(wrapf(local.x, -10.0, 10.0))
		if seat_offset < 1.2 or absf(seat_offset - 6) < 1.2 or seat_offset > 9.45:
			return
		stand_position = local
		var side := 1 if local.z >= 0 else -1
		local.z = side * 0.98
		spot = car.to_global(local)
		yaw = car.global_rotation.y + (0.0 if side > 0 else PI)
	else:
		var best := 1.8
		for seat: Node3D in seats:
			var dist: float = seat.global_position.distance_to(position)
			if dist < best:
				best = dist
				spot = seat.global_position
				yaw = seat.global_rotation.y
		if best == 1.8:
			return
		stand_position = position
	position = spot
	rotation.y = yaw
	eyes.rotation.x = 0
	seated = true


func local_x() -> float:
	return position.x - Route.station_x(station)


func local_z() -> float:
	return position.z - Route.STOPS[station].z


func place_on_platform(line: int, x: float) -> void:
	seated = false
	riding = null
	track = -1
	collision_mask = PLATFORM_MASK
	var sign_z := Route.platform_side(station, line)
	var center := Route.station_x(station)
	x = clampf(x, center - 58.0, center + 58.0)
	position = Route.point(line, x) + Vector3.BACK * sign_z * 2.85


func walk_tracks(train: Train) -> void:
	var x := clampf(position.x, -5158.0, 5158.0)
	var station_distance := absf(local_x())
	var center := Route.point(track, x)
	# At a fixed X the walkway spans a wider Z interval on a diagonal.
	var width := Vector2(1.0, Route.along(track, x).z).length()
	var z := (position.z - center.z) / width
	var sign_z := Route.platform_side(station, track)
	var in_station := station_distance <= 60.5
	var branch := Route.has_spur(track, x)
	# A passing train automatically guides a walker to the recessed walkway.
	var separation: float = absf(x - train.position.x)
	var margin := 20.0 if train.service else 33.2
	var approaching: bool = (x - train.position.x) * train.direction >= 0
	var clearance := margin + (16.0 if approaching else 0.0)
	# At rail level the cantilever occupies one shoulder of the approach.
	var beside_deck := (
		track == 0 and local_x() * Route.workshop_end(station) > 60.5 and station_distance < 80.0
	)
	if beside_deck:
		z = minf(z * sign_z, 1.34) * sign_z
	if in_station:
		if separation < clearance:
			place_on_platform(track, x)
			return
		if station_distance < 59.0 and z * sign_z >= 1.54:
			collision_mask = PLATFORM_MASK
			track = -1
			position = center + Vector3.BACK * sign_z * 2.07
			return
		z = clampf(z * sign_z, -1.269, 1.54 if station_distance < 59.0 else 1.269) * sign_z
	elif separation < clearance and absf(z) < 1.96:
		var refuge: float = -sign_z if beside_deck else signf(z)
		if refuge == 0:
			refuge = -1 if track == 0 else 1
		z = move_toward(z, refuge * 1.97, 0.28)
		if separation < margin + 1.1:
			z = refuge * 1.97
	if not in_station:
		if not branch or track == 0:
			z = maxf(z, -1.968)
		if not branch or track == 1:
			z = minf(z, 1.968)
	position = center + Vector3(0, -1.08, z * width)


func walk_upstairs(previous: Vector3) -> bool:
	# Each flight starts at platform level and rises along its local -Z axis.
	# Walkers directly beneath the concourse stay on the platform layer.
	var upstairs := collision_mask == UPPER_MASK
	for drive: Escalator in drives:
		lift_direction = drive.boarding(self, previous, upstairs)
		if lift_direction != 0:
			escalator = drive
			collision_mask = UPPER_MASK
			return true
	for flight: Node3D in flights:
		var point := flight.to_local(position)
		if absf(point.x) > 1.27:
			continue
		var top: Vector3 = flight.get_node("Landing").position
		var before := flight.to_local(previous)
		if not upstairs and (before.z < 0.0 or point.z >= 0.0):
			continue
		if point.z < top.z and before.z <= top.z:
			continue
		if point.z > 0.0 and before.z > 0.0:
			continue
		collision_mask = UPPER_MASK if point.z < 0.0 else PLATFORM_MASK
		position.y = flight.global_position.y + top.y * clampf(point.z / top.z, 0.0, 1.0)
		return true
	return upstairs


func walk_underpass(previous: Vector3) -> bool:
	if station != Route.ORIGIN:
		return false
	var x := local_x()
	var z := local_z()
	var origin: Vector3 = Route.STOPS[station]
	var previous_z := previous.z - origin.z
	var far_landing := -14.76
	if stair == 0.0:
		if absf(absf(x) - 36.0) >= 1.049 or z <= far_landing or z >= 12.05:
			return false
		if previous_z < 12.05 and previous_z > far_landing:
			return false
		stair = signf(x) * 36.0
		collision_mask = STAIR_MASK
	# Both flights meet the west concourse on the flat part of the crossing.
	if stair < 0 and ((z >= -8.16 and z <= 5.45) or x < -37.32):
		position.x = origin.x + minf(x, stair + 1.026)
		position.y = origin.y - 4.3
		return true
	position.x = origin.x + clampf(x, stair - 1.026, stair + 1.026)
	position.y = origin.y - 4.3 * clampf(minf(12.05 - z, z - far_landing) / 6.6, 0.0, 1.0)
	if z > 12.05 or z < far_landing:
		stair = 0.0
		collision_mask = PLATFORM_MASK
	return true


func walk_service() -> bool:
	if local_x() * Route.workshop_end(station) <= 60.0:
		return false
	if hoist.follow(self):
		return true
	for steps: ServiceSteps in stairways:
		if steps.follow(self):
			return true
	return false


func walk_platform(previous: Vector3, trains: Array[Train]) -> void:
	if walk_underpass(previous) or walk_upstairs(previous) or walk_service():
		return
	var x := local_x()
	for lane in 2:
		var car := trains[lane]
		var center := Route.point(lane, position.x).z
		var d := position.z - center
		var side := Route.platform_side(station, lane)
		if (
			absf(x) < 59.0
			and d * side <= 1.81
			and d * side > 0
			and absf(car.position.x - position.x) > 51
		):
			track = lane
			collision_mask = TRACK_MASK
			position.z = center + side * 1.28
			walk_tracks(car)
			return
		if absf(d) > 1.81:
			continue
		var dx: float = position.x - car.position.x
		var door := absf(wrapf(dx, -10, 10))
		if (
			car.boarding
			and not car.terminal
			and absf(dx) < 27
			and (door < 0.56 or absf(door - 6) < 0.56)
			and d * car.side >= 0
		):
			if absf(d) < 1.415:
				riding = car
			return
		position.z = center + signf(previous.z - center) * 1.811


func on_moving_train() -> bool:
	return riding != null and riding.speed > 0.001


func fast_forward() -> bool:
	return space_held or gamepad.fast_forward or touch.fast_forward_index >= 0


func advance(dt: float, trains: Array[Train]) -> void:
	var zoom := touch.zoom or gamepad.zoom() or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	eyes.fov = move_toward(eyes.fov, 32.0 if zoom else 73.0, 179.0 * dt)
	var turn := gamepad.turn()
	if turn != Vector2.ZERO:
		look(turn * dt)
	eyes.position.y = lerpf(eyes.position.y, 1.15 if seated else 1.61, minf(dt * 8, 1))
	if not seated:
		walk(trains, dt)
	sway_time += dt
	eyes.rotation.z = 0.0028 * sin(sway_time * 3.0) * riding.speed if on_moving_train() else 0.0


func walk_input() -> Vector2:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	if keys != Vector2.ZERO:
		return keys.normalized() * (FAST_PACE if Input.is_physical_key_pressed(KEY_SHIFT) else PACE)
	if touch.movement != Vector2.ZERO:
		return touch.movement * FAST_PACE
	return gamepad.movement() * (FAST_PACE if gamepad.fast() else PACE)


func walk(trains: Array[Train], dt: float) -> void:
	if hoist.travelling:
		velocity = Vector3.ZERO
		hoist.carry(self, dt)
		return
	var movement := walk_input()
	var previous := position
	velocity = basis * Vector3(movement.x, 0, movement.y)
	if escalator:
		var along := -escalator.global_basis.z * lift_direction
		var pace := maxf(velocity.dot(along), 0.0)
		if escalator.carry(self, lift_direction, dt, pace):
			collision_mask = UPPER_MASK if lift_direction > 0 else PLATFORM_MASK
			escalator = null
		if pace == 0:
			return
	else:
		move_and_slide()
	if riding:
		var car := riding.carriage_at(position)
		var offset := car.to_local(position)
		if riding.boarding and offset.z * riding.side > 1.424:
			riding = null
		elif offset.y != 0.0:
			# A horizontal walking step must end on the sloping carriage floor.
			offset.y = 0.0
			position = car.to_global(offset)
	elif track >= 0:
		walk_tracks(trains[track])
	elif escalator == null:
		walk_platform(previous, trains)
	var dist := minf(0.081, position.distance_to(previous))
	stride += dist * 4.35
	foot -= dist
	if dist > 0.001:
		eyes.position.y += sin(stride * 2) * 0.004
		if foot < 0:
			$Step.pitch_scale = randf_range(0.85, 1.11) * (0.74 if track >= 0 else 1.0)
			$Step.volume_db = -17 if riding else -13
			$Step.play()
			foot = 0.76


func follow_train(car: Train, coach: Node3D, before: Transform3D, was_open: bool) -> void:
	if riding == car:
		var passenger := before.affine_inverse() * position
		if was_open and not car.boarding:
			if car.terminal:
				var door_x := clampf(snappedf(passenger.x, 6.0), -6.0, 6.0)
				place_on_platform(car.line, coach.global_position.x + door_x)
				return
			passenger.z = clampf(passenger.z, -1.045, 1.045)
		position = coach.to_global(passenger)
		rotate_y(coach.global_rotation.y - before.basis.get_euler().y)
	elif was_open and not car.boarding and collision_mask == PLATFORM_MASK:
		var dz: float = position.z - car.position.z
		if dz * car.side >= 0.0 and absf(dz) < 1.815 and absf(position.x - car.position.x) < 32:
			position.z = car.position.z + car.side * 1.86
