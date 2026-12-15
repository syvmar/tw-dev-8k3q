extends Node
# Checks GitHub for a newer release and shows a notice with a download link.

const URL := "https://raw.githubusercontent.com/syvmar/tw-dev-8k3q/main/game/version.json"
var http: HTTPRequest
var host: Node
var manual := false

func check(h: Node, by_hand: bool = false) -> void:
	host = h
	manual = by_hand
	if http:
		http.queue_free()
	http = HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(_done)
	if http.request(URL + "?t=%d" % Time.get_unix_time_from_system()) != OK and manual:
		_note("Couldn't check for updates right now.", "")

func _done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if manual:
			_note("Couldn't check for updates right now.", "")
		return
	var j = JSON.parse_string(body.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		return
	var vc := int(j.get("code", 0))
	if vc <= D.VERSION_CODE:
		if manual:
			_note("You have the newest version (%s)." % D.VERSION, "")
		return
	if not manual and Save.d.skip_ver == str(j.get("version", "")):
		return
	_note("Version %s is out.\n%s" % [j.get("version", "?"), j.get("notes", "")], str(j.get("url", "")), str(j.get("version", "")))

func _note(txt: String, url: String, ver: String = "") -> void:
	if not is_instance_valid(host):
		return
	var layer := CanvasLayer.new()
	layer.layer = 20
	host.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0.03, 0.05, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.theme = UI.make_theme()
	layer.add_child(dim)
	var p := UI.panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(620, 0)
	p.offset_left = -310
	p.offset_right = 310
	p.offset_top = -220
	dim.add_child(p)
	var v := UI.vbox(20)
	p.add_child(v)
	v.add_child(UI.label(txt, 32, UI.TEXT, false, HORIZONTAL_ALIGNMENT_CENTER))
	if url.begins_with("https://github.com/"):
		v.add_child(UI.button("Download update", func():
			OS.shell_open(url)
			layer.queue_free(), "gold"))
		v.add_child(UI.button("Later", func():
			Save.d.skip_ver = ver
			Save.persist()
			layer.queue_free(), "ghost"))
	else:
		v.add_child(UI.button("OK", func(): layer.queue_free()))
