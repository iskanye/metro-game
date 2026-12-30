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
# Local floor coordinates from the threshold to the working side of each machine.
const APPROACHES := {
	"OverhaulRoom": [Vector2(2, -7.65), Vector2(4.16, -8.48)],
	"DrillRoom": [Vector2(-0.771, -7.47), Vector2(-2.418, -8.079), Vector2(-1.631, -9.102)],
	"RadarRoom": [Vector2(2.37, -7.633), Vector2(3.29, -9.26), Vector2(3.453, -11.551)],
	"FilterRoom": [Vector2(-2.85, -6.171), Vector2(-5.66, -6.122), Vector2(-6.326, -5.538)],
	"FilmVaultRoom": [Vector2(0.17, -4.71), Vector2(1.61, -4.71)],
	"BlowerRoom": [Vector2(2.82, -10.19), Vector2(3.55, -14.87)],
	"SignalShopRoom": [Vector2(-2.39, -12.25)],
	"TurntableRoom": [Vector2(3.424, -10.168), Vector2(3.412, -16.726), Vector2(2.67, -17.432)],
	"ReceiverRoom": [Vector2(2.173, -9.974), Vector2(4.267, -10.113), Vector2(5.075, -7.738)],
	"ReservoirRoom":
	[
		Vector2(-0.436, -9.639),
		Vector2(-0.436, -10.757),
		Vector2(3.894, -10.768),
		Vector2(4.421, -12.969)
	],
	"CinemaRoom": [Vector2(-1.663, -12.17)],
	"ArmatureRoom": [Vector2(-4.37, -9.697), Vector2(-4.3, -14.018)],
	"PostRoom": [Vector2(2.43, -10.216), Vector2(3.7, -12.039)],
	"BypassRoom": [Vector2(1.27, -10.09), Vector2(1.381, -11.756), Vector2(2.105, -12.677)],
	"PrismRoom": [Vector2(2.68, -10.11), Vector2(1.46, -11.695)],
	"GearworksRoom": [Vector2(-1.84, -10), Vector2(-3.17, -11.615)],
	"FreightRoom": [Vector2(-1.974, -11.034)],
}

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


func _check_rate(rate: int, label: String, frames := 6) -> void:
	var before: float = game.clock
	await _frames(frames)
	_check(is_equal_approx(game.clock - before, rate * float(frames) / TEST_HZ), label)


func _test_fast_forward() -> void:
	await _place(0, 4)
	await _check_rate(1, "normal speed")
	_key(KEY_SPACE, true)
	_key(KEY_D, true)
	await _check_rate(10, "space advances the line ten seconds", TEST_HZ)
	_key(KEY_D, false)
	_check(is_equal_approx(player.position.x, Walker.PACE), "normal walking pace")
	_check(not game.get_node("Audio/Arrival").playing, "no lingering approach recording")
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _check_rate(10, "simultaneous holds do not stack")
	_key(KEY_SPACE, false)
	await _check_rate(10, "shoulder still held")
	Input.joy_connection_changed.emit(PAD, false)
	await _check_rate(1, "unplug cancels fast forward")
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)

	_key(KEY_SPACE, true)
	_tap(KEY_ESCAPE)
	var torch := player.get_node("Eyes/Torch")
	_tap(KEY_L)
	_check(not torch.visible, "flashlight disabled on pause")
	await _check_rate(0, "paused during acceleration", 20)
	_tap(KEY_ESCAPE)
	await _check_rate(1, "resume requires a fresh press")
	_key(KEY_SPACE, false)
	_tap(KEY_L)
	_check(torch.visible, "flashlight after pause")
	_tap(KEY_L)
	_key(KEY_SPACE, true)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	player.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	player.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _check_rate(1, "focus loss cancels held keys and buttons")
	_key(KEY_SPACE, false)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	Input.joy_connection_changed.emit(PAD, false)
	await _test_touch_fast_forward()


func _test_touch_fast_forward() -> void:
	# The westbound service run arrives at 383 s. Its warning starts eight seconds earlier.
	await _place(0, 4, 374.0)
	var top := Vector2(0.5, 0.1)
	var west = game.trains[1]
	game.audio.announce(1)
	_touch(2, top, true)
	_drag(2, Vector2(0.23, 0.6))
	await _check_rate(10, "touch stays assigned across the screen", TEST_HZ)
	_check(west.service and not west.boarding and west.board_event == "Посадки нет", "service")
	_check(game.get_node("Audio/Voice").playing, "service warning at tenfold speed")
	_check(not game.get_node("Audio/Next1").playing, "only one announcement")
	_check(player.rotation.y == 0 and player.eyes.fov == 73, "no look or zoom")
	_touch(2, top, false, true)
	await _check_rate(1, "canceled acceleration touch")
	_touch(2, top, true)
	_touch(0, Vector2(0.25, 0.6), true)
	_drag(0, Vector2(0.25, 0.3))
	_touch(1, Vector2(0.75, 0.6), true)
	await _check_rate(10, "three simultaneous touches")
	_check(player.velocity.z < 0 and player.eyes.fov == 73, "zoom delay uses real time")
	_touch(2, top, false)
	await _check_rate(1, "touch release restores normal speed")
	_check(player.velocity.z < 0, "release preserves the walking finger")
	player.touch.reset()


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


func _operate(machine: Node3D, yaw: float) -> void:
	player.rotation.y = yaw
	player.eyes.rotation.x = -0.23
	_check(
		machine.panel_button.global_position.distance_to(player.eyes.global_position) < 1.85,
		"reachable switch"
	)
	if machine.has_node("Semaphore0"):
		_test_lenses(machine)
	var work := machine.get_node("TaskLight") as OmniLight3D
	var pilot := machine.get_node("Pilot") as OmniLight3D
	_check(not work.visible and pilot.visible, "switch lit before start")
	_check(machine.get_node("Light4").light_energy < 1.0, "dim standby lamp")
	_tap(KEY_E)
	await _frames(18)
	_check(machine.active and machine.sound.playing, "start machinery")
	if machine.panel_button is MeshInstance3D:
		_check(machine.panel_button.get_instance_shader_parameter(&"engaged"), "running indicator")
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
	if machine.panel_button is MeshInstance3D:
		_check(not machine.panel_button.get_instance_shader_parameter(&"engaged"), "idle indicator")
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
		await _visit_machine()
		await _walk(KEY_A, 165)
	else:
		await _visit_machine()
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


func _walk_to_panel(target: Vector3) -> void:
	var step := target - player.position
	player.rotation.y = atan2(-step.x, -step.z)
	await _walk(KEY_W, roundi(Vector2(step.x, step.z).length() * TEST_HZ / Walker.FAST_PACE))
	_check(player.position.distance_to(target) < 0.13, "clear passage to machinery")


func _check_radar_trees(architecture: Node3D) -> void:
	var shell := architecture.get_child(0) as MeshInstance3D
	var room := shell.global_transform * shell.get_aabb()
	for part: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if part.name in [&"Birch", &"Linden", &"Poplar", &"Thicket"]:
			var crown := part.global_transform * part.get_aabb()
			_check(not room.intersects(crown), "foliage outside the radar room")


func _visit_machine() -> void:
	var start := player.position
	for machine in get_nodes_in_group("machines"):
		if machine.name != &"Apparatus" or machine.global_position.distance_to(start) > 11:
			continue
		var room: String = (
			machine.get_node("Architecture").scene_file_path.get_file().get_basename()
		)
		if room == "RadarRoom":
			_check_radar_trees(machine.get_node("Architecture"))
		var route: Array = APPROACHES[room]
		_check(not machine.has_node("Switch"), room + " pedestal removed")
		_check(machine.panel_button is MeshInstance3D, room + " built-in control")
		_key(KEY_SHIFT, true)
		for point: Vector2 in route:
			await _walk_to_panel(machine.to_global(Vector3(point.x, 0, point.y)))
		await _try_panel(machine)
		for i in range(route.size() - 2, -1, -1):
			await _walk_to_panel(machine.to_global(Vector3(route[i].x, 0, route[i].y)))
		await _walk_to_panel(start)
		_key(KEY_SHIFT, false)
		player.rotation.y = 0.0
		return
	_check(false, "workshop by the entrance")


func _panel(room: String) -> void:
	var machine := game.find_child(room, true, false)
	var key := machine.panel_button as Marker3D
	_check(key.get_parent() == machine.instrument.get_parent(), "button on the equipment")
	_check(not machine.has_node("Switch") and not machine.has_node("Stand"), "no podium")
	_check(Geometry.room_enclosed(machine, player.eyes.global_position), room + " enclosure")
	await _try_panel(machine)


func _try_panel(machine: Node3D) -> void:
	var facing := player.position.direction_to(machine.panel_button.global_position)
	var yaw := atan2(-facing.x, -facing.z)
	player.rotation.y = yaw + PI
	_tap(KEY_E)
	_check(not machine.active, "look at the panel to start")
	await _operate(machine, yaw)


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


func _test_city_ground() -> void:
	var streets := 0
	for section in get_nodes_in_group("line_sections"):
		if not section.has_node("Roadside"):
			continue
		streets += 1
		var land := section.get_node("Roadside/Ground")
		var district := _ground_mesh(land)
		# Sample the joints and the far row of houses on both sides of the line.
		for x in [-49.95, 0.25, 49.95]:
			for z in [-122, -72, -28, 0, 28, 72, 122]:
				_check_base(district, Vector3(x, -6.86, z), section.name)
		if land.scene_file_path.get_file() in ["ServiceRoad.glb", "Boulevard.glb"]:
			for z in [-27, 27]:
				_check_base(district, Vector3(0, -5.93, z), "raised road")
	_check(streets == 20, "all open street sections")
	var river := _ground_mesh(game.get_node("Line/Stations/River/Building/Ground"))
	_check_base(river, Vector3(0, -4.83, -48), "station north")
	_check_base(river, Vector3(0, -3.34, 82), "station south")
	var banks := _ground_mesh(game.get_node("Line/Bridge/Banks/Ground"))
	_check_base(banks, Vector3(-159, -0.1, -139), "high bank")
	_check_base(banks, Vector3(125, -6.4, 80), "low bank")
	_check_base(banks, Vector3(0, -9.4, 160), "distant bank")


func _ground_mesh(land: Node3D) -> TriangleMesh:
	var surface: MeshInstance3D = land.get_child(0)
	return surface.mesh.generate_triangle_mesh()


func _check_base(terrain: TriangleMesh, base: Vector3, label: String) -> void:
	var hit = terrain.intersect_segment(Vector3(base.x, 1, base.z), base)
	_check(hit != null, "ground below %s at %s" % [label, base])
