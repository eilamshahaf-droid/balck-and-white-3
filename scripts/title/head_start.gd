class_name HeadStart
extends Node
## Uses the time the player spends at the title. In the browser the title comes up before the
## furniture and the props are there: they are in a pack of their own (tools/pack_later.gd), which
## this fetches meanwhile. Then it loads the game's files, one between two pictures, so that New
## Game finds them ready. It hangs at the root, so it goes on behind the loading card, which
## waits for the pack (`is_waiting`, LoadingScreen).

const NAME := &"HeadStart"
const PACK := "later.pck"
const KEPT := "/tmp/later.pck"   # in the page's memory: the browser itself keeps what it fetched
## Fetches it as fast as it comes (an HTTPRequest takes one piece a frame).
const SCRIPT := """
window.later = {got: 0, size: 0, buffer: null, failed: false};
(async () => {
	const later = window.later;
	try {
		const answer = await fetch('%s?v=%s');
		if (!answer.ok) throw answer.status;
		later.size = +answer.headers.get('Content-Length');
		const reader = answer.body.getReader();
		const parts = [];
		for (;;) {
			const {done, value} = await reader.read();
			if (done) break;
			parts.push(value);
			later.got += value.length;
		}
		later.buffer = await new Blob(parts).arrayBuffer();
	} catch (error) {
		later.failed = true;
	}
})();
"""

static var _is_done := false

var _s: TitleSettings = load("res://data/title.tres")
var _is_fetching := false
var _share := 0.0
var _scene := ""
var _files: Array[Resource] = []   # held until the game holds them


## Begin, once in a run; `scene` is the one whose files to load.
static func begin(tree: SceneTree, scene: String) -> void:
	if _is_done or tree.root.has_node(NodePath(NAME)):
		return
	var start := HeadStart.new()
	start.name = NAME
	start._scene = scene
	tree.root.add_child.call_deferred(start)


## Is the pack still on its way: nothing that needs a model can be loaded.
static func is_waiting(tree: SceneTree) -> bool:
	var start := _of(tree)
	return start != null and start._is_fetching


## How much of the pack is here, 0..1.
static func share(tree: SceneTree) -> float:
	var start := _of(tree)
	return start._share if start else 0.0


## Somebody else loads now: no more files from here.
static func leave_it(tree: SceneTree) -> void:
	var start := _of(tree)
	if start:
		_is_done = true
		start.queue_free()


static func _of(tree: SceneTree) -> HeadStart:
	return tree.root.get_node_or_null(NodePath(NAME))


func _ready() -> void:
	if OS.has_feature("web") and not ResourceLoader.exists(_s.later_file):
		await _fetch_pack()
	await get_tree().create_timer(_s.head_start_after).timeout
	for file in LoadingScreen.files_of(_scene):
		if _is_done:
			return
		_files.append(load(file))
		await get_tree().process_frame
	if not _is_done:
		_files.append(load(_scene))


## Again and again until it is there: without it there is no game.
func _fetch_pack() -> void:
	_is_fetching = true
	var version: String = ProjectSettings.get_setting("application/config/version")
	while true:
		JavaScriptBridge.eval(SCRIPT % [PACK, version], true)
		var later := JavaScriptBridge.get_interface("later")
		while later.buffer == null and not later.failed:
			_share = clampf(float(later.got) / maxf(later.size, 1.0), 0.0, 1.0) if later.size else 0.0
			await get_tree().create_timer(_s.later_look).timeout
		if not later.failed and _keep(JavaScriptBridge.js_buffer_to_packed_byte_array(later.buffer)):
			break
		await get_tree().create_timer(_s.later_again).timeout
	JavaScriptBridge.eval("window.later = null", true)
	_is_fetching = false


func _keep(pack: PackedByteArray) -> bool:
	var file := FileAccess.open(KEPT, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(pack)
	file.close()
	return ProjectSettings.load_resource_pack(KEPT)
