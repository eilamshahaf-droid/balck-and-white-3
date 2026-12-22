class_name CuttingMat
extends Control
## The green cutting mat things are built on: the room editor's table and the room
## designer's.

const S: DollhouseSettings = preload("res://data/dollhouse.tres")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), S.mat)
	for axis: int in [0, 1]:
		for k in ceili(size[axis] / S.mat_step):
			var from := Vector2.ZERO
			from[axis] = k * S.mat_step
			var to := from
			to[1 - axis] = size[1 - axis]
			draw_line(from, to, S.mat_line_strong if k % S.mat_every == 0 else S.mat_line, 1.0)
