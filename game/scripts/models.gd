class_name Models
extends RefCounted
# Loads the Blender-made models (res://models/*.glb) and gives each creature an
# overlay material for hit flash / wind-up glow / elite rim.

const FLASH := preload("res://shaders/flash.gdshader")
static var _flash_mat: ShaderMaterial
static var _cache := {}

# model scale relative to the gameplay radius
const SCALE := {
	"diver": 1.0, "crab": 0.62, "eel": 0.7, "puff": 0.7, "urchin": 0.7, "jelly": 0.8, "star": 0.7,
	"mantis": 0.7, "shrimp": 0.6, "octo": 0.75, "brute": 0.75, "cuda": 0.7, "angler": 0.7,
	"worm": 0.7, "turtle": 0.75, "gold": 0.62, "tent": 0.8,
	"king": 1.5, "storm": 1.0, "maw": 1.0, "kraken": 1.0, "forge": 1.0, "rock": 1.0,
}

static func scale_of(t: String) -> float:
	return SCALE.get(t, 0.7)

static func load_all() -> Dictionary:
	if _cache.size() > 0:
		return _cache
	var dir = DirAccess.open("res://models")
	if dir:
		for f in dir.get_files():
			var fn = f.trim_suffix(".import").trim_suffix(".remap")
			if fn.ends_with(".glb") and not _cache.has(fn.get_basename()):
				var ps = load("res://models/" + fn)
				if ps:
					_cache[fn.get_basename()] = ps
	return _cache

static func make(t: String, models: Dictionary, skin: String, biome: Dictionary) -> Node3D:
	var key = t
	if skin != "" and models.has(t + "_" + skin):
		key = t + "_" + skin
	if t == "king" and not models.has("king") and models.has("crab"):
		key = "crab"
	if t == "gold" and models.has("gold") == false and models.has("crab"):
		key = "crab"
	if models.has(key):
		var n: Node3D = models[key].instantiate()
		_fix_mats(n)
		if t == "gold" and key == "crab":
			_tint(n, Color(1.0, 0.8, 0.2))
		return n
	return placeholder(t, biome)

static func _fix_mats(n: Node) -> void:
	# vertex-coloured surfaces (sculpted bodies) take their colour from the mesh
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi = m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(i)
			if mat is StandardMaterial3D and str(mat.resource_name).begins_with("vcol_"):
				mat.vertex_color_use_as_albedo = true
				mat.albedo_color = Color.WHITE

static func _tint(n: Node, c: Color) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.metallic = 0.8
		mat.roughness = 0.3
		(m as MeshInstance3D).material_override = mat

static func placeholder(t: String, biome: Dictionary) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var col = Color.from_hsv(float(hash(t) % 360) / 360.0, 0.6, 0.85)
	if t == "rock":
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 1.3
		sm.radial_segments = 10
		sm.rings = 6
		mi.mesh = sm
		mi.position.y = 0.2
		col = biome.get("rock", Color(0.4, 0.4, 0.45))
	else:
		var cm := CapsuleMesh.new()
		cm.radius = 0.6
		cm.height = 1.4
		mi.mesh = cm
		mi.position.y = 0.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.6
	mi.material_override = mat
	root.add_child(mi)
	return root

static func overlay(n: Node) -> Array:
	if _flash_mat == null:
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = FLASH
	var out := []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = _flash_mat
		out.append(m)
	return out

static func set_rim(meshes: Array, c: Color) -> void:
	for m in meshes:
		m.set_instance_shader_parameter("rim_col", c)
