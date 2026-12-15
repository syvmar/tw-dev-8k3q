extends Node
# Main menu: a lit 3D seabed with the diver behind tabs for Dive, Gear, Shrine, Codex and Feats.

var main
var start_tab := "dive"
var ui: CanvasLayer
var root: Control
var body: VBoxContainer
var pearls_lbl: Label
var tab_btns := {}
var tab := ""
var world: Node3D
var diver: Node3D
var t := 0.0
var models := {}

func _ready() -> void:
	build_backdrop()
	ui = CanvasLayer.new()
	add_child(ui)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = main.ui_theme
	ui.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; void fragment(){ float a = smoothstep(0.30, 0.55, UV.y) * 0.88; COLOR = vec4(0.01, 0.05, 0.08, a); }"
	sm.shader = sh
	shade.material = sm
	root.add_child(shade)
	# header
	var head := UI.vbox(0)
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 60
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)
	var title := UI.label("TIDEWARDEN", 84, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.1, 0.9))
	head.add_child(title)
	pearls_lbl = UI.label("", 34, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	pearls_lbl.add_theme_constant_override("outline_size", 8)
	pearls_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.1, 0.9))
	head.add_child(pearls_lbl)
	var gear_btn := Button.new()
	gear_btn.text = "Settings"
	gear_btn.add_theme_font_size_override("font_size", 26)
	gear_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear_btn.offset_left = -200
	gear_btn.offset_right = -20
	gear_btn.offset_top = 20
	gear_btn.offset_bottom = 90
	gear_btn.pressed.connect(func(): show_tab("settings"))
	root.add_child(gear_btn)
	# content area
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.anchor_top = 0.42
	sc.offset_left = 28
	sc.offset_right = -28
	sc.offset_bottom = -170
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	body = UI.vbox(18)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	# tab bar
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.box(Color(0.02, 0.07, 0.1, 0.97), 0))
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -150
	root.add_child(bar)
	var hb := UI.hbox(4)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hb)
	for tb in [["dive", "Dive", "dive"], ["gear", "Gear", "helm"], ["shrine", "Shrine", "shrine"], ["codex", "Codex", "codex"], ["feats", "Feats", "feats"]]:
		var b := TabButton.new()
		b.label = tb[1]
		b.kind = tb[2]
		b.custom_minimum_size = Vector2(130, 118)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = tb[0]
		b.pressed.connect(func(): show_tab(id))
		hb.add_child(b)
		tab_btns[id] = b
	Save.feat_earned.connect(_on_feat)
	show_tab(start_tab)

func _exit_tree() -> void:
	if Save.feat_earned.is_connected(_on_feat):
		Save.feat_earned.disconnect(_on_feat)

func _on_feat(f) -> void:
	toast("Feat: %s  +%d pearls" % [f.n, f.p])

func build_backdrop() -> void:
	world = Node3D.new()
	add_child(world)
	var B: Dictionary = D.BIOMES[D.LEVELS[clampi(int(Save.d.lv.sel), 0, D.LEVELS.size() - 1)].b]
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = B.fog.darkened(0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = B.amb
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = B.fog
	env.fog_density = 0.035
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = B.sun
	sun.light_energy = 1.6
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 20.0
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 38
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.position = Vector3(0, 2.2, 6.2)
	world.add_child(cam)
	cam.look_at(Vector3(0, 1.45, 0))
	var gr := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	pm.subdivide_width = 40
	pm.subdivide_depth = 40
	gr.mesh = pm
	gr.material_override = Look.ground_mat(B, Vector2(40, 40))
	world.add_child(gr)
	models = Models.load_all()
	diver = Models.make("diver", models, "", B)
	diver.rotation_degrees.y = 18
	world.add_child(diver)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var r := Models.make("rock", models, "", B)
		var a := rng.randf_range(0, TAU)
		var dist := rng.randf_range(3.0, 9.0)
		r.position = Vector3(cos(a) * dist, 0, -abs(sin(a)) * dist - 1.0)
		r.scale *= rng.randf_range(0.8, 2.2)
		r.rotation.y = rng.randf() * TAU
		world.add_child(r)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.55)
	lamp.light_energy = 1.4
	lamp.omni_range = 4.0
	lamp.position = Vector3(0.4, 2.2, 1.0)
	world.add_child(lamp)
	Look.add_rays(world, 14, 14)

func _process(dt: float) -> void:
	t += dt
	if diver:
		diver.position.y = 0.06 * sin(t * 1.6)
		diver.rotation_degrees.y = 18 + 6 * sin(t * 0.4)

func set_pearls() -> void:
	pearls_lbl.text = "%d pearls" % int(Save.d.pearls)

func clear_body() -> void:
	for c in body.get_children():
		c.queue_free()

func show_tab(id: String) -> void:
	tab = id
	for k in tab_btns:
		tab_btns[k].on = (k == id)
		tab_btns[k].queue_redraw()
	set_pearls()
	clear_body()
	match id:
		"dive": tab_dive()
		"gear": tab_gear()
		"shrine": tab_shrine()
		"codex": tab_codex()
		"feats": tab_feats()
		"settings": tab_settings()

func section(txt: String) -> void:
	var l := UI.label(txt, 30, UI.DIM, true)
	body.add_child(l)

func toast(txt: String) -> void:
	var l := UI.label(txt, 32, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.offset_left = -340
	l.offset_right = 340
	l.offset_top = -40
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.08))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

# ---------- Dive ----------
func unlocked(i: int) -> bool:
	return i == 0 or Save.d.lv.done.has(str(i - 1))

func tab_dive() -> void:
	var r = Save.d.run
	if r is Dictionary and r.has("lv"):
		var lv := int(r.lv)
		body.add_child(UI.button("Continue: %s, floor %d" % [D.LEVELS[lv].n, int(r.floor)], func(): main.start_level(lv, true), "gold"))
	var sel := clampi(int(Save.d.lv.sel), 0, D.LEVELS.size() - 1)
	var g := -1
	for i in D.LEVELS.size():
		var L: Dictionary = D.LEVELS[i]
		if L.g != g:
			g = L.g
			section(D.GROUPS[g].n)
		var ok := unlocked(i)
		var done: bool = Save.d.lv.done.has(str(i))
		var tag := "Cleared" if done else ("%d floors, %d bosses" % [L.floors, L.bf.size()] if ok else "Locked")
		var desc := "Clear %s to open." % D.LEVELS[i - 1].n if not ok else "Bosses: " + ", ".join(L.bf.values().map(func(b): return D.foe_name(b, D.GROUPS[L.g].skin)))
		var col := UI.GOLD if i == sel else (UI.ACCENT if ok else UI.DIM)
		var ii := i
		var c := UI.card(L.n, tag, desc, col, "dive", func():
			if not unlocked(ii):
				toast("Locked")
				return
			Save.d.lv.sel = ii
			Save.d.run = null
			Save.d.stats.runs = int(Save.d.stats.runs) + 1
			Save.persist()
			main.start_level(ii))
		if not ok:
			c.modulate = Color(1, 1, 1, 0.5)
		body.add_child(c)

# ---------- Gear ----------
func tab_gear() -> void:
	section("Equipped")
	for s in D.SLOTS:
		var g: Dictionary = D.gear(Save.d.gear.eq.get(s[0], ""))
		body.add_child(UI.card(g.n, s[1] + " · " + D.RARITY[g.r], D.gear_text(g), D.RCOL[g.r], s[0], func(): gear_slot(s[0])))
	section("Salvage crates")
	var row := UI.hbox(14)
	body.add_child(row)
	var b1 := UI.button("Open 1  (%d)" % D.PULL1, func(): do_pull(1, D.PULL1), "gold")
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b1)
	var b10 := UI.button("Open 10  (%d)" % D.PULL10, func(): do_pull(10, D.PULL10), "gold")
	b10.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b10)
	body.add_child(UI.label("Common %d%%  Rare %d%%  Epic %d%%  Legendary %d%%. Ten crates always include a Rare or better. Repeats give pearls back." % D.GODDS, 24, UI.DIM))
	var left := Save.bonus_left()
	body.add_child(UI.button("Daily bonus: +50 pearls  (%d left today)" % left if left > 0 else "Daily bonus used up, back tomorrow", func():
		if Save.claim_bonus():
			Sfx.play("coin")
			show_tab("gear")))

func gear_slot(slot: String) -> void:
	clear_body()
	body.add_child(UI.button("Back", func(): show_tab("gear"), "ghost"))
	for g in D.GEAR:
		if g.s != slot:
			continue
		var own: bool = Save.d.gear.own.has(g.id)
		var eq: bool = Save.d.gear.eq.get(slot, "") == g.id
		var tag := "Equipped" if eq else (D.RARITY[g.r] if own else ("From a boss" if g.has("boss") else "Not found yet"))
		var gg: Dictionary = g
		var c := UI.card(g.n if own else "???", tag, D.gear_text(g) if own else D.RARITY[g.r] + " gear.", D.RCOL[g.r], slot, func():
			if not Save.d.gear.own.has(gg.id):
				return
			Save.d.gear.eq[slot] = gg.id
			Save.persist()
			Sfx.play("pick")
			show_tab("gear"))
		if not own:
			c.modulate = Color(1, 1, 1, 0.45)
		body.add_child(c)

func do_pull(n: int, cost: int) -> void:
	if Save.d.pearls < cost:
		toast("Not enough pearls")
		return
	Save.d.pearls -= cost
	var res: Array = Save.pull(n)
	Sfx.play("coin")
	clear_body()
	set_pearls()
	section("You found")
	for r in res:
		var g: Dictionary = r.g
		if g.r == 3:
			Save.feat("gear_leg")
		body.add_child(UI.card(g.n, D.RARITY[g.r] + (" · repeat, +%d pearls" % r.refund if r.dup else " · new!"), D.gear_text(g), D.RCOL[g.r], g.s, func(): pass))
	body.add_child(UI.button("Done", func(): show_tab("gear"), "gold"))
	if Save.d.pearls >= 1000:
		Save.feat("rich")

# ---------- Shrine ----------
func tab_shrine() -> void:
	section("Permanent upgrades")
	for u in D.UPGRADES:
		var lv := Save.up(u.id)
		var maxed: bool = lv >= u.cost.size()
		var cost: int = 0 if maxed else int(u.cost[lv])
		var uu: Dictionary = u
		body.add_child(UI.card("%s  %d/%d" % [u.n, lv, u.cost.size()], "Maxed" if maxed else "%d pearls" % cost, u.d, UI.GOLD if not maxed else UI.DIM, "shrine", func():
			if maxed:
				return
			if Save.d.pearls < cost:
				toast("Not enough pearls")
				return
			Save.d.pearls -= cost
			Save.d.up[uu.id] = lv + 1
			Save.persist()
			Sfx.play("level")
			show_tab("shrine")))

# ---------- Codex ----------
func tab_codex() -> void:
	var n := 0
	for k in D.FOES:
		if k != "tent" and Save.d.seen.has(k):
			n += 1
	section("Creatures met: %d / %d" % [n, D.FOES.size() - 1])
	for k in D.FOES:
		if k == "tent":
			continue
		var f: Dictionary = D.FOES[k]
		var seen: bool = Save.d.seen.has(k)
		var tag := ("Boss · %d health" % f.hp) if f.get("boss", false) else ("%d health" % f.hp)
		var c := UI.card(f.n if seen else "???", tag if seen else "Not met yet", f.d if seen else "Dive deeper to meet it.", UI.RED if f.get("boss", false) else UI.ACCENT, "codex", func(): pass)
		if not seen:
			c.modulate = Color(1, 1, 1, 0.45)
		body.add_child(c)

# ---------- Feats ----------
func tab_feats() -> void:
	section("Feats earned: %d / %d" % [Save.d.feats.size(), D.FEATS.size()])
	for f in D.FEATS:
		var got: bool = Save.d.feats.has(f.id)
		var c := UI.card(f.n, ("Earned" if got else "+%d pearls" % f.p), f.d, UI.GOLD if got else UI.DIM, "feats", func(): pass)
		if not got:
			c.modulate = Color(1, 1, 1, 0.6)
		body.add_child(c)

# ---------- Settings ----------
func tab_settings() -> void:
	var o: Dictionary = Save.d.opts
	section("Settings")
	for it in [["sfx", "Sound effects"], ["vibrate", "Vibration"], ["fps", "Show frame rate"]]:
		var key: String = it[0]
		var cb := CheckButton.new()
		cb.text = it[1]
		cb.button_pressed = o.get(key, false)
		cb.add_theme_font_size_override("font_size", 32)
		cb.toggled.connect(func(v):
			o[key] = v
			Save.persist())
		body.add_child(cb)
	section("Graphics")
	var row := UI.hbox(10)
	body.add_child(row)
	for q in [[0, "Low"], [1, "Medium"], [2, "High"]]:
		var qq: int = q[0]
		var b := UI.button(q[1], func():
			o.quality = qq
			Save.persist()
			show_tab("settings"), "gold" if int(o.get("quality", 2)) == qq else "ghost")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	body.add_child(UI.label("Version %s" % D.VERSION, 24, UI.DIM))
	body.add_child(UI.button("Check for update", func(): Updater.check(main, true), "ghost"))

class TabButton extends Button:
	var label := ""
	var kind := ""
	var on := false
	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
	func _draw() -> void:
		var c := UI.GOLD if on else UI.DIM
		var ic := Rect2(size.x / 2 - 26, 8, 52, 52)
		Icon.draw_kind(self, kind, ic, c)
		UI.fonts()
		var f: Font = UI.font_b
		var fs := 24
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - w) / 2, 98), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
		if on:
			draw_rect(Rect2(size.x / 2 - 30, size.y - 8, 60, 5), c)
