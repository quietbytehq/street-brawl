extends Node2D
## What slides past the open freight elevator as it climbs the tower: the skyscraper wall,
## lit windows and floor markers streaming downward, with the city glow far behind.

var stage

func _draw() -> void:
	var t: float = stage.time
	var top := G.H * 0.64
	draw_rect(Rect2(0, 0, G.W, top), Color(0.03, 0.03, 0.08))
	# distant city glow
	for i in 6:
		draw_rect(Rect2(0, top - 60.0 - i * 26.0, G.W, 26.0), Color(0.9, 0.3, 0.6, 0.05 - i * 0.007))
	# far towers drifting down slowly
	for i in 9:
		var x := i * 150.0 - 20.0
		var h := 140.0 + fmod(i * 97.0, 170.0)
		var y := fposmod(t * 40.0 + i * 53.0, top + h) - h
		draw_rect(Rect2(x, y, 96.0, h), Color(0.07, 0.08, 0.16))
		for j in int(h / 26.0):
			if (i + j) % 3 != 0:
				draw_rect(Rect2(x + 12.0 + (j % 3) * 26.0, y + 10.0 + j * 24.0, 14.0, 9.0), Color(1.0, 0.8, 0.4, 0.5))
	# the tower wall right behind the cage, racing past
	var speed := 520.0
	for k in 7:
		var y := fposmod(t * speed + k * 120.0, top + 120.0) - 120.0
		draw_rect(Rect2(0, y, G.W, 84.0), Color(0.09, 0.11, 0.17))
		draw_rect(Rect2(0, y + 84.0, G.W, 8.0), Color(0.16, 0.19, 0.26))
		for c in 10:
			var lit := int(floor((t * speed + k * 120.0) / (top + 120.0)) + c * 7 + k * 3) % 4 != 0
			draw_rect(Rect2(40.0 + c * 128.0, y + 16.0, 86.0, 52.0), Color(0.55, 0.85, 1.0, 0.55) if lit else Color(0.04, 0.05, 0.09))
	# warning strobe sweeping the shaft
	var pulse := 0.5 + 0.5 * sin(t * 6.0)
	draw_rect(Rect2(0, 0, G.W, top), Color(1.0, 0.45, 0.1, 0.05 * pulse))

func _process(_d: float) -> void:
	queue_redraw()
