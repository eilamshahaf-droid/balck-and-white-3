class_name EdictThing
extends Node3D
## One thing a decree puts on the street (EdictShow), made of the Artist's pieces (StreetModels): a statue, a stamp, a piece
## of a queue. Or its ghost, violet with a white edge: what a click would put there. It looks to -z.

## Drawn together with all others of its kind, by itself (where there is no city, or it may be hidden), or as a ghost.
enum How { TOGETHER, ALONE, GHOST }

const EDGE := preload("res://shaders/ghost_edge.gdshader")
const FEET := preload("res://assets/textures/street/feet.webp")
const LIFT := 0.12        # of what lies on the pavement
const STAMP := 1.9        # the radius the stamp was made with
const ROPE := 2.4         # and how long the rope was
const CARD := Vector2(3.27, 0.075)   # the middle of the sign's card: how high, and how far before its middle
const SIZES: Array[StringName] = [&"small", &"large", &"huge"]

static var _feet: StandardMaterial3D
static var _sole: PlaneMesh
static var _ghost: StandardMaterial3D
static var _edges := {}    # bool, by corner -> ShaderMaterial

var how := How.TOGETHER

var _s: EdictSettings


func _init(s: EdictSettings, p_how: How) -> void:
	_s = s
	how = p_how


# --- The things ---

## The god's glove on a foot from a sewing box or a kitchen, that points up, in one of three sizes. The hand is the child "Hand",
## which may turn round itself; `at_you` it leans over the street.
static func statue(s: EdictSettings, size: int, as_what := How.TOGETHER, at_you := false) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	out._add(out, &"statues", SIZES[size] + &"_foot", Vector3.ZERO)
	var hand := Node3D.new()
	hand.name = &"Hand"
	out.add_child(hand)
	out._add(hand, &"statues", SIZES[size] + (&"_hand_at_you" if at_you else &"_hand"), Vector3.ZERO)
	return out


## A round gold stamp with the hand in it, on a wall with its ribbon (`tails`).
static func stamp(s: EdictSettings, radius: float, as_what := How.TOGETHER, tails := false) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	out._add(out, &"stamp", &"stamp", Vector3.ZERO, Vector3.ONE * radius / STAMP)
	if tails:
		out._add(out, &"stamp", &"tails", Vector3.ZERO, Vector3.ONE * radius / STAMP)
	return out


## A piece of the queue, `long` metres along x from its middle: soles on the ground where to stand, with a post at
## its beginning and a rope to the next one if there are ropes.
static func queue_piece(s: EdictSettings, long: float, has_post: bool, has_rope: bool, as_what := How.TOGETHER) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	if as_what == How.GHOST:
		var line := MeshInstance3D.new()
		line.mesh = SharedMeshes.box(Vector3.ONE)
		line.transform = Transform3D(Basis.from_scale(Vector3(long + 0.1, LIFT, s.feet_size.x * 0.6)), Vector3.UP * LIFT)
		out._make_ghost(line, true)
		out.add_child(line)
	else:
		var count := maxi(roundi(long / s.feet_apart), 1)
		for k in count:
			out._add_feet(Vector3(((k + 0.5) / count - 0.5) * long, LIFT, 0.0))
	var begins := Vector3(-long / 2.0, 0.0, -s.rope_out)
	if has_post:
		out._add(out, &"queue", &"post", begins)
	if has_rope:
		out._add(out, &"queue", &"rope", begins * Vector3(-1.0, 1.0, 1.0), Vector3(long / ROPE, 1.0, 1.0))
	return out


static func queue_sign(s: EdictSettings, as_what := How.TOGETHER) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	out._add(out, &"queue", &"sign", Vector3.ZERO)
	var words := Label3D.new()
	words.text = s.sign_words
	words.font = s.sign_font
	words.font_size = 96
	words.pixel_size = 0.0058
	words.modulate = s.sign_ink
	words.outline_size = 0
	words.position = Vector3(0.0, CARD.x, -CARD.y)
	words.rotation.y = PI
	out.add_child(words)
	return out


# --- What they are made of ---

## The models look to +z, and whoever stands them up means -z.
func _add(on: Node3D, file: StringName, node: StringName, at: Vector3, big := Vector3.ONE) -> void:
	var part := StreetModels.part(file, node, how != How.TOGETHER)
	part.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(big), at)
	if how == How.GHOST:
		_make_ghost(part, false)
	on.add_child(part)


func _add_feet(at: Vector3) -> void:
	if _feet == null:
		_sole = PlaneMesh.new()
		_sole.size = _s.feet_size
		_feet = StandardMaterial3D.new()
		_feet.albedo_texture = FEET
		_feet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_feet.roughness = 1.0
	var pair: MeshInstance3D = BatchedMesh.new() if how == How.TOGETHER else MeshInstance3D.new()
	pair.mesh = _sole
	pair.material_override = _feet
	pair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pair.transform = Transform3D(Basis(Vector3.UP, _s.feet_turned), at)
	add_child(pair)


func _make_ghost(part: MeshInstance3D, by_corner: bool) -> void:
	part.material_override = _glass(_s)
	part.material_overlay = _edge(_s, by_corner)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _glass(s: EdictSettings) -> StandardMaterial3D:
	if _ghost == null:
		_ghost = StandardMaterial3D.new()
		_ghost.albedo_color = s.ghost
	return _ghost


static func _edge(s: EdictSettings, by_corner: bool) -> ShaderMaterial:
	if not _edges.has(by_corner):
		var edge := ShaderMaterial.new()
		edge.shader = EDGE
		edge.set_shader_parameter(&"pixels", s.ghost_edge)
		edge.set_shader_parameter(&"by_corner", by_corner)
		_edges[by_corner] = edge
	return _edges[by_corner]
