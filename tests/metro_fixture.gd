extends SceneTree
## Runs against the real main scene at 60 physics ticks per second.

const Route := preload("res://rail/line.gd")
const Walker := preload("res://player/walker.gd")
const Geometry := preload("res://tests/track_geometry.gd")
const STATIONS := 5
const ISLANDS := [0, 1, 4]
const SPACING := 2520.0
const STATION_CYCLE := 178.0
const TEST_HZ := 60
const PAD := 5

var game: Node
var player: Walker
var album: Node
var checks := 0
var failures := 0
var save_path := "user://test_metro_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		if failures <= 20:
			printerr("FAIL %s at %s, time %.2f" % [label, player.position, game.clock])


func _load_world() -> void:
	var main: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = main.instantiate()
	player = game.get_node("Walker")
	for stretch in game.get_node("Line/Stretches").get_children():
		_check(stretch is Marker3D, "editor keeps distant track sections unloaded")
	album = game.get_node("Tour")
	album.save_path = save_path
	root.add_child(game)
	current_scene = game
	await _frames(5)


func _unload_world() -> void:
	for node in game.find_children("*", "", true, false):
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
			node.stop()
	game.queue_free()
	await _frames(5)
	# Allow the dummy audio driver to release its last buffer.
	OS.delay_msec(270)
	await _frames(14)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = PAD
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = PAD
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press(button: JoyButton) -> void:
	_button(button, true)
	_button(button, false)


func _touch(index: int, point: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point * root.get_visible_rect().size
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point * root.get_visible_rect().size
	root.push_input(event, true)


func _touch_tap(point: Vector2) -> void:
	_touch(0, point, true)
	_touch(0, point, false)


func _walk(code: Key, frames: int) -> void:
	_key(code, true)
	await _frames(frames)
	_key(code, false)
	await _frames(2)


func _place(x: float, z: float, time := 0.0, track := -1) -> void:
	player.riding = null
	player.seated = false
	player.stair = 0.0
	player.escalator = null
	player.track = track
	game.clock = time
	game.update_timer = 0.0
	player.collision_mask = 2 if track >= 0 else 1
	player.rotation = Vector3.ZERO
	player.position = Route.point(0, x) + Vector3(0, -1.08 if track >= 0 else 0.0, z)
	await _frames(4)


func _test_lenses(machine) -> void:
	var colors := [Vector3(1, 0.044, 0.012), Vector3(1, 0.62, 0.016), Vector3(0.038, 1, 0.281)]
	machine.set_running(true)
	for phase in 3:
		machine._process(0.1 if phase == 0 else 1.5)
		for i in 9:
			var aspect := machine.get_node("Aspect%d" % i) as OmniLight3D
			var lens := aspect.get_node("Lens/SignalLens") as MeshInstance3D
			var tint: Vector3 = lens.get_instance_shader_parameter(&"tint")
			var lit := (i / 3 + i % 3) % 3 == phase
			_check(aspect.visible == lit and lens.visible, "lens follows the active lamp")
			_check(tint.is_equal_approx(colors[i % 3]), "red, amber, green from top to bottom")
	machine.set_running(false)
	for i in 9:
		_check(not machine.get_node("Aspect%d" % i).visible, "standby lamps off")


func _operate(yaw: float) -> void:
	player.rotation.y = yaw
	player.eyes.rotation.x = -0.23
	var machine
	for candidate in get_nodes_in_group("machines"):
		if candidate.button.global_position.distance_to(player.position) < 2.8:
			machine = candidate
			break
	_check(machine != null, "reachable switch")
	if machine != null:
		if machine.has_node("Semaphore0"):
			_test_lenses(machine)
		var work := machine.get_node("TaskLight") as OmniLight3D
		var pilot := machine.get_node("Pilot") as OmniLight3D
		_check(not work.visible and pilot.visible, "switch lit before start")
		_check(machine.get_node("Light4").light_energy < 1.0, "dim standby lamp")
		_tap(KEY_E)
		await _frames(18)
		_check(machine.active and machine.sound.playing, "start machinery")
		_check(work.visible and not pilot.visible, "work light during operation")
		_check(machine.part.transform != machine.home, "moving mechanism")
		if machine.instrument:
			var drive: Vector2 = machine.instrument.get_instance_shader_parameter(&"drive")
			var offset: Vector3 = machine.part.position - machine.home.origin
			var distance := offset.y if machine.stroke.y != 0.0 else offset.x
			_check(is_equal_approx(drive.x, machine.elapsed), "instrument clock")
			_check(is_equal_approx(drive.y, distance), "effect follows mechanism")
		if machine.projection:
			_check(machine.projection.visible, "film on")
		_tap(KEY_E)
		if machine.instrument:
			var parked: Vector2 = machine.instrument.get_instance_shader_parameter(&"drive")
			_check(parked == Vector2.ZERO, "instruments stop with machinery")
		_check(not work.visible and pilot.visible, "return to standby light")
		_check(not machine.active and not machine.sound.playing, "park machinery")
	player.rotation.y = 0.0
	player.eyes.rotation.x = 0.0


func _test_catwalk(station: int) -> void:
	var end := Route.workshop_end(station)
	var side := Route.platform_side(station, 0)
	var along := KEY_D if end > 0 else KEY_A
	var back := KEY_A if end > 0 else KEY_D
	var enter := KEY_S if side > 0 else KEY_W
	var leave := KEY_W if side > 0 else KEY_S
	var x := Route.station_x(station)
	var time := (station - 2) * STATION_CYCLE + 40
	await _place(x + end * 66, side * 1.94, time, 0)
	_check(player.track == 0 and player.local_z() * side < 1.35, "clear of deck at rail level")
	await _place(x + end * 57.6, side * 2.34, time)
	await _walk(along, 450)
	_check(player.track < 0 and absf(player.local_x() - end * 73.5) < 0.1, "walk beside rails")
	_check((game.sky.ambient_light_energy < 0.04) == (station != Route.ORIGIN), "dark catwalk")
	if station == 4:
		await _walk(enter, 98)
		await _ride_hoist(true)
	var approach := [188, 493, 249, 504, 206]
	var frames: int = approach[station]
	await _walk(enter, frames)
	_check(player.local_z() * side > 6, "enter workshop through small door")
	var heights := [-1.92, 4.76, 0.0, -3.4, -8.4]
	var floor_y: float = Route.STOPS[station].y + heights[station]
	_check(is_equal_approx(player.position.y, floor_y), "service room floor")
	if station == 0:
		await _walk(KEY_D, 165)
		await _operate(-PI / 2)
		await _walk(KEY_A, 165)
	else:
		await _operate(PI if side > 0 else 0.0)
	if station == 4:
		await _walk(enter, 92)
		_tap(KEY_F)
		_check(player.seated and player.global_basis.z.z > 0.99, "seat faces projection")
		_tap(KEY_F)
		player.rotation.y = 0.0
		await _walk(leave, 92)
	await _walk(leave, frames)
	if station == 4:
		await _ride_hoist(false)
		await _walk(leave, 98)
	_check(is_equal_approx(player.position.y, Route.STOPS[station].y), "back at deck level")
	await _walk(back, 450)
	_check(player.track < 0 and absf(player.local_x()) < 59.0, "back along the same deck")


func _ride_hoist(descend: bool) -> void:
	var lift := player.hoist
	var start := player.position
	var threshold := lift.cab.to_global(Vector3(0, 0, 1.11 if descend else -1.11))
	_check(Geometry.service_clearance(lift, threshold), "lift sill and lintel meet the cab")
	_tap(KEY_E)
	await _walk(KEY_W, 150)
	var halfway := player.position
	_check(lift.get_node("Cab/Motor").playing, "lift drive")
	_check(absf(start.y - halfway.y) > 3.0, "lift in motion")
	_check(halfway.z == start.z, "closed doors hold passenger")
	game.toggle_pause()
	await _frames(6)
	_check(halfway == player.position, "paused lift")
	game.toggle_pause()
	await _frames(170)
	_check(lift.downstairs == descend and not lift.travelling, "lift stopped")
	_check(not lift.get_node("Cab/Motor").playing, "lift motor stopped")
	var closed := "FrontRight" if descend else "BackRight"
	_check(is_equal_approx(lift.cab.get_node(closed).position.x, 0.33), "shaft stays closed")
	_check(is_equal_approx(player.position.y, 21.6 if descend else 30.0), "lift landing")


func _panel(room: String) -> void:
	var machine := game.find_child(room, true, false)
	var key := machine.panel_button as Marker3D
	_check(key.get_parent() == machine.instrument.get_parent(), "button on the equipment")
	_check(not machine.has_node("Switch") and not machine.has_node("Stand"), "no podium")
	_check(Geometry.room_enclosed(machine, player.eyes.global_position), room + " enclosure")
	var facing := player.position.direction_to(key.global_position)
	var yaw := atan2(-facing.x, -facing.z)
	player.rotation.y = yaw + PI
	_tap(KEY_E)
	_check(not machine.active, "look at the panel to start")
	await _operate(yaw)


func _test_quay_hall() -> void:
	await _place(-36, 13.07)
	await _walk(KEY_W, 180)
	await _walk(KEY_A, 98)
	await _walk(KEY_W, 90)
	_check(player.position.z < -8.4 and is_equal_approx(player.position.y, -4.3), "gate office")
	await _walk(KEY_D, 41)
	await _panel("GateOffice")
	await _walk(KEY_A, 41)
	await _walk(KEY_S, 90)
	await _walk(KEY_D, 41)
	await _walk(KEY_W, 60)
	var office := game.find_child("GateOffice", true, false)
	_tap(KEY_E)
	_check(not office.active, "no operation through the cashier window")
	await _walk(KEY_S, 60)
	await _walk(KEY_A, 209)
	_check(player.position.x < -57 and player.track < 0, "ticket hall below tracks")
	await _walk(KEY_D, 266)
	await _walk(KEY_W, 180)
	_check(player.stair == 0.0 and player.local_z() < -15, "from hall to platform two")


func _test_curves() -> void:
	for lane in 2:
		for leg in STATIONS - 1:
			var start := int(Route.station_x(leg) + Route.STRAIGHT)
			var end := int(Route.station_x(leg + 1) - Route.STRAIGHT)
			var heading := Route.orientation(lane, start).x
			var turns := 0
			var direction := 0.0
			for x in range(start + 20, end + 1, 20):
				var next := Route.orientation(lane, x).x
				var angle := heading.signed_angle_to(next, Vector3.UP)
				_check(absf(angle) < 0.075, "smooth coach rotation")
				if absf(angle) > 0.003 and signf(angle) != direction:
					turns += 1
					direction = signf(angle)
				heading = next
			_check(turns >= 4, "reverse curves between stations")
