class_name Anim
extends RefCounted
# Drives a rigged model's AnimationPlayer (idle, move, attack, hit, death).
# Looping clips follow the creature's state; one-shots (attack, hit, death)
# play through, then hand back to the loop.

var ap: AnimationPlayer
var cur := ""
var lock := 0.0
var dead := false

static func find(n: Node) -> Anim:
	if n == null:
		return null
	var a = n.find_children("*", "AnimationPlayer", true, false)
	if a.is_empty():
		return null
	var o := Anim.new()
	o.ap = a[0]
	for nm in ["idle", "move"]:
		if o.ap.has_animation(nm):
			o.ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	for nm in ["attack", "hit", "death"]:
		if o.ap.has_animation(nm):
			o.ap.get_animation(nm).loop_mode = Animation.LOOP_NONE
	if o.ap.has_animation("idle"):
		o.ap.play("idle")
		o.ap.seek(randf() * o.ap.get_animation("idle").length, true)
		o.cur = "idle"
	return o

func has(nm: String) -> bool:
	return ap.has_animation(nm)

func length(nm: String) -> float:
	return ap.get_animation(nm).length if ap.has_animation(nm) else 0.0

func loop(nm: String, speed: float = 1.0) -> void:
	if dead or lock > 0.0 or not ap.has_animation(nm):
		return
	if cur != nm:
		ap.play(nm, 0.18)
		cur = nm
	ap.speed_scale = speed

func once(nm: String, speed: float = 1.0, blend: float = 0.08) -> void:
	if dead or not ap.has_animation(nm):
		return
	ap.play(nm, blend)
	ap.seek(0.0, true)
	ap.speed_scale = speed
	cur = nm
	lock = length(nm) / max(speed, 0.01)
	if nm == "death":
		dead = true

func tick(dt: float) -> void:
	lock = max(0.0, lock - dt)
