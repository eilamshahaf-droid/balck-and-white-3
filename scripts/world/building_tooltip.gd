class_name BuildingTooltip
extends Label
## A kraft luggage tag on a short string from the glove's cuff (the UI brief), beside
## the hand so it never covers the building under it, and on the other side near the
## screen's edge. It says what the building under the hand is: its kind, how many
## people live there and how many of them believe ("X of Y", from Population), its staff,
## what it yields and what it earns when it is yours. People work where they live, so
## desks and shop places with nobody living there to fill them say so (the housing rule).
## A building you could take shows the impression your buildings make on it.
## A district's core building says so, and the last line is how much of its block is yours.

const S: DistrictSettings = preload("res://data/districts.tres")
const F: FollowersSettings = preload("res://data/followers.tres")
const UI: UiSettings = preload("res://data/ui.tres")
const RAY_LENGTH := 2000.0

@export var districts: Districts
@export var followers: Followers
@export var decrees: Decrees
@export var population: Population
@export var camera: Camera3D
@export var impression: Impression
@export var hand: GodHand
@export var note: RefusalNote
@export var forms: AuditForms
@export var city: City
@export var campaigns: Campaigns
@export var office_cards: OfficeCards
@export var breaches: Breaches

var _timer := 0.0
var _cuff := Vector2.ZERO   # the cuff on screen, from this label's corner


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"TagLabel"
	custom_minimum_size.y = UI.cuff_height   # lower than this its eyelet would be squashed
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	visible = false


func _process(delta: float) -> void:
	_timer -= delta
	var mouse := get_viewport().get_mouse_position()
	if visible:
		_hang()
	if _timer > 0.0:
		return
	_timer = S.tooltip_interval
	var building := _building_under(mouse)
	if building == null or hand.is_pointing() or note.visible or office_cards.visible \
			or breaches.target == building:   # City Hall's pink card says it all
		visible = false
		return
	var line := _describe(building)
	if text != line:
		text = line
		reset_size()
	visible = true
	_hang()


func _draw() -> void:
	var hole := Vector2(size.x - UI.cuff_hole_inset if _flipped() else UI.cuff_hole_inset,
			size.y / 2.0)
	# Drawn here and not in the paper, which stretches with the words.
	draw_circle(hole, UI.cuff_eyelet, UI.kraft_edge.lightened(0.35), true, -1.0, true)
	draw_circle(hole, UI.cuff_eyelet, UI.kraft_edge, false, 1.0, true)
	draw_circle(hole, UI.cuff_eyelet * 0.45, UI.ink, true, -1.0, true)
	draw_line(_cuff, hole, UI.string_color.darkened(0.15), 2.0, true)


## Hang beside the cuff: to its right, or to its left near the right edge or the audit forms.
func _hang() -> void:
	var cuff := camera.unproject_position(hand.global_position + Vector3.UP * UI.cuff_lift)
	var top := cuff.y + UI.cuff_string.y - size.y / 2.0
	var right := cuff.x + UI.cuff_string.x + size.x < forms.clear_to(top, top + size.y)
	var variation := &"TagLabel" if right else &"TagLabelFlip"
	if theme_type_variation != variation:
		theme_type_variation = variation
	var at := Vector2(cuff.x + (UI.cuff_string.x if right else -UI.cuff_string.x - size.x), top)
	if not at.is_equal_approx(position) or not (cuff - at).is_equal_approx(_cuff):
		position = at
		_cuff = cuff - at
		queue_redraw()


func _flipped() -> bool:
	return theme_type_variation == &"TagLabelFlip"


func _building_under(mouse: Vector2) -> Node3D:
	var from := camera.project_ray_origin(mouse)
	var query := PhysicsRayQueryParameters3D.create(
			from, from + camera.project_ray_normal(mouse) * RAY_LENGTH, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit and BuildingBox.building_of(hit.collider):
		return BuildingBox.building_of(hit.collider)
	return null


func _describe(building: Node3D) -> String:
	var i := districts.index_of(building)
	if i < 0:
		return ""
	var use := decrees.use_of(building)
	var kind := "The Office" if districts.is_base(building) else (use if use != "" else "Homes")
	var d := districts.district_at(building.global_position)
	var lines := PackedStringArray()
	lines.append("%s, %s%s" % [kind, city.address_of(i),
			"  (core of %s)" % districts.district_name(d) if districts.core_of(d) == i else ""])
	if districts.is_yours(i):
		var manager := population.manager_of(building)
		if manager:
			lines.append("Manager: " + manager.full_name())
		lines.append("Followers %d of %d" % [followers.count_of(i), followers.room_of(i)])
		var desks := followers.desks_in(i)
		if desks > 0:
			lines.append(_staffed("Clerks", followers.clerks_in(i), desks, followers.clerks_in(i)))
		if followers.has_shop(i):
			lines.append(_staffed("Sellers", followers.sellers_in(i), followers.shop_slots(i),
					followers.sellers_possible(i)))
	elif districts.is_key(i):
		lines[0] = districts.key_name(i)
		lines.append("Key building: inspectors come from here")
		lines.append("Open: send a Rep to take it" if districts.is_key_open(i)
				else "The Fixer must open it before a Rep can take it")
	elif campaigns.is_sent(building):
		var stuck := campaigns.stalled_on(building)
		lines.append("Being taken over: %d%%%s" % [floori(districts.meter_of(i) * 100.0),
				", " + stuck if stuck != "" else ""])
	elif districts.wants_you(i) and districts.can_claim(i):
		lines.append("Wants you: set a Rep down here to manage it")
	elif not districts.can_claim(i):
		var rings := followers.reach()
		lines.append("Out of reach: Reps go %d building%s out, %d at %d followers" % [rings,
				"" if rings == 1 else "s", rings + 1, ceili(F.reach_followers * rings * rings)])
	else:
		var have := impression.of(i)
		var need := impression.required(districts.district_of(i))
		lines.append("Impression %d of %d" % [floori(have), ceili(need)])
		if have < need:
			lines.append("Fit homes or shops in your buildings near it")
		elif districts.meter_of(i) > 0.0:
			lines.append("Takeover %d%%: keep a Rep at its door" % floori(districts.meter_of(i) * 100.0))
		else:
			lines.append("Set a Rep down at its door to take it")
	var block := districts.block_of(i)
	if districts.is_block_complete(block):
		lines.append("Whole block yours: followers come faster")
	elif districts.block_held(block) > 0:
		lines.append("Block: %d of %d yours" % [districts.block_held(block), districts.block_size(block)])
	return "\n".join(lines)


## "Clerks 2 of 4", and when fewer live here than there are places (`possible`), that
## people work where they live.
static func _staffed(what: String, working: int, places: int, possible: int) -> String:
	var line := "%s %d of %d" % [what, working, places]
	return line + ": needs homes here" if possible < places else line
