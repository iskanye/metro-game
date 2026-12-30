extends SceneTree
## Run outside the exported pack and use its configured main scene.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var game := main.instantiate()
	game.get_node("Tour").save_path = OS.get_cmdline_user_args()[0]
	if change_scene_to_node(game) != OK:
		quit(1)
		return
	await scene_changed
	for frame in 30:
		await process_frame
	var running: bool = current_scene == game and game.clock > 0.0
	var controls := _check_controls(game)
	var timing := await _check_fast_forward(game)
	unload_current_scene()
	# Let the dummy audio driver finish mixing before the engine stops.
	await create_timer(0.3).timeout
	if not running:
		push_error("The packed main scene did not advance")
		quit(1)
		return
	if not controls:
		push_error("The packed game did not show the gamepad guide, pause and resume")
		quit(1)
		return
	if not timing:
		push_error("The packed game did not switch between normal and tenfold speed")
		quit(1)
		return
	print("PCK smoke test passed")
	quit()


func _check_controls(game: Node) -> bool:
	var start := InputEventJoypadButton.new()
	start.device = 5
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	root.push_input(start, true)
	var guide := game.get_node("Tour/Information/ControlsGuide/Gamepad") as Node3D
	var ready := paused and guide.is_visible_in_tree()
	for pressed in [true, false]:
		var tap := InputEventScreenTouch.new()
		tap.position = root.get_visible_rect().size * 0.1
		tap.pressed = pressed
		root.push_input(tap, true)
	return ready and not paused


func _check_fast_forward(game: Node) -> bool:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	var button := InputEventJoypadButton.new()
	button.device = 5
	button.button_index = JOY_BUTTON_RIGHT_SHOULDER
	var touch := InputEventScreenTouch.new()
	touch.position = root.get_visible_rect().size * Vector2(0.5, 0.1)
	await physics_frame
	for event in [key, button, touch]:
		for pressed in [true, false]:
			event.pressed = pressed
			root.push_input(event, true)
			var before: float = game.clock
			await physics_frame
			var rate: float = (game.clock - before) * Engine.physics_ticks_per_second
			if not is_equal_approx(rate, 10.0 if pressed else 1.0):
				return false
	return true
