class_name DeskFrame
extends Node
## Where on the screen a label pinned to a building may be: under the number strip, off the
## left and the lower edge, and left of the dial and City Hall's cards. A label at the edge
## stays whole; its string gets longer, or turns when the label stands beside its roof. What
## the player opened himself comes first: a label of another building under it goes away. A
## No label lies on the house that joins next (JoinOutline). A
## house has one label at a time, the most urgent: City Hall's appeal (its whole block has no
## other), the Fixer's card, City Hall's tape, the strip over it, what its block wants, what its office holds.
##
## The desk holds one open paper: what the hand opened last (the answers to City Hall, a building's
## tags or the Fixer's cards, the plot's cards, the help, the man on the hand (FavourPapers), an inspector before an office door (SurprisePapers), the yawn (YawnPapers), the windows of a house (SillView), the last name (LastName), the decrees (EdictCards), the petition). Opening one puts the
## others away, and while one is open everything pinned to buildings is folded or a pin. While none is, one
## building in the city has its own paper open (OpenPaper).

## A paper was opened, or the last one was put away.
signal turned

const S: UiSettings = preload("res://data/ui.tres")

@export var forms: AuditForms
@export var petition: Petition
@export var mission: MissionCard
@export var tools: HandTools
@export var held: HeldCards
@export var wish_cards: WishCards
@export var appeals: Appeals
@export var breaches: Breaches
@export var bars: TakeoverBars
@export var flags: NeedFlags
@export var signs: InspectorSigns
@export var appeal_label: AppealLabel
@export var answers: AppealAnswers
@export var plots: PlotPapers
@export var tapes: Tapes
@export var help: HelpLabel
@export var strip: Hud
@export var outline: JoinOutline
@export var open: OpenPaper
@export var favour: FavourPapers
@export var surprise: SurprisePapers
@export var way: WayPapers
@export var yawn: YawnPapers
@export var shrine_hand: ShrineHand
@export var hanging: Hanging
@export var windows: SillView
@export var last_name: LastName
@export var edict_cards: EdictCards
@export var edict_fans: EdictFans
@export var people: PeopleMarks

## The one post on every roof that all of a house's signs hang on.
var posts := RoofPosts.new()

## Does the player look from so high up that a sign would be larger than the house under it: then men of City Hall's are
## only heads, a house to be planned only its number, and what little is missing somewhere waits (UiSettings, "From high up").
var is_high := false

var _open := false
var _rush_for := -INF   # seconds it still counts as one


func _ready() -> void:
	posts.frame = self
	outline.hand.paper_left = posts.left_at
	add_child(posts)
	tools.opened.connect(_put_away_but.bind(tools))
	open.changed.connect(turned.emit)
	for paper: Control in [answers, plots, help, favour, yawn, surprise, windows, last_name, edict_cards]:
		paper.connect(&"opened", _put_away_but.bind(paper))


func _process(delta: float) -> void:
	_look_down()
	_rush_for = S.rush_goes if _is_rush() else _rush_for - delta
	if is_open() != _open:
		_open = not _open
		turned.emit()


func _look_down() -> void:
	var rig: GodCamera = outline.hand.rig
	var metre: float = forms.get_viewport_rect().size.y / (2.0 * rig.distance * tan(deg_to_rad(rig.camera.fov / 2.0)))
	var high := metre < (S.high_until if is_high else S.high_from)
	if high != is_high:
		is_high = high
		turned.emit()


## So many of City Hall's men are out that only what concerns them opens by itself, or their clerk is. Whatever
## else has something to say waits as its pin, or comes afterwards, each so many seconds `after` it is over.
func is_rush(after := 0.0) -> bool:
	return _rush_for > -after


func _is_rush() -> bool:
	return appeals.clerk != null or forms.inspectors.out.filter(func(man: Inspector) -> bool: return not man.is_asleep).size() >= S.rush_men


## Is a paper open: then the others are folded.
func is_open() -> bool:
	return petition.visible or is_taken()


## Did the player open one with a click or a key: the petition, which comes by itself, waits.
func is_taken() -> bool:
	return tools.is_open() or answers.visible or plots.is_open() or help.is_open() or favour.is_open() or yawn.is_open() \
			or surprise.is_open() or windows.is_open() or last_name.visible or edict_cards.visible


## Where the short line `words` lies that a label over `roof` folds to while a paper is open.
func fold(words: String, roof: Vector2) -> Rect2:
	var wide := IconText.width(words, forms.get_theme_font(&"font", &"Number"), S.fold_font) + 16.0
	return inside(Rect2(roof - Vector2(wide / 2.0, S.fold_string + S.fold_height), Vector2(wide, S.fold_height)), roof)


## Draw it, on a torn scrap, or on one with an edge when a click on it does something (`press`); yellow when the
## hand is `hot` on what it is about.
static func draw_fold(on: Control, r: Rect2, words: String, roof: Vector2, hot := false, press := false) -> void:
	tie(on, r, roof)
	var color := S.yellow if hot else S.tape_color
	if press:
		r = Ink.button(on, r, color, hot)
	else:
		Ink.torn(on, r, color)
	IconText.draw(on, Vector2(r.position.x + 8.0, r.get_center().y + 6.0), words, on.get_theme_font(&"font", &"Number"),
			S.fold_font, S.ink)


## Nothing the player opened lies there any more.
func clear_desk() -> void:
	_put_away_but(null)


func _put_away_but(paper: Node) -> void:
	for other: Node in [tools, answers, plots, help, favour, yawn, surprise, windows, last_name, edict_cards]:
		if other != paper:
			other.call(&"put_away")


## Where the screen begins for label `r`: under the number strip and the scraps that hang from it there.
func top_over(r: Rect2) -> float:
	var row := strip.hanging()
	return maxf(S.frame_top, row.end.y + S.frame_gap) if r.position.x < row.end.x and r.end.x > row.position.x \
			else S.frame_top


## Label `r` moved so that all of it is inside, off the petition, and off `roof`, the place on
## the screen it is tied to.
func inside(r: Rect2, roof: Vector2) -> Rect2:
	var screen := forms.get_viewport_rect().size
	var top := top_over(r)
	r.position.y = clampf(r.position.y, top, maxf(top, screen.y - S.frame_edge - r.size.y))
	if petition.visible and r.intersects(petition.get_rect()):
		var paper := petition.get_rect()
		r.position.x = paper.end.x + S.frame_gap if r.get_center().x > paper.get_center().x \
				else paper.position.x - S.frame_gap - r.size.x
	for paper: Rect2 in [shrine_hand.taken(), mission.said.taken(), edict_fans.taken()]:
		if r.intersects(paper):
			r.position.y = paper.position.y - S.frame_gap - r.size.y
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
	return outline.off(r)


## Does label `r` of `building` lie under something the player opened over another one, under the
## slip, under City Hall's appeal, under the sign the hand is on, under the banner of a won block, or under what a
## yawn would do.
func is_covered(r: Rect2, building: Node3D) -> bool:
	return tools.covers(r, building) or mission.visible and mission.get_global_rect().intersects(r) \
			or appeal_label.rect().intersects(r) and building != appeals.building() \
			or flags.covers(r, building) or flags.party.covers(r) or yawn.offer.has_area() and yawn.offer.grow(S.frame_gap).intersects(r)


## Does `r` lie on the paper that is open.
func is_on_paper(r: Rect2) -> bool:
	return petition.visible and petition.get_rect().intersects(r) or answers.visible and answers.get_rect().intersects(r) \
			or last_name.visible and last_name.get_rect().intersects(r) or edict_cards.visible and edict_cards.get_rect().intersects(r) or tools.covers(r, null) or plots.covers_with_cards(r)


## Does `r` lie on something in the city that can be pressed.
func is_on_button(r: Rect2) -> bool:
	return is_on_paper(r) or outline.paper().intersects(r) or held.under(r).has_area() or appeal_label.rect().intersects(r) \
			or flags.cards_but(null).any(func(card: Rect2) -> bool: return card.intersects(r))


## Is there no room for `r`, which can wait, from high up: a man, a house to be planned or City Hall's appeal is there.
func is_crowded(r: Rect2) -> bool:
	return is_high and (is_on_man(r) or appeal_label.rect().intersects(r) or flags.cards_but(null).any(
			func(other: Rect2) -> bool: return other.intersects(r)))


## Does `building` stand in the block City Hall appeals for, or does an inspector inspect his own people there:
## nothing else is said there.
func is_quiet(building: Node3D) -> bool:
	if surprise.hides(building) or way.hides(building):
		return true
	var districts := appeals.districts
	var index := districts.index_of(building)
	return districts.appealed >= 0 and districts.block_of(index) == districts.block_of(districts.appealed) \
			or index == appeals.said_no


## Does a man's sign stand on `r`, or a pin: a line that says little goes then, so that nothing of it peeps out.
func is_under_sign(r: Rect2) -> bool:
	return signs.taken().any(func(other: Rect2) -> bool:
			return other.grow_side(SIDE_BOTTOM, S.plate_size.y / 2.0).intersects(r)) or flags.cards_but(null).any(
			func(other: Rect2) -> bool: return other.intersects(r))


## Would `r` hide the sign or the name of anybody who can be lifted.
func is_on_man(r: Rect2) -> bool:
	return (signs.taken() + people.taken()).any(func(other: Rect2) -> bool: return other.intersects(r))


## The string from label `r` to `roof`: from the middle of the edge that faces it.
static func tie(on: Control, r: Rect2, roof: Vector2) -> void:
	var from := Vector2(r.get_center().x, r.end.y)
	if roof.y < r.end.y:
		from = Vector2(r.position.x if roof.x < r.position.x else r.end.x, r.get_center().y)
	Ink.tie_under(on, from, roof)
