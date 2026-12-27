extends Node3D

var elapsed := 0.0

@onready var fans := find_children("Rotor*", "Node3D", true, false)
@onready var lenses := find_children("Lens*", "MeshInstance3D", true, false)
@onready var sound: AudioStreamPlayer3D = $Machinery


func _ready() -> void:
	sound.stream.loop = true


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var active := (
		is_visible_in_tree()
		and camera != null
		and camera.global_position.distance_squared_to(sound.global_position) < 2250.0
	)
	if not active:
		if sound.playing:
			sound.stop()
		return
	if not sound.playing:
		sound.play()
	elapsed += delta
	for fan in fans:
		fan.rotate_z(delta * fan.get_meta("rpm") * PI / 30.0)
	for lens in lenses:
		var step: int = int((elapsed + lens.get_meta("delay")) / 2.5) % 4
		lens.visible = lens.get_meta("aspect") == [2, 1, 0, 0][step]
