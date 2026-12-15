extends Node
# App root: switches between the menu and a dive.

const RunScene := preload("res://scripts/run.gd")
const MenuScene := preload("res://scripts/menu.gd")

var cur: Node = null
var ui_theme: Theme

func _ready() -> void:
	randomize()
	ui_theme = UI.make_theme()
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var args := OS.get_cmdline_user_args()
	for t in ["--shots", "--sim"]:
		if t in args:
			var s = load("res://tests/%s.gd" % t.substr(2)).new()
			s.main = self
			add_child(s)
			return
	show_menu()
	Updater.check(self)

func clear() -> void:
	if cur:
		cur.queue_free()
		cur = null

func show_menu(tab: String = "dive") -> void:
	clear()
	var m = MenuScene.new()
	m.main = self
	m.start_tab = tab
	cur = m
	add_child(m)

func start_level(lv: int, resume: bool = false) -> void:
	clear()
	var r = RunScene.new()
	r.main = self
	r.level = lv
	r.resume = resume
	cur = r
	add_child(r)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if cur and cur.has_method("app_paused"):
			cur.app_paused()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if cur and cur.has_method("back_pressed"):
			cur.back_pressed()
