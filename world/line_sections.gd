extends Node3D

const Section := preload("res://world/section.gd")


func _ready() -> void:
	var sections: Array[Section] = []
	var pending: Dictionary[String, PackedScene] = {}
	for marker in find_children("*", "Marker3D"):
		if marker is Section:
			sections.append(marker)
			# The dummy renderer can't create meshes concurrently.
			if DisplayServer.get_name() != "headless":
				if ResourceLoader.load_threaded_request(marker.scene_path) == OK:
					pending[marker.scene_path] = null
	for path in pending:
		pending[path] = ResourceLoader.load_threaded_get(path)
	# Keep map order and paths intact before the trains discover the departure boards.
	for section in sections:
		var scene: PackedScene = pending.get(section.scene_path)
		if not scene:
			scene = load(section.scene_path)
		var branch := scene.instantiate() as Node3D
		branch.name = section.name
		branch.transform = section.transform
		section.replace_by(branch)
		# replace_by copies the marker's empty scene path to the new root.
		branch.scene_file_path = section.scene_path
		section.free()
