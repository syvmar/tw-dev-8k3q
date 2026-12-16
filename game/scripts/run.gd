extends Node3D
# One dive through a level: world, player, enemies, skills, floors.

const HUD := preload("res://scripts/hud.gd")

var main: Node
var level := 0
var resume := false
var bot = false          # simulated input for tests
var headless = false     # no visuals (fast simulation)

var L: Dictionary
var B: Dictionary
var skin := ""
var floor_i := 1
var state := "play"
var time := 0.0
var floor_time := 0.0

# world size (half extents)
var AW := 22.0
var AH := 30.0
var rocks: Array = []     # {p:Vector2, r:float}

# player
var P := {}
var foes: Array = []
var orbs: Array = []
var shots: Array = []
var hazards: Array = []   # timed damage zones not owned by a foe (boss patterns)
var exit_open := false
var exit_pos = Vector2.ZERO
var quota := 0
var spawned := 0
var killed_floor := 0
var wave_t := 0.0
var boss: Dictionary = {}
var hit_floor := false
var stats = {"kills": 0, "dmg_taken": 0, "pearls": 0, "floors": 0, "deaths": 0}

# visuals
var world: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var player_node: Node3D
var player_model: Node3D
var hud
var fx
var models := {}
var tele_pool: Array = []
var lbl_pool: Array = []
var exit_node: MeshInstance3D
var shake := 0.0
var hitstop := 0.0
var grid := {}

var joy = Vector2.ZERO

func _ready() -> void:
	L = D.LEVELS[level]
	B = D.BIOMES[L.b]
	skin = D.GROUPS[L.g].skin
	if not headless:
		build_world()
		hud = HUD.new()
		hud.run = self
		add_child(hud)
	new_player()
	if resume and Save.d.run is Dictionary and int(Save.d.run.get("lv", -1)) == level:
		load_run(Save.d.run)
	start_floor()

# ======================================================================
# world
# ======================================================================
func build_world() -> void:
	world = Node3D.new()
	add_child(world)
	fx = preload("res://scripts/fx.gd").new()
	add_child(fx)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = B.fog
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = B.amb
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = B.fog
	env.fog_density = 0.012 if B.water else 0.004
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = B.sun
	sun.light_energy = 1.6
	sun.shadow_enabled = Save.d.opts.quality >= 1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_blur = 1.5
	sun.rotation_degrees = Vector3(-58, 28, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 40.0
	cam.near = 1.0
	cam.far = 90.0
	add_child(cam)
	cam.current = true
	models = Models.load_all()

func clear_floor_visuals() -> void:
	for c in world.get_children():
		c.queue_free()
	tele_pool.clear()
	lbl_pool.clear()
	exit_node = null

func build_floor_visuals() -> void:
	var gr := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(AW * 2 + 40, AH * 2 + 40)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	gr.mesh = pm
	gr.material_override = Look.ground_mat(B, Vector2(AW, AH))
	world.add_child(gr)
	# rocks and border
	for r in rocks:
		var n = Models.make("rock", models, skin, B)
		n.position = Vector3(r.p.x, 0, r.p.y)
		n.scale = Vector3.ONE * r.r * 1.05
		n.rotation.y = randf() * TAU
		world.add_child(n)
	# border ring of big rocks so the floor reads as an arena
	var per = 2.0 * (AW + AH) * 2.0
	var n_b = int(per / 3.2)
	for i in n_b:
		var t = float(i) / n_b
		var p = Look.perimeter(t, AW + 1.8, AH + 1.8)
		var bn = Models.make("rock", models, skin, B)
		bn.position = Vector3(p.x + randf_range(-0.8, 0.8), -0.2, p.y + randf_range(-0.8, 0.8))
		bn.scale = Vector3.ONE * randf_range(1.8, 3.2)
		bn.rotation.y = randf() * TAU
		world.add_child(bn)
	# scattered decoration (no collision)
	Look.scatter_deco(world, B, AW, AH, rocks, models, skin)
	if B.water:
		Look.add_rays(world, AW, AH)
		Look.add_snow(world, self)
	# danger marker pool
	for i in 48:
		var m := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(1, 1)
		m.mesh = q
		m.material_override = Look.tele_mat()
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
		tele_pool.append(m)
	for i in 40:
		var lb := Label3D.new()
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.font_size = 64
		lb.outline_size = 14
		lb.pixel_size = 0.006
		lb.visible = false
		lb.fixed_size = false
		world.add_child(lb)
		lbl_pool.append({"n": lb, "t": 0.0})

# ======================================================================
# player
# ======================================================================
func new_player() -> void:
	var gs = Save.gear_stats()
	var w: Dictionary = D.WEAPONS[gs.weapon]
	var hp = 100 + gs.hp + 15 * Save.up("vit")
	P = {
		"pos": Vector2.ZERO, "vel": Vector2.ZERO, "face": Vector2(0, -1),
		"hp": float(hp), "max": float(hp), "spd": 5.2 * (1.0 + gs.spd),
		"weapon": gs.weapon, "w": w, "atk": (1.0 + gs.atk + 0.08 * Save.up("might")),
		"swing_t": 0.3, "rate": w.rate, "reach": w.rng, "th": gs.th,
		"cdr": gs.cdr, "ward": gs.ward, "ward_up": gs.ward,
		"lvl": 1, "xp": 0, "need": 6,
		"sk": {}, "su": {}, "rel": {},
		"cd": {"dart": 0.5, "pulse": 1.0, "zap": 1.0, "shove": 0.0, "bomb": 2.0},
		"blade_a": 0.0, "flask": 1 + Save.up("flask"), "flask_max": 1 + Save.up("flask"),
		"inv": 0.0, "hold": 0.0, "holder": null, "kick": Vector2.ZERO,
		"regen_t": 0.0, "leech_n": 0, "wind": false, "magnet": 2.6, "pmul": 1.0,
		"start_pick": true,
	}
	if Save.up("relic") > 0:
		var commons := []
		for r in D.RELICS:
			if r.r == 0 and r.id != "breath":
				commons.append(r.id)
		apply_relic(commons[randi() % commons.size()])

func pstat(k: String) -> float:
	return float(P.get(k, 0))

func sk(k: String) -> bool:
	return P.sk.has(k)

func su(k: String) -> int:
	return int(P.su.get(k, 0))

func rel(k: String) -> int:
	return int(P.rel.get(k, 0))

func cd_mul() -> float:
	return (1.0 - P.cdr) * (0.75 if rel("eye") > 0 else 1.0)

# ======================================================================
# floors
# ======================================================================
func DD() -> float:
	var f: int = min(floor_i, L.floors)
	return L.d0 + (f - 1) * (L.d1 - L.d0) / float(max(1, L.floors - 1))

func is_boss_floor() -> bool:
	return L.bf.has(floor_i)

func start_floor() -> void:
	foes.clear()
	orbs.clear()
	shots.clear()
	hazards.clear()
	grid.clear()
	exit_open = false
	boss = {}
	hit_floor = false
	floor_time = 0.0
	killed_floor = 0
	spawned = 0
	P.pos = Vector2.ZERO
	P.vel = Vector2.ZERO
	P.hold = 0.0
	P.holder = null
	P.ward_up = P.ward or rel("ward") > 0
	if rel("pocket") > 0 and floor_i > 1:
		heal(15 * rel("pocket"))
	var bossf = is_boss_floor()
	if bossf:
		AW = 15.0
		AH = 19.0
	else:
		AW = 20.0 + min(DD(), 20.0) * 0.25
		AH = 28.0 + min(DD(), 20.0) * 0.3
	rocks.clear()
	var nr = 0 if bossf else 9 + randi() % 6
	var tries := 0
	while rocks.size() < nr and tries < 200:
		tries += 1
		var p := Vector2(randf_range(-AW + 3, AW - 3), randf_range(-AH + 3, AH - 3))
		if p.length() < 5.0:
			continue
		var r = randf_range(0.9, 2.0)
		var ok := true
		for o in rocks:
			if p.distance_to(o.p) < r + o.r + 3.0:
				ok = false
				break
		if ok:
			rocks.append({"p": p, "r": r})
	quota = int(28 + DD() * 7)
	wave_t = 1.2
	if not headless:
		clear_floor_visuals()
		build_floor_visuals()
		ensure_player_node()
		hud.floor_banner()
	if bossf:
		spawn_boss(L.bf[floor_i])
	state = "play"
	save_run()
	if P.start_pick and floor_i == 1:
		P.start_pick = false
		call_deferred("open_pick", "start")

func ensure_player_node() -> void:
	player_node = Node3D.new()
	world.add_child(player_node)
	player_model = Models.make("diver", models, "", B)
	player_node.add_child(player_model)
	player_ani = Anim.find(player_model)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.5, 0.95, 1.0)
	lamp.light_energy = 1.4 if B.water else 0.6
	lamp.omni_range = 6.0
	lamp.position = Vector3(0, 2.0, -0.6)
	player_node.add_child(lamp)
	exit_node = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(3.2, 3.2)
	exit_node.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/portal.gdshader")
	exit_node.material_override = m
	exit_node.visible = false
	exit_node.position.y = 0.04
	world.add_child(exit_node)

func next_floor() -> void:
	stats.floors += 1
	if floor_i >= L.floors:
		level_clear()
		return
	floor_i += 1
	if not headless:
		hud.fade(func(): start_floor())
	else:
		start_floor()

func open_exit() -> void:
	exit_open = true
	# just ahead of the player, clear of rocks
	var best = P.pos + Vector2(0, -3)
	for i in 16:
		var a = TAU * i / 16.0
		var p: Vector2 = P.pos + Vector2(cos(a), sin(a)) * 3.2
		if abs(p.x) < AW - 1.5 and abs(p.y) < AH - 1.5 and not in_rock(p, 1.4):
			best = p
			break
	exit_pos = best
	if exit_node:
		exit_node.visible = true
		exit_node.position = Vector3(best.x, 0.05, best.y)
		fx.burst(Vector3(best.x, 0.5, best.y), Color(0.4, 0.95, 1.0), 30, 4.0)
		hud.toast("The way down is open")
	if not hit_floor and floor_i >= 2:
		Save.feat("clean")

func level_clear() -> void:
	state = "clear"
	Save.d.lv.done[str(level)] = 1
	Save.d.lv.sel = min(level + 1, D.LEVELS.size() - 1)
	Save.d.run = null
	var bonus = 40 + level * 15
	Save.d.pearls += bonus
	stats.pearls += bonus
	var fid = {0: "lv1", 4: "lv5", 8: "lv9", 12: "lv13", 15: "lv16"}
	if fid.has(level):
		Save.feat(fid[level])
	Save.persist()
	if hud:
		hud.show_result(true)

func die() -> void:
	if P.wind == false and rel("wind") > 0:
		P.wind = true
		P.hp = P.max * 0.5
		P.inv = 2.0
		if hud:
			hud.toast("Second wind!")
		return
	state = "dead"
	stats.deaths += 1
	Save.d.run = null
	Save.persist()
	if hud:
		hud.show_result(false)

# ======================================================================
# saving a run (resume at the start of the current floor)
# ======================================================================
func save_run() -> void:
	if bot:
		return
	Save.d.run = {"lv": level, "floor": floor_i, "hp": P.hp, "max": P.max, "lvl": P.lvl, "xp": P.xp, "need": P.need,
		"sk": P.sk, "su": P.su, "rel": P.rel, "flask": P.flask, "flask_max": P.flask_max, "wind": P.wind,
		"pearls": stats.pearls, "kills": stats.kills}
	Save.persist()

func load_run(r: Dictionary) -> void:
	floor_i = int(r.floor)
	for k in ["hp", "max", "xp", "need"]:
		P[k] = float(r[k]) if k in ["hp", "max"] else int(r[k])
	P.lvl = int(r.lvl)
	P.sk = r.sk
	P.su = r.su
	P.rel = {}
	for id in r.rel:
		for i in int(r.rel[id]):
			apply_relic(id, true)
	P.flask = int(r.flask)
	P.flask_max = int(r.flask_max)
	P.wind = r.wind
	stats.pearls = int(r.pearls)
	stats.kills = int(r.kills)
	P.start_pick = false

func app_paused() -> void:
	if state == "play" and hud:
		hud.open_pause()

func back_pressed() -> void:
	if hud:
		hud.back()

func quit_to_menu() -> void:
	main.show_menu()

# ======================================================================
# enemies
# ======================================================================
func new_foe(t: String, pos: Vector2, elite: bool = false) -> Dictionary:
	var T: Dictionary = D.FOES[t]
	var dd = DD()
	var hpm = 1.0 + (dd - 1.0) * 0.16
	if T.get("boss", false):
		hpm = 1.0 + (dd - 1.0) * 0.09
	var hp = float(T.hp) * hpm * (3.0 if elite else 1.0)
	var f = {
		"t": t, "T": T, "pos": pos, "vel": Vector2.ZERO, "hp": hp, "max": hp, "r": float(T.r) * (1.25 if elite else 1.0),
		"spd": float(T.spd) * (1.0 + min(dd, 30.0) * 0.012) * randf_range(0.9, 1.1), "elite": elite,
		"dmgm": (1.0 + (dd - 1.0) * 0.07) * (1.4 if elite else 1.0),
		"cd": randf_range(0.4, 1.4), "wind": 0.0, "wind_max": 0.0, "aim": Vector2.ZERO, "aim_p": Vector2.ZERO,
		"tele": null, "flash": 0.0, "touch_t": 0.0, "hit_t": {}, "knock": Vector2.ZERO, "dead": false,
		"anim": randf() * 10.0, "life": 0.0, "lunge": 0.0, "stun": 0.0, "node": null, "meshes": [],
	}
	if T.has("atk") and T.atk.k != "none":
		f.atk = T.atk
	Save.see(t)
	if not headless:
		var n := Node3D.new()
		var mdl = Models.make(t, models, skin, B)
		n.add_child(mdl)
		var s = f.r / float(T.r)
		mdl.scale = Vector3.ONE * s * Models.scale_of(t)
		n.position = Vector3(pos.x, 0, pos.y)
		world.add_child(n)
		f.node = n
		f.model = mdl
		f.meshes = Models.overlay(mdl)
		f.ani = Anim.find(mdl)
		if elite:
			Models.set_rim(f.meshes, Color(1.0, 0.75, 0.2, 1.0))
		fx.burst(Vector3(pos.x, 0.3, pos.y), Color(0.7, 0.55, 1.0), 10, 2.0)
	foes.append(f)
	return f

func spawn_wave(dt: float) -> void:
	if not boss.is_empty():
		return
	var live := 0
	for f in foes:
		if not f.dead and f.t != "gold":
			live += 1
	if spawned >= quota:
		if live <= 3 and not exit_open:
			open_exit()
		return
	var cap = int(min(70.0, 14.0 + DD() * 2.6))
	wave_t -= dt
	if live == 0:
		wave_t = min(wave_t, 0.5)
	if wave_t > 0:
		return
	wave_t = max(1.4, 3.4 - DD() * 0.06)
	if live >= cap:
		return
	var n = int(min(min(3 + randi() % 3 + int(DD() * 0.35), quota - spawned), cap - live))
	# spawn just off screen around the player, in a clump
	var a = randf() * TAU
	var center = P.pos + Vector2(cos(a), sin(a)) * randf_range(10.0, 14.0)
	center.x = clamp(center.x, -AW + 1.5, AW - 1.5)
	center.y = clamp(center.y, -AH + 1.5, AH - 1.5)
	if center.distance_to(P.pos) < 7.0:
		center = P.pos - (center - P.pos).normalized() * 9.0
		center.x = clamp(center.x, -AW + 1.5, AW - 1.5)
		center.y = clamp(center.y, -AH + 1.5, AH - 1.5)
	var pool: Array = L.pool
	var elite_ch: float = clamp(0.01 + DD() * 0.006, 0.0, 0.18)
	for i in n:
		var p = center + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
		if in_rock(p, 0.8):
			continue
		var t: String = pool[randi() % pool.size()]
		new_foe(t, p, randf() < elite_ch)
		spawned += 1
	if randf() < 0.04 and floor_i > 1:
		var gp = P.pos + Vector2(randf_range(-8, 8), randf_range(-8, 8))
		if not in_rock(gp, 0.8) and abs(gp.x) < AW - 1 and abs(gp.y) < AH - 1:
			var g = new_foe("gold", gp)
			g.life = 0.0

func spawn_boss(t: String) -> void:
	var f = new_foe(t, Vector2(0, -AH * 0.45))
	f.boss = true
	f.phase = 0
	f.pat_t = 2.5
	f.pat = ""
	f.enraged = false
	boss = f
	quota = 0
	if hud:
		hud.boss_banner(D.foe_name(t, skin), D.FOES[t].d)
	shake = 0.8

func in_rock(p: Vector2, r: float) -> bool:
	for o in rocks:
		if p.distance_to(o.p) < o.r + r:
			return true
	return false

func collide_world(p: Vector2, r: float) -> Vector2:
	for o in rocks:
		var d: Vector2 = p - o.p
		var m = d.length()
		var mn: float = o.r + r
		if m < mn and m > 0.0001:
			p = o.p + d / m * mn
	p.x = clamp(p.x, -AW + r, AW - r)
	p.y = clamp(p.y, -AH + r, AH - r)
	return p

func build_grid() -> void:
	grid.clear()
	for f in foes:
		if f.dead:
			continue
		var k = Vector2i(floori(f.pos.x / 2.0), floori(f.pos.y / 2.0))
		if not grid.has(k):
			grid[k] = []
		grid[k].append(f)

func near(p: Vector2, r: float) -> Array:
	var out := []
	var c0 = Vector2i(floori((p.x - r) / 2.0), floori((p.y - r) / 2.0))
	var c1 = Vector2i(floori((p.x + r) / 2.0), floori((p.y + r) / 2.0))
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			var k = Vector2i(x, y)
			if grid.has(k):
				for f in grid[k]:
					if not f.dead and f.pos.distance_to(p) <= r + f.r:
						out.append(f)
	return out

func nearest(p: Vector2, maxd: float, exclude: Array = []) -> Dictionary:
	var best: Dictionary = {}
	var bd = maxd
	for f in foes:
		if f.dead or exclude.has(f) or f.t == "gold" and false:
			continue
		var d: float = f.pos.distance_to(p)
		if d < bd:
			bd = d
			best = f
	return best

func update_foes(dt: float) -> void:
	build_grid()
	for f in foes:
		if f.dead:
			continue
		f.life += dt
		f.flash = max(0.0, f.flash - dt * 5.0)
		f.lunge = max(0.0, f.lunge - dt * 3.0)
		if f.stun > 0:
			f.stun -= dt
		if f.get("boss", false):
			boss_ai(f, dt)
		else:
			foe_ai(f, dt)
		# knockback
		if f.knock.length() > 0.05:
			f.pos += f.knock * dt
			f.knock = f.knock.move_toward(Vector2.ZERO, dt * 18.0)
		# separation from neighbours
		var push = Vector2.ZERO
		for o in near(f.pos, f.r + 0.6):
			if o == f:
				continue
			var d: Vector2 = f.pos - o.pos
			var m = d.length()
			var mn: float = f.r + o.r
			if m < mn and m > 0.001:
				push += d / m * (mn - m)
		if not f.get("boss", false) and f.T.move != "still":
			f.pos += push * 0.5
		if f.T.move != "still" or f.get("boss", false):
			f.pos = collide_world(f.pos, f.r)
		# contact with the player
		var dp: Vector2 = P.pos - f.pos
		var dm = dp.length()
		var mn2: float = f.r + 0.45
		if dm < mn2 and dm > 0.001:
			P.pos += dp / dm * (mn2 - dm) * 0.6
			f.touch_t -= dt
			if f.touch_t <= 0 and f.t not in ["gold", "shrimp"]:
				f.touch_t = 0.8
				hurt_player(4.0 * f.dmgm * (2.0 if f.get("boss", false) else 1.0), f)
		# treasure crab digs away
		if f.t == "gold" and f.life > 9.0:
			f.dead = true
			if f.node:
				fx.burst(f.node.position, Color(0.9, 0.8, 0.5), 16, 2.5)
				f.node.queue_free()
	foes = foes.filter(func(x): return not x.dead or x.get("dying", 0.0) > 0.0)

func foe_ai(f: Dictionary, dt: float) -> void:
	var T: Dictionary = f.T
	var to: Vector2 = P.pos - f.pos
	var dist = to.length()
	var dir = to / max(dist, 0.001)
	var want = Vector2.ZERO
	var spd: float = f.spd
	match T.move:
		"chase", "drift":
			want = dir
		"keep":
			var k: float = T.get("keep", 5.0)
			if dist > k + 1.0:
				want = dir
			elif dist < k - 1.5:
				want = -dir
			else:
				want = Vector2(-dir.y, dir.x) * 0.5
		"flee":
			want = -dir
			spd *= 1.0 if dist < 7 else 0.4
		"heal":
			# stay near a hurt friend but away from the player
			var hurt := {}
			var bd := 99.0
			for o in foes:
				if o != f and not o.dead and o.hp < o.max and o.pos.distance_to(f.pos) < bd:
					bd = o.pos.distance_to(f.pos)
					hurt = o
			if dist < 4.0:
				want = -dir
			elif not hurt.is_empty():
				want = (hurt.pos - f.pos).normalized()
			f.cd -= dt
			if f.cd <= 0 and not hurt.is_empty() and bd < 4.0:
				f.cd = 1.0
				hurt.hp = min(hurt.max, hurt.hp + T.atk.dmg * f.dmgm)
				if fx:
					fx.beam(Vector3(f.pos.x, 0.6, f.pos.y), Vector3(hurt.pos.x, 0.6, hurt.pos.y), Color(0.4, 1.0, 0.5), 0.25)
			want = want
		"still":
			want = Vector2.ZERO
	# attacking
	if f.has("atk") and f.stun <= 0:
		var A: Dictionary = f.atk
		if f.wind > 0:
			want = Vector2.ZERO
			f.wind -= dt
			if A.k == "charge" or A.k == "line":
				pass
			if f.tele:
				set_tele(f.tele, 1.0 - f.wind / f.wind_max)
			if f.wind <= 0:
				resolve_attack(f)
		else:
			f.cd -= dt
			var rng: float = A.rng
			var trigger = dist < rng * (0.85 if A.k in ["arc", "ring", "grab", "burst"] else 1.0)
			if A.k == "cross":
				trigger = dist < rng and (abs(to.x) < 1.2 or abs(to.y) < 1.2)
			if f.cd <= 0 and trigger and P.hold <= 0:
				start_attack(f, dir)
	if f.T.move == "still":
		return
	var deep_mul := 1.0
	f.vel = f.vel.lerp(want * spd * deep_mul, clamp(dt * 6.0, 0.0, 1.0))
	f.pos += f.vel * dt
	if f.vel.length() > 0.2:
		f.face = f.vel.normalized()

func start_attack(f: Dictionary, dir: Vector2) -> void:
	var A: Dictionary = f.atk
	var wind: float = A.wind * max(0.62, 1.0 - DD() * 0.012)
	f.wind = wind
	f.wind_max = wind
	f.aim = dir
	f.aim_p = P.pos
	f.face = dir
	var shape := 0
	var size := 1.0
	var pos: Vector2 = f.pos
	match A.k:
		"arc":
			shape = 1
			size = A.rng
		"ring", "burst":
			shape = 0
			size = A.w
		"blast":
			shape = 0
			size = A.w
			pos = P.pos
		"line", "charge":
			shape = 2
		"grab":
			shape = 0
			size = A.rng
		"cross":
			shape = 3
	if shape == 3:
		f.tele = []
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			f.tele.append(get_tele(f.pos, d, 2, A.rng, A.w))
	elif shape == 2:
		f.tele = get_tele(f.pos, dir, 2, A.rng, A.w)
	elif shape == 1:
		f.tele = get_tele(pos, dir, 1, size, deg_to_rad(A.w) * 0.5)
	else:
		f.tele = get_tele(pos, dir, 0, size, 0)

func resolve_attack(f: Dictionary) -> void:
	var A: Dictionary = f.atk
	var dmg: float = A.dmg * f.dmgm
	var hit := false
	match A.k:
		"arc":
			var to: Vector2 = P.pos - f.pos
			if to.length() < A.rng + 0.4 and abs(rad_to_deg(f.aim.angle_to(to))) < A.w * 0.5 + 8:
				hit = true
			f.lunge = 1.0
		"ring":
			hit = P.pos.distance_to(f.pos) < A.w + 0.35
			if fx: fx.ring(Vector3(f.pos.x, 0.2, f.pos.y), A.w, Color(1.0, 0.5, 0.3))
		"burst":
			hit = P.pos.distance_to(f.pos) < A.w + 0.35
			if fx: fx.burst(Vector3(f.pos.x, 0.6, f.pos.y), Color(1.0, 0.8, 0.4), 30, 5.0)
			kill_foe(f, false)
		"blast":
			hit = P.pos.distance_to(f.aim_p) < A.w + 0.35
			if fx: fx.burst(Vector3(f.aim_p.x, 0.4, f.aim_p.y), Color(1.0, 0.9, 0.5), 24, 4.0)
		"line":
			hit = in_lane(P.pos, f.pos, f.aim, A.rng, A.w * 0.5 + 0.35)
			if fx: fx.beam(Vector3(f.pos.x, 0.7, f.pos.y), Vector3(f.pos.x + f.aim.x * A.rng, 0.7, f.pos.y + f.aim.y * A.rng), Color(0.5, 0.9, 1.0), 0.3)
		"charge":
			hit = in_lane(P.pos, f.pos, f.aim, A.rng, A.w * 0.5 + 0.35)
			var end: Vector2 = f.pos + f.aim * A.rng
			f.pos = collide_world(end, f.r)
			if fx: fx.trail(Vector3(f.pos.x, 0.5, f.pos.y), Color(0.8, 0.9, 1.0))
		"grab":
			if P.pos.distance_to(f.pos) < A.rng + 0.3 and P.hold <= 0:
				P.hold = A.get("hold", 1.0)
				P.holder = f
				f.squeeze = dmg
			f.lunge = 1.0
		"cross":
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				if in_lane(P.pos, f.pos, d, A.rng, A.w * 0.5 + 0.35):
					hit = true
				if fx: fx.beam(Vector3(f.pos.x, 0.6, f.pos.y), Vector3(f.pos.x + d.x * A.rng, 0.6, f.pos.y + d.y * A.rng), Color(1.0, 0.6, 0.3), 0.35)
	if hit:
		hurt_player(dmg, f)
		if A.has("knock"):
			P.kick = (P.pos - f.pos).normalized() * A.knock * 3.0
	free_tele(f)
	f.cd = A.cd * randf_range(0.85, 1.15)

func cancel_attack(f: Dictionary) -> void:
	if f.wind > 0:
		f.wind = 0
		free_tele(f)
		f.cd = max(f.cd, 0.8)

func in_lane(p: Vector2, o: Vector2, dir: Vector2, length: float, half_w: float) -> bool:
	var v = p - o
	var along = v.dot(dir)
	if along < -0.3 or along > length + 0.3:
		return false
	var side: float = abs(v.dot(Vector2(-dir.y, dir.x)))
	return side < half_w

# ---------- bosses ----------
func boss_ai(f: Dictionary, dt: float) -> void:
	var to: Vector2 = P.pos - f.pos
	var dist = to.length()
	var dir = to / max(dist, 0.001)
	if not f.enraged and f.hp < f.max * 0.5:
		f.enraged = true
		if hud: hud.toast(D.foe_name(f.t, skin) + " is enraged!")
		shake = 0.6
	var rage = 1.35 if f.enraged else 1.0
	# movement
	if f.T.move == "chase":
		f.vel = f.vel.lerp(dir * f.spd * rage, clamp(dt * 3.0, 0.0, 1.0)) if f.wind <= 0 else Vector2.ZERO
		f.pos += f.vel * dt
		f.face = dir
	elif f.T.move == "drift":
		var orbit := Vector2(-dir.y, dir.x)
		var want = orbit * 0.8 + dir * (0.6 if dist > 7 else -0.6)
		f.vel = f.vel.lerp(want.normalized() * f.spd * rage, clamp(dt * 2.0, 0.0, 1.0)) if f.wind <= 0 else Vector2.ZERO
		f.pos += f.vel * dt
		f.face = dir
	else:
		f.face = dir
	# pending pattern hazards resolve through the hazard list
	if f.wind > 0:
		f.wind -= dt
		if f.wind <= 0:
			f.pat = ""
		return
	f.pat_t -= dt * rage
	if f.pat_t > 0:
		return
	var dmg = 18.0 * f.dmgm
	match f.t:
		"king":
			var r = randi() % 3
			if r == 0 or dist < 4.0:
				hazard_circle(f.pos, 4.6, 1.0, dmg * 1.3, Color(1, 0.3, 0.1))
				f.wind = 1.1
			elif r == 1:
				for k in [-0.35, 0.0, 0.35]:
					hazard_lane(f.pos, dir.rotated(k), 16.0, 1.4, 0.9, dmg)
				f.wind = 1.0
			else:
				for k in 3 + (2 if f.enraged else 0):
					var a = randf() * TAU
					new_foe("crab", f.pos + Vector2(cos(a), sin(a)) * 3.0)
				f.wind = 0.8
			f.pat_t = 2.2
		"storm":
			var r = randi() % 3
			if r == 0:
				var base = randf() * TAU
				for k in 4:
					hazard_lane(f.pos, Vector2(cos(base + k * TAU / 4.0), sin(base + k * TAU / 4.0)), 18.0, 1.3, 1.0, dmg)
				f.wind = 1.1
			elif r == 1:
				for k in 6 + (3 if f.enraged else 0):
					var p: Vector2 = P.pos + Vector2(randf_range(-4, 4), randf_range(-4, 4))
					hazard_circle(p, 1.6, 0.9 + k * 0.08, dmg * 0.8, Color(0.6, 0.8, 1.0))
				hazard_circle(P.pos, 1.6, 0.9, dmg * 0.8, Color(0.6, 0.8, 1.0))
				f.wind = 1.0
			else:
				# blink away to the far side
				var np = -P.pos.normalized() * 8.0 if P.pos.length() > 0.5 else Vector2(0, -8)
				fx.burst(Vector3(f.pos.x, 1.0, f.pos.y), Color(0.6, 0.8, 1.0), 24, 4.0)
				f.pos = collide_world(np, f.r)
				f.stun = 1.6
				f.wind = 1.6
			f.pat_t = 2.0
		"maw":
			var r = randi() % 3
			if r == 0:
				var a0 = dir.angle() - 0.9
				for k in 5:
					hazard_lane(f.pos, Vector2.from_angle(a0 + k * 0.45), 22.0, 1.5, 0.9 + k * 0.25, dmg)
				f.wind = 2.0
			elif r == 1 and dist < 6.0:
				hazard_arc(f.pos, dir, 6.0, 1.3, 0.9, dmg * 1.5)
				f.wind = 1.0
			else:
				for k in 4 + (2 if f.enraged else 0):
					var pool: Array = L.pool
					var a = randf() * TAU
					new_foe(pool[randi() % pool.size()], f.pos + Vector2(cos(a), sin(a)) * 4.0)
				f.wind = 0.8
			f.pat_t = 2.3
		"kraken":
			var r = randi() % 3
			var tents := 0
			for o in foes:
				if o.t == "tent" and not o.dead:
					tents += 1
			if r == 0 and tents < 6:
				for k in 3:
					var a = randf() * TAU
					var p: Vector2 = P.pos + Vector2(cos(a), sin(a)) * randf_range(2.5, 4.0)
					if not in_rock(p, 0.6) and abs(p.x) < AW - 1 and abs(p.y) < AH - 1:
						new_foe("tent", p)
				f.wind = 0.8
			elif r == 1:
				for k in [-1, 0, 1]:
					var o: Vector2 = Vector2(-dir.y, dir.x) * k * 3.0
					hazard_lane(f.pos + o, dir, 20.0, 1.8, 1.1, dmg)
				f.wind = 1.2
			else:
				for k in 5:
					hazard_circle(P.pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), 1.8, 1.0 + k * 0.1, dmg, Color(0.5, 0.3, 0.9))
				f.wind = 1.1
			f.pat_t = 2.4
		"forge":
			var r = randi() % 3
			if r == 0:
				hazard_circle(f.pos, 7.0, 1.4, dmg * 1.4, Color(1, 0.4, 0.05))
				f.exposed = 3.4
				f.wind = 1.4
			elif r == 1:
				for k in 7:
					hazard_circle(P.pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)), 1.7, 1.0 + k * 0.12, dmg, Color(1, 0.5, 0.1))
				f.wind = 1.2
			else:
				for k in 2:
					var a = randf() * TAU
					var p: Vector2 = P.pos + Vector2(cos(a), sin(a)) * 5.0
					if not in_rock(p, 0.6) and abs(p.x) < AW - 1 and abs(p.y) < AH - 1:
						new_foe("worm", p)
				f.wind = 0.8
			f.pat_t = 2.4
	if f.has("exposed"):
		pass

func hazard_circle(p: Vector2, r: float, wind: float, dmg: float, col: Color) -> void:
	var h = {"k": "circle", "p": p, "r": r, "t": wind, "max": wind, "dmg": dmg, "col": col}
	h.tele = get_tele(p, Vector2(0, -1), 0, r, 0)
	hazards.append(h)

func hazard_lane(p: Vector2, dir: Vector2, length: float, w: float, wind: float, dmg: float) -> void:
	var h = {"k": "lane", "p": p, "dir": dir.normalized(), "len": length, "w": w, "t": wind, "max": wind, "dmg": dmg}
	h.tele = get_tele(p, h.dir, 2, length, w)
	hazards.append(h)

func hazard_arc(p: Vector2, dir: Vector2, r: float, half: float, wind: float, dmg: float) -> void:
	var h = {"k": "arc", "p": p, "dir": dir.normalized(), "r": r, "half": half, "t": wind, "max": wind, "dmg": dmg}
	h.tele = get_tele(p, h.dir, 1, r, half)
	hazards.append(h)

func update_hazards(dt: float) -> void:
	for h in hazards:
		h.t -= dt
		if h.tele:
			set_tele(h.tele, 1.0 - h.t / h.max)
		if h.t <= 0:
			var hit := false
			match h.k:
				"circle":
					hit = P.pos.distance_to(h.p) < h.r + 0.3
					if fx: fx.ring(Vector3(h.p.x, 0.2, h.p.y), h.r, h.get("col", Color(1, 0.5, 0.2)))
				"lane":
					hit = in_lane(P.pos, h.p, h.dir, h.len, h.w * 0.5 + 0.3)
					if fx: fx.beam(Vector3(h.p.x, 0.7, h.p.y), Vector3(h.p.x + h.dir.x * h.len, 0.7, h.p.y + h.dir.y * h.len), Color(0.6, 0.9, 1.0), 0.35)
				"arc":
					var to: Vector2 = P.pos - h.p
					hit = to.length() < h.r + 0.3 and abs(h.dir.angle_to(to)) < h.half
			if hit:
				hurt_player(h.dmg, null)
			if h.tele:
				release_tele(h.tele)
				h.tele = null
	hazards = hazards.filter(func(h): return h.t > 0)

# ---------- telegraph markers ----------
func get_tele(p: Vector2, dir: Vector2, shape: int, size: float, extra: float):
	if headless or tele_pool.is_empty():
		return {"dummy": true}
	var m: MeshInstance3D = null
	for t in tele_pool:
		if not t.visible:
			m = t
			break
	if m == null:
		return {"dummy": true}
	m.visible = true
	var yaw = atan2(-dir.x, -dir.y)
	m.rotation = Vector3(0, yaw, 0)
	m.set_instance_shader_parameter("shape", float(shape))
	m.set_instance_shader_parameter("progress", 0.0)
	m.set_instance_shader_parameter("tint", Color(1.0, 0.18, 0.08, 1.0))
	if shape == 0:
		m.scale = Vector3(size * 2, 1, size * 2)
		m.position = Vector3(p.x, 0.06, p.y)
	elif shape == 1:
		m.scale = Vector3(size * 2, 1, size * 2)
		m.position = Vector3(p.x, 0.06, p.y)
		m.set_instance_shader_parameter("half_angle", extra)
	else:
		m.scale = Vector3(extra, 1, size)
		m.position = Vector3(p.x + dir.x * size * 0.5, 0.06, p.y + dir.y * size * 0.5)
	return m

func set_tele(t, prog: float) -> void:
	if t is Array:
		for x in t:
			set_tele(x, prog)
		return
	if t is MeshInstance3D:
		t.set_instance_shader_parameter("progress", clamp(prog, 0.0, 1.0))

func release_tele(t) -> void:
	if t is Array:
		for x in t:
			release_tele(x)
		return
	if t is MeshInstance3D:
		t.visible = false

func free_tele(f: Dictionary) -> void:
	if f.tele != null:
		release_tele(f.tele)
		f.tele = null

# ======================================================================
# damage
# ======================================================================
func hurt_player(dmg: float, src) -> void:
	if state != "play" or P.inv > 0:
		return
	if P.ward_up:
		P.ward_up = false
		if fx: fx.ring(Vector3(P.pos.x, 0.8, P.pos.y), 1.5, Color(1.0, 0.9, 0.5))
		P.inv = 0.6
		return
	if rel("armor") > 0:
		dmg *= 0.8
	dmg = round(dmg)
	P.hp -= dmg
	P.hurt = true
	stats.dmg_taken += dmg
	hit_floor = true
	P.inv = 0.35
	if src is Dictionary and not src.is_empty():
		var th: float = P.th + 15 * rel("spines")
		if th > 0:
			damage_foe(src, th, false)
	if not headless:
		shake = max(shake, 0.35)
		hud.hurt_flash(clamp(dmg / 25.0, 0.3, 1.0))
		show_num(Vector3(P.pos.x, 2.2, P.pos.y), str(int(dmg)), Color(1.0, 0.3, 0.25), 1.2)
		if Save.d.opts.vibrate:
			Input.vibrate_handheld(40)
	if P.hp <= P.max * 0.3 and P.flask > 0:
		P.flask -= 1
		heal(P.max * 0.45)
		if hud: hud.toast("Flask!")
	if P.hp <= 0:
		P.hp = 0
		die()

func heal(n: float) -> void:
	P.hp = min(P.max, P.hp + n)
	if not headless and n >= 3:
		show_num(Vector3(P.pos.x, 2.4, P.pos.y), "+" + str(int(n)), Color(0.4, 1.0, 0.5), 1.0)

func damage_foe(f: Dictionary, dmg: float, crit_ok: bool = true, src: String = "") -> void:
	if f.dead:
		return
	var crit = crit_ok and randf() < 0.1
	if crit:
		dmg *= 2.0
	if f.T.has("armor"):
		dmg *= 1.0 - f.T.armor
	if f.t == "forge":
		dmg *= 2.0 if f.get("exposed", 0.0) > 0 else 0.5
	dmg = max(1.0, round(dmg))
	f.hp -= dmg
	f.flash = 1.0
	f.hurt = true
	if not headless:
		show_num(Vector3(f.pos.x, 1.6 + f.r, f.pos.y), str(int(dmg)), Color(1.0, 0.85, 0.3) if crit else Color(1, 1, 1), 1.25 if crit else 0.85)
	if f.hp <= 0:
		kill_foe(f, true)

func kill_foe(f: Dictionary, reward: bool) -> void:
	if f.dead:
		return
	f.dead = true
	free_tele(f)
	if P.holder == f:
		P.hold = 0
		P.holder = null
	if f.t == "tent" and not boss.is_empty() and not boss.dead:
		damage_foe(boss, boss.max * 0.08, false)
	if reward:
		stats.kills += 1
		killed_floor += 1
		Save.d.stats.kills = int(Save.d.stats.kills) + 1
		var xp: int = f.T.xp * (3 if f.elite else 1)
		drop_orbs(f.pos, xp)
		var pe = int(round(f.T.pearl * P.pmul * (3 if f.elite else 1)))
		if randf() < 0.3 or f.get("boss", false) or f.t == "gold":
			Save.d.pearls += pe
			stats.pearls += pe
		if f.t == "gold":
			Save.feat("gold")
		if rel("leech") > 0:
			P.leech_n += 1
			if P.leech_n >= 5:
				P.leech_n = 0
				heal(4 * rel("leech"))
		if rel("charge") > 0:
			for o in near(f.pos, 1.8):
				if o != f:
					damage_foe(o, 10.0 * P.atk, false)
			if fx: fx.ring(Vector3(f.pos.x, 0.3, f.pos.y), 1.8, Color(1.0, 0.6, 0.2))
		if f.T.has("split") and not f.get("child", false):
			for k in f.T.split:
				var c = new_foe(f.t, f.pos + Vector2(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6)))
				c.child = true
				c.hp *= 0.45
				c.max = c.hp
				c.r *= 0.7
				if c.node:
					c.node.scale = Vector3.ONE * 0.7
				spawned -= 0
	if f.get("boss", false):
		Save.d.stats.bosses = int(Save.d.stats.bosses) + 1
		Save.feat("b_" + f.t)
		for o in foes:
			if not o.dead and o != f:
				kill_foe(o, false)
		shake = 1.0
		if not headless:
			hud.toast(D.foe_name(f.t, skin) + " defeated!")
		call_deferred("boss_reward")
	if not headless and f.node:
		var col := Color(1.0, 0.6, 0.3)
		fx.burst(f.node.position + Vector3(0, 0.5, 0), col, 14 if not f.get("boss", false) else 80, 3.5)
		var an = f.get("ani")
		if an != null and an.has("death"):
			an.once("death", 1.3)
			for mi in f.meshes:
				mi.set_instance_shader_parameter("flash", 0.0)
				mi.set_instance_shader_parameter("windup", 0.0)
			fx.death(f.node, 0.6, an.length("death") / 1.3 + 0.5)
		else:
			fx.death(f.node, 0.35)
		f.node = null
	if Save.d.opts.vibrate and not headless and f.get("boss", false):
		Input.vibrate_handheld(120)

func boss_reward() -> void:
	# boss gear unlocks the anchor and harpoon
	for g in D.GEAR:
		if g.get("boss", "") == boss.t and not Save.d.gear.own.has(g.id):
			Save.d.gear.own[g.id] = 1
			if hud: hud.toast("New weapon: " + g.n)
	Save.persist()
	open_pick("boss")

func drop_orbs(p: Vector2, xp: int) -> void:
	var n: int = max(1, xp)
	var big = xp >= 5
	if big:
		n = int(ceil(xp / 5.0))
	for i in n:
		orbs.append({"pos": p + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)), "v": 5 if big else 1, "pull": false, "t": 0.0})

func update_orbs(dt: float) -> void:
	var mag: float = P.magnet * (1.0 + 0.5 * rel("magnet"))
	for o in orbs:
		o.t += dt
		var d: Vector2 = P.pos - o.pos
		var m = d.length()
		if m < mag or exit_open:
			o.pull = true
		if o.pull:
			o.pos += d / max(m, 0.01) * min(m, dt * (8.0 + o.t * 6.0))
			if m < 0.5:
				o.taken = true
				gain_xp(o.v)
	orbs = orbs.filter(func(o): return not o.get("taken", false))

func gain_xp(v: int) -> void:
	P.xp += v
	if P.xp >= P.need and state == "play":
		P.xp -= P.need
		P.lvl += 1
		P.need = int(6 + P.lvl * 4.5 + pow(P.lvl, 1.35))
		if P.lvl >= 20:
			Save.feat("lvl20")
		if fx and player_node:
			fx.ring(player_node.position + Vector3(0, 0.3, 0), 2.5, Color(1.0, 0.9, 0.4))
		open_pick("level")

# ======================================================================
# level-up / reward picks
# ======================================================================
func roll_options(why: String) -> Array:
	var opts := []
	var n = 3 + Save.up("keen")
	var cands := []
	var owned_sk = P.sk.size()
	for k in D.SKILLS:
		if not sk(k) and why != "boss":
			cands.append({"kind": "skill", "id": k, "w": 3.0 if owned_sk < 3 else 1.6})
	for k in P.sk:
		for s in D.SUPPORTS[k]:
			if su(s.id) < 5:
				cands.append({"kind": "support", "id": s.id, "sk": k, "w": 2.2})
	var luck = Save.up("luck")
	for r in D.RELICS:
		if rel(r.id) >= r.cap:
			continue
		if r.id == "breath" and P.hp > P.max * 0.6:
			continue
		var w = [1.0, 0.45 + 0.15 * luck, 0.18 + 0.08 * luck][r.r]
		if why == "boss":
			w = [0.4, 1.0, 0.8][r.r]
		elif why == "level":
			w *= 0.5
		cands.append({"kind": "relic", "id": r.id, "w": w})
	if why == "start":
		cands = cands.filter(func(c): return c.kind == "skill")
	while opts.size() < n and cands.size() > 0:
		var tot := 0.0
		for c in cands:
			tot += c.w
		var roll = randf() * tot
		for c in cands:
			roll -= c.w
			if roll <= 0:
				opts.append(c)
				cands.erase(c)
				break
	if opts.is_empty():
		opts.append({"kind": "heal", "id": "heal"})
	return opts

func open_pick(why: String) -> void:
	if state == "dead" or state == "clear":
		return
	var opts = roll_options(why)
	if bot or headless:
		# bot picks: skills first, then supports, then relics
		var best = opts[0]
		for o in opts:
			if o.kind == "skill":
				best = o
				break
		take_option(best)
		if why == "boss":
			next_floor()
		return
	state = "pick"
	hud.show_pick(why, opts, func(o):
		take_option(o)
		state = "play"
		if why == "boss":
			next_floor())

func take_option(o: Dictionary) -> void:
	match o.kind:
		"skill":
			P.sk[o.id] = 1
			if P.sk.size() >= 6:
				Save.feat("skills6")
		"support":
			P.su[o.id] = su(o.id) + 1
			if su(o.id) >= 5:
				Save.feat("max5")
		"relic":
			apply_relic(o.id)
		"heal":
			heal(P.max * 0.3)

func apply_relic(id: String, silent: bool = false) -> void:
	P.rel[id] = rel(id) + 1
	match id:
		"plating":
			P.max += 20
			if not silent: heal(20)
		"breath":
			if not silent: heal(P.max)
		"magnet":
			P.pmul += 0.5
		"flask":
			P.flask_max += 1
			P.flask = P.flask_max
		"fins":
			P.spd *= 1.08
		"whet":
			P.atk += 0.25
		"rhythm":
			P.rate *= 0.88
		"heart":
			P.max += 50
			if not silent: heal(P.max)
		"tines":
			P.reach *= 1.35
	if P.rel.size() >= 8:
		Save.feat("relic8")

func option_text(o: Dictionary) -> Dictionary:
	match o.kind:
		"skill":
			var s: Dictionary = D.SKILLS[o.id]
			return {"title": s.n, "tag": "New skill", "d": s.d, "icon": o.id}
		"support":
			for s in D.SUPPORTS[o.sk]:
				if s.id == o.id:
					var lv = su(o.id) + 1
					return {"title": s.n + " " + ["I", "II", "III", "IV", "V"][lv - 1], "tag": D.SKILLS[o.sk].n + " support", "d": s.d, "icon": o.sk}
		"relic":
			var r = D.relic(o.id)
			var have = rel(o.id)
			return {"title": r.n + ("" if have == 0 else " +" + str(have + 1)), "tag": D.RARITY[r.r] + " relic", "d": r.d, "icon": "relic", "r": r.r}
	return {"title": "Catch your breath", "tag": "", "d": "Heal 30% of your health.", "icon": "heal"}

# ======================================================================
# player actions: movement, weapon, skills
# ======================================================================
func update_player(dt: float) -> void:
	var inp = joy
	if bot:
		inp = bot_input()
	P.inv = max(0.0, P.inv - dt)
	if P.hold > 0:
		P.hold -= dt
		inp = Vector2.ZERO
		if P.hold <= 0 and P.holder != null:
			var h = P.holder
			P.holder = null
			if not h.dead and h.pos.distance_to(P.pos) < 3.0:
				hurt_player(h.get("squeeze", 15.0), h)
	var target = inp * P.spd
	P.vel = P.vel.lerp(target, clamp(dt * 12.0, 0.0, 1.0))
	P.pos += (P.vel + P.kick) * dt
	P.kick = P.kick.move_toward(Vector2.ZERO, dt * 30.0)
	P.pos = collide_world(P.pos, 0.45)
	if inp.length() > 0.1:
		P.face = inp.normalized()
	# regen
	if rel("pool") > 0:
		P.regen_t += dt
		if P.regen_t >= 1.0:
			P.regen_t -= 1.0
			P.hp = min(P.max, P.hp + rel("pool"))
	# exit
	if exit_open and P.pos.distance_to(exit_pos) < 1.2:
		state = "trans"
		next_floor()
		return
	weapon(dt)
	skills(dt)

func weapon(dt: float) -> void:
	P.swing_t -= dt
	if P.swing_t > 0:
		return
	var reach: float = P.reach
	var t = nearest(P.pos, reach + 0.6)
	if t.is_empty():
		P.swing_t = 0.05
		return
	P.swing_t = P.rate
	var dir: Vector2 = (t.pos - P.pos).normalized()
	P.face = dir
	P.swing_dir = dir
	P.swing_anim = 1.0
	var w: Dictionary = P.w
	var dmg: float = w.dmg * P.atk
	var half = deg_to_rad(w.arc) * 0.5
	build_grid()
	var hits := []
	for f in near(P.pos, reach + 0.6):
		var to: Vector2 = f.pos - P.pos
		if to.length() - f.r <= reach and (abs(dir.angle_to(to)) <= half or to.length() < f.r + 0.6):
			hits.append(f)
	for f in hits:
		damage_foe(f, dmg)
		if w.has("knock") and not f.get("boss", false):
			f.knock = (f.pos - P.pos).normalized() * w.knock * 3.0
			cancel_attack(f)
		if w.has("pull") and not f.get("boss", false) and f.pos.distance_to(P.pos) > 2.5:
			f.knock = (P.pos - f.pos).normalized() * w.pull * 3.0
	if rel("static") > 0 and hits.size() > 0:
		var o = nearest(hits[0].pos, 3.5, hits)
		if not o.is_empty():
			damage_foe(o, dmg * 0.5 * rel("static"), false)
			if fx: fx.bolt(Vector3(hits[0].pos.x, 0.8, hits[0].pos.y), Vector3(o.pos.x, 0.8, o.pos.y))
	if fx:
		fx.slash(Vector3(P.pos.x, 0.5, P.pos.y), dir, reach, half, P.weapon)
	if hits.size() > 0 and not headless:
		hitstop = 0.03

func skills(dt: float) -> void:
	var cm = cd_mul()
	for k in P.cd:
		P.cd[k] -= dt
	# coral blades
	if sk("blade"):
		var nb = 2 + su("bN")
		P.blade_a += dt * 3.4
		var rad := 2.1
		var dmg = 9.0 * (1.0 + 0.4 * su("bD")) * P.atk
		for i in nb:
			var a: float = P.blade_a + TAU * i / nb
			var bp: Vector2 = P.pos + Vector2(cos(a), sin(a)) * rad
			for f in near(bp, 0.45):
				var last: float = f.hit_t.get("blade", -9.0)
				if time - last > 0.45:
					f.hit_t["blade"] = time
					damage_foe(f, dmg, true, "blade")
	# spine darts
	if sk("dart") and P.cd.dart <= 0:
		var t = nearest(P.pos, 12.0)
		if not t.is_empty():
			P.cd.dart = 1.1 * cm
			for i in 1 + su("dN"):
				var a = (t.pos - P.pos).angle() + (i - su("dN") * 0.5) * 0.3
				shots.append({"pos": P.pos, "vel": Vector2.from_angle(a) * 11.0, "dmg": 13.0 * (1.0 + 0.4 * su("dD")) * P.atk, "life": 1.6, "home": true, "k": "dart"})
	# tide pulse
	if sk("pulse") and P.cd.pulse <= 0:
		P.cd.pulse = 3.0 * cm
		var r = 3.0 + 0.55 * su("pR")
		var dmg = 18.0 * (1.0 + 0.4 * su("pD")) * P.atk
		for f in near(P.pos, r):
			damage_foe(f, dmg, true, "pulse")
			if not f.get("boss", false):
				f.knock = (f.pos - P.pos).normalized() * 4.0
		if fx: fx.ring(Vector3(P.pos.x, 0.4, P.pos.y), r, Color(0.4, 0.9, 1.0))
	# static zap
	if sk("zap") and P.cd.zap <= 0:
		var t = nearest(P.pos, 8.0)
		if not t.is_empty():
			P.cd.zap = 2.2 * cm
			var dmg = 16.0 * (1.0 + 0.4 * su("zD")) * P.atk
			var chain = [t]
			var from: Vector2 = P.pos
			for i in 3 + su("zN"):
				var c: Dictionary = chain[-1]
				if fx: fx.bolt(Vector3(from.x, 0.9, from.y), Vector3(c.pos.x, 0.9, c.pos.y))
				from = c.pos
				damage_foe(c, dmg, true, "zap")
				var nx = nearest(c.pos, 4.5, chain)
				if nx.is_empty():
					break
				chain.append(nx)
	# tidal shove
	if sk("shove") and P.cd.shove <= 0:
		var r = 2.4 + 0.5 * su("sR")
		var close = near(P.pos, r)
		var threat := false
		for f in close:
			if f.wind > 0:
				threat = true
		if threat or close.size() >= 3:
			P.cd.shove = 2.8 * cm
			var dmg = 12.0 * (1.0 + 0.4 * su("sD")) * P.atk
			for f in close:
				damage_foe(f, dmg, false, "shove")
				if not f.get("boss", false):
					f.knock = (f.pos - P.pos).normalized() * (9.0 + 2.5 * su("sR"))
					cancel_attack(f)
					f.stun = 0.4
			if fx: fx.ring(Vector3(P.pos.x, 0.3, P.pos.y), r, Color(0.7, 1.0, 1.0))
	# ink bombs
	if sk("bomb") and P.cd.bomb <= 0:
		var best = Vector2.ZERO
		var bn := 0
		var r = 2.2 + 0.45 * su("kR")
		for f in foes:
			if f.dead or f.pos.distance_to(P.pos) > 8.0:
				continue
			var c = near(f.pos, r).size()
			if c > bn:
				bn = c
				best = f.pos
		if bn > 0:
			P.cd.bomb = 5.0 * cm
			shots.append({"pos": P.pos, "vel": (best - P.pos) / 0.45, "dmg": 30.0 * (1.0 + 0.4 * su("kD")) * P.atk, "life": 0.45, "k": "bomb", "r": r, "target": best})

func update_shots(dt: float) -> void:
	for s in shots:
		s.life -= dt
		if s.k == "dart":
			if s.get("home", false):
				var t = nearest(s.pos, 6.0)
				if not t.is_empty():
					var want: Vector2 = (t.pos - s.pos).normalized() * 11.0
					s.vel = s.vel.lerp(want, clamp(dt * 7.0, 0.0, 1.0))
			s.pos += s.vel * dt
			for f in near(s.pos, 0.3):
				damage_foe(f, s.dmg, true, "dart")
				s.life = 0
				break
			if in_rock(s.pos, 0.1):
				s.life = 0
		elif s.k == "bomb":
			s.pos += s.vel * dt
			if s.life <= 0:
				for f in near(s.target, s.r):
					damage_foe(f, s.dmg, true, "bomb")
					cancel_attack(f)
				if fx:
					fx.burst(Vector3(s.target.x, 0.4, s.target.y), Color(0.25, 0.1, 0.4), 26, 4.0)
					fx.ring(Vector3(s.target.x, 0.3, s.target.y), s.r, Color(0.6, 0.3, 1.0))
	shots = shots.filter(func(s): return s.life > 0)

# ======================================================================
# bot input (tests): flee threats, kite around, collect orbs, take the exit
# ======================================================================
var bot_skill := 1.0
func bot_input() -> Vector2:
	var v = Vector2.ZERO
	for f in foes:
		if f.dead or f.t == "gold":
			continue
		var d: Vector2 = P.pos - f.pos
		var m = d.length()
		var danger: float = 3.5 + (f.atk.rng if f.has("atk") and f.wind > 0 else 0.0)
		if m < danger:
			v += d.normalized() * (danger - m) / danger * (2.5 if f.wind > 0 else 1.0)
	for h in hazards:
		var d: Vector2 = P.pos - h.p
		if d.length() < h.get("r", 3.0) + 1.0:
			v += d.normalized() * 2.0
	v *= bot_skill
	# circle strafe to avoid corners
	var c = -P.pos / Vector2(AW, AH)
	v += c * 0.6
	if exit_open:
		v += (exit_pos - P.pos).normalized() * 2.0
	elif foes.size() > 0 and v.length() < 0.3:
		var t = nearest(P.pos, 99.0)
		if not t.is_empty():
			v += (t.pos - P.pos).normalized() * 0.8
	return v.limit_length(1.0) if v.length() > 0.05 else Vector2.ZERO

# ======================================================================
# main loop
# ======================================================================
func _process(delta: float) -> void:
	if headless:
		return
	var dt: float = min(delta, 0.05)
	if hitstop > 0:
		hitstop -= dt
		dt *= 0.15
	if state == "play":
		step(dt)
	update_visuals(delta)

func step(dt: float) -> void:
	time += dt
	floor_time += dt
	update_player(dt)
	if state != "play":
		return
	spawn_wave(dt)
	update_foes(dt)
	update_hazards(dt)
	update_shots(dt)
	update_orbs(dt)
	for f in foes:
		if f.get("exposed", 0.0) > 0:
			f.exposed -= dt

# ---------- visuals ----------
var cam_pos = Vector3.ZERO
var player_ani: Anim = null
func update_visuals(dt: float) -> void:
	if player_node == null:
		return
	time_vis += dt
	# player
	var pp := Vector3(P.pos.x, 0, P.pos.y)
	player_node.position = pp
	var yaw = atan2(-P.face.x, -P.face.y)
	player_node.rotation.y = lerp_angle(player_node.rotation.y, yaw, clamp(dt * 14.0, 0.0, 1.0))
	var spd: float = P.vel.length() / max(P.spd, 0.1)
	var sw: float = P.get("swing_anim", 0.0)
	P.swing_anim = max(0.0, sw - dt * 4.0)
	if player_ani != null:
		player_ani.tick(dt)
		if state == "dead":
			if not player_ani.dead:
				player_ani.once("death", 1.0)
		else:
			if sw >= 0.95 and P.get("swing_seen", 0.0) < 0.95:
				player_ani.once("attack", max(1.0, player_ani.length("attack") / max(P.rate, 0.2)))
			if P.get("hurt", false):
				P.hurt = false
				if player_ani.lock <= 0.0:
					player_ani.once("hit", 1.4)
			if spd > 0.15:
				player_ani.loop("move", clamp(spd * 1.15, 0.6, 1.6))
			else:
				player_ani.loop("idle", 1.0)
		P.swing_seen = sw
		player_model.position.y = 0.0
		player_model.rotation = Vector3.ZERO
	else:
		player_model.position.y = 0.12 + sin(time_vis * 3.0) * 0.05
		player_model.rotation.x = -spd * 0.28
		player_model.rotation.z = sin(time_vis * 9.0) * 0.06 * spd
		player_model.rotation.y = -sin(sw * PI) * 0.9
	if P.inv > 0 and int(time_vis * 20) % 2 == 0:
		player_model.visible = P.hold > 0 or true
	# foes
	for f in foes:
		if f.dead or f.node == null:
			continue
		var n: Node3D = f.node
		var yy := 0.0
		var T: Dictionary = f.T
		if T.move == "drift" or f.t in ["jelly", "storm"]:
			yy = 0.6 + sin(time_vis * 2.0 + f.anim) * 0.2
		n.position = Vector3(f.pos.x, yy, f.pos.y)
		var fd: Vector2 = f.get("face", Vector2(0, 1))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-fd.x, -fd.y), clamp(dt * 10.0, 0.0, 1.0))
		var mv: float = f.vel.length()
		var m: Node3D = f.model
		var wind_k := 0.0
		if f.wind > 0 and f.wind_max > 0:
			wind_k = 1.0 - f.wind / f.wind_max
		var base_s: float = f.r / float(T.r) * Models.scale_of(f.t)
		var an = f.get("ani")
		if an != null:
			an.tick(dt)
			if f.wind > 0 and f.wind_max > 0:
				if not f.get("atk_on", false):
					f.atk_on = true
					var al: float = an.length("attack")
					an.once("attack", clamp(al * 0.45 / f.wind_max, 0.4, 3.0))
			else:
				f.atk_on = false
			if f.get("hurt", false):
				f.hurt = false
				if an.lock <= 0.0:
					an.once("hit", 1.3)
			if mv > 0.25:
				an.loop("move", clamp(mv / max(float(T.spd), 0.5), 0.6, 2.0))
			else:
				an.loop("idle", 1.0)
			m.scale = Vector3.ONE * base_s
			m.position.z = -f.lunge * 0.5
		else:
			var sq = 1.0 + wind_k * 0.18 + sin(time_vis * 10.0 + f.anim) * 0.03 * min(mv, 1.0)
			m.scale = Vector3(base_s / sqrt(sq), base_s * sq, base_s / sqrt(sq))
			m.rotation.z = sin(time_vis * 12.0 + f.anim) * 0.07 * min(mv, 1.5)
			m.position.z = -f.lunge * 0.5
			m.rotation.x = -wind_k * 0.25 + f.lunge * 0.3
		for mi in f.meshes:
			mi.set_instance_shader_parameter("flash", f.flash)
			mi.set_instance_shader_parameter("windup", wind_k)
	# orbs and darts are drawn by fx
	fx.draw_orbs(orbs, time_vis)
	fx.draw_shots(shots, time_vis)
	if sk("blade"):
		fx.draw_blades(P.pos, P.blade_a, 2 + su("bN"), 2.1)
	else:
		fx.draw_blades(P.pos, 0, 0, 0)
	# exit
	if exit_node and exit_node.visible:
		exit_node.rotation.y += dt * 1.5
	# labels
	for l in lbl_pool:
		if l.t > 0:
			l.t -= dt
			var n: Label3D = l.n
			n.position.y += dt * 1.6
			n.modulate.a = clamp(l.t / 0.35, 0.0, 1.0)
			if l.t <= 0:
				n.visible = false
	# camera
	var target = pp + Vector3(0, 0, 0)
	cam_pos = cam_pos.lerp(target, clamp(dt * 6.0, 0.0, 1.0))
	var off := Vector3(0, 14.0, 9.0)
	var sh = Vector3.ZERO
	if shake > 0:
		shake = max(0.0, shake - dt * 1.8)
		sh = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.35
	cam.position = cam_pos + off + sh
	cam.look_at(cam_pos + Vector3(0, 0, 1.0), Vector3.UP)
	sun.position = cam_pos
	if hud:
		hud.update_hud()

var time_vis := 0.0

func show_num(p: Vector3, txt: String, col: Color, sc: float) -> void:
	for l in lbl_pool:
		if l.t <= 0:
			var n: Label3D = l.n
			n.text = txt
			n.modulate = col
			n.position = p + Vector3(randf_range(-0.3, 0.3), 0, 0)
			n.scale = Vector3.ONE * sc
			n.visible = true
			l.t = 0.7
			return

# ======================================================================
# headless simulation helper (tests)
# ======================================================================
func sim(seconds: float, dt: float = 1.0 / 30.0) -> void:
	var t := 0.0
	while t < seconds and state != "dead" and state != "clear":
		if state == "trans":
			state = "play"
		step(dt)
		t += dt
