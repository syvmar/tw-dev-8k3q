extends Node
# Persistent player data (user://save.json).

const PATH := "user://save.json"
var d: Dictionary = {}

func defaults() -> Dictionary:
	return {
		"pearls": 0,
		"up": {},
		"stats": {"runs": 0, "kills": 0, "bosses": 0, "best_lv": -1},
		"seen": {},
		"feats": {},
		"lv": {"done": {}, "sel": 0, "best_floor": {}},
		"gear": {"own": {}, "eq": {}},
		"bonus": {"day": "", "n": 0},
		"opts": {"music": true, "sfx": true, "vibrate": true, "quality": 2, "fps": false},
		"run": null,
		"skip_ver": "",
	}

func _ready() -> void:
	load_save()

func load_save() -> void:
	d = defaults()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var j = JSON.parse_string(f.get_as_text())
			if typeof(j) == TYPE_DICTIONARY:
				for k in j:
					d[k] = j[k]
	# make sure nested defaults exist
	var df := defaults()
	for k in ["stats", "lv", "gear", "bonus", "opts"]:
		for k2 in df[k]:
			if not d[k].has(k2):
				d[k][k2] = df[k][k2]
	gear_init()

func persist() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func up(id: String) -> int:
	return int(d.up.get(id, 0))

# ---------- gear ----------
func gear_init() -> void:
	var G: Dictionary = d.gear
	for g in D.GEAR:
		if g.get("start", false) and not G.own.has(g.id):
			G.own[g.id] = 1
	for s in D.SLOTS:
		var e: Dictionary = D.gear(G.eq.get(s[0], ""))
		if e.is_empty() or not G.own.has(e.id) or e.s != s[0]:
			for g in D.GEAR:
				if g.s == s[0] and g.get("start", false):
					G.eq[s[0]] = g.id

func gear_eq() -> Array:
	var out := []
	for s in D.SLOTS:
		var g: Dictionary = D.gear(d.gear.eq.get(s[0], ""))
		if not g.is_empty():
			out.append(g)
	return out

func gear_stats() -> Dictionary:
	var o := {"hp": 0, "atk": 0.0, "th": 0, "spd": 0.0, "cdr": 0.0, "ward": false, "weapon": "spear"}
	for g in gear_eq():
		o.hp += g.get("hp", 0)
		o.atk += g.get("atk", 0.0)
		o.th += g.get("th", 0)
		o.spd += g.get("spd", 0.0)
		o.cdr += g.get("cdr", 0.0)
		o.ward = o.ward or g.get("ward", false)
		if g.has("k"):
			o.weapon = g.k
	return o

func pull(n: int) -> Array:
	# gacha: returns list of {g, dup, refund}
	var res := []
	var guaranteed: bool = n >= 10
	var got_rare := false
	for i in n:
		var roll := randf() * 100.0
		var r := 0
		var acc := 0.0
		for k in D.GODDS.size():
			acc += D.GODDS[k]
			if roll < acc:
				r = k
				break
		if guaranteed and i == n - 1 and not got_rare:
			r = max(r, 1)
		if r >= 1:
			got_rare = true
		var pool := []
		for g in D.GEAR:
			if g.r == r and not g.has("boss") and not g.get("start", false):
				pool.append(g)
		var g: Dictionary = pool[randi() % pool.size()]
		var dup: bool = d.gear.own.has(g.id)
		var refund := 0
		if dup:
			refund = D.GDUP[r]
			d.pearls += refund
		else:
			d.gear.own[g.id] = 1
		res.append({"g": g, "dup": dup, "refund": refund})
	persist()
	return res

# ---------- daily bonus ----------
func today() -> String:
	var t := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [t.year, t.month, t.day]

func bonus_left() -> int:
	if d.bonus.day != today():
		d.bonus.day = today()
		d.bonus.n = 0
	return 5 - int(d.bonus.n)

func claim_bonus() -> bool:
	if bonus_left() <= 0:
		return false
	d.bonus.n = int(d.bonus.n) + 1
	d.pearls += 50
	persist()
	return true

# ---------- feats ----------
signal feat_earned(f)
func feat(id: String) -> void:
	if d.feats.has(id):
		return
	for f in D.FEATS:
		if f.id == id:
			d.feats[id] = 1
			d.pearls += f.p
			persist()
			feat_earned.emit(f)
			return

func see(t: String) -> void:
	if not d.seen.has(t):
		d.seen[t] = 1
		var all := true
		for k in D.FOES:
			if k != "tent" and not d.seen.has(k):
				all = false
		if all:
			feat("codex")
