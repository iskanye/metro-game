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
	unload_current_scene()
	# Let the dummy audio driver finish mixing before the engine stops.
	await create_timer(0.3).timeout
	if not running:
		push_error("The packed main scene did not advance")
		quit(1)
		return
	print("PCK smoke test passed")
	quit()
