extends Node3D

signal arrival
signal service_warning
signal next_station(index: int)

const Route := preload("res://rail/line.gd")

# Each run has an absolute slot. Only the nearest run on each track needs a model.
const INTERVAL := 72.0
const DWELL := 30.0
const TRAVEL := 148.0
const PERIOD := DWELL + TRAVEL
const RAMP := 16.0
const LOCK := 26.5
@export var line := 0

var side := 1
var phase := -1000.0
var serial := -999
var service := false
var stop := Route.ORIGIN
var boarding := false
var terminal := false
var leaves: Array[Node3D] = []
var gates: Array[StaticBody3D] = []
var maps: Array[MeshInstance3D] = []
var paper := StandardMaterial3D.new()
var printed := ""
var last_open := -1.0
var last_side := 0
var last_boarding := false
var warning_event := ""
var speed := 0.0
var boards: Array[Node] = []

@onready var cars: Array[Node3D] = [$Train/Car0, $Train/Car1, $Train/Car2]
@onready var direction := 1 if line == 0 else -1


func _ready() -> void:
	$Roll.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$Roll.stream.loop_end = int($Roll.stream.get_length() * $Roll.stream.mix_rate)
	for car in cars:
		for part in car.get_children():
			var tag: String = part.name
			if tag.begins_with("Leaf") or tag.begins_with("Fixed"):
				leaves.append(part)
				part.set_meta("closed", part.position.x)
				var opens_left := (
					tag.begins_with("LeafL") or (tag.begins_with("Fixed") and tag.ends_with("0"))
				)
				part.set_meta("shift", -0.81 if opens_left else 0.81)
			if tag.begins_with("Gate") or tag.begins_with("Back"):
				gates.append(part)
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for item in $Train.find_children("*", "MeshInstance3D", true, false):
		if item.is_in_group("route_maps"):
			maps.append(item)
			item.material_override = paper
	for item in get_tree().get_nodes_in_group("departures"):
		if item.get_meta("line") == line:
			boards.append(item)


func scheduled_time(clock: float, index: int) -> float:
	return clock + (4.0 if line == 0 else -23.0) - (index - Route.ORIGIN) * direction * PERIOD


func is_service(slot: int) -> bool:
	return posmod(slot, 5) == (3 if line == 0 else 0)


func distance_at(t: float) -> float:
	var top := Route.SPACING / (TRAVEL - RAMP)
	if t < RAMP:
		return top * t * t / (2 * RAMP)
	if TRAVEL - t < RAMP:
		return Route.SPACING - top * (TRAVEL - t) * (TRAVEL - t) / (2 * RAMP)
	return top * (t - RAMP * 0.5)


func open_doors(amount: float) -> void:
	if last_side == side and amount == last_open and last_boarding == boarding:
		return
	last_boarding = boarding
	last_side = side
	last_open = amount
	for leaf in leaves:
		leaf.position.x = (
			leaf.get_meta("closed")
			+ leaf.get_meta("shift") * (amount if leaf.position.z * side > 0 else 0.0)
		)
	for gate in gates:
		gate.collision_layer = 0 if gate.position.z * side > 0 and boarding else 1


func show_map() -> void:
	var dest := stop + (direction if phase >= 0 else -direction)
	var key := "map%d" % stop
	if phase < 0:
		key = "run%d%d" % [dest, stop] if dest in range(Route.NAMES.size()) else key
	elif not terminal:
		key = ("stop" if phase < DWELL else "run") + str(stop) + str(dest)
	if printed == key:
		return
	printed = key
	paper.albedo_texture = load("res://art/" + key + ".png")


func update_boards(clock: float, nearest: int) -> void:
	var t := scheduled_time(clock, nearest)
	var slot := floori(t / INTERVAL)
	var when := fposmod(t, INTERVAL)
	var at_end := nearest + direction not in range(Route.NAMES.size())
	var route: String = (
		"Конечная" if at_end else "До ст. «" + Route.NAMES[-1 if direction > 0 else 0] + "»"
	)
	var event := ""
	if when >= DWELL:
		if is_service(slot + 1):
			route = "Служебный поезд"
		var remaining := ceili(INTERVAL - when)
		event = "Прибытие   %02d:%02d" % [remaining / 60, remaining % 60]
	elif is_service(slot):
		route = "Служебный поезд"
		event = "Посадки нет"
	elif at_end:
		event = "Только высадка"
	elif when < 1.4:
		event = "Открытие дверей"
	elif when < LOCK - 1.8:
		event = "Отправление через %d с" % ceili(DWELL - when)
	else:
		event = "Двери закрываются"
	for board in boards:
		if board.get_meta("stop") == nearest:
			for face in ["Front", "Back"]:
				board.get_node(face).text = route
				board.get_node(face + "Time").text = event


func carriage_at(point: Vector3) -> Node3D:
	var x := to_local(point).x
	return cars[0] if x < -10.0 else (cars[2] if x > 10.0 else cars[1])


func align_train(x: float) -> void:
	transform = Transform3D(Route.orientation(line, x), Route.point(line, x))
	if service or not visible:
		return
	# Keep the gangways fixed at either end of the middle car.
	for end: int in [-1, 1]:
		var joint := Vector3.RIGHT * (10.0 * end)
		var heading := Route.orientation(line, x + 20.0 * end * basis.x.x)
		var turn := basis.transposed() * heading
		cars[end + 1].transform = Transform3D(turn, joint + turn * joint)


func tick(clock: float, nearest: int, observer: float, passenger_train: Node) -> void:
	var base := scheduled_time(clock, nearest)
	var slot := floori(base / INTERVAL)
	var closest := INF
	var x := 0.0
	var old_phase := phase
	var old_slot := serial
	var old_stop := stop
	stop = nearest
	for i in range(slot - 2, slot + 4):
		var t := base - i * INTERVAL
		if t < -TRAVEL or t >= PERIOD:
			continue
		var dx := 0.0
		if t < 0:
			dx = -distance_at(-t)
		elif t > DWELL:
			dx = distance_at(t - DWELL)
		var train_x := Route.station_x(nearest) + direction * dx
		if passenger_train == self and i != old_slot:
			continue
		if absf(observer - train_x) < closest:
			closest = absf(observer - train_x)
			phase = t
			serial = i
			x = train_x
	service = is_service(serial)
	side = direction * (-1 if Route.is_island(stop) else 1)
	terminal = stop + direction not in range(Route.NAMES.size())
	boarding = not service and phase >= 1.4 and phase < LOCK
	var approaching := phase < 0
	var travel_time := -phase if approaching else phase - DWELL
	speed = clampf(minf(travel_time, TRAVEL - travel_time) / RAMP, 0, 1)
	visible = closest < 229.0 and absf(x) < 5350.0
	align_train(x)
	$Train.visible = not service
	$Service.visible = service
	# Hidden static bodies still collide, so store the unused passenger consist below the line.
	$Train.position.y = -100.0 if service else 0.0
	var amount := smoothstep(0.0, 1.39, phase) * (1.0 - smoothstep(LOCK, 28.2, phase))
	open_doors(amount if not service else 0.0)
	if not service and visible:
		show_map()
	update_sounds(closest, old_phase, old_slot, old_stop, passenger_train)


func update_sounds(
	closest: float, old_phase: float, old_slot: int, old_stop: int, passenger_train: Node
) -> void:
	if speed > 0.01 and closest < 93.0:
		$Roll.volume_db = linear_to_db(0.17 * speed)
		$Roll.pitch_scale = 0.78 + 0.38 * speed
		if not $Roll.playing:
			$Roll.play()
	elif $Roll.playing:
		$Roll.stop()
	if closest >= 113.0:
		return
	var id := str(serial) + "_" + str(stop)
	if (
		service
		and phase >= -8.0
		and phase <= 26.0
		and warning_event != id
		and passenger_train == null
	):
		warning_event = id
		service_warning.emit()
	if old_slot != serial or old_stop != stop:
		return
	if old_phase < -5.0 and phase >= -5.0:
		$Brake.play()
	if old_phase < -19 and phase >= -19:
		arrival.emit()
	if service:
		return
	if old_phase < 0 and phase >= 0:
		$Door.play()
	if old_phase < LOCK - 2.8 and phase >= LOCK - 2.8:
		$Bell.play()
	if old_phase < LOCK and phase >= LOCK:
		$Door.play()
	if old_phase < DWELL and phase >= DWELL and passenger_train == self and not terminal:
		next_station.emit(stop + direction)
