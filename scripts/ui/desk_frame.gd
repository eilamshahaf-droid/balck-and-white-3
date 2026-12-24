class_name DeskFrame
extends Node
## Where on the screen a label pinned to a building may be: under the number strip, off the
## left and the lower edge, and left of the dial and City Hall's cards. A label at the edge
## stays whole; its string gets longer, or turns when the label stands beside its roof. What
## the player opened himself comes first: a label of another building under it goes away. A
## house has one label at a time, the most urgent: City Hall's appeal (its whole block has no
## other), the Fixer's card, the strip over it, what its office holds, "inspected next".

const S: UiSettings = preload("res://data/ui.tres")

@export var forms: AuditForms
@export var petition: Petition
@export var mission: MissionCard
@export var tools: HandTools
@export var held: HeldCards
@export var appeals: Appeals
@export var breaches: Breaches
@export var bars: TakeoverBars
@export var flags: NeedFlags
@export var appeal_label: AppealLabel


## Label `r` moved so that all of it is inside, off the petition, and off `roof`, the place on
## the screen it is tied to.
func inside(r: Rect2, roof: Vector2) -> Rect2:
	var screen := forms.get_viewport_rect().size
	r.position.y = clampf(r.position.y, S.frame_top, maxf(S.frame_top, screen.y - S.frame_edge - r.size.y))
	if petition.visible and r.intersects(petition.get_rect()):
		var paper := petition.get_rect()
		r.position.x = paper.end.x + S.frame_gap if r.get_center().x > paper.get_center().x \
				else paper.position.x - S.frame_gap - r.size.x
	var furthest := forms.clear_to(r.position.y, r.end.y) - S.frame_edge - r.size.x
	var card := held.under(r)
	if card.has_area():   # beside it, on its own side
		var left := card.position.x - S.frame_gap - r.size.x
		var right := card.end.x + S.frame_gap
		r.position.x = left if r.get_center().x < card.get_center().x and left > S.frame_edge or right > furthest else right
	if r.grow(S.frame_gap).has_point(roof):   # pushed down onto what it is about: beside it
		var right := roof.x + S.frame_gap * 2.0
		r.position.x = right if right <= furthest else roof.x - S.frame_gap * 2.0 - r.size.x
	r.position.x = clampf(r.position.x, S.frame_edge, maxf(S.frame_edge, furthest))
	return r


## Does label `r` of `building` lie under something the player opened over another one, or
## under City Hall's appeal, or under the sign the hand is on.
func is_covered(r: Rect2, building: Node3D) -> bool:
	return tools.covers(r, building) or appeal_label.rect().intersects(r) and building != appeals.building() \
			or flags.covers(r, building)


## Does `building` stand in the block City Hall appeals for: nothing else is said there.
func is_quiet(building: Node3D) -> bool:
	var districts := appeals.districts
	return districts.appealed >= 0 \
			and districts.block_of(districts.index_of(building)) == districts.block_of(districts.appealed)


## Has `building` a more urgent label than "inspected next".
func has_label(building: Node3D) -> bool:
	return is_quiet(building) or breaches.has_fixer(building) or bars.is_over(building) or flags.is_flagged(building) \
			or held.rect_of(appeals.districts.index_of(building)).has_area()


## The string from label `r` to `roof`: from the middle of the edge that faces it.
static func tie(on: CanvasItem, r: Rect2, roof: Vector2) -> void:
	var from := Vector2(r.get_center().x, r.end.y)
	if roof.y < r.end.y:
		from = Vector2(r.position.x if roof.x < r.position.x else r.end.x, r.get_center().y)
	Ink.tie(on, from, roof)
