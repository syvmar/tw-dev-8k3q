extends CanvasLayer
# In-dive interface: health, XP, floor, skills, joystick, picks, pause, results.

var run
var root: Control
var hp_bar: ProgressBar
var hp_lbl: Label
var xp_bar: ProgressBar
var lv_lbl: Label
var floor_lbl: Label
var foe_lbl: Label
var skill_row: HBoxContainer
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var boss_lbl: Label
var toast_lbl: Label
var toast_t := 0.0
var hurt: ColorRect
var fader: ColorRect
var modal: Control
var fps_lbl: Label
# joystick
var stick_on := false
var stick_id := -1
var stick_c = Vector2.ZERO
var stick_p = Vector2.ZERO
var stick_node: Control

func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = run.main.ui_theme if run.main else UI.make_theme()
	add_child(root)
	hurt = ColorRect.new()
	hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float k = 0.0; void fragment(){ vec2 d = UV - 0.5; float v = smoothstep(0.25, 0.75, length(d * vec2(1.0, 0.75))); COLOR = vec4(0.8, 0.05, 0.02, v * k); }"
	hm.shader = sh
	hurt.material = hm
	root.add_child(hurt)
	# top bar
	var top = UI.vbox(8)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 40
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var row = UI.hbox(14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(row)
	var hpv = UI.vbox(4)
	hpv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hpv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hpv)
	hp_bar = UI.bar(Color(0.9, 0.25, 0.25), 34)
	hpv.add_child(hp_bar)
	hp_lbl = UI.label("", 24, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_bar.add_child(hp_lbl)
	var xrow = UI.hbox(10)
	xrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hpv.add_child(xrow)
	lv_lbl = UI.label("Lv 1", 24, UI.GOLD, true)
	lv_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	xrow.add_child(lv_lbl)
	xp_bar = UI.bar(Color(0.3, 0.95, 0.8), 18)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xrow.add_child(xp_bar)
	var pause := Button.new()
	pause.text = "II"
	pause.custom_minimum_size = Vector2(96, 96)
	pause.pressed.connect(func(): open_pause())
	row.add_child(pause)
	var info = UI.hbox(10)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(info)
	floor_lbl = UI.label("", 26, UI.DIM, true)
	floor_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(floor_lbl)
	foe_lbl = UI.label("", 26, UI.DIM, true, HORIZONTAL_ALIGNMENT_RIGHT)
	foe_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	floor_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	floor_lbl.clip_text = true
	info.add_child(foe_lbl)
	skill_row = UI.hbox(8)
	skill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(skill_row)
	boss_box = UI.vbox(4)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(boss_box)
	boss_lbl = UI.label("", 28, Color(1, 0.6, 0.5), true, HORIZONTAL_ALIGNMENT_CENTER)
	boss_box.add_child(boss_lbl)
	boss_bar = UI.bar(Color(0.85, 0.15, 0.35), 26)
	boss_box.add_child(boss_bar)
	toast_lbl = UI.label("", 38, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER)
	toast_lbl.offset_left = -330
	toast_lbl.offset_right = 330
	toast_lbl.offset_top = -330
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_lbl)
	fps_lbl = UI.label("", 22, UI.DIM)
	fps_lbl.position = Vector2(24, 8)
	fps_lbl.visible = Save.d.opts.get("fps", false)
	root.add_child(fps_lbl)
	stick_node = Stick.new()
	stick_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	stick_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick_node.hud = self
	root.add_child(stick_node)
	fader = ColorRect.new()
	fader.color = Color(0, 0.02, 0.04, 0)
	fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fader)

func update_hud() -> void:
	var P: Dictionary = run.P
	hp_bar.max_value = P.max
	hp_bar.value = P.hp
	hp_lbl.text = "%d / %d" % [int(ceil(P.hp)), int(P.max)]
	xp_bar.max_value = P.need
	xp_bar.value = P.xp
	lv_lbl.text = "Lv %d" % P.lvl
	var hk = hurt.material.get_shader_parameter("k")
	if hk == null:
		hk = 0.0
	var low: float = 0.35 if P.hp < P.max * 0.3 else 0.0
	hurt.material.set_shader_parameter("k", max(low * (0.6 + 0.4 * sin(run.time_vis * 6.0)), hk - get_process_delta_time() * 2.5))
	if not run.boss.is_empty():
		boss_box.visible = not run.boss.dead
		boss_bar.max_value = run.boss.max
		boss_bar.value = max(0.0, run.boss.hp)
		foe_lbl.text = ""
	else:
		boss_box.visible = false
		var left: int = run.quota - run.spawned
		var live := 0
		for f in run.foes:
			if not f.dead:
				live += 1
		foe_lbl.text = "Way down open" if run.exit_open else "Enemies left %d" % (left + live)
	if toast_t > 0:
		toast_t -= get_process_delta_time()
		toast_lbl.modulate.a = clamp(toast_t / 0.4, 0.0, 1.0)
	if fps_lbl.visible:
		fps_lbl.text = "%d fps  %d foes" % [Engine.get_frames_per_second(), run.foes.size()]
	stick_node.queue_redraw()
	refresh_skills()

var _sk_sig := ""
func refresh_skills() -> void:
	var sig = str(run.P.sk.keys()) + str(run.P.su)
	if sig == _sk_sig:
		return
	_sk_sig = sig
	for c in skill_row.get_children():
		c.queue_free()
	for k in run.P.sk:
		var ic := Icon.new()
		ic.kind = k
		ic.col = UI.ACCENT
		ic.custom_minimum_size = Vector2(64, 64)
		skill_row.add_child(ic)

func floor_banner() -> void:
	var L: Dictionary = run.L
	floor_lbl.text = "%s  ·  Floor %d / %d" % [L.n, run.floor_i, L.floors]
	if not run.is_boss_floor():
		toast("Floor %d" % run.floor_i, 1.4)

func boss_banner(name: String, desc: String) -> void:
	boss_lbl.text = name
	toast(name, 2.4)
	Sfx.play("boss")

func toast(t: String, dur: float = 1.6) -> void:
	toast_lbl.text = t
	toast_t = dur
	toast_lbl.modulate.a = 1.0

func hurt_flash(k: float) -> void:
	hurt.material.set_shader_parameter("k", k)
	Sfx.play("hurt", -4.0)

func fade(mid: Callable) -> void:
	var tw = create_tween()
	tw.tween_property(fader, "color:a", 1.0, 0.35)
	tw.tween_callback(mid)
	tw.tween_property(fader, "color:a", 0.0, 0.45)
	Sfx.play("exit")

# ---------- joystick (floating, anywhere on screen) ----------
func _input(e: InputEvent) -> void:
	if modal != null:
		return
	if e is InputEventScreenTouch:
		if e.pressed and stick_id == -1:
			stick_id = e.index
			stick_c = e.position
			stick_p = e.position
			stick_on = true
		elif not e.pressed and e.index == stick_id:
			stick_id = -1
			stick_on = false
			run.joy = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == stick_id:
		stick_p = e.position
		var d = stick_p - stick_c
		var maxr := 110.0
		if d.length() > maxr:
			stick_c = stick_p - d.normalized() * maxr
			d = stick_p - stick_c
		var v = d / maxr
		run.joy = v if v.length() > 0.12 else Vector2.ZERO
	elif e is InputEventKey:
		var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		run.joy = k.normalized() if k.length() > 0 else Vector2.ZERO

class Stick extends Control:
	var hud
	func _draw() -> void:
		if not hud.stick_on:
			return
		draw_circle(hud.stick_c, 110, Color(0.4, 0.9, 1.0, 0.1))
		draw_arc(hud.stick_c, 110, 0, TAU, 48, Color(0.5, 0.95, 1.0, 0.4), 4, true)
		var p: Vector2 = hud.stick_c + (hud.stick_p - hud.stick_c).limit_length(110)
		draw_circle(p, 46, Color(0.6, 0.95, 1.0, 0.55))

# ---------- modals ----------
func _modal_base(title: String, sub: String = "") -> VBoxContainer:
	close_modal()
	stick_on = false
	stick_id = -1
	run.joy = Vector2.ZERO
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	modal = dim
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 30
	sc.offset_right = -30
	sc.offset_top = 140
	sc.offset_bottom = -60
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dim.add_child(sc)
	var v = UI.vbox(22)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(UI.label(title, 56, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	if sub != "":
		v.add_child(UI.label(sub, 28, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	dim.modulate.a = 0.0
	create_tween().tween_property(dim, "modulate:a", 1.0, 0.18)
	return v

func close_modal() -> void:
	if modal:
		modal.queue_free()
		modal = null

func show_pick(why: String, opts: Array, cb: Callable) -> void:
	var title = {"level": "Level up!", "boss": "Boss trophy", "start": "Choose your first skill"}.get(why, "Choose")
	var sub = {"level": "Pick one.", "boss": "Pick a reward, then dive on.", "start": "It fires by itself as you swim."}.get(why, "")
	var v = _modal_base(title, sub)
	Sfx.play("level")
	for o in opts:
		var t: Dictionary = run.option_text(o)
		var col = UI.ACCENT
		if o.kind == "relic":
			col = D.RCOL[t.get("r", 0)]
		elif o.kind == "skill":
			col = UI.GOLD
		var oo = o
		v.add_child(UI.card(t.title, t.tag, t.d, col, t.icon, func():
			close_modal()
			cb.call(oo)))

func open_pause() -> void:
	if run.state != "play":
		return
	run.state = "pause"
	var v = _modal_base("Paused", run.L.n + "  ·  Floor %d" % run.floor_i)
	var info := ""
	for k in run.P.sk:
		var lv := []
		for s in D.SUPPORTS[k]:
			lv.append("%s %d" % [s.n, run.su(s.id)])
		info += "%s  (%s)\n" % [D.SKILLS[k].n, ", ".join(lv)]
	for id in run.P.rel:
		info += "%s x%d\n" % [D.relic(id).n, run.P.rel[id]]
	if info != "":
		v.add_child(UI.label(info, 26, UI.TEXT))
	v.add_child(UI.button("Resume", func():
		close_modal()
		run.state = "play"))
	v.add_child(UI.button("Main menu (progress saved at floor start)", func():
		run.quit_to_menu()))

func back() -> void:
	if modal and run.state == "pause":
		close_modal()
		run.state = "play"
	elif run.state == "play":
		open_pause()

func show_result(win: bool) -> void:
	var title = "Level cleared!" if win else "You fell"
	var sub = (run.L.n + " is done. The next level is open.") if win else ("Floor %d of %d. The level starts over." % [run.floor_i, run.L.floors])
	var v = _modal_base(title, sub)
	Sfx.play("level" if win else "hurt")
	var s: Dictionary = run.stats
	v.add_child(UI.label("Enemies defeated: %d\nPearls earned: %d\nLevel reached: %d" % [s.kills, s.pearls, run.P.lvl], 30, UI.TEXT, false, HORIZONTAL_ALIGNMENT_CENTER))
	if win and run.level + 1 < D.LEVELS.size():
		v.add_child(UI.button("Next level: " + D.LEVELS[run.level + 1].n, func(): run.main.start_level(run.level + 1), "gold"))
	elif not win:
		v.add_child(UI.button("Try again", func(): run.main.start_level(run.level), "gold"))
	v.add_child(UI.button("Main menu", func(): run.quit_to_menu()))
