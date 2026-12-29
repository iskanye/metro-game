extends SceneTree
## Runs against the real main scene at 60 physics ticks per second.

const Route := preload("res://rail/line.gd")
const Walker := preload("res://player/walker.gd")
const STATIONS := 5
const ISLANDS := [0, 1, 4]
const SPACING := 2520.0
const STATION_CYCLE := 178.0
const TEST_HZ := 60

var game: Node
var player: Walker
var album: Node
var checks := 0
var failures := 0
var save_path := "user://test_metro_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _load_world()
	_test_alignment()
	_test_lining()
	_test_lighting()
	_test_timetable()
	await _test_touch_walk()
	await _test_touch_actions()
	await _test_trip()
	await _test_bridge()
	await _test_clearance()
	await _test_service()
	for station in STATIONS:
		await _test_station(station)
		for lane in 2:
			await _test_platform(station, lane)
	await _test_tunnels()
	await _test_album()
	await _unload_world()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Metro tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		if failures <= 20:
			printerr("FAIL %s at %s, time %.2f" % [label, player.position, game.clock])


func _load_world() -> void:
	var main: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = main.instantiate()
	album = game.get_node("Tour")
	album.save_path = save_path
	root.add_child(game)
	current_scene = game
	player = game.walker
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
	player.track = track
	game.clock = time
	game.update_timer = 0.0
	player.collision_mask = 2 if track >= 0 else 1
	player.rotation = Vector3.ZERO
	player.position = Route.point(0, x) + Vector3(0, -1.08 if track >= 0 else 0.0, z)
	await _frames(4)


func _test_alignment() -> void:
	var stations := game.get_node("Line/Stations") as Node3D
	for i in STATIONS:
		var station := stations.get_child(i) as Node3D
		var x := (i - 2) * SPACING
		_check(station.position == Route.STOPS[i], "station position")
		for lane in 2:
			var bed := (
				station.get_node("EastBed" if lane == 0 else "Building/Platforms/Part2") as Node3D
			)
			_check(bed.global_position.distance_to(Route.point(lane, x)) < 0.001, "platform bed")
	var count := 0
	for stretch in game.get_node("Line/Stretches").get_children():
		for lane in 2:
			var track := stretch.get_node("East" if lane == 0 else "West") as Node3D
			for section in track.get_children():
				for segment: Node3D in section.get_node("Track").get_children():
					count += 1
					var rails: Vector3 = (
						segment.get_node("RightRail").global_position
						- segment.get_node("LeftRail").global_position
					)
					var gauge := rails.slide(segment.global_basis.x.normalized()).length()
					_check(absf(gauge - 1.52) < 0.001, "gauge on a bend")
					for end in [-10, 10]:
						var edge := segment.to_global(Vector3(end, 0, 0))
						_check(edge.distance_to(Route.point(lane, edge.x)) < 0.001, "rail joint")
	_check(count == 1020, "both tracks including depots")


func _test_lining() -> void:
	var stretches := game.get_node("Line/Stretches")
	var bores := stretches.find_children("Bay*", "MultiMeshInstance3D", true, false)
	_check(bores.size() == 94 * 5 + 12 * 4, "round bores including service approaches")
	for bay: MultiMeshInstance3D in bores:
		var wall := bay.multimesh.mesh as CylinderMesh
		_check(wall != null and not wall.cap_top and not wall.cap_bottom, "open bore")
		if wall == null:
			continue
		# The headless renderer returns identity from get_instance_transform().
		# Read the three rows of the stored transform, including the bore center.
		var rows := bay.multimesh.buffer
		var offset := Vector3(rows[3], rows[7], rows[11])
		_check(absf(rows[1]) == 1 and wall.height >= 20, "lining along track")
		_check(wall.top_radius == wall.bottom_radius and wall.top_radius >= 3, "train clearance")
		var x := bay.global_position.x
		var lane := 0 if bay.global_position.z > Route.point(0, x).z - 3.0 else 1
		for end in [-10, 10]:
			var center := bay.to_global(Vector3(end, 0, 0) + offset)
			var rail := Route.point(lane, center.x)
			_check(center.distance_to(rail + Vector3.UP * 0.9) < 0.001, "bore centered on rails")
			var spacing := absf(rail.z - Route.point(1 - lane, center.x).z)
			var radius := wall.top_radius * absf(bay.global_basis.z.z)
			_check(2.0 * radius < spacing, "separate parallel tunnels")
	for entrances in stretches.find_children("Portals", "Node3D", true, false):
		for portal: Node3D in entrances.get_children():
			var x := portal.global_position.x
			var middle := Route.point(0, x).lerp(Route.point(1, x), 0.5)
			_check(portal.global_position.distance_to(middle) < 0.001, "portal between tracks")


func _test_lighting() -> void:
	var sun: DirectionalLight3D = game.sun
	var torch := player.get_node("Eyes/Torch") as SpotLight3D
	_check(sun.is_visible_in_tree() and sun.shadow_enabled, "sun at Zarechye")
	_check(torch.shadow_enabled and not torch.visible, "flashlight starts off")
	for station in game.get_node("Line/Stations").get_children():
		for path in ["EastBed", "Building/Platforms/Part2"]:
			var deck := station.get_node(path + "/Segment0/Deck") as MeshInstance3D
			var lit := (deck.layers & sun.light_cull_mask) != 0
			_check(lit == (station.name == "River"), "sunlight only on outdoor station tracks")
	for train: Node in game.trains:
		var shadows := train.find_children("SunShadow", "MeshInstance3D", true, false)
		_check(shadows.size() == 5, "three passenger and two service car shadows")
		for shadow: MeshInstance3D in shadows:
			_check(
				(
					shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					and (shadow.layers & sun.shadow_caster_mask) != 0
					and (shadow.layers & torch.shadow_caster_mask) == 0
				),
				"car shadow follows the sun without blocking the flashlight"
			)


func _test_timetable() -> void:
	# Advance the simulation synchronously, with no passenger and no input.
	for station in STATIONS:
		game.clock = 0.0
		player.position = Route.STOPS[station] + Vector3(0, 0, -9)
		game.run_line(0.0)
		var stops := [0, 0]
		var empty := [0, 0]
		var last_arrival := [-1, -1]
		for second in 3600:
			game.run_line(1.0)
			for lane in 2:
				var train = game.trains[lane]
				if train.phase == 0:
					_check(
						train.visible and is_equal_approx(train.position.x, player.position.x),
						"arrival"
					)
					if last_arrival[lane] >= 0:
						_check(second - last_arrival[lane] == 72, "headway")
					last_arrival[lane] = second
					stops[lane] += 1
					if train.service:
						empty[lane] += 1
				if train.phase == 5:
					_check_doors(train, station, lane)
				if train.phase == 35 and not train.terminal and not train.service:
					_check(
						train.printed == "run%d%d" % [station, station + train.direction],
						"moving map"
					)
		_check(stops == [50, 50] and empty == [10, 10], "hourly traffic at %d" % station)
	print("Timetable checked for one hour at all five stations")


func _check_doors(train: Node, station: int, lane: int) -> void:
	var side := (1 if lane == 0 else -1) * (-1 if station in ISLANDS else 1)
	_check(train.boarding != train.service, "door state")
	for gate in train.gates:
		var should_open: bool = not train.service and gate.position.z * side > 0
		_check((gate.collision_layer == 0) == should_open, "door side")
	if not train.service:
		var destination: int = station + train.direction
		var expected := "map%d" % station
		if destination in range(STATIONS):
			expected = "stop%d%d" % [station, destination]
		_check(train.printed == expected and train.paper.albedo_texture != null, "station map")


func _test_touch_walk() -> void:
	await _place(0, 4)
	var start := player.position
	_touch(3, Vector2(0.25, 0.75), true)
	_drag(3, Vector2(0.25, 0.74))
	await _frames(3)
	_check(player.position.is_equal_approx(start), "touch dead zone")
	_drag(3, Vector2(0.25, 0.66))
	await _frames(6)
	var pace := player.velocity.length()
	_check(player.position.z < start.z and pace > 0 and pace < 3, "gentle touch walk")
	_drag(3, Vector2(0.25, 0.4))
	_touch(1, Vector2(0.55, 0.5), true)
	_drag(1, Vector2(0.45, 0.42))
	await _frames(4)
	_check(player.rotation.y > 0.4 and player.eyes.rotation.x > 0.2, "look across centre")
	_check(
		player.velocity.x < 0 and is_equal_approx(player.velocity.length(), 4.8), "turn at speed"
	)
	_touch(1, Vector2(0.45, 0.42), false)
	player.rotation.y = 0
	player.eyes.rotation.x = 0
	await _frames(38)
	_check(player.riding == game.trains[0], "keep walking into train after look ends")
	_touch(3, Vector2(0.25, 0.4), false, true)
	await _frames(2)
	_check(player.velocity.is_zero_approx(), "cancel stops walking")
	_touch(2, Vector2(0.3, 0.5), true)
	_drag(2, Vector2(0.6, 0.5))
	_touch(4, Vector2(0.75, 0.5), true)
	await _frames(40)
	_check(player.eyes.fov == 32 and player.velocity.x > 4, "hold to zoom while moving")
	player.touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(18)
	_check(player.velocity.is_zero_approx() and player.eyes.fov == 73, "focus loss clears touches")
	_touch_tap(Vector2(0.25, 0.55))
	_check(player.seated, "touch seat in carriage")
	_touch_tap(Vector2(0.25, 0.55))
	_check(not player.seated, "touch stand")


func _test_touch_actions() -> void:
	await _place(0, 4)
	var torch := player.get_node("Eyes/Torch")
	var light := Vector2(0.9, 0.1)
	var corner := Vector2(0.1, 0.1)
	_touch(0, light, true)
	_touch(0, light, false, true)
	_check(not torch.visible, "cancel is not a tap")
	_touch_tap(light)
	_check(torch.visible, "touch flashlight")
	_touch(2, Vector2(0.75, 0.5), true)
	_touch_tap(corner)
	var frozen: float = game.clock
	_touch_tap(light)
	_touch(2, Vector2(0.75, 0.5), false)
	_touch(3, Vector2(0.3, 0.7), true)
	_drag(3, Vector2(0.3, 0.4))
	await _frames(4)
	_check(paused and game.clock == frozen and torch.visible, "touch pause blocks actions")
	_touch(3, Vector2(0.3, 0.4), false)
	_touch_tap(corner)
	await _frames(3)
	_check(not paused and game.clock > frozen and player.velocity.is_zero_approx(), "touch resume")
	_touch_tap(light)
	_touch(1, Vector2(0.3, 0.7), true)
	_drag(1, Vector2(0.3, 0.4))
	_tap(KEY_ESCAPE)
	_tap(KEY_ESCAPE)
	await _frames(3)
	_check(player.velocity.is_zero_approx(), "keyboard pause clears touch walk")


func _test_trip() -> void:
	await _place(0, 4)
	var east = game.trains[0]
	var west = game.trains[1]
	_check(east.maps.size() >= 12 and east.gates.size() == 18 and west.boards.size() == 15, "stock")
	for code in [KEY_R, KEY_T, KEY_E, KEY_G, KEY_TAB]:
		_tap(code)
	_check(east.direction == 1 and west.direction == -1 and game.clock < 1, "no train controls")
	_tap(KEY_ESCAPE)
	var frozen: float = game.clock
	var torch := player.get_node("Eyes/Torch")
	_tap(KEY_L)
	_check(not torch.visible, "flashlight disabled on pause")
	await _frames(20)
	_check(game.clock == frozen, "pause")
	_tap(KEY_ESCAPE)
	_tap(KEY_L)
	_check(torch.visible, "flashlight after pause")
	_tap(KEY_L)
	await _walk(KEY_W, 113)
	_check(player.riding == east, "boarding")
	await _walk(KEY_D, 93)
	_tap(KEY_F)
	_check(player.seated, "seat")
	game.clock = 22.3
	await _frames(246)
	_check(not east.boarding and player.riding == east, "departure")
	_check(game.get_node("Audio/Next3").playing, "Basseyn announcement")
	await _frames(34 * TEST_HZ)
	_check(player.position.x > 400 and player.riding == east, "travelling")
	await _frames(43 * TEST_HZ)
	_check(player.station == 3 and player.riding == east, "past midpoint")
	await _frames(72 * TEST_HZ)
	_check(player.station == 3 and east.boarding, "arrival at Basseyn")
	_check(not game.sun.visible, "sun off at covered station")
	_tap(KEY_F)
	await _walk(KEY_A, 93)
	await _walk(KEY_S, 118)
	_check(player.riding == null and player.local_z() > 2, "exit")


func _test_bridge() -> void:
	# Ride in the leading car downhill from Malachite and walk while it turns.
	await _place(-2500, -3.46, -177)
	await _walk(KEY_S, 98)
	var train = game.trains[0]
	var coach: Node3D = train.cars[2]
	_check(player.riding == train, "board leading car")
	game.clock = -120
	await _walk(KEY_D, 93)
	var standing := coach.to_local(player.position)
	_check(absf(standing.y) < 0.001 and standing.x > 2.5, "walk on sloping floor")
	_tap(KEY_F)
	var seated := coach.to_local(player.position)
	game.clock = -55
	await _frames(8)
	_check(
		player.seated and coach.to_local(player.position).distance_to(seated) < 0.01, "keep seat"
	)
	_check(train.position.y < 6 and train.position.z < -50, "descent across river")
	_check(train.basis.x.y < -0.01 and train.basis.x.z > 0.2, "grade and heading")
	_check(game.get_node("Line/Bridge").is_visible_in_tree(), "bridge visible")
	_check(game.sun.is_visible_in_tree(), "sun returns on bridge")
	_check(not game.get_node("Line/Stations/River").is_visible_in_tree(), "distant station culled")
	_tap(KEY_F)
	_check(coach.to_local(player.position).distance_to(standing) < 0.01, "stand in leading car")


func _test_clearance() -> void:
	# Westbound cab on the turnout east of Zavod, next to the outer refuge.
	var x := -4943.15
	var z := Route.point(1, x).z - Route.STOPS[0].z
	await _place(x, z - 1.965, 440.34, 1)
	var west = game.trains[1]
	var cab: Node3D = west.cars[2].get_node("Cab")
	_check(not west.service and absf(cab.global_position.x - x) < 1, "cab next to refuge")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = player.get_node("Shape").shape
	query.transform = player.get_node("Shape").global_transform
	query.exclude = [player.get_rid()]
	query.collision_mask = Walker.PLATFORM_MASK
	var space := player.get_world_3d().direct_space_state
	_check(space.intersect_shape(query).is_empty(), "refuge clears turning cab")
	_check(not game.get_node("Line/Bridge").visible, "distant bridge culled")


func _test_service() -> void:
	var west = game.trains[1]
	await _place(0, 3.8, 14)
	await _frames(136)
	_check(game.get_node("Audio/Voice").playing and west.service, "service announcement")
	await _place(0, -10, 28)
	await _walk(KEY_S, 84)
	_check(player.riding == null and player.local_z() < -7.9 and not west.boarding, "no boarding")
	await _place(0, 4, 25)
	await _frames(700)
	_check(game.trains[0].position.x > 50 and player.riding == null, "leaves without player")


func _test_station(station: int) -> void:
	var x := (station - 2) * SPACING
	var island := station in ISLANDS
	for side in [-1, 1]:
		await _place(x + 36 * side, 13.07)
		_key(KEY_SHIFT, true)
		await _walk(KEY_W, 142)
		_check(player.stair != 0 and player.position.y < Route.STOPS[station].y - 3, "downstairs")
		await _walk(KEY_W, 165 if island else 216)
		_check(
			(
				player.stair == 0
				and player.position.y == Route.STOPS[station].y
				and player.local_z() < -10.3
			),
			"cross"
		)
		await _walk(KEY_S, 314 if island else 366)
		_check(
			(
				player.stair == 0
				and player.position.y == Route.STOPS[station].y
				and player.local_z() > 12.08
			),
			"return"
		)
		_key(KEY_SHIFT, false)
	await _place(x + 54.2, 26.5)
	await _walk(KEY_D, 286)
	_check(player.position.x > x + 61.5, "service wing")
	_key(KEY_SHIFT, true)
	await _walk(KEY_D, 96)
	await _walk(KEY_W, 127)
	_check(player.local_z() < 17.0, "inner passage")
	await _walk(KEY_D, 165)
	_check(player.position.x > x + 83, "deep wing")
	_key(KEY_SHIFT, false)


func _test_platform(station: int, lane: int) -> void:
	var train = game.trains[lane]
	var island := station in ISLANDS
	var x := (station - 2) * SPACING
	var z := 0.0 if lane == 0 else (-18.4 if island else -6.2)
	# Sample the first passenger run on each track, five seconds into its stop.
	var time: float = (station - 2) * train.direction * STATION_CYCLE + (1 if lane == 0 else 100)
	var side: int = train.direction * (-1 if island else 1)
	await _place(x, z + 3.46 * side, time)
	_check(
		is_equal_approx(train.position.z, Route.STOPS[station].z + z),
		"track at station %d, lane %d" % [station, lane]
	)
	await _walk(KEY_W if side > 0 else KEY_S, 98)
	var exit_only := (lane == 0 and station == 4) or (lane == 1 and station == 0)
	_check(player.riding == (null if exit_only else train) and train.boarding, "platform door")
	await _walk(KEY_S if side > 0 else KEY_W, 98)
	_check(player.riding == null and absf(player.local_z() - z) > 2.0, "back on platform")
	side = 1 if lane == 0 or island else -1
	await _place(x - 42, z + 3 * side, time + 40)
	await _walk(KEY_W if side > 0 else KEY_S, 78)
	_check(
		player.track == lane and player.position.y < Route.STOPS[station].y - 0.9, "track access"
	)
	await _walk(KEY_S if side > 0 else KEY_W, 90)
	_check(
		(
			player.track == -1
			and player.position.y == Route.STOPS[station].y
			and absf(player.local_z() - z) > 2
		),
		"climb"
	)


func _test_tunnels() -> void:
	await _place(-310, 0, 45, 0)
	await _frames(9)
	_check(absf(player.local_z()) > 1.95 and player.track == 0, "refuge from passing train")
	_check(Route.EAST_SPURS.size() == 8 and Route.WEST_SPURS.size() == 4, "number of tunnel rooms")
	for lane in 2:
		var spurs: Array = Route.EAST_SPURS if lane == 0 else Route.WEST_SPURS
		var z := 0.0 if lane == 0 else -6.2
		for x in spurs:
			var time := 0 if x == -310 or abs(x) == 4830 else 45
			await _place(x, z, time, lane)
			await _walk(KEY_S if lane == 0 else KEY_W, 377)
			_check(player.track == lane and absf(player.local_z() - z) > 9, "tunnel room")
			await _walk(KEY_W if lane == 0 else KEY_S, 377)
			_check(absf(player.local_z() - z) < 1.6, "back on tracks")


func _test_album() -> void:
	for i in 15:
		var pin: Vector3 = album.badges[i].global_position
		var side := 1 if i == 13 else -1
		await _place(pin.x, pin.z - Route.STOPS[i / 3].z + side * 1.52)
		player.rotation.y = PI if side < 0 else 0
		player.eyes.rotation.x = -0.19
		await _frames(4)
		if i == 0:
			var point := Vector2(0.75, 0.5)
			_touch(0, point, true)
			await _frames(40)
			_touch(0, point, false)
			_check(not album.has_pin(i), "zoom release does not collect")
			_touch_tap(point)
		else:
			_tap(KEY_E)
		_check(album.has_pin(i), "badge %d" % i)
		if i % 3 == 2:
			_tap(KEY_E)
			var active := false
			for exhibit in get_nodes_in_group("exhibits"):
				if exhibit.global_position.distance_to(pin) < 2.0 and exhibit.remaining > 0.0:
					active = true
			_check(active, "exhibit at station %d" % player.station)
	_check(album.full() and album.get_node("Information/Pass").visible, "gold pass")
	await _unload_world()
	await _load_world()
	_check(album.full() and album.get_node("Information/Pass").visible, "restored pass")
