@tool
extends EditorScenePostImport


# GLB stores sRGB vertex colours for the paint, metal and upholstery.
func _post_import(scene: Node) -> Object:
	for part in scene.find_children("*", "MeshInstance3D", true, false):
		for index in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(index) as StandardMaterial3D
			if material:
				material.vertex_color_use_as_albedo = true
				material.vertex_color_is_srgb = true
	return scene
