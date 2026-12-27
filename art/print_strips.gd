extends SceneTree
## Offline print run for all platform and carriage strips. No viewports in the game.

const Route := preload("res://rail/line.gd")
const RED := Color("df3129")
const INK := Color("18212c")
const PAPER := Color("fcfbf7")
const FIRST := Vector2(224, 318)
const STEP := Vector2(396, 0)

var sheet := SubViewport.new()
var ink := Node2D.new()
var font := SystemFont.new()


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Для печати схем нужен графический режим Godot.")
		quit(1)
		return
	font.font_names = PackedStringArray(["Arial", "Liberation Sans"])
	font.font_weight = 700
	font.oversampling = 2.0
	sheet.size = Vector2i(4096, 1024)
	sheet.disable_3d = true
	ink.scale = Vector2(2, 2)
	sheet.add_child(ink)
	root.add_child(sheet)
	print_all.call_deferred()


func print_all() -> void:
	await save_strip("route")
	for i in Route.NAMES.size():
		await save_strip("map%d" % i, i)
		for next in [i - 1, i + 1]:
			if next >= 0 and next < Route.NAMES.size():
				await save_strip("stop%d%d" % [i, next], i, next)
				await save_strip("run%d%d" % [i, next], i, next, true)
	quit()


func save_strip(key: String, here := -1, next := -1, moving := false) -> void:
	ink.draw.connect(draw_strip.bind(here, next, moving), CONNECT_ONE_SHOT)
	ink.queue_redraw()
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var page := sheet.get_texture().get_image()
	page.resize(2048, 512, Image.INTERPOLATE_BILINEAR)
	page.convert(Image.FORMAT_RGB8)
	if page.save_png("res://art/" + key + ".png") != OK:
		printerr("Не удалось сохранить схему " + key)
		quit(1)


func label(text: String, x: float, y: float, size: int, color := INK) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ink.draw_string(
		font, Vector2(x - width / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color
	)


func draw_strip(here: int, next: int, moving: bool) -> void:
	ink.draw_rect(Rect2(0, 0, 2048, 512), PAPER)
	ink.draw_circle(Vector2(71, 65), 42, RED)
	label("1", 71, 84, 55, PAPER)
	label("Вечерняя линия", 339, 83, 49)
	if next >= 0:
		label(("Следующая — " if moving else "Далее — ") + Route.NAMES[next], 1015, 83, 46)
		if moving:
			label("Двери слева" if Route.is_island(next) else "Двери справа", 1790, 83, 43)
		else:
			var end: String = Route.NAMES[-1 if next > here else 0]
			var direction := "Конечная" if end == Route.NAMES[next] else "До станции «" + end + "»"
			label(direction, 1745, 81, 36)
	ink.draw_line(Vector2(36, 124), Vector2(2012, 124), Color("cbd1d3"), 3)
	ink.draw_line(FIRST, FIRST + STEP * (Route.NAMES.size() - 1), RED, 23)
	if next >= 0:
		var mid := FIRST + STEP * ((here + next) * 0.5)
		var dx := 30.0 * signi(next - here)
		var arrow := PackedVector2Array(
			[mid + Vector2(-dx, -32), mid + Vector2(dx, 0), mid + Vector2(-dx, 32)]
		)
		ink.draw_colored_polygon(arrow, RED)
	for i in Route.NAMES.size():
		var p := FIRST + STEP * i
		label(Route.NAMES[i], p.x, p.y - 66, 50)
		if i == here:
			ink.draw_circle(p, 43, INK)
			ink.draw_circle(p, 36, PAPER)
			label("Отправление" if moving else "Вы здесь", p.x, p.y + 100, 40)
		if i == next:
			label("Следующая", p.x, p.y + 100, 40, RED)
		ink.draw_circle(p, 30, RED)
		ink.draw_circle(p, 18, PAPER)
