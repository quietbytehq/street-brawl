extends Node2D
## What you see through the windows of the moving train: a dark tunnel with lamps streaking past,
## and now and then a lit station flashing by.

var stage

func _draw() -> void:
	var t: float = stage.time
	draw_rect(Rect2(0, 0, G.W, G.H * 0.62), Color(0.02, 0.03, 0.05))
	# tunnel wall ribs
	for i in 9:
		var x := fposmod(i * 190.0 - t * 2600.0, 1710.0) - 200.0
		draw_rect(Rect2(x, 0, 46.0, G.H * 0.62), Color(0.07, 0.09, 0.12))
	# cable runs
	for j in 3:
		draw_rect(Rect2(0, 215.0 + j * 26.0, G.W, 5.0), Color(0.1, 0.12, 0.15))
	# tunnel lamps streaking past
	for i in 4:
		var x := fposmod(i * 620.0 - t * 3400.0, 2480.0) - 400.0
		draw_rect(Rect2(x, 150.0, 260.0, 14.0), Color(1.0, 0.85, 0.5, 0.9))
		draw_rect(Rect2(x - 60.0, 130.0, 380.0, 54.0), Color(1.0, 0.7, 0.3, 0.18))
	# a station flashes by every so often
	var s := fmod(t, 13.0)
	if s > 10.5:
		var k := (s - 10.5) / 2.5
		var x := G.W - k * (G.W + 2600.0)
		draw_rect(Rect2(x, 0, 2600.0, G.H * 0.62), Color(0.75, 0.85, 0.8))
		for i in 12:
			draw_rect(Rect2(x + i * 220.0 + 40.0, 0, 26.0, G.H * 0.62), Color(0.25, 0.35, 0.4))
			draw_rect(Rect2(x + i * 220.0 + 90.0, 150.0, 110.0, 60.0), Color(0.95, 0.45, 0.6) if i % 2 == 0 else Color(0.3, 0.8, 0.95))

func _process(_d: float) -> void:
	queue_redraw()
