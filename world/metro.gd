extends Node3D

const Route := preload("res://rail/line.gd")
const Train := preload("res://rail/schedule.gd")
const Walker := preload("res://player/walker.gd")
const Soundscape := preload("res://sound/soundscape.gd")

var clock := 0.0
var last_visible := INF
var update_timer := 0.0

@onready var sections := get_tree().get_nodes_in_group("line_sections")
@onready var sun: DirectionalLight3D = $Evening/Sun
@onready var walker: Walker = $Walker
@onready var trains: Array[Train] = [$East, $West]
@onready var audio: Soundscape = $Audio


func _ready() -> void:
	# Only the exposed instances of shared scenes (tracks, benches) face the sun.
	for branch in get_tree().get_nodes_in_group("sunlit"):
		var meshes := branch.find_children("*", "GeometryInstance3D", true, false)
		for mesh: GeometryInstance3D in meshes:
			mesh.layers |= sun.light_cull_mask
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	run_line(0.0)


func update_view() -> void:
	var here := walker.position.x
	if absf(here - last_visible) > 15.0:
		last_visible = here
		var outdoors := false
		for section in sections:
			section.visible = absf(here - section.position.x) < 310
			if section.visible and section.is_in_group("viaduct"):
				outdoors = true
		sun.visible = outdoors
		$Line/Bridge.visible = absf(here - $Line/Bridge.position.x) < 450


func toggle_pause() -> void:
	var value := not get_tree().paused
	walker.touch.reset()
	walker.gamepad.cancel_exit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = value


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			toggle_pause()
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


func run_line(dt: float) -> void:
	clock += dt
	walker.station = Route.nearest_station(walker.position.x)
	update_timer -= dt
	for car in trains:
		var coach := car.carriage_at(walker.position) if walker.riding == car else car
		var before := coach.global_transform
		var was_open: bool = car.boarding
		car.tick(clock, walker.station, walker.position.x, walker.riding)
		if update_timer <= 0:
			car.update_boards(clock, walker.station)
		walker.follow_train(car, coach, before, was_open)
	if update_timer <= 0:
		update_timer = 0.24
	update_view()


func _physics_process(dt: float) -> void:
	if get_tree().paused:
		return
	run_line(dt)
	walker.advance(dt, clock, trains)
	audio.update_mix(dt, walker)
