extends Node3D
## Interactive machinery. The illuminated button drives the moving part and
## the working light. A second press parks the equipment.

@export var instrument: MeshInstance3D
@export var panel_button: Marker3D
@export var angular_speed := Vector3.ZERO
@export var stroke := Vector3.ZERO
@export var cycle := 6.0
@export var duration := 18.0

var elapsed := 0.0
var active := false

@onready var button: Node3D = panel_button if panel_button else $Switch
@onready var part: Node3D = $Moving
@onready var home := part.transform
@onready var sound: AudioStreamPlayer3D = $Machinery
@onready var pinion := get_node_or_null("Pinion") as Node3D
@onready var signals := find_children("Aspect*", "Node3D", false, false)
@onready var projection := get_node_or_null("Projection") as Node3D


func _ready() -> void:
	sound.stream.loop = true
	set_running(false)


func operate(eyes: Camera3D) -> bool:
	# Legacy pedestals have their origin at the floor. Built-in buttons face local +Z.
	var target := button.global_position
	if panel_button:
		if button.to_local(eyes.global_position).z <= 0.0:
			return false
	else:
		target += Vector3.UP
	var offset := target - eyes.global_position
	var reach := 1.85 if panel_button else 2.8
	var alignment := 0.63 if panel_button else 0.33
	if (
		offset.length_squared() > reach * reach
		or -eyes.global_basis.z.dot(offset.normalized()) < alignment
	):
		return false
	set_running(not active)
	return true


func set_running(value: bool) -> void:
	active = value
	elapsed = 0.0
	part.transform = home
	if instrument:
		instrument.set_instance_shader_parameter(&"drive", Vector2.ZERO)
	if pinion:
		pinion.rotation.z = 0
	$TaskLight.visible = active
	$Pilot.visible = not active
	if projection:
		projection.visible = active
	for aspect in signals:
		aspect.visible = false
	if active:
		sound.play()
	else:
		sound.stop()
	set_process(active)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration or not is_visible_in_tree():
		set_running(false)
		return
	var travel := 0.5 - 0.5 * cos(TAU * elapsed / cycle)
	var offset := stroke * travel
	part.position = home.origin + offset
	if instrument:
		# Instruments read seconds and the signed stroke in metres along the moving axis.
		var distance := offset.y if stroke.y != 0.0 else offset.x
		instrument.set_instance_shader_parameter(&"drive", Vector2(elapsed, distance))
	if not angular_speed.is_zero_approx():
		part.basis = Basis.from_euler(angular_speed * elapsed) * home.basis
	if pinion:
		pinion.rotation.z = angular_speed.z * elapsed * pinion.get_meta("ratio")
	for aspect in signals:
		aspect.visible = aspect.get_meta("index") == int(elapsed / 1.5) % 3
