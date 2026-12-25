class_name EditorClicks
extends RefCounted
## What the hand does in the room editor: points, places, draws, takes out, pulls at City Hall's paper.
## The screen itself is RoomEditor's.

## Something else lies under the hand.
signal pointed
## This is in the hand now, or nothing (null).
signal held(kind: RoomKind)
## A room was taken by its outline, as from its card.
signal picked(kind: RoomKind)
## The photographs go beside the house.
signal put_aside
## The house is left.
signal left

const Sfx := preload("res://scripts/sfx.gd")

var view: DollhouseView
var rooms: Rooms
var pencil: Pencil
var favour: Favour
var faith: Faith
var tapes: Tapes
var likes: PlanPhotos
var pointer: MatPointer
var palette: RoomPalette
var totals: RoomTotals


func on_input(event: InputEvent) -> void:
	if view.is_pulling():
		_pull_paper(event)
	elif event is InputEventMouseMotion:
		if view.point_to((event as InputEventMouseMotion).position - view.position):
			pointed.emit()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			view.point_to(event.position - view.position)   # a finger comes down with no way there
			if view.guest_under():
				if favour.take():
					left.emit()
			elif view.seal_under() != SealPainter.On.NOTHING:
				_click_seal(event.position - view.position)
			else:
				if likes.visible and not likes.is_aside:
					likes.is_aside = true
					put_aside.emit()
				_click(view.shape.cell_at(event.position - view.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if view.draft_under() and view.ghost == null:
				_rub_out()
			else:
				held.emit(null)


## City Hall's paper was clicked: one of its slips, or the paper itself, which can be pulled at.
func _click_seal(at: Vector2) -> void:
	var on := view.seal_under()
	if on == SealPainter.On.PAPERS_SLIP:
		if rooms.seals.open(view.index):
			Sfx.ui(view.get_tree(), &"seal_broken")
			return
	elif rooms.seals.why_not_tear(view.index) == "":
		if on == SealPainter.On.PAPER:
			view.take_paper(at)
			pointer.is_glove = true
		else:
			_tear()
		return
	pointer.wag()
	Sfx.ui(view.get_tree(), &"error")


## The hand has hold of the paper.
func _pull_paper(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not view.pull_paper((event as InputEventMouseMotion).position - view.position):
			return
		_tear()
	elif event is InputEventMouseButton and not event.pressed:
		view.let_go_of_paper()
	else:
		return
	pointer.is_glove = false


func _tear() -> void:
	Sfx.ui(view.get_tree(), &"seal_torn")
	var before := faith.exposure
	rooms.seals.tear(view.index)
	totals.show_exposure(before, faith.exposure)


## The drawing under the hand goes.
func _rub_out() -> void:
	pencil.rub_out(view.draft_under())
	Sfx.ui(view.get_tree(), &"pencil_rub")


func _click(cell: Vector2i) -> void:
	if view.is_resting() or cell.x < 0:
		return
	if cell.y < 0:
		if view.slide(true):   # only its top was to be seen
			return
	else:
		view.slide(false)   # and the click counts for what lies under it now
	if view.draft_under():
		if view.is_on_eraser():
			_rub_out()
		elif pencil.take_up(view.draft_under()) or pencil.put_next(view.draft_under()):
			Sfx.ui(view.get_tree(), &"ticket")
		else:   # next already, and the money isn't there
			pointer.wag()
			Sfx.ui(view.get_tree(), &"error")
	elif view.taking_out():
		rooms.remove(view.index, cell)
		Sfx.ui(view.get_tree(), &"room_removed")
	elif view.ghost:
		var at := view.aim + view.ghost.cells[0]
		var swaps := not view.leaving.is_empty()
		if rooms.swap(view.index, view.ghost, view.aim) if swaps else rooms.place(view.index, view.ghost, view.aim):
			view.tick(rooms.layout_of(view.index).piece_at(at))
			if swaps:
				held.emit(null)
			else:
				_put_down_unless_more()
		elif view.would_draw():
			view.rest_on(pencil.draw(view.index, view.ghost, view.aim))
			Sfx.ui(view.get_tree(), &"pencil")
			_put_down_unless_more()
		else:
			view.shake()
			if view.leaving.any(func(p: BuildingLayout.Piece) -> bool: return p.tenant):
				view.wave()
			if rooms.is_too_dear(view.ghost):
				palette.jump_price()
				pointer.wag()
			Sfx.ui(view.get_tree(), &"error")
	elif view.chalk_under():
		_take_chalk(view.chalk_under())
	else:
		var piece := rooms.layout_of(view.index).piece_at(cell)
		if piece and piece.taped > 0.0:
			tapes.pull(view.index)
		elif piece and not piece.open and not rooms.reopen(view.index, piece):
			Sfx.ui(view.get_tree(), &"error")


## The outline on the cellar's wall was clicked: that room is in the hand, over it.
func _take_chalk(kind: RoomKind) -> void:
	if rooms.is_locked(kind):
		view.shake()
		Sfx.ui(view.get_tree(), &"error")
	else:
		picked.emit(kind)


## The hand keeps the room while another of its kind could go into the house.
func _put_down_unless_more() -> void:
	if view.ghost.one_each or not rooms.has_place(view.index, view.ghost):
		held.emit(null)


## What a click would change now, or null: the room in the hand if it can be paid for, or
## the room the hand would take out.
func what_changes() -> RoomTotals.Change:
	if view.is_resting() or view.hover.x < 0 or view.draft_under():
		return null   # the room just placed is counted already, a drawing changes nothing
	var change := RoomTotals.Change.new()
	if view.ghost:
		if not view.leaving.is_empty() and not rooms.swaps(view.index, view.ghost).has(view.aim):
			return null   # who lives there stays
		change.adding = view.ghost
		change.leaving = view.leaving
		if rooms.why_not_have(view.index, view.ghost, change.leaving) == "":
			var backs := rooms.backs(change.leaving)
			change.money = backs.x - rooms.money_of(view.ghost)
			change.paperwork = backs.y - rooms.paperwork_of(view.ghost)
		return change
	var piece := view.taking_out()
	if piece == null:
		return null
	change.leaving = [piece]
	change.money = rooms.money_back(piece)
	change.paperwork = rooms.paperwork_back(piece)
	return change
