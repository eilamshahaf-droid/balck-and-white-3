class_name HandWind
extends RefCounted
## The wind of the god's hand: trees sway, litter flies and pigeons leave where it passes.

const S: HandSettings = preload("res://data/hand_settings.tres")
const LAYER_PROPS := 4
const LAYER_CRITTERS := 8
## Extra reach of the query: a tree feels the wind at its crown, above its base.
const MARGIN := 4.0

var _query := PhysicsShapeQueryParameters3D.new()
var _reached := {}   # wind_reactive nodes it reached last tick (used as a set)


func _init() -> void:
	# It only looks at what is near the hand; the physics engine already knows where everything is.
	_query.shape = SphereShape3D.new()
	(_query.shape as SphereShape3D).radius = S.wind_fade_radius + MARGIN
	_query.collision_mask = LAYER_PROPS | LAYER_CRITTERS
	_query.collide_with_areas = true


## Tell everything within the reach of `hand` about it, plus whatever it reached
## last tick, so things that just fell out of reach can settle.
func blow(hand: GodHand) -> void:
	_query.transform = Transform3D(Basis.IDENTITY, hand.global_position)
	var reached := {}
	for near in hand.get_world_3d().direct_space_state.intersect_shape(_query, 128):
		var node: Node = near.collider
		if node.is_in_group("wind_reactive"):
			reached[node] = true
	# Untyped: a tree removed since last tick is a freed key here, and a typed
	# loop variable would fail on it before the validity check.
	for node: Variant in _reached:
		if is_instance_valid(node) and not reached.has(node):
			(node as Node).on_hand_wind(hand)
	for node: Node in reached:
		node.on_hand_wind(hand)
	_reached = reached
