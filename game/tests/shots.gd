extends Node
# Takes screenshots of the menu and several levels with a bot playing (run under a virtual display).

var main
var dir := "user://shots"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dir)
	await wait(0.5)
	main.show_menu()
	await wait(2.5)
	await shot("menu")
	main.cur.show_tab("gear")
	await wait(0.5)
	await shot("menu_gear")
	var plan = [[0, 1, "shallows"], [0, -1, "boss_king"], [1, 1, "coral"], [3, 1, "abyss"], [6, 1, "magma"], [9, 1, "meadow"], [13, 1, "dunes"], [3, -3, "boss_kraken"]]
	for p in plan:
		main.start_level(p[0])
		var r = main.cur
		r.bot = true
		await wait(0.3)
		if p[1] < 0:
			var bfs: Array = r.L.bf.keys()
			bfs.sort()
			var want: int = bfs[min(-p[1] - 1, bfs.size() - 1)]
			r.floor_i = want
			r.start_floor()
			await wait(0.3)
		await wait(7.0)
		await shot(p[2])
		await wait(5.0)
		await shot(p[2] + "_b")
		var live = r.foes.filter(func(f): return not f.dead)
		print("FPS %s %d state=%s floor=%d foes=%d boss=%s ppos=%s hp=%d" % [p[2], Engine.get_frames_per_second(), r.state, r.floor_i, live.size(), (str(r.boss.pos) + " hp " + str(r.boss.hp)) if not r.boss.is_empty() else "none", str(r.P.pos), r.P.hp])
	print("SHOTS DONE")
	get_tree().quit()

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + n + ".png")
	print("SHOT ", n)
