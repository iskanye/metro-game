extends Node3D

const NAMES = ["Заводская", "Малахитовая", "Заречье", "Бассейн", "Площадь Мира"]
const SPACING := 2520.0
const SPURS := [-4830.0, -2730.0, -2210.0, -310.0, 310.0, 2310.0, 2830.0, 4830.0]
const WEST_SPURS := [-4730.0, -2210.0, 2210.0, 4730.0]

var station := 2
var clock := 0.0
var seated := false
var stride := 0.0
var foot := 0.0
var seats: Array[Node] = []
var last_visible := INF
var exhibits: Array[Node]
var riding: Node
var track := -1
var stair := 0.0
var stand_position := Vector3.ZERO
var update_timer := 0.0

@onready var walker: CharacterBody3D = $Walker
@onready var eyes: Camera3D = $Walker/Eyes
@onready var platforms: Array[AudioStreamPlayer] = [
	$Platform0, $Platform1, $Platform2, $Platform3, $Platform4
]
@onready var trains: Array[Node] = [$East, $West]
@onready var album = $Tour


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	exhibits = get_tree().get_nodes_in_group("exhibits")
	seats = $Line.find_children("Seat", "Marker3D", true, false)
	for sound in platforms:
		sound.stream.loop = true
	$Coach.stream.loop = true
	$Arrival.volume_db = -14
	$Air.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$Air.stream.loop_end = int($Air.stream.get_length() * $Air.stream.mix_rate)
	$Air.volume_db = -26
	$Air.play()
	update_view()
	for train in trains:
		train.tick(clock, station, walker.position.x)
		train.update_boards(clock, station)


func update_view() -> void:
	var here := walker.position.x
	if absf(here - last_visible) > 15.0:
		last_visible = here
		for section in $Line.get_children():
			section.visible = absf(here - section.position.x) < 310


func arrival() -> void:
	if not $Arrival.playing:
		$Arrival.play(4.0)


func service_warning() -> void:
	if not $Voice.playing:
		$Voice.play()


func announce(i: int) -> void:
	$Voice.stop()
	get_node("Next%d" % i).play()


func nearby_exhibit() -> Node:
	var badge_index := station * 3 + 2
	if seated or riding or track >= 0 or not album.has_pin(badge_index):
		return null
	var point: Vector3 = album.badges[badge_index].global_position
	var offset := point - eyes.global_position
	if offset.length_squared() > 7.84 or offset.z <= 0.0:
		return null
	if offset.length_squared() > 0.61 and -eyes.global_basis.z.dot(offset.normalized()) < 0.45:
		return null
	for item in exhibits:
		if item.global_position.distance_squared_to(point) < 4.0:
			return item
	return null


func sit() -> void:
	if seated:
		walker.position = riding.to_global(stand_position) if riding else stand_position
		seated = false
		return
	if track >= 0 or stair != 0:
		return
	var spot := walker.position
	var yaw := walker.rotation.y
	if riding:
		var local: Vector3 = riding.to_local(spot)
		var seat_offset := absf(wrapf(local.x, -10.0, 10.0))
		if seat_offset < 1.2 or absf(seat_offset - 6) < 1.2 or seat_offset > 9.45:
			return
		stand_position = local
		var side := 1 if local.z >= 0 else -1
		local.z = side * 0.98
		spot = riding.to_global(local)
		yaw = riding.rotation.y + (0.0 if side > 0 else PI)
	else:
		var best := 1.8
		for seat in seats:
			var dist: float = seat.global_position.distance_to(walker.position)
			if dist < best:
				best = dist
				spot = seat.global_position
				yaw = seat.global_rotation.y
		if best == 1.8:
			return
		stand_position = walker.position
	walker.position = spot
	walker.rotation.y = yaw
	eyes.rotation.x = 0
	seated = true


func pause_game(value: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = value


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			pause_game(not get_tree().paused)
			return
		if get_tree().paused and event.physical_keycode == KEY_Q:
			get_tree().quit()
			return
		if event.physical_keycode == KEY_F11:
			var windowed := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
			var mode := (
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if windowed
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
			DisplayServer.window_set_mode(mode)
	if get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := 0.0024 * eyes.fov / 73.0
		walker.rotate_y(-event.relative.x * sensitivity)
		eyes.rotation.x = clampf(eyes.rotation.x - event.relative.y * sensitivity, -1.47, 1.47)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F:
				sit()
			KEY_L:
				$Walker/Eyes/Torch.visible = not $Walker/Eyes/Torch.visible
			KEY_E:
				if not album.collect():
					var item := nearby_exhibit()
					if item:
						item.activate()


func island() -> bool:
	return station in [0, 1, 4]


func local_x() -> float:
	return walker.position.x - (station - 2) * SPACING


func place_on_platform(line: int, x: float, z: float) -> void:
	seated = false
	riding = null
	track = -1
	walker.collision_mask = 1
	var sign_z := 1 if line == 0 or island() else -1
	if line == 0 and island() and z < 0.0:
		sign_z = -1
	var center := (station - 2) * SPACING
	x = clampf(x, center - 58.0, center + 58.0)
	walker.position = Vector3(x, 0, trains[line].track_z(x) + sign_z * 2.85)


func walk_tracks() -> void:
	var train = trains[track]
	var x := clampf(walker.position.x, -5158.0, 5158.0)
	var station_distance := absf(local_x())
	var z0: float = train.track_z(x)
	var z := walker.position.z - z0
	var ramp := absf(station_distance - 42.0) < 1.05
	var sign_z := 1.0 if track == 0 or island() else -1.0
	var in_station := station_distance <= 60.5
	var branch := false
	var spurs := SPURS if track == 0 else WEST_SPURS
	for spur in spurs:
		if absf(x - spur) <= 48:
			branch = true
			break
	# A passing train automatically guides a walker to the recessed walkway.
	var separation: float = absf(x - train.position.x)
	var margin := 20.0 if train.service else 33.2
	var approaching: bool = (x - train.position.x) * train.direction >= 0
	var clearance := margin + (16.0 if approaching else 0.0)
	var refuge := -1.0 if track == 0 else 1.0
	if in_station:
		if separation < clearance:
			place_on_platform(track, x, z if not island() or track == 1 else 1.0)
			return
		var floor_limit := 1.269
		if ramp and z * sign_z >= 1.57:
			walker.collision_mask = 1
			track = -1
			walker.position = Vector3(x, 0, z0 + sign_z * 2.07)
			return
		if sign_z > 0:
			z = clampf(z, -floor_limit, 1.58 if ramp else floor_limit)
		else:
			z = clampf(z, -1.58 if ramp else -floor_limit, floor_limit)
	elif separation < clearance and absf(z) < 1.96:
		if z * refuge < 0:
			refuge = -refuge
		z = move_toward(z, refuge * 1.97, 0.28)
		if separation < margin + 1.1:
			z = refuge * 1.97
	if not in_station:
		if not branch or track == 0:
			z = maxf(z, -1.968)
		if not branch or track == 1:
			z = minf(z, 1.968)
	var height := -1.08 + (1.08 * clampf((z * sign_z - 0.1) / 1.44, 0, 1) if ramp else 0.0)
	walker.position = Vector3(x, height, z + z0)


func walk_platform(previous: Vector3) -> void:
	var x := local_x()
	var z := walker.position.z
	var far_landing := -10.30 if island() else -14.76
	if stair != 0.0:
		walker.position.x = clampf(walker.position.x, stair - 1.026, stair + 1.026)
		walker.position.y = -4.3 * clampf(minf(12.05 - z, z - far_landing) / 6.6, 0.0, 1.0)
		if z > 12.05 or z < far_landing:
			stair = 0
			walker.collision_mask = 1
		return
	if (
		absf(absf(x) - 36.0) < 1.049
		and z > far_landing
		and z < 12.05
		and (previous.z >= 12.05 or previous.z <= far_landing)
	):
		stair = (station - 2) * SPACING + signf(x) * 36.0
		walker.collision_mask = 4
		return
	for lane in 2:
		var car = trains[lane]
		var center: float = car.track_z(walker.position.x)
		var d := z - center
		var ramp_side := 1 if lane == 0 or island() else -1
		if (
			absf(absf(x) - 42.0) < 1.02
			and d * ramp_side <= 1.95
			and d * ramp_side > 0
			and absf(car.position.x - walker.position.x) > 51
		):
			track = lane
			walker.collision_mask = 2
			walker.position.z = center + ramp_side * 1.52
			return
		if absf(d) > 1.81:
			continue
		var dx: float = walker.position.x - car.position.x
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
		walker.position.z = center + signf(previous.z - center) * 1.811


func move_player(dt: float) -> void:
	var zoom := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	eyes.fov = move_toward(eyes.fov, 32.0 if zoom else 73.0, 179.0 * dt)
	eyes.position.y = lerpf(eyes.position.y, 1.15 if seated else 1.61, minf(dt * 8, 1))
	if seated:
		return
	var axes := Vector3(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		0,
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	var pace := 4.8 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.12
	var previous := walker.position
	walker.velocity = walker.basis * axes.normalized() * pace
	walker.move_and_slide()
	if riding:
		var offset: Vector3 = riding.to_local(walker.position)
		if riding.boarding and offset.z * riding.side > 1.424:
			riding = null
	elif track >= 0:
		walk_tracks()
	else:
		walk_platform(previous)
	var dist := minf(0.081, walker.position.distance_to(previous))
	stride += dist * 4.35
	foot -= dist
	if dist > 0.001:
		eyes.position.y += sin(stride * 2) * 0.004
		if foot < 0:
			$Step.pitch_scale = randf_range(0.85, 1.11) * (0.74 if track >= 0 else 1.0)
			$Step.volume_db = -17 if riding else -13
			$Step.play()
			foot = 0.76


func run_line(dt: float) -> void:
	clock += dt
	station = clampi(roundi(walker.position.x / SPACING) + 2, 0, 4)
	update_timer -= dt
	for car in trains:
		var before: Transform3D = car.global_transform
		var was_open: bool = car.boarding
		car.tick(clock, station, walker.position.x)
		if update_timer <= 0:
			car.update_boards(clock, station)
		if riding == car:
			var passenger := before.affine_inverse() * walker.position
			if was_open and not car.boarding:
				if car.terminal:
					place_on_platform(
						car.line, car.position.x + roundf(passenger.x / 6.0) * 6.0, car.side
					)
					continue
				passenger.z = clampf(passenger.z, -1.045, 1.045)
			walker.position = car.to_global(passenger)
			walker.rotate_y(car.rotation.y - before.basis.get_euler().y)
		elif was_open and not car.boarding and track < 0 and stair == 0.0:
			var dz: float = walker.position.z - car.position.z
			if (
				dz * car.side >= 0.0
				and absf(dz) < 1.815
				and absf(walker.position.x - car.position.x) < 32
			):
				walker.position.z = car.position.z + car.side * 1.86
	if update_timer <= 0:
		update_timer = 0.24
	update_view()


func ambience(dt: float) -> void:
	$Air.volume_db = -30 if riding else (-21 if track >= 0 else -24)
	$Air.pitch_scale = [0.83, 0.94, 1.12, 1.04, 0.88][station]
	var moving: bool = riding != null and riding.speed > 0.001
	if moving:
		if not $Coach.playing:
			$Coach.play(fmod(47.0 * station, $Coach.stream.get_length()))
		$Coach.volume_linear = 0.64 * riding.speed
		eyes.rotation.z = 0.0028 * sin(clock * 3.0) * riding.speed
	else:
		eyes.rotation.z = 0
		if $Coach.playing:
			$Coach.stop()
	for i in platforms.size():
		var sound := platforms[i]
		var level := 0.0
		if i == station and absf(local_x()) < 100 and not moving:
			if not sound.playing:
				sound.play()
			level = 0.19 if riding else 0.42
			if i == 2:
				level *= 0.56
			if walker.position.z > 15.0 or stair != 0:
				level *= 0.58
			if absf(local_x()) > 60:
				level *= 0.45
		if sound.playing:
			sound.volume_linear = move_toward(sound.volume_linear, level, dt * 0.24)
			if level == 0.0 and sound.volume_linear < 0.001:
				sound.stop()


func _physics_process(dt: float) -> void:
	if get_tree().paused:
		return
	run_line(dt)
	move_player(dt)
	ambience(dt)
