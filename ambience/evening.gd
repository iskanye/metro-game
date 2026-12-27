extends Node3D

var sources: Array[AudioStreamPlayer3D] = []
var carriages: Array[Node3D] = []
var running := false
var clock := 0.0

@onready var wheel := get_node_or_null("FerrisWheel") as Node3D
@onready var beacon := get_node_or_null("Beacon") as Node3D


func _ready() -> void:
	if wheel:
		for gondola in wheel.get_children():
			if gondola.name.begins_with("Carriage"):
				carriages.append(gondola)
	for child in get_children():
		if child is AudioStreamPlayer3D:
			child.stream.loop = true
			sources.append(child)


func _process(delta: float) -> void:
	var game := get_tree().current_scene
	var camera := get_viewport().get_camera_3d()
	var active := is_visible_in_tree() and camera != null and game != null
	if active:
		active = camera.global_position.distance_squared_to(global_position) < 160.0 * 160.0
		active = active and not get_tree().paused
	if active != running:
		running = active
		for source in sources:
			if active and not source.playing:
				source.play(fmod(float(source.get_index()) * 4.37, source.stream.get_length()))
			source.stream_paused = not active
	if not running:
		return
	clock += delta
	if beacon:
		beacon.visible = fmod(clock, 3.75) < 2.85
	if wheel:
		wheel.rotation.z = fmod(clock * 0.049, TAU)
		for gondola in carriages:
			gondola.rotation.z = -wheel.rotation.z
