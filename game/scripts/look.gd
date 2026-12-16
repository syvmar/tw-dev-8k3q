class_name Look
extends RefCounted
# Materials and scenery for a floor.

static var _tele: ShaderMaterial
static var _noise_a: NoiseTexture2D
static var _noise_b: NoiseTexture2D
static var _noise_n: NoiseTexture2D

static func _noise(freq: float, normal: bool, seamless: bool = true) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = seamless
	t.noise = n
	t.generate_mipmaps = true
	if normal:
		t.as_normal_map = true
		t.bump_strength = 6.0
	return t

static func ground_mat(B: Dictionary, arena: Vector2) -> ShaderMaterial:
	if _noise_a == null:
		_noise_a = _noise(0.006, false)
		_noise_b = _noise(0.02, false)
		_noise_n = _noise(0.03, true)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ground.gdshader")
	m.set_shader_parameter("col1", B.g1)
	m.set_shader_parameter("col2", B.g2)
	m.set_shader_parameter("noise_a", _noise_a)
	m.set_shader_parameter("noise_b", _noise_b)
	m.set_shader_parameter("noise_n", _noise_n)
	m.set_shader_parameter("caustic", B.caustic)
	m.set_shader_parameter("lava", 1.0 if B.get("lava", false) else 0.0)
	m.set_shader_parameter("ripple", 1.0 if B.water or B.has("dunes") else 0.3)
	m.set_shader_parameter("arena", arena)
	return m

static func tele_mat() -> ShaderMaterial:
	if _tele == null:
		_tele = ShaderMaterial.new()
		_tele.shader = preload("res://shaders/telegraph.gdshader")
		_tele.render_priority = 1
	return _tele

static func perimeter(t: float, w: float, h: float) -> Vector2:
	var per = 2.0 * (2 * w + 2 * h)
	var d = t * per
	if d < 2 * w: return Vector2(-w + d, -h)
	d -= 2 * w
	if d < 2 * h: return Vector2(w, -h + d)
	d -= 2 * h
	if d < 2 * w: return Vector2(w - d, h)
	d -= 2 * w
	return Vector2(-w, h - d)

static func scatter_deco(world: Node3D, B: Dictionary, AW: float, AH: float, rocks: Array, models: Dictionary, skin: String) -> void:
	var kinds: Array = B.deco
	var count = int(AW * AH * 0.05)
	# group by kind into MultiMesh when the model is a single mesh, else instance
	for i in count:
		var k: String = kinds[randi() % kinds.size()]
		var key = "deco_" + k
		var p := Vector2(randf_range(-AW - 6, AW + 6), randf_range(-AH - 6, AH + 6))
		var inside: bool = abs(p.x) < AW - 1 and abs(p.y) < AH - 1
		if inside and randf() < 0.6:
			continue
		var n: Node3D
		if models.has(key):
			n = models[key].instantiate()
		elif k == "rock":
			n = Models.placeholder("rock", B)
		else:
			continue
		n.position = Vector3(p.x, 0, p.y)
		n.rotation.y = randf() * TAU
		n.scale = Vector3.ONE * randf_range(0.6, 1.4)
		world.add_child(n)

static func add_rays(world: Node3D, AW: float, AH: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rays.gdshader")
	for i in 7:
		var q := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(randf_range(3.0, 6.0), 24.0)
		q.mesh = pm
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3(randf_range(-AW, AW), 9.0, randf_range(-AH, AH))
		q.rotation = Vector3(deg_to_rad(-30), randf() * TAU, deg_to_rad(20))
		world.add_child(q)

static func add_snow(world: Node3D, run) -> void:
	# drifting marine snow around the camera
	var p := GPUParticles3D.new()
	p.amount = 160
	p.lifetime = 8.0
	p.preprocess = 8.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(12, 4, 16)
	pm.gravity = Vector3(0, -0.15, 0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.3
	pm.direction = Vector3(1, 0, 0.3)
	pm.spread = 180
	pm.scale_min = 0.4
	pm.scale_max = 1.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.7, 0.95, 1.0, 0.45)
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gr
	gt.width = 32
	gt.height = 32
	sm.albedo_texture = gt
	q.material = sm
	p.draw_pass_1 = q
	p.position = Vector3(0, 3, 0)
	p.local_coords = false
	p.set_meta("follow", true)
	world.add_child(p)
	run.set_meta("snow", p)
