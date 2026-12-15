class_name Icon
extends Control
# Vector icons drawn in code for skills, relics and menu tabs.

var kind := "relic"
var col := Color(0.4, 0.9, 1.0)

func _draw() -> void:
	draw_kind(self, kind, Rect2(Vector2.ZERO, size), col)

static func draw_kind(ci: CanvasItem, kind: String, rect: Rect2, col: Color) -> void:
	var s: float = min(rect.size.x, rect.size.y)
	var c := rect.position + rect.size * 0.5
	var r := s * 0.46
	# badge
	ci.draw_circle(c, r, Color(col.r * 0.18, col.g * 0.18, col.b * 0.22, 0.95))
	ci.draw_arc(c, r, 0, TAU, 48, col, s * 0.045, true)
	ci.draw_arc(c, r * 0.82, 0, TAU, 48, Color(col.r, col.g, col.b, 0.25), s * 0.02, true)
	var k := col.lerp(Color.WHITE, 0.4)
	var w := s * 0.06
	match kind:
		"blade":
			for i in 3:
				var a := TAU * i / 3.0
				var p := c + Vector2(cos(a), sin(a)) * r * 0.45
				var pts := PackedVector2Array([p + Vector2(cos(a + 1.6), sin(a + 1.6)) * r * 0.32, p + Vector2(cos(a), sin(a)) * r * 0.1, p + Vector2(cos(a - 0.4), sin(a - 0.4)) * r * 0.3])
				ci.draw_colored_polygon(pts, k)
			ci.draw_circle(c, r * 0.14, k)
		"dart":
			for i in 3:
				var o := Vector2((i - 1) * r * 0.28, 0)
				ci.draw_line(c + o + Vector2(-r * 0.25, r * 0.45), c + o + Vector2(r * 0.2, -r * 0.45), k, w, true)
				ci.draw_colored_polygon(PackedVector2Array([c + o + Vector2(r * 0.28, -r * 0.6), c + o + Vector2(r * 0.08, -r * 0.38), c + o + Vector2(r * 0.3, -r * 0.33)]), k)
		"pulse":
			ci.draw_circle(c, r * 0.16, k)
			ci.draw_arc(c, r * 0.4, 0, TAU, 40, k, w, true)
			ci.draw_arc(c, r * 0.65, 0, TAU, 40, Color(k.r, k.g, k.b, 0.6), w * 0.8, true)
		"zap":
			var pts := PackedVector2Array([c + Vector2(r * 0.1, -r * 0.65), c + Vector2(-r * 0.3, r * 0.08), c + Vector2(0, r * 0.08), c + Vector2(-r * 0.12, r * 0.65), c + Vector2(r * 0.32, -r * 0.12), c + Vector2(r * 0.02, -r * 0.12)])
			ci.draw_colored_polygon(pts, k)
		"shove":
			for i in 3:
				var y := (i - 1) * r * 0.35
				ci.draw_arc(c + Vector2(-r * 0.3, y), r * 0.45, -0.7, 0.7, 16, k, w, true)
		"bomb":
			ci.draw_circle(c + Vector2(0, r * 0.1), r * 0.42, k)
			ci.draw_line(c + Vector2(r * 0.2, -r * 0.25), c + Vector2(r * 0.45, -r * 0.55), k, w, true)
			ci.draw_circle(c + Vector2(r * 0.5, -r * 0.6), r * 0.1, Color(1, 0.7, 0.3))
		"heal":
			ci.draw_rect(Rect2(c - Vector2(r * 0.12, r * 0.45), Vector2(r * 0.24, r * 0.9)), k)
			ci.draw_rect(Rect2(c - Vector2(r * 0.45, r * 0.12), Vector2(r * 0.9, r * 0.24)), k)
		"pearl":
			ci.draw_circle(c, r * 0.45, Color(0.95, 0.93, 0.98))
			ci.draw_circle(c - Vector2(r * 0.15, r * 0.15), r * 0.13, Color(1, 1, 1))
		"helm":
			ci.draw_circle(c, r * 0.5, k)
			ci.draw_circle(c + Vector2(0, r * 0.05), r * 0.24, Color(col.r * 0.2, col.g * 0.5, col.b * 0.6))
			ci.draw_arc(c + Vector2(0, r * 0.05), r * 0.27, 0, TAU, 32, Color(0.2, 0.15, 0.1), w * 0.7, true)
		"body":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.4), c + Vector2(r * 0.5, -r * 0.4), c + Vector2(r * 0.35, r * 0.55), c + Vector2(-r * 0.35, r * 0.55)]), k)
		"weap":
			ci.draw_line(c + Vector2(0, r * 0.65), c + Vector2(0, -r * 0.3), k, w, true)
			for x in [-1, 0, 1]:
				ci.draw_line(c + Vector2(x * r * 0.3, -r * 0.3), c + Vector2(x * r * 0.3, -r * 0.65), k, w, true)
			ci.draw_line(c + Vector2(-r * 0.3, -r * 0.3), c + Vector2(r * 0.3, -r * 0.3), k, w, true)
		"fins":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.15, r * 0.5), c + Vector2(r * 0.15, r * 0.5), c + Vector2(r * 0.45, -r * 0.55), c + Vector2(-r * 0.45, -r * 0.55)]), k)
		"dive":
			ci.draw_line(c + Vector2(0, -r * 0.55), c + Vector2(0, r * 0.4), k, w * 1.2, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.15), c + Vector2(r * 0.35, r * 0.15), c + Vector2(0, r * 0.6)]), k)
		"shrine":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.6), c + Vector2(r * 0.55, -r * 0.15), c + Vector2(-r * 0.55, -r * 0.15)]), k)
			for x in [-0.35, 0.0, 0.35]:
				ci.draw_rect(Rect2(c + Vector2(x * r - r * 0.07, -r * 0.1), Vector2(r * 0.14, r * 0.55)), k)
		"codex":
			ci.draw_rect(Rect2(c - Vector2(r * 0.45, r * 0.5), Vector2(r * 0.9, r * 1.0)), k)
			ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.5), Color(col.r * 0.3, col.g * 0.3, col.b * 0.3), w * 0.6)
		"feats":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + TAU * i / 10.0
				var rr := r * (0.55 if i % 2 == 0 else 0.24)
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			ci.draw_colored_polygon(pts, k)
		_:
			# relic: a gem
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(r * 0.45, -r * 0.1), c + Vector2(0, r * 0.6), c + Vector2(-r * 0.45, -r * 0.1)])
			ci.draw_colored_polygon(pts, k)
			ci.draw_line(c + Vector2(-r * 0.45, -r * 0.1), c + Vector2(r * 0.45, -r * 0.1), Color(1, 1, 1, 0.6), w * 0.5)
