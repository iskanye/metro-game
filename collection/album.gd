extends Node3D

const Walker := preload("res://player/walker.gd")
const TOTAL := 15
const COMPLETE := (1 << TOTAL) - 1
const PER_STOP := 3
const SAVE := "user://berezhsk_album.cfg"

var save_path := SAVE
var mask := 0
var unsaved := false
var time := 0.0
var retry_delay := 0.0

@onready var walker: Walker = $"../Walker"
@onready var exhibits := get_tree().get_nodes_in_group("exhibits")
@onready var badges := $Badges.get_children()


func _ready() -> void:
	show_controls(walker.gamepad.device >= 0)
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		var value = cfg.get_value("album", "pins", 0)
		if typeof(value) == TYPE_INT and value >= 0 and value <= COMPLETE:
			mask = value
	refresh()


func show_controls(gamepad: bool) -> void:
	var guide := $Information/ControlsGuide
	guide.visible = gamepad or DisplayServer.is_touchscreen_available()
	$Information/KeyboardGuide.visible = not guide.visible
	$Information/ControlsGuide/Gamepad.visible = gamepad
	$Information/ControlsGuide/Touch.visible = not gamepad


func refresh() -> void:
	for i in badges.size():
		var found := has_pin(i)
		badges[i].visible = not found
		$Information.get_node("Pin%d" % i).visible = found
		$Information.get_node("Caption%d" % i).text = badges[i].get_meta(
			"story" if found else "hint"
		)
	$Information/Count.text = "%d / %d" % [count(), TOTAL]
	$Information/Pass.visible = full()
	$Information/Empty.visible = not full()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("album", "pins", mask)
	var tmp := save_path + ".new"
	unsaved = cfg.save(tmp) != OK or DirAccess.rename_absolute(tmp, save_path) != OK
	if unsaved:
		retry_delay = 10.0
		push_warning("Не удалось сохранить альбом.")


func retry_save() -> void:
	if unsaved:
		save()


func _exit_tree() -> void:
	retry_save()


func has_pin(i: int) -> bool:
	return (mask & (1 << i)) != 0


func count(station := -1) -> int:
	var total := 0
	for i in TOTAL:
		if has_pin(i) and (station < 0 or i / PER_STOP == station):
			total += 1
	return total


func full() -> bool:
	return mask == COMPLETE


func interact() -> void:
	if collect():
		return
	var item := nearby_exhibit()
	if item:
		item.activate()
		return
	if walker.riding or walker.seated:
		return
	for machine in get_tree().get_nodes_in_group("machines"):
		if machine.operate(walker.eyes):
			return


func nearby_exhibit() -> Node:
	var badge_index := (walker.station + 1) * PER_STOP - 1
	if walker.seated or walker.riding or walker.track >= 0 or not has_pin(badge_index):
		return null
	var point: Vector3 = badges[badge_index].global_position
	var eyes := walker.eyes
	var offset := point - eyes.global_position
	if offset.length_squared() > 7.84:
		return null
	if offset.length_squared() > 0.61 and -eyes.global_basis.z.dot(offset.normalized()) < 0.45:
		return null
	for item in exhibits:
		if (
			item.global_position.distance_squared_to(point) < 4.0
			and item.global_basis.z.dot(offset) < 0
		):
			return item
	return null


func target() -> int:
	if walker.riding != null or walker.track >= 0 or walker.seated:
		return -1
	var eye: Camera3D = walker.eyes
	for n in PER_STOP:
		var i: int = walker.station * PER_STOP + n
		if has_pin(i):
			continue
		var point: Vector3 = badges[i].global_position
		var diff := point - eye.global_position
		if diff.length_squared() > 5.29:
			continue
		if diff.length_squared() > 0.61 and -eye.global_basis.z.dot(diff.normalized()) < 0.52:
			continue
		var query := PhysicsRayQueryParameters3D.create(
			eye.global_position, point, Walker.PLATFORM_MASK, [walker.get_rid()]
		)
		if eye.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return i
	return -1


func collect() -> bool:
	var i := target()
	if i < 0:
		return false
	mask |= 1 << i
	badges[i].hide()
	save()
	refresh()
	if full():
		$Stamp.play()
	else:
		$Clasp.pitch_scale = 0.91 + 0.085 * (i % PER_STOP)
		$Clasp.play()
	return true


func _physics_process(dt: float) -> void:
	if get_tree().paused:
		return
	if unsaved:
		retry_delay -= dt
		if retry_delay <= 0.0:
			retry_delay = 10.0
			retry_save()
	time += dt
	for n in PER_STOP:
		var i: int = walker.station * PER_STOP + n
		if has_pin(i):
			continue
		var shine := pow(maxf(0.0, sin(time * 2.95 + i)), 4.0)
		var pin: Sprite3D = badges[i]
		pin.get_node("Glint").modulate.a = 0.24 + 0.76 * shine
		pin.get_node("Glow").light_energy = 0.69 + 0.85 * shine
