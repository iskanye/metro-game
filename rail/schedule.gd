extends Node3D

signal arrival
signal service_warning
signal next_station(index: int)

const Route := preload("res://rail/line.gd")
const Stock := preload("res://rail/train.gd")
const CAB_LIGHTS := preload("res://shaders/cab_lights.gdshader")

# Each run has an absolute slot. Only the nearest run on each track needs a model.
const INTERVAL := 72.0
const DWELL := 30.0
const TRAVEL := 148.0
const PERIOD := DWELL + TRAVEL
const RAMP := 16.0
const ARRIVAL_LEAD := 16.0
const OPEN := 1.4
const LOCK := 26.5
const CLOSED := 28.2
const BELL := LOCK - 2.8
@export var line := 0

var side := 1
var phase := -1000.0
var serial := -999
var service := false
var stop := Route.ORIGIN
var boarding := false
var terminal := false
var maps: Array[MeshInstance3D] = []
var paper := StandardMaterial3D.new()
var printed := ""
var warning_event := Vector2i(-1, -1)
var speed := 0.0
var boards: Array[Node] = []
var board_station := -1
var board_route := ""
var board_event := ""

@onready var fleet: Array[Stock] = [$Archive, $Classic, $Lagoon]
@onready var stock: Stock = $Lagoon
@onready var service_slot := 3 if line == 0 else 0
@onready var direction := 1 if line == 0 else -1
@onready var destination: String = Route.NAMES[-1 if direction > 0 else 0]


func _ready() -> void:
	for model in fleet:
		model.set_numbers(line)
		configure_cab(model.get_node("Car0/Cab"), direction > 0, model.cab_paint)
		configure_cab(model.get_node("Car2/Cab"), direction < 0, model.cab_paint)
		park(model, model != stock)
	park($Service, true)
	configure_cab($Service/Inspection0/Cab, direction > 0)
	configure_cab($Service/Inspection1/Cab, direction < 0)
	$Roll.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$Roll.stream.loop_end = int($Roll.stream.get_length() * $Roll.stream.mix_rate)
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for item in get_tree().get_nodes_in_group("route_maps"):
		if is_ancestor_of(item):
			maps.append(item)
			item.material_override = paper
	for item in get_tree().get_nodes_in_group("departures"):
		if item.get_meta("line") == line:
			boards.append(item)
			item.get_node("FrontNumber").text = str(line + 1)
			item.get_node("BackNumber").text = str(line + 1)


func configure_cab(cab: Node3D, tail: bool, paint: Material = null) -> void:
	var label := cab.get_node_or_null("Destination") as Label3D
	if label:
		label.text = destination.to_upper()
		label.visible = not tail
	cab.get_node("Headlight").visible = not tail
	# Override the glass on the instance only. Both directions share the imported mesh.
	var body := cab.get_node("Body").get_child(0) as MeshInstance3D
	if paint:
		body.set_surface_override_material(0, paint)
	var glass := ShaderMaterial.new()
	glass.shader = CAB_LIGHTS
	glass.set_shader_parameter("tail", tail)
	body.set_surface_override_material(1, glass)


func scheduled_time(clock: float, index: int) -> float:
	return clock + (4.0 if line == 0 else -23.0) - (index - Route.ORIGIN) * direction * PERIOD


func is_service(slot: int) -> bool:
	return posmod(slot, 5) == service_slot


func park(vehicle: Node3D, parked: bool) -> void:
	# Invisible bodies still collide. Detach parked models from the moving transform.
	vehicle.visible = not parked
	vehicle.top_level = parked
	vehicle.transform = Transform3D(
		Basis.IDENTITY, Vector3.DOWN * 100.0 if parked else Vector3.ZERO
	)


func select_stock() -> void:
	if service:
		stock.open_doors(0.0, side, false)
		park(stock, true)
		park($Service, false)
		return
	if $Service.visible:
		park($Service, true)
	# Count passenger runs only, including slots before the start of the game.
	var passenger := serial - floori((serial - service_slot) / 5.0) - 1
	var model := fleet[posmod(passenger + line - 1, fleet.size())]
	if model != stock:
		stock.open_doors(0.0, side, false)
		park(stock, true)
		stock = model
	park(stock, false)


func distance_at(t: float) -> float:
	var top := Route.SPACING / (TRAVEL - RAMP)
	if t < RAMP:
		return top * t * t / (2 * RAMP)
	if TRAVEL - t < RAMP:
		return Route.SPACING - top * (TRAVEL - t) * (TRAVEL - t) / (2 * RAMP)
	return top * (t - RAMP * 0.5)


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
	var route := "Конечная" if at_end else destination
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
	elif when < OPEN:
		event = "Открытие дверей"
	elif when >= BELL and when < CLOSED:
		event = "Двери закрываются"
	else:
		event = "Отправление через %d с" % ceili(DWELL - when)
	if nearest == board_station and route == board_route and event == board_event:
		return
	board_station = nearest
	board_route = route
	board_event = event
	for board in boards:
		if board.get_meta("stop") == nearest:
			for face in ["Front", "Back"]:
				board.get_node(face).text = route
				board.get_node(face + "Time").text = event


func carriage_at(point: Vector3) -> Node3D:
	var x := to_local(point).x
	return stock.cars[0] if x < -10.0 else (stock.cars[2] if x > 10.0 else stock.cars[1])


func align_train(x: float) -> void:
	transform = Transform3D(Route.orientation(line, x), Route.point(line, x))
	if service or not visible:
		return
	# Keep the gangways fixed at either end of the middle car.
	for end: int in [-1, 1]:
		var joint := Vector3.RIGHT * (10.0 * end)
		var heading := Route.orientation(line, x + 20.0 * end * basis.x.x)
		var turn := basis.transposed() * heading
		stock.cars[end + 1].transform = Transform3D(turn, joint + turn * joint)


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
	boarding = not service and phase >= OPEN and phase < LOCK
	var approaching := phase < 0
	var travel_time := -phase if approaching else phase - DWELL
	speed = clampf(minf(travel_time, TRAVEL - travel_time) / RAMP, 0, 1)
	var in_view := closest < 229.0 and absf(x) < 5350.0
	# Don't invalidate every carriage and collider while standing at a platform.
	if serial != old_slot:
		select_stock()
	if x != position.x or visible != in_view or serial != old_slot:
		visible = in_view
		align_train(x)
	var amount := smoothstep(0.0, OPEN, phase) * (1.0 - smoothstep(LOCK, CLOSED, phase))
	if not service:
		stock.open_doors(amount, side, boarding)
	if not service and visible:
		show_map()
	var same_run := old_slot == serial and old_stop == stop
	update_sounds(closest, observer, old_phase if same_run else phase, passenger_train)


func update_sounds(
	closest: float, observer: float, old_phase: float, passenger_train: Node
) -> void:
	if speed > 0.01 and closest < 93.0:
		$Roll.volume_db = linear_to_db(0.17 * speed)
		$Roll.pitch_scale = 0.78 + 0.38 * speed
		if not $Roll.playing:
			$Roll.play()
	elif $Roll.playing:
		$Roll.stop()
	# At the start of braking the train is still 153 m from the platform centre.
	if old_phase < -ARRIVAL_LEAD and phase >= -ARRIVAL_LEAD:
		var on_platform := passenger_train == null and absf(observer - Route.station_x(stop)) <= 60
		if on_platform or passenger_train == self:
			arrival.emit()
	if closest >= 113.0:
		return
	var id := Vector2i(serial, stop)
	if (
		service
		and phase >= -8.0
		and phase <= 26.0
		and warning_event != id
		and passenger_train == null
	):
		warning_event = id
		service_warning.emit()
	if old_phase < -5.0 and phase >= -5.0:
		$Brake.play()
	if service:
		return
	if old_phase < 0 and phase >= 0:
		$Door.play()
	if old_phase < BELL and phase >= BELL:
		$Bell.play()
	if old_phase < LOCK and phase >= LOCK:
		$Door.play()
	if old_phase < DWELL and phase >= DWELL and passenger_train == self and not terminal:
		next_station.emit(stop + direction)
