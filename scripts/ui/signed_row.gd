class_name SignedRow
extends RefCounted
## The names on a block's petition as a row of short lines: a squiggle of ink on each that has signed, dashes
## where one is missing. On the card of an office where the Fixer works too, and on the last name's sheet.

const S: UiSettings = preload("res://data/ui.tres")


static func width(all: int) -> float:
	return all * S.signed_step


## Draw it on `on` from `at`, the left end of the lines, `signed` of `all` signed.
static func draw(on: CanvasItem, at: Vector2, signed: int, all: int) -> void:
	for k in all:
		var from := at + Vector2(k * S.signed_step, 0.0)
		var to := from + Vector2(S.signed_step - 5.0, 0.0)
		if k >= signed:
			on.draw_dashed_line(from, to, S.ink, 1.5, 4.0)
			continue
		on.draw_line(from, to, S.ink, 1.5)
		var line := PackedVector2Array()
		for p: Vector2 in [Vector2(0.0, -0.2), Vector2(0.12, -0.6), Vector2(0.25, -0.75), Vector2(0.36, -0.55), Vector2(0.45, -0.25),
				Vector2(0.58, -0.2), Vector2(0.72, -0.5), Vector2(0.85, -0.6), Vector2(1.0, -0.45)]:
			line.append(from + p * Vector2(S.signed_step - 5.0, S.signed_step * 0.6))
		on.draw_polyline(line, S.petition_inks[0], 2.5, true)
