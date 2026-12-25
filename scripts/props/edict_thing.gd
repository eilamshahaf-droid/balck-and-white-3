class_name EdictThing
extends Node3D
## One thing a decree puts on the street (EdictShow), built of a few shared shapes: a statue, a stamp, a piece of a queue. Or its
## ghost, violet with a white edge: what a click would put there. The Artist's models take their place.

## Drawn together with all others of its kind, by itself (where there is no city, or it may be hidden), or as a ghost.
enum How { TOGETHER, ALONE, GHOST }

const HandModel := preload("res://scripts/hand_visual.gd")
const EDGE := preload("res://shaders/ghost_edge.gdshader")
const LIFT := 0.12   # of what lies on the pavement

static var _gloves := {}   # Pose -> ArrayMesh
static var _paints := {}   # Color -> StandardMaterial3D
static var _ghost: StandardMaterial3D
static var _edges := {}    # bool, by corner -> ShaderMaterial

var how := How.TOGETHER

var _s: EdictSettings


func _init(s: EdictSettings, p_how: How) -> void:
	_s = s
	how = p_how


# --- The things ---

## A glove of plaster on its foot, `high` in all, that points up. What points is the child "Hand".
static func statue(s: EdictSettings, high: float, foot: float, as_what := How.TOGETHER) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	out._box(Vector3(high * foot, high * 0.16, high * foot), Vector3(0.0, high * 0.08, 0.0), s.plaster)
	out._box(Vector3(high * foot * 0.74, high * 0.12, high * foot * 0.74), Vector3(0.0, high * 0.22, 0.0), s.plaster)
	var big: float = high * 0.72 / HandModel.LENGTH
	var turns := Node3D.new()
	turns.name = &"Hand"
	turns.position = Vector3(0.0, high * 0.28 + 0.8 * big, 0.0)
	turns.rotation.x = PI / 2.0
	out.add_child(turns)
	out._part(turns, glove(HandModel.Pose.POINT), Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3.ZERO), s.plaster, false)
	return out


## A round gold stamp with the open hand in it, that looks along -z.
static func stamp(s: EdictSettings, radius: float, as_what := How.TOGETHER) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	var lies := Basis(Vector3.RIGHT, PI / 2.0)
	var thick := radius * 0.12
	out._part(out, SharedMeshes.disc(), Transform3D(lies * Basis.from_scale(Vector3(radius, thick, radius)), Vector3.ZERO), s.gold_edge, true)
	out._part(out, SharedMeshes.disc(), Transform3D(lies * Basis.from_scale(Vector3(radius * 0.82, thick, radius * 0.82)),
			Vector3(0.0, 0.0, -thick * 0.4)), s.gold, true)
	var big: float = radius * 1.25 / HandModel.LENGTH
	out._part(out, glove(HandModel.Pose.OPEN), Transform3D(Basis(Vector3.LEFT * big, Vector3.FORWARD * big * 0.4, Vector3.DOWN * big),
			Vector3(0.0, 0.0, -thick * 0.8)), s.gold_glove, false)
	return out


## A piece of the queue's yellow line, `long` metres along x from its middle, with a post at its beginning and a rope
## to the next one if there are ropes.
static func queue_piece(s: EdictSettings, long: float, has_post: bool, has_rope: bool, as_what := How.TOGETHER) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	out._box(Vector3(long, LIFT, s.line_wide), Vector3(0.0, LIFT, 0.0), s.line_color)
	if has_post:
		out._box(Vector3(0.2, 1.5, 0.2), Vector3(-long / 2.0, 0.75, -s.rope_out), s.post_color)
		out._box(Vector3(0.34, 0.2, 0.34), Vector3(-long / 2.0, 1.55, -s.rope_out), s.post_color)
	if has_rope:
		out._box(Vector3(long, 0.15, 0.15), Vector3(0.0, 1.2, -s.rope_out), s.rope_color)
	return out


static func queue_sign(s: EdictSettings, as_what := How.TOGETHER) -> EdictThing:
	var out := EdictThing.new(s, as_what)
	out._box(Vector3(0.22, 3.7, 0.22), Vector3(0.0, 1.85, 0.0), s.sign_pole)
	out._box(Vector3(3.4, 1.9, 0.18), Vector3(0.0, 4.6, 0.0), s.sign_color)
	for side: float in [-1.0, 1.0]:
		var words := Label3D.new()
		words.text = s.sign_words
		words.font = s.sign_font
		words.font_size = 96
		words.pixel_size = 0.0083
		words.modulate = s.sign_ink
		words.outline_size = 0
		words.position = Vector3(0.0, 4.6, side * 0.11)
		words.rotation.y = 0.0 if side > 0.0 else PI
		out.add_child(words)
	return out


## The god's glove, held still in `pose`.
static func glove(pose: int) -> ArrayMesh:
	if not _gloves.has(pose):
		_gloves[pose] = HandModel.cast_of(pose)
	return _gloves[pose]


# --- What they are made of ---

func _box(size: Vector3, at: Vector3, color: Color) -> void:
	_part(self, SharedMeshes.box(Vector3.ONE), Transform3D(Basis.from_scale(size), at), color, true)


func _part(on: Node3D, mesh: Mesh, at: Transform3D, color: Color, by_corner: bool) -> void:
	var part: MeshInstance3D = BatchedMesh.new() if how == How.TOGETHER else MeshInstance3D.new()
	part.mesh = mesh
	part.transform = at
	if how == How.GHOST:
		part.material_override = _glass(_s)
		part.material_overlay = _edge(_s, by_corner)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		part.material_override = _paint(color)
	on.add_child(part)


static func _paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.albedo_texture = null
		_paints[color] = paint
	return _paints[color]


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
