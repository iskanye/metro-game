extends Node3D

@export var speed := 8.0


func _process(delta: float) -> void:
	if is_visible_in_tree() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		position.x = wrapf(position.x + speed * delta, -98.0, 98.0)
