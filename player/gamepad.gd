extends Node

signal sit
signal interact
signal torch
signal pause_requested
signal active_changed(active: bool)

const DEAD_ZONE := 0.2
const TURN_SPEED := Vector2(2.8, 2.0)

var device := -1
var focused := true
var fast_forward := false


func _ready() -> void:
	Input.joy_connection_changed.connect(_connection_changed)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		device = pads[0]


func _connection_changed(id: int, connected: bool) -> void:
	if connected and device < 0:
		_select(id)
	elif not connected and id == device:
		var pads := Input.get_connected_joypads()
		_select(-1 if pads.is_empty() else pads[0])


func _select(id: int) -> void:
	if device != id:
		reset()
		device = id
		active_changed.emit(device >= 0)


func _notification(what: int) -> void:
	if (
		what
		in [
			NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED,
		]
	):
		focused = false
		reset()
	elif (
		what
		in [
			NOTIFICATION_APPLICATION_FOCUS_IN,
			NOTIFICATION_WM_WINDOW_FOCUS_IN,
			NOTIFICATION_APPLICATION_RESUMED,
		]
	):
		focused = true


func _input(event: InputEvent) -> void:
	if not focused:
		return
	if event is InputEventJoypadMotion and absf(event.axis_value) > DEAD_ZONE:
		_select(event.device)
	if not event is InputEventJoypadButton:
		return
	if not event.pressed:
		if event.device == device:
			match event.button_index:
				JOY_BUTTON_B:
					$ExitHold.stop()
				JOY_BUTTON_RIGHT_SHOULDER:
					fast_forward = false
		return
	_select(event.device)
	if event.button_index == JOY_BUTTON_START:
		pause_requested.emit()
	elif get_tree().paused:
		if event.button_index == JOY_BUTTON_B:
			$ExitHold.start()
	else:
		match event.button_index:
			JOY_BUTTON_A:
				interact.emit()
			JOY_BUTTON_X:
				sit.emit()
			JOY_BUTTON_Y:
				torch.emit()
			JOY_BUTTON_RIGHT_SHOULDER:
				fast_forward = true


func reset() -> void:
	fast_forward = false
	$ExitHold.stop()


func _exit_if_paused() -> void:
	if get_tree().paused:
		get_tree().quit()


func _axis(axis: JoyAxis) -> float:
	return Input.get_joy_axis(device, axis) if focused and device >= 0 else 0.0


func _stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	var raw := Vector2(_axis(x), _axis(y))
	var strength := clampf(inverse_lerp(DEAD_ZONE, 1.0, raw.length()), 0.0, 1.0)
	return raw.normalized() * strength


func movement() -> Vector2:
	return _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)


func turn() -> Vector2:
	var stick := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	# Keep small adjustments precise without slowing a full turn.
	return stick * stick.length() * TURN_SPEED


func fast() -> bool:
	return _axis(JOY_AXIS_TRIGGER_RIGHT) > 0.5


func zoom() -> bool:
	return _axis(JOY_AXIS_TRIGGER_LEFT) > 0.5
