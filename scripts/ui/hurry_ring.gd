class_name HurryRing
extends Control
## A ring round the glove that fills while the god's hand hurries somebody of the player's own: Reps who take an office, the
## Fixer at his orders, a course. It lies over all other paper, as it says what the hand does. A neighbour is only knocked at.

const S: UiSettings = preload("res://data/ui.tres")
const SIDES := 48

@export var hand: GodHand
@export var districts: Districts
@export var campaigns: Campaigns
@export var breaches: Breaches
@export var training: Training
@export var frame: DeskFrame

var _share := -1.0   # how far it is, or less than 0 for no ring


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var share := _share_at(hand.pointed_part)
	if share >= 0.0 or _share >= 0.0:
		_share = share
		queue_redraw()


## How far what the hand hurries at `house` is; less than 0 when it hurries nothing there.
func _share_at(house: Node3D) -> float:
	if house == null or hand.held or hand.carried or frame.is_taken() or not frame.open.economy.in_city:
		return -1.0
	var index := districts.index_of(house)
	if index < 0:
		return -1.0
	if breaches.doing_at(house):
		return breaches.share_done(house)
	if campaigns.crew_at(index) > 0 and districts.is_key(index) and campaigns.is_at_work(index):
		return campaigns.progress_of(index)
	for course in training.courses:
		if course.index == index:
			return course.progress()
	return -1.0


func _draw() -> void:
	if _share < 0.0:
		return
	var at := get_local_mouse_position()
	draw_arc(at, S.hurry_ring, 0.0, TAU, SIDES, S.ink, S.hurry_ring_width + 4.0, true)
	draw_arc(at, S.hurry_ring, 0.0, TAU, SIDES, S.note_paper, S.hurry_ring_width, true)
	draw_arc(at, S.hurry_ring, -PI / 2.0, -PI / 2.0 + TAU * clampf(_share, 0.02, 1.0), SIDES, S.freedom, S.hurry_ring_width, true)
