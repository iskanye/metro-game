extends "res://tests/metro_fixture.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _load_world()
	_test_models()
	_test_alignment()
	_test_platform_edges()
	_test_lining()
	_test_lighting()
	_test_signs()
	_test_fleet()
	_test_timetable()
	await _test_approach()
	await _test_termini()
	await _test_touch_walk()
	await _test_touch_actions()
	await _test_gamepad_walk()
	await _test_gamepad_actions()
	await _test_trip()
	await _test_bridge()
	await _test_clearance()
	await _test_service()
	for station in STATIONS:
		await _test_station(station)
		for lane in 2:
			await _test_platform(station, lane)
	await _test_upper_halls()
	await _test_escalators()
	var rooms := {}
	var effects := {}
	for machine in get_nodes_in_group("machines"):
		rooms[machine.get_node("Architecture").scene_file_path] = true
		_check(Geometry.textured(machine), "room surfaces have UVs and relief")
		var instrument: MeshInstance3D = machine.instrument
		_check(instrument != null, "each workshop has an instrument")
		if not instrument:
			continue
		var shaders := []
		for i in instrument.mesh.get_surface_count():
			var material := instrument.get_active_material(i) as ShaderMaterial
			if material:
				shaders.append(material.shader.resource_path.get_file())
				effects[material.shader.resource_path] = true
		if instrument.name == &"BypassRoom":
			_check("dial.gdshader" in shaders and "sight.gdshader" in shaders, "water flow")
		elif instrument.name == &"PostRoom":
			_check("belt.gdshader" in shaders, "conveyor belt")
		else:
			_check(instrument.mesh.get_surface_count() == 2, "one housing and one effect")
			_check(shaders.size() == 1, "one active surface per instrument")
	_check(rooms.size() == 17, "unique layouts for workshops and track branches")
	_check(effects.size() == 18, "distinct instrument effects across 17 workshops")
	await _test_tunnels()
	await _test_album()
	await _unload_world()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Metro tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_models() -> void:
	var line := game.get_node("Line")
	for mesh: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		_check(mesh.mesh is ArrayMesh, "prebuilt mesh")
	for batch: MultiMeshInstance3D in game.find_children("*", "MultiMeshInstance3D", true, false):
		_check(batch.multimesh.mesh is ArrayMesh, "prebuilt multimesh")
	for stretch in line.get_node("Stretches").get_children():
		_check(stretch.has_node("East") and stretch.has_node("West"), "both tracks loaded")
	for station in line.get_node("Stations").get_children():
		for path in ["Building", "View"]:
			var part := station.get_node(path)
			_check(
				part.get_child_count() > 0 and not part.scene_file_path.is_empty(), "station loaded"
			)
	for train: Node in game.trains:
		var hulls := train.find_children("Hull", "Node3D", true, false)
		_check(hulls.size() == 11, "nine passenger and two service bodies")
		for hull in hulls:
			var shell := hull.get_child(0) as MeshInstance3D
			var bounds := shell.get_aabb()
			_check(bounds.position.z >= -1.54 and bounds.end.z <= 1.54, "car body width")
			_check(bounds.size.x > 16.7 and bounds.size.x < 20.0, "car body length")
		for model in train.fleet:
			for leaf: Node3D in model.leaves:
				var panel := leaf.get_child(0) as MeshInstance3D
				var bounds := leaf.transform * panel.get_aabb()
				_check(bounds.size.y > 1.95 and bounds.size.x > 0.81, "full door panel")
				var center := absf(bounds.get_center().z)
				var half := bounds.size.z * 0.5
				_check(center - half > 1.36 and center + half < 1.477, "door fits wall pocket")


func _test_alignment() -> void:
	var stations := game.get_node("Line/Stations") as Node3D
	var sleepers: MultiMesh = stations.get_child(0).get_node("EastBed/Segment0/Sleepers").multimesh
	var rows := sleepers.buffer
	var pitch := 20.0 / sleepers.instance_count
	_check(pitch >= 0.5 and pitch <= 0.6, "sleeper spacing")
	for i in sleepers.instance_count:
		var center := (i + 0.5) * pitch - 10.0
		_check(absf(rows[i * 12 + 3] - center) < 0.001, "symmetric sleeper joints")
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
			for section: Node3D in track.get_children():
				var open := (
					Route.WEST_PORTAL < section.position.x
					and section.position.x < Route.EAST_PORTAL
				)
				_check(section.is_in_group("viaduct") == open, "continuous open approaches")
				if open:
					for bay in section.get_node("Trim").get_children():
						var drain: MeshInstance3D = bay.get_node("Drain")
						_check(drain.visible == (lane == 0), "single drain between tracks")
						if drain.visible:
							_check(Geometry.drain_fits(drain, 10.0), "continuous viaduct drain")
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


func _test_platform_edges() -> void:
	var hall := game.get_node("Line/Stations/Malachite/Building")
	_check(Geometry.coffers_fit(hall), "Malachite lights clear the column capitals")
	for station: Node3D in game.get_node("Line/Stations").get_children():
		var index := station.get_index()
		var west := Route.point(1, station.position.x).z - station.position.z
		var building: Node3D = station.get_node("Building")
		var platforms := building.get_node("Platforms")
		_check(Geometry.passages_fit(building, index), "stair openings at %s" % station.name)
		_check(Geometry.benches_fit(building), "usable bench pairs at %s" % station.name)
		_check(Geometry.hangers_fit(building), "sign hangers at %s" % station.name)
		for section: Vector2 in Geometry.CEILINGS[index]:
			var label := "continuous ceiling at %s on %s" % [section, Route.NAMES[index]]
			_check(Geometry.ceiling_fits(building, section), label)
		var edges := [1.54, west - 1.54]
		if Route.is_island(index):
			edges = [1.54, -1.54, west + 1.54]
			_check(Geometry.supports_fit(platforms, index), "roof supports at %s" % station.name)
		else:
			var drain := platforms.get_node("Drain") as MeshInstance3D
			_check(Geometry.drain_fits(drain, 60.0), "continuous station drain")
		if index != Route.ORIGIN:
			_check(Geometry.enclosed(building), "underground hall at %s" % station.name)
			for z in [0.0, west]:
				for side in [-1, 1]:
					_check(
						Geometry.portal_fits(building, z, side),
						"portal at %s, track %s, end %s" % [station.name, z, side]
					)
		for z in edges:
			var end := -60.0
			for span in Geometry.platform_spans(station, z):
				_check(absf(end - span.x) < 0.001, "flush joint at %s" % station.name)
				end = span.y
			_check(absf(end - 60.0) < 0.001, "continuous 120 m platform at %s" % station.name)


func _test_lining() -> void:
	var stretches := game.get_node("Line/Stretches")
	var bores := stretches.find_children("Bay*", "MultiMeshInstance3D", true, false)
	_check(bores.size() == 144 * 5 + 12 * 4, "round bores including service approaches")
	var inspected := {}
	for bay: MultiMeshInstance3D in bores:
		var wall := bay.multimesh.mesh
		var bounds := wall.get_aabb()
		if not inspected.has(wall):
			inspected[wall] = true
			_check(bounds.position.y <= -10 and bounds.end.y >= 10, "full bore length")
			_check(Geometry.bore_fits(wall), "open bore and train clearance")
		# The headless renderer returns identity from get_instance_transform().
		# Read the three rows of the stored transform, including the bore center.
		var rows := bay.multimesh.buffer
		var offset := Vector3(rows[3], rows[7], rows[11])
		_check(absf(rows[1]) == 1, "lining along track")
		var x := bay.global_position.x
		var lane := 0 if bay.global_position.z > Route.point(0, x).z - 3.0 else 1
		for end in [-10, 10]:
			var center := bay.to_global(Vector3(end, 0, 0) + offset)
			var rail := Route.point(lane, center.x)
			_check(center.distance_to(rail + Vector3.UP * 0.9) < 0.001, "bore centered on rails")
			var spacing := absf(rail.z - Route.point(1 - lane, center.x).z)
			var radius := bounds.size.z * 0.5 * absf(bay.global_basis.z.z)
			_check(2.0 * radius < spacing, "separate parallel tunnels")
	var mouths: Array[float] = []
	for entrances in stretches.find_children("Portals", "Node3D", true, false):
		for portal: Node3D in entrances.get_children():
			var x := portal.global_position.x
			mouths.append(x)
			var middle := Route.point(0, x).lerp(Route.point(1, x), 0.5)
			_check(portal.global_position.distance_to(middle) < 0.001, "portal between tracks")
	_check(mouths == [Route.WEST_PORTAL, Route.EAST_PORTAL], "only two outdoor portals")
	for chamber in stretches.find_children("Chamber", "Node3D", true, false):
		_check(Geometry.chamber_fits(chamber), "no daylight at bore joint")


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
		_check(shadows.size() == 11, "nine passenger and two service car shadows")
		for shadow: MeshInstance3D in shadows:
			_check(
				(
					shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					and (shadow.layers & sun.shadow_caster_mask) != 0
					and (shadow.layers & torch.shadow_caster_mask) == 0
				),
				"car shadow follows the sun without blocking the flashlight"
			)


func _test_signs() -> void:
	for station in game.get_node("Line/Stations").get_children():
		var platform := station.get_node("Building/Platforms")
		var stairs := {}
		for label: Label3D in platform.find_children("*", "Label3D", true, false):
			_check("Переход" not in label.text, "directions only at stairs")
			if station.get_index() == Route.POOL:
				if label.text == "↑   Выход":
					stairs[label.position.z] = true
			elif label.text.begins_with("↓"):
				var sign_node := label.get_parent() as Node3D
				_check(absf(sign_node.position.x) == 36, "directions at stair opening")
				stairs[sign_node.position] = true
		_check(stairs.size() == (2 if station.get_index() == Route.POOL else 4), "stair signs")
	var destinations := [Route.NAMES[-1].to_upper(), Route.NAMES[0].to_upper()]
	for train in game.trains:
		for cab: Node3D in train.find_children("Cab", "Node3D", true, false):
			var head: bool = cab.global_basis.z.x * train.direction > 0
			_check(cab.get_node("Headlight").visible == head, "headlight direction")
			var mesh := cab.get_node("Body").get_child(0) as MeshInstance3D
			var glass := mesh.get_surface_override_material(1) as ShaderMaterial
			_check(glass.get_shader_parameter("tail") != head, "tail markers")
		for model in train.fleet:
			var front_car: Node = model.cars[2 if train.line == 0 else 0]
			var front := front_car.get_node("Cab/Destination") as Label3D
			_check(
				front.visible and front.text == destinations[train.line], "front cab destination"
			)
			for car: Node3D in model.cars:
				_check(Geometry.maps_fit(car), "two maps per side between windows and ceiling")
			for label: Label3D in model.find_children("*", "Label3D", true, false):
				_check(not label.text.contains("ПРИСЛОН"), "no warning above doors")
				if label.visible and label != front:
					_check(label.text not in destinations, "destination only on front cab")
					_check(label.text != "ВЕЧЕРНЯЯ ЛИНИЯ", "no line name on cars")


func _test_fleet() -> void:
	var numbers := {}
	for train in game.trains:
		var designs := {}
		for i in 2:
			var car: Node3D = train.get_node("Service/Inspection%d" % i)
			_check(Geometry.survey_fits(car), "separate consoles and vents inside survey car")
		for model in train.fleet:
			var design: String = model.cars[1].scene_file_path
			designs[design] = true
			_check(Geometry.gangways_fit(model), "covered, unobstructed gangways in " + design)
			_check(model.gates.size() == 18 and model.leaves.size() == 36, "six doors per car")
			for car: Node3D in model.cars:
				_check(Geometry.seats_fit(car), "seat rows clear the grab poles in " + design)
				_check(car.scene_file_path == design, "same interior and body throughout train")
				var labels := car.find_children("Number*", "Label3D", true, false)
				_check(labels.size() >= 2, "carriage numbers on both sides")
				if labels.is_empty():
					continue
				var number: String = labels[0].text.right(4)
				_check(number.is_valid_int() and not numbers.has(number), "unique car number")
				numbers[number] = true
				for label: Label3D in labels:
					_check(label.text.ends_with(number), "matching number on cab and body")
			var rear: Node = model.cars[0].get_node("Cab/Body")
			var front: Node = model.cars[2].get_node("Cab/Body")
			_check(rear.scene_file_path == front.scene_file_path, "same cab at both ends")
		_check(designs.size() == 3, "three passenger designs")


func _test_timetable() -> void:
	# Advance the simulation synchronously, with no passenger and no input.
	var runs := {}
	for station in STATIONS:
		game.clock = 0.0
		player.position = Route.STOPS[station] + Vector3(0, 0, -9)
		game.run_line(0.0)
		var stops := [0, 0]
		var empty := [0, 0]
		var rotation := [[], []]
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
					else:
						var key := Vector2i(lane, train.serial)
						_check(
							runs.get(key, train.stock) == train.stock, "same train at every stop"
						)
						runs[key] = train.stock
						var recent: Array = rotation[lane]
						_check(train.stock not in recent, "rotate passenger trains")
						recent.append(train.stock)
						if recent.size() == 3:
							recent.pop_front()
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
	_check(train.get_node("Service").visible == train.service, "service visibility")
	for model in train.fleet:
		var in_use: bool = not train.service and model == train.stock
		_check(model.visible == in_use and model.top_level != in_use, "one active model")
		if not in_use:
			_check(model.global_position.y < -50, "inactive cars clear of both tracks")
	var route: String = Route.NAMES[-1 if lane == 0 else 0]
	var event := "Отправление через 25 с"
	if train.service:
		route = "Служебный поезд"
		event = "Посадки нет"
	elif train.terminal:
		route = "Конечная"
		event = "Только высадка"
	for board in train.boards:
		if board.get_meta("stop") == station:
			for face in ["Front", "Back"]:
				_check(board.get_node(face + "Number").text == str(lane + 1), "track number")
				_check(board.get_node(face).text == route, "board destination")
				_check(board.get_node(face + "Time").text == event, "board at stop")
	for gate in train.stock.gates:
		var should_open: bool = not train.service and gate.position.z * side > 0
		_check((gate.collision_layer == 0) == should_open, "door side")
	if not train.service:
		var destination: int = station + train.direction
		var expected := "map%d" % station
		if destination in range(STATIONS):
			expected = "stop%d%d" % [station, destination]
		_check(train.printed == expected and train.paper.albedo_texture != null, "station map")


func _test_approach() -> void:
	var arrival := game.get_node("Audio/Arrival") as AudioStreamPlayer
	# East arrives at 68 s. At the far end the previous run stays closer for longer.
	for x in [-54, 0, 54]:
		await _place(x, 3.8, 51.7)
		arrival.stop()
		await _frames(24)
		_check(arrival.playing, "approach audible along the platform")
		arrival.stop()
	# Check the next departure without consuming the West warning tested at 15 s.
	await _place(0, 3.8, 92.0)
	var east = game.trains[0]
	for board in east.boards:
		if board.get_meta("stop") == 2:
			_check(board.get_node("FrontTime").text == "Двери закрываются", "bell warning")
	await _place(0, 3.8, 97.0)
	for board in east.boards:
		if board.get_meta("stop") == 2:
			_check(board.get_node("BackTime").text == "Отправление через 1 с", "doors closed")


func _test_termini() -> void:
	for lane in 2:
		var train = game.trains[lane]
		var station := 4 if lane == 0 else 0
		var arrival := 2 * STATION_CYCLE + (-4 if lane == 0 else 95)
		var end := 1 if lane == 0 else -1
		var center := Route.station_x(station)
		await _place(center, -9.0, arrival + 26)
		player.riding = train
		player.position = train.stock.cars[2 if lane == 0 else 0].to_global(
			Vector3(9.2 * end, 0, 0)
		)
		_tap(KEY_F)
		_check(player.seated and train.boarding, "last seat before terminal exit")
		await _frames(36)
		var door := Route.point(lane, center + 26 * end)
		_check(player.riding == null and not player.seated, "terminal alighting")
		_check(absf(player.position.x - door.x) < 0.01, "exit at outermost door")
		_check((player.position.z - door.z) * train.side > 2.0, "exit onto island")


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


func _test_gamepad_walk() -> void:
	await _place(0, 4)
	Input.joy_connection_changed.emit(PAD, true)
	var start := player.position
	_axis(JOY_AXIS_LEFT_Y, -0.12)
	_axis(JOY_AXIS_RIGHT_X, 0.12)
	await _frames(5)
	_check(player.position.is_equal_approx(start) and player.rotation.y == 0, "stick drift")
	_axis(JOY_AXIS_LEFT_Y, -0.6)
	await _frames(5)
	_check(is_equal_approx(player.velocity.z, -1.06), "half speed after dead zone")
	_key(KEY_D, true)
	await _frames(3)
	_check(player.velocity.is_equal_approx(Vector3.RIGHT * 2.12), "keyboard overrides stick")
	_key(KEY_D, false)
	_axis(JOY_AXIS_LEFT_X, 1)
	_axis(JOY_AXIS_LEFT_Y, -1)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1)
	_axis(JOY_AXIS_RIGHT_X, 1)
	_axis(JOY_AXIS_RIGHT_Y, -1)
	await _frames(6)
	_check(is_equal_approx(player.velocity.length(), 4.8), "gamepad diagonal speed limit")
	_check(player.rotation.y < -0.1 and player.eyes.rotation.x > 0.1, "turn while walking")
	_axis(JOY_AXIS_RIGHT_X, 0)
	_axis(JOY_AXIS_RIGHT_Y, 0)
	_axis(JOY_AXIS_LEFT_X, 0)
	player.eyes.rotation.x = 0
	await _place(0, 4)
	await _frames(38)
	_check(player.riding == game.trains[0], "gamepad boarding")
	_axis(JOY_AXIS_LEFT_Y, 0)
	_axis(JOY_AXIS_LEFT_X, 1)
	await _frames(36)
	_axis(JOY_AXIS_LEFT_X, 0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	_press(JOY_BUTTON_X)
	_check(player.seated, "gamepad seat")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_axis(JOY_AXIS_RIGHT_X, -1)
	await _frames(18)
	_check(player.eyes.fov == 32 and player.rotation.y > 0.2, "seated gamepad zoom and turn")
	_axis(JOY_AXIS_RIGHT_X, 0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_press(JOY_BUTTON_X)
	await _frames(18)
	_check(not player.seated and player.eyes.fov == 73, "gamepad stand and zoom release")


func _test_gamepad_actions() -> void:
	await _place(0, 4)
	var torch := player.get_node("Eyes/Torch")
	var guide := album.get_node("Information/ControlsGuide/Gamepad/Buttons")
	_press(JOY_BUTTON_Y)
	_check(torch.visible and guide.is_visible_in_tree(), "gamepad torch and passenger guide")
	_press(JOY_BUTTON_START)
	var frozen: float = game.clock
	_press(JOY_BUTTON_Y)
	_axis(JOY_AXIS_RIGHT_X, 1)
	_axis(JOY_AXIS_LEFT_X, 1)
	await _frames(5)
	_check(paused and game.clock == frozen and torch.visible, "gamepad pause blocks actions")
	_check(player.rotation.y == 0 and player.position.x == 0, "sticks blocked on pause")
	_axis(JOY_AXIS_RIGHT_X, 0)
	_axis(JOY_AXIS_LEFT_X, 0)
	var hold := player.get_node("Gamepad/ExitHold") as Timer
	_button(JOY_BUTTON_B, true)
	_check(not hold.is_stopped(), "hold to exit on pause")
	_button(JOY_BUTTON_B, false)
	_check(hold.is_stopped(), "early release cancels exit")
	_button(JOY_BUTTON_B, true)
	player.gamepad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(hold.is_stopped(), "focus loss cancels exit")
	_button(JOY_BUTTON_B, false)
	player.gamepad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(JOY_BUTTON_B, true)
	_press(JOY_BUTTON_START)
	_check(not paused and hold.is_stopped(), "resume cancels exit")
	_button(JOY_BUTTON_B, false)
	_press(JOY_BUTTON_Y)
	_axis(JOY_AXIS_LEFT_X, 1)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	await _frames(16)
	_check(player.velocity.x > 2 and player.eyes.fov == 32, "gamepad move after resume")
	Input.joy_connection_changed.emit(PAD, false)
	await _frames(16)
	_check(player.velocity.is_zero_approx() and player.eyes.fov == 73, "unplug clears input")
	var other_pad := not Input.get_connected_joypads().is_empty()
	_check(guide.is_visible_in_tree() == other_pad, "restore passenger guide after unplug")
	_axis(JOY_AXIS_LEFT_X, 0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	Input.joy_connection_changed.emit(PAD, true)
	_check(guide.is_visible_in_tree(), "show gamepad guide on reconnect")
	player.gamepad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_press(JOY_BUTTON_Y)
	_axis(JOY_AXIS_LEFT_X, 1)
	await _frames(3)
	_check(
		not torch.visible and player.velocity.is_zero_approx(), "ignore background gamepad input"
	)
	_axis(JOY_AXIS_LEFT_X, 0)
	player.gamepad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	Input.joy_connection_changed.emit(PAD, false)


func _test_trip() -> void:
	await _place(0, 4)
	var east = game.trains[0]
	var west = game.trains[1]
	_check(
		east.maps.size() >= 12 and east.stock.gates.size() == 18 and west.boards.size() == 15,
		"stock"
	)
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
	var coach: Node3D = train.stock.cars[2]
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
	var cab: Node3D = west.stock.cars[2].get_node("Cab")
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
	await _place(x + 4, -10.2 if island else -13.6)
	var before := player.position
	_tap(KEY_F)
	var forward := -player.global_basis.z
	_check(player.seated and forward.z * (-1 if island else 1) > 0.99, "seat faces track two")
	var eye := player.eyes.global_position
	var view := PhysicsRayQueryParameters3D.create(
		eye, eye + forward * 5, Walker.PLATFORM_MASK, [player.get_rid()]
	)
	var space := player.get_world_3d().direct_space_state
	_check(space.intersect_ray(view).is_empty(), "clear view between columns")
	_tap(KEY_F)
	_check(player.position.is_equal_approx(before), "stand in front of bench")
	await _place(x + 4, -8.1 if island else -15.75)
	_tap(KEY_F)
	_check(
		player.seated and player.global_basis.z.z * (-1 if island else 1) > 0.99, "opposite seat"
	)
	_tap(KEY_F)
	for side in [-1, 1]:
		await _place(x + 36 * side, 13.07)
		_key(KEY_SHIFT, true)
		await _walk(KEY_W, 142)
		if station == Route.POOL:
			_check(player.stair == 0 and player.local_z() < 3, "level floor at Pool")
			_key(KEY_SHIFT, false)
			continue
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
	await _place(x + 37.5, 12.7)
	_key(KEY_SHIFT, true)
	await _walk(KEY_S, 78)
	_check(player.local_z() > 18, "enter exhibit from platform")
	await _walk(KEY_W, 78)
	_check(player.local_z() < 13, "return to platform")
	_key(KEY_SHIFT, false)
	await _place(x + 54.2, 26.5)
	await _walk(KEY_D, 286)
	_check(player.position.x > x + 61.5, "service wing")
	await _walk(KEY_D, 66)
	_check((game.sky.ambient_light_energy < 0.1) == (station != Route.ORIGIN), "indoor workshop")
	await _operate(-PI / 2)
	if station == 4:
		await _walk(KEY_D, 130)
		_tap(KEY_F)
		_check(player.seated and -player.global_basis.z.x > 0.99, "seat faces projection")
		_tap(KEY_F)
		player.rotation.y = 0.0
		await _walk(KEY_A, 130)
	await _walk(KEY_A, 344)
	_check(player.local_x() < 60, "return from station workshop")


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


func _test_upper_halls() -> void:
	await _place(2508, 12.2)
	_key(KEY_SHIFT, true)
	await _walk(KEY_W, 152)
	_check(player.collision_mask == Walker.UPPER_MASK and player.riding == null, "over train")
	_check(is_equal_approx(player.position.y, 10.63), "Pool overpass")
	await _walk(KEY_D, 46)
	_check(player.local_x() > -9 and player.local_x() < -8, "walk to upper doors")
	await _walk(KEY_A, 43)
	await _walk(KEY_W, 194)
	_check(player.local_z() < -14.8 and player.position.y == 7, "down to second platform")
	await _walk(KEY_S, 348)
	_check(player.local_z() > 11.2 and player.position.y == 7, "return over tracks")
	for station in [0, Route.ORIGIN]:
		var works: bool = station == 0
		var z := -9.2 if works else 24.5
		await _place(Route.station_x(station) - 58.8, z)
		var frames := 182 if works else 137
		await _walk(KEY_A, frames)
		var height := 14.44 if works else 3.3
		_check(is_equal_approx(player.position.y, height), "stairs to street at %d" % station)
		_check(player.collision_mask == Walker.UPPER_MASK, "upper exit")
		await _walk(KEY_D, frames)
		_check(player.collision_mask == Walker.PLATFORM_MASK, "return down street stairs")
		_check(player.local_x() > -59.3, "back on platform")
	_key(KEY_SHIFT, false)


func _test_escalators() -> void:
	_check(player.drives.size() == 2, "two deep stations")
	for station in [1, 4]:
		var side := 1 if station == 1 else -1
		var x := Route.station_x(station)
		var up := KEY_D if side == 1 else KEY_A
		var down := KEY_A if side == 1 else KEY_D
		var across := KEY_W if side == 1 else KEY_S
		var base: float = Route.STOPS[station].y
		var rise := 17.28 if station == 1 else 20.16
		await _place(x + side * 58.7, -9.2 - side * 0.79)
		await _walk(up, 125)
		_check(player.escalator == null and player.position.y == base, "no entry against belt")
		await _place(x + side * 58.7, -9.2 + side * 0.79)
		await _walk(up, 98)
		_check(player.escalator != null and player.lift_direction == 1, "board the up escalator")
		if player.escalator == null:
			continue
		var drive := player.escalator
		var initial := player.position
		var belt := drive.get_node("Up") as Node3D
		var start := belt.position
		await _frames(29)
		_check(belt.position != start, "moving treads")
		var here := player.position
		var stopped := belt.position
		game.toggle_pause()
		await _frames(12)
		_check(here == player.position and belt.position == stopped, "paused conveyor")
		game.toggle_pause()
		await _frames(1500)
		_check(player.position.y > initial.y + 9 and player.escalator == drive, "long ascent")
		await _frames(1700)
		_check(is_equal_approx(player.position.y, base + rise), "walk off at ticket level")
		_check(player.escalator == null and player.riding == null, "free in upper lobby")
		_check(game.sky.ambient_light_energy > 0.5, "bright vestibule over the tunnel")
		await _tour_lobby(drive, side)
		await _walk(up, 62)
		await _walk(across, 45)
		await _walk(down, 111)
		_check(player.escalator == drive and player.lift_direction == -1, "board down belt")
		_key(KEY_SHIFT, true)
		await _walk(down, 550)
		_key(KEY_SHIFT, false)
		_check(player.escalator == null and player.position.y == base, "walk down the escalator")
		_check(absf(player.local_x()) < 60, "return to platform through the opening")


func _tour_lobby(drive: Node3D, side: int) -> void:
	var ahead := KEY_D if side == 1 else KEY_A
	var back := KEY_A if side == 1 else KEY_D
	var landing := drive.get_node("Landing") as Node3D
	_key(KEY_SHIFT, true)
	if side == 1:
		await _walk(ahead, 121)
		await _walk(KEY_S, 150)
		await _walk(ahead, 87)
		var corner := landing.to_local(player.position)
		_check(corner.x > 12 and corner.z < -17.5, "turn toward Geologists Street")
		await _walk(back, 87)
		await _walk(KEY_W, 150)
		await _walk(back, 121)
	else:
		await _walk(ahead, 24)
		for direction in [1, -1]:
			var right := KEY_W if direction == 1 else KEY_S
			var left := KEY_S if direction == 1 else KEY_W
			var steps := 165 if direction == 1 else 124
			await _walk(right, 38 if direction == 1 else 56)
			await _walk(ahead, 46)
			await _walk(right, steps)
			var corner := landing.to_local(player.position)
			_check(corner.x * direction > 13 and corner.z < -6, "pass the ticket island")
			await _walk(left, steps)
			await _walk(back, 46)
			await _walk(left, 38 if direction == 1 else 56)
		await _walk(back, 24)
	_key(KEY_SHIFT, false)
	_check(landing.to_local(player.position).length() < 2.2, "return to escalators")


func _test_tunnels() -> void:
	for x in [-3900, -1800, 1700, 3750]:
		await _place(x, 0, 45, 0)
		_check(not game.sun.visible and game.sky.ambient_light_energy < 0.01, "dark bore")
		_check(game.sky.fog_light_energy < 0.02, "no bright fog in the tunnel")
	await _place(2520, 4)
	_check(game.sky.ambient_light_energy > 0.5, "station lighting restored")
	await _place(-2830, 0, 45 - STATION_CYCLE, 0)
	await _frames(9)
	_check(absf(player.local_z()) > 1.95 and player.track == 0, "refuge from passing train")
	_check(Route.EAST_SPURS.size() == 8 and Route.WEST_SPURS.size() == 4, "number of tunnel rooms")
	for lane in 2:
		var spurs: Array = Route.EAST_SPURS if lane == 0 else Route.WEST_SPURS
		var z := 0.0 if lane == 0 else -6.2
		for x in spurs:
			var time := 0 if abs(x) == 4830 else 45
			await _place(x, z, time, lane)
			await _walk(KEY_S if lane == 0 else KEY_W, 274)
			_check(player.track == lane and absf(player.local_z() - z) > 9, "tunnel room")
			await _operate(PI if lane == 0 else 0.0)
			await _walk(KEY_W if lane == 0 else KEY_S, 274)
			_check(absf(player.local_z() - z) < 1.6, "back on tracks")


func _test_album() -> void:
	for i in 15:
		_check(album.badges[i].name == "Badge%02d" % i, "stable badge bit %d" % i)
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
		elif i == 8:
			_press(JOY_BUTTON_A)
		else:
			_tap(KEY_E)
		_check(album.has_pin(i), "badge %d" % i)
		if i == 0:
			await _unload_world()
			await _load_world()
			_check(album.mask == 1 and not album.badges[0].visible, "restore first pin")
			_check(not album.get_node("Information/Pass").visible, "pass still locked")
		if i % 3 == 2:
			if i == 8:
				_press(JOY_BUTTON_A)
			else:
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
