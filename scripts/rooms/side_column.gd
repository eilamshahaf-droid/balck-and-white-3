class_name SideColumn
extends VBoxContainer
## The papers at the right of the room editor, one under the other, below City Hall's; and among them the two
## ways through a sealed floor (SealPainter), which no other paper may lie on: the column makes room for them where they
## want to be, or as near to that as it can.

## Where those two lie on the mat; empty when there is no room for them here.
var tags := Rect2()


## Stand between the heights `top` and `bottom`; `want` is where the two would lie, empty for none.
func stand(top: float, bottom: float, want: Rect2) -> void:
	var tall := get_combined_minimum_size().y
	var gap := float(get_theme_constant(&"separation"))
	tags = want
	position.y = top
	if not want.has_area() or want.end.x + gap < position.x:
		return
	var over := maxf(want.position.y, top)
	var under := maxf(want.position.y, top + tall + gap)
	var fits_over := over + want.size.y + gap + tall <= bottom
	if under + want.size.y <= bottom and (not fits_over or under - want.position.y <= over - want.position.y):
		tags.position.y = under
	elif fits_over:
		tags.position.y = over
		position.y = over + want.size.y + gap
	else:
		tags = Rect2()


## Where the mat is free under all of it.
func foot() -> float:
	var end := position.y + get_combined_minimum_size().y
	return maxf(end, tags.end.y) if tags.has_area() and tags.end.x > position.x else end
