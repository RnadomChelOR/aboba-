extends Control

const RULES := preload("res://scripts/world_rules.gd")
var radius: int = 5
var water_index: int = 1
var seed_value: int = 48271

func set_config(new_radius: int, new_water_index: int, new_seed: int) -> void:
	radius = new_radius
	water_index = new_water_index
	seed_value = new_seed
	queue_redraw()

func _draw() -> void:
	var hex_scale := minf(size.x / float((radius * 4) + 4), size.y / float((radius * 3.5) + 4))
	hex_scale = maxf(2.0, hex_scale)
	var cutoff := RULES.water_cutoff(radius, seed_value, water_index)
	var origin := size * 0.5
	for q in range(-radius, radius + 1):
		for r in range(-radius, radius + 1):
			if RULES.hex_distance(q, r) > radius:
				continue
			var center := origin + Vector2(2.0 * (float(q) + float(r) * 0.5), 1.732 * float(r)) * hex_scale
			var points := PackedVector2Array()
			for i in range(6):
				var angle := deg_to_rad(30.0 + 60.0 * float(i))
				points.append(center + Vector2(cos(angle) * hex_scale, sin(angle) * hex_scale * 1.08))
			var kind_color: Color = RULES.tile_color(q, r, seed_value, cutoff)
			draw_colored_polygon(points, kind_color)
			var outline := PackedVector2Array()
			outline.append_array(points)
			outline.append(points[0])
			draw_polyline(outline, Color("121014"), 2.0, true)
			if q == 0 and r == 0:
				draw_circle(center, hex_scale * 0.36, Color("e8c27e"))
				draw_circle(center, hex_scale * 0.22, Color("694b2b"))
