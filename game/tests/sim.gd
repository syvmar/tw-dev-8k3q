extends Node
# Headless balance and error test: a bot plays several levels, results are printed.

var main
const RunScript := preload("res://scripts/run.gd")

func _ready() -> void:
	await get_tree().process_frame
	var plan := [[0, 3], [1, 2], [3, 2], [6, 2], [9, 2], [15, 2]]
	var out := []
	for p in plan:
		for k in p[1]:
			var r = RunScript.new()
			r.main = main
			r.level = p[0]
			r.headless = true
			r.bot = true
			add_child(r)
			r.open_pick("start")
			var t0 := Time.get_ticks_usec()
			var secs := 0.0
			while secs < 1500.0 and r.state != "dead" and r.state != "clear":
				r.sim(10.0)
				secs += 10.0
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			var line := "SIM level=%d run=%d result=%s floor=%d/%d game_time=%ds player_lv=%d kills=%d skills=%d relics=%d cpu_per_sim_sec=%.2fms" % [
				p[0], k, r.state, r.floor_i, r.L.floors, int(r.time), r.P.lvl, r.stats.kills, r.P.sk.size(), r.P.rel.size(), ms / max(1.0, r.time)]
			print(line)
			out.append(line)
			r.queue_free()
			await get_tree().process_frame
	var f := FileAccess.open("user://sim.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	print("SIM DONE")
	get_tree().quit()
