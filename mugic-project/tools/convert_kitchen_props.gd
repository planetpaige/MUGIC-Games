extends SceneTree
## Convert the copied Low Poly Kitchen Furniture package into editable scenes.
## Run from the repository root:
## Godot --headless --path mugic-project --script res://tools/convert_kitchen_props.gd
## Existing output files are preserved so rerunning keeps your scene/material edits.
## This package contains single-mesh, identity-transform prefabs. Other prefab
## structures require their own conversion of hierarchy and components.

const MODEL_DIR := "res://assets/Models"
const PREFAB_DIR := "res://assets/Prefabs"
const SCENE_DIR := "res://scenes/props"
const ATLAS_MATERIAL := "res://assets/Materials/KitchenAtlas.tres"
const TINT_MATERIAL := "res://assets/Materials/KitchenTint.tres"
const ATLAS_GUID := "4850475a8bb94bf4385629983f9535a0"
const TINT_GUID := "4e7255addec5a6c4292bb4427b555882"


func _initialize() -> void:
	convert.call_deferred()


func convert() -> void:
	var props: Array[Dictionary] = []
	for filename in DirAccess.get_files_at(PREFAB_DIR):
		if filename.get_extension() != "prefab":
			continue
		var prefab := FileAccess.get_file_as_string(PREFAB_DIR.path_join(filename))
		var model_path := MODEL_DIR.path_join(filename.get_basename() + ".obj")
		var mesh := load(model_path) as Mesh
		var tint := prefab.contains("guid: " + TINT_GUID)
		if not valid_prefab(prefab) or mesh == null or (
			not tint and not prefab.contains("guid: " + ATLAS_GUID)
		):
			push_error("Unsupported prefab or missing model: " + filename)
			quit(1)
			return
		props.append({"name": filename.get_basename(), "mesh": mesh, "tint": tint})
	if props.is_empty():
		push_error("No kitchen prefabs found in " + PREFAB_DIR)
		quit(1)
		return

	var atlas := load("res://assets/Textures/V_LowPoly_tex.png") as Texture2D
	var mask := load("res://assets/Textures/MaskLowPoly.png") as Texture2D
	var shader := load("res://assets/Materials/KitchenTint.gdshader") as Shader
	if atlas == null or mask == null or shader == null:
		push_error("Kitchen textures or tint shader could not be loaded.")
		quit(1)
		return
	var atlas_material := StandardMaterial3D.new()
	atlas_material.resource_name = "Kitchen atlas"
	atlas_material.albedo_texture = atlas
	atlas_material.roughness = 1.0
	atlas_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tint_material := ShaderMaterial.new()
	tint_material.resource_name = "Kitchen cabinet colors"
	tint_material.shader = shader
	tint_material.set_shader_parameter("mask_texture", mask)
	# Unity's saved color values are linear. Godot source_color uniforms use sRGB.
	tint_material.set_shader_parameter("color_r", Color(0.3764706, 0.22300692, 0.06666666).linear_to_srgb())
	tint_material.set_shader_parameter("color_g", Color(0.1792453, 0.114187375, 0.10737807).linear_to_srgb())
	tint_material.set_shader_parameter("color_b", Color(0.3773585, 0.3773585, 0.3773585).linear_to_srgb())
	tint_material.set_shader_parameter("color_a", Color(0.1767088, 0.1792453, 0.17718709).linear_to_srgb())
	if not save_new(atlas_material, ATLAS_MATERIAL) or not save_new(tint_material, TINT_MATERIAL):
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(SCENE_DIR) != OK:
		push_error("Could not create " + SCENE_DIR)
		quit(1)
		return

	var created := 0
	for prop in props:
		var path := SCENE_DIR.path_join(prop["name"] + ".tscn")
		if FileAccess.file_exists(path):
			continue
		var node := Node3D.new()
		node.name = prop["name"]
		var visual := MeshInstance3D.new()
		visual.name = "Model"
		visual.mesh = prop["mesh"]
		visual.material_override = load(TINT_MATERIAL if prop["tint"] else ATLAS_MATERIAL)
		node.add_child(visual)
		visual.owner = node
		var scene := PackedScene.new()
		var result := scene.pack(node)
		node.free()
		if result != OK or not save_new(scene, path):
			push_error("Could not create scene: " + path)
			quit(1)
			return
		created += 1
	print("Kitchen props: %d created, %d existing scenes preserved." % [created, props.size() - created])
	quit()


func valid_prefab(prefab: String) -> bool:
	# Verify the simple prefab layout observed in this package before converting.
	var blocks := RegEx.create_from_string("(?m)^--- !u!(\\d+)")
	var types: Array[String] = []
	for block in blocks.search_all(prefab):
		types.append(block.get_string(1))
	if types != ["1", "4", "33", "23"]:
		return false
	var normalized := prefab.replace("-0", "0")
	return normalized.contains("m_LocalPosition: {x: 0, y: 0, z: 0}") \
		and normalized.contains("m_LocalRotation: {x: 0, y: 0, z: 0, w: 1}") \
		and normalized.contains("m_LocalScale: {x: 1, y: 1, z: 1}")


func save_new(resource: Resource, path: String) -> bool:
	if FileAccess.file_exists(path):
		return true
	var error := ResourceSaver.save(resource, path)
	if error != OK:
		push_error("Could not save %s (error %d)" % [path, error])
	return error == OK
