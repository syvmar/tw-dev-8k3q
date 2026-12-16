extends Node3D
# Effects: particle bursts, rings, beams, lightning, weapon slashes, orbs, darts, blades.

const MAXP := 700
var pm: MultiMeshInstance3D
var parts: Array = []        # {p, v, life, max, col, s}
var orb_mm: MultiMeshInstance3D
var shot_mm: MultiMeshInstance3D
var blade_mm: MultiMeshInstance3D
var transient: Array = []    # {node, t, max, kind}
var fx_mat: ShaderMaterial
var beam_mat: ShaderMaterial
var ring_mat: StandardMaterial3D
var slash_mat: ShaderMaterial

func _ready() -> void:
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = preload("res://shaders/fx.gdshader")
	beam_mat = ShaderMaterial.new()
	beam_mat.shader = preload("res://shaders/beam.gdshader")
	slash_mat = ShaderMaterial.new()
	slash_mat.shader = preload("res://shaders/telegraph.gdshader")
	pm = _mm(QuadMesh.new(), fx_mat, MAXP, true)
	var orb := SphereMesh.new()
	orb.radius = 0.14
	orb.height = 0.28
	orb.radial_segments = 8
	orb.rings = 4
	var om := StandardMaterial3D.new()
	om.albedo_color = Color(0.3, 1.0, 0.8)
	om.emission_enabled = true
	om.emission = Color(0.3, 1.0, 0.75)
	om.emission_energy_multiplier = 3.0
	om.vertex_color_use_as_albedo = true
	orb_mm = _mm(orb, om, 600, true)
	var dart := CapsuleMesh.new()
	dart.radius = 0.06
	dart.height = 0.6
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(1.0, 0.95, 0.8)
	dm.emission_enabled = true
	dm.emission = Color(1.0, 0.8, 0.5)
	dm.emission_energy_multiplier = 2.0
	dm.vertex_color_use_as_albedo = true
	shot_mm = _mm(dart, dm, 200, true)
	var blade := PrismMesh.new()
	blade.size = Vector3(0.45, 0.9, 0.12)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.45, 0.45)
	bm.emission_enabled = true
	bm.emission = Color(1.0, 0.35, 0.4)
	bm.emission_energy_multiplier = 2.5
	bm.metallic = 0.3
	bm.roughness = 0.25
	blade_mm = _mm(blade, bm, 12, false)

func _mm(mesh: Mesh, mat: Material, n: int, colors: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	add_child(mi)
	return mi

# ---------- particles ----------
func burst(p: Vector3, col: Color, n: int, spd: float) -> void:
	for i in n:
		if parts.size() >= MAXP:
			parts.pop_front()
		var v = Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)).normalized() * spd * randf_range(0.3, 1.0)
		var life = randf_range(0.35, 0.8)
		parts.append({"p": p, "v": v, "life": life, "max": life, "col": col, "s": randf_range(0.18, 0.4)})

func trail(p: Vector3, col: Color) -> void:
	burst(p, col, 10, 1.5)

func _process(dt: float) -> void:
	var mm = pm.multimesh
	var i := 0
	var keep := []
	for q in parts:
		q.life -= dt
		if q.life <= 0:
			continue
		q.v *= 1.0 - dt * 2.5
		q.v.y -= dt * 1.0
		q.p += q.v * dt
		keep.append(q)
		var k: float = q.life / q.max
		var s: float = q.s * (0.4 + k * 0.8)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), q.p))
		var c: Color = q.col
		c.a = k
		mm.set_instance_color(i, c)
		i += 1
	parts = keep
	mm.visible_instance_count = i
	# transient meshes (rings, beams, slashes)
	for t in transient:
		if t.get("delay", 0.0) > 0.0:
			t.delay -= dt
			continue
		t.t -= dt
		var k: float = clamp(t.t / t.max, 0.0, 1.0)
		var n: Node3D = t.node
		match t.kind:
			"ring":
				var r: float = t.r * (1.0 - k * k * 0.6)
				n.scale = Vector3(r, 1.0, r)
				(n as MeshInstance3D).transparency = 1.0 - k
			"beam", "bolt":
				(n as MeshInstance3D).set_instance_shader_parameter("tint", Color(t.col.r, t.col.g, t.col.b, k))
			"slash":
				(n as MeshInstance3D).set_instance_shader_parameter("tint", Color(t.col.r, t.col.g, t.col.b, k * 0.9))
				(n as MeshInstance3D).set_instance_shader_parameter("progress", 1.0)
			"death":
				n.position.y -= dt * 1.2
		if t.t <= 0:
			n.queue_free()
	transient = transient.filter(func(t): return t.t > 0)

# ---------- rings ----------
var _ring_mesh: TorusMesh
func ring(p: Vector3, r: float, col: Color) -> void:
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.9
		_ring_mesh.outer_radius = 1.0
		_ring_mesh.rings = 48
		_ring_mesh.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(col.r * 2.0, col.g * 2.0, col.b * 2.0, 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	add_child(mi)
	transient.append({"node": mi, "t": 0.35, "max": 0.35, "kind": "ring", "r": r})
	burst(p, col, int(clamp(r * 6, 6, 40)), r * 2.5)

# ---------- beams and lightning ----------
func _streak(a: Vector3, b: Vector3, w: float, col: Color, life: float, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	var l = a.distance_to(b)
	q.size = Vector2(w, l)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	mi.material_override = beam_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = (a + b) * 0.5
	var d = (b - a).normalized()
	mi.rotation.y = atan2(-d.x, -d.z)
	mi.set_instance_shader_parameter("tint", Color(col.r, col.g, col.b, 1.0))
	transient.append({"node": mi, "t": life, "max": life, "kind": kind, "col": col})

func beam(a: Vector3, b: Vector3, col: Color, life: float) -> void:
	_streak(a, b, 1.1, col, life, "beam")
	for i in 8:
		burst(a.lerp(b, randf()), col, 2, 1.5)

func bolt(a: Vector3, b: Vector3) -> void:
	# jagged lightning: three short segments
	var col := Color(0.7, 0.85, 1.0)
	var pts = [a]
	for i in 3:
		var t = (i + 1) / 4.0
		pts.append(a.lerp(b, t) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), randf_range(-0.3, 0.3)))
	pts.append(b)
	for i in pts.size() - 1:
		_streak(pts[i], pts[i + 1], 0.35, col, 0.22, "bolt")
	burst(b, col, 6, 2.0)

# ---------- weapon slash ----------
func slash(p: Vector3, dir: Vector2, reach: float, half: float, weapon: String) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1, 1)
	mi.mesh = q
	mi.material_override = slash_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(reach * 2.2, 1, reach * 2.2)
	mi.position = p
	mi.rotation.y = atan2(-dir.x, -dir.y)
	var col = Color(0.55, 0.95, 1.0) if weapon != "anchor" else Color(0.9, 0.95, 1.0)
	mi.set_instance_shader_parameter("shape", 1.0 if weapon != "harpoon" else 2.0)
	mi.set_instance_shader_parameter("half_angle", half)
	mi.set_instance_shader_parameter("progress", 1.0)
	mi.set_instance_shader_parameter("tint", col)
	if weapon == "harpoon":
		mi.scale = Vector3(0.6, 1, reach)
		mi.position = p + Vector3(dir.x, 0, dir.y) * reach * 0.5
	add_child(mi)
	transient.append({"node": mi, "t": 0.18, "max": 0.18, "kind": "slash", "col": col})

# ---------- death ----------
func death(n: Node3D, life: float, delay: float = 0.0) -> void:
	transient.append({"node": n, "t": life, "max": life, "kind": "death", "s0": n.scale, "delay": delay})

# ---------- orbs, darts, blades ----------
func draw_orbs(orbs: Array, t: float) -> void:
	var mm = orb_mm.multimesh
	var n: int = min(orbs.size(), mm.instance_count)
	for i in n:
		var o: Dictionary = orbs[i]
		var s = 1.6 if o.v >= 5 else 1.0
		var y = 0.35 + sin(t * 4.0 + i) * 0.08
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t * 2.0 + i).scaled(Vector3.ONE * s), Vector3(o.pos.x, y, o.pos.y)))
		mm.set_instance_color(i, Color(1.0, 0.85, 0.3) if o.v >= 5 else Color(0.3, 1.0, 0.8))
	mm.visible_instance_count = n

func draw_shots(shots: Array, t: float) -> void:
	var mm = shot_mm.multimesh
	var n: int = min(shots.size(), mm.instance_count)
	for i in n:
		var s: Dictionary = shots[i]
		var d: Vector2 = s.vel.normalized() if s.vel.length() > 0.01 else Vector2(0, 1)
		var b = Basis.looking_at(Vector3(d.x, 0, d.y), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		var y := 0.8
		var c := Color(1, 1, 1)
		if s.k == "bomb":
			var k: float = 1.0 - s.life / 0.45
			y = 0.8 + sin(k * PI) * 2.0
			b = b.scaled(Vector3(3.0, 0.8, 3.0))
			c = Color(0.3, 0.1, 0.5)
		mm.set_instance_transform(i, Transform3D(b, Vector3(s.pos.x, y, s.pos.y)))
		mm.set_instance_color(i, c)
	mm.visible_instance_count = n

func draw_blades(pos: Vector2, a0: float, n: int, rad: float) -> void:
	var mm = blade_mm.multimesh
	for i in n:
		var a = a0 + TAU * i / n
		var p = Vector3(pos.x + cos(a) * rad, 0.8, pos.y + sin(a) * rad)
		var b = Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, PI * 0.5)
		mm.set_instance_transform(i, Transform3D(b, p))
	mm.visible_instance_count = n
