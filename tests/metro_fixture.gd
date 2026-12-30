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
