extends Node

signal look(delta: Vector2)
signal sit
signal interact
signal torch
signal pause_requested

# Distances are fractions of the shorter viewport side.
const SLOP := 0.02
const FULL_SPEED := 0.18
const HOLD := 0.35
const FAST_FORWARD_AREA := Rect2(0.35, 0.0, 0.3, 0.2)

var left := Finger.new()
var right := Finger.new()
var movement := Vector2.ZERO
var zoom := false
var fast_forward_index := -1


class Finger:
	var index := -1
	var start := Vector2.ZERO
	var last := Vector2.ZERO
	var dragged := false
	var age := 0.0

	func press(event: InputEventScreenTouch) -> void:
		index = event.index
		start = event.position
		last = start
		dragged = false
		age = 0.0


func _ready() -> void:
	get_viewport().size_changed.connect(reset)


func reset() -> void:
	left.index = -1
	right.index = -1
	fast_forward_index = -1
	movement = Vector2.ZERO
	zoom = false


func _notification(what: int) -> void:
	if (
		what
		in [
			NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED,
			NOTIFICATION_WM_WINDOW_FOCUS_OUT,
		]
	):
		reset()


func _physics_process(dt: float) -> void:
	if left.index >= 0:
		left.age += dt
	if right.index >= 0 and not get_tree().paused:
		right.age += dt
		if not right.dragged and right.age >= HOLD:
			zoom = true


func _press(event: InputEventScreenTouch, size: Vector2) -> void:
	if FAST_FORWARD_AREA.has_point(event.position / size):
		if fast_forward_index < 0 and not get_tree().paused:
			fast_forward_index = event.index
		return
	var finger := left if event.position.x < size.x * 0.5 else right
	if finger.index < 0:
		finger.press(event)


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var size := get_viewport().get_visible_rect().size
	var scale := minf(size.x, size.y)
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		_press(event, size)
		return
	if event.index == fast_forward_index:
		if event is InputEventScreenTouch:
			fast_forward_index = -1
		return

	# Keep the original role even after crossing the centre of the screen.
	var finger := left if event.index == left.index else right
	if event.index != finger.index:
		return
	var offset: Vector2 = (event.position - finger.start) / scale
	if offset.length() > SLOP:
		finger.dragged = true
	if event is InputEventScreenDrag:
		if not get_tree().paused:
			if finger == left:
				var strength := clampf(inverse_lerp(SLOP, FULL_SPEED, offset.length()), 0.0, 1.0)
				movement = offset.normalized() * strength
			elif finger.dragged or zoom:
				look.emit((event.position - finger.last) * PI / scale)
		finger.last = event.position
		return

	finger.index = -1
	if finger == left:
		movement = Vector2.ZERO
	else:
		zoom = false
	if event.canceled or finger.dragged or finger.age >= HOLD:
		return
	var origin := finger.start / size
	if origin.x < 0.2 and origin.y < 0.2:
		pause_requested.emit()
	elif not get_tree().paused:
		if origin.x > 0.8 and origin.y < 0.2:
			torch.emit()
		elif finger == left:
			sit.emit()
		else:
			interact.emit()
