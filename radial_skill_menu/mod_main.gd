extends ModData

const MENU_SCENE_PATH := "res://mods/radial_skill_menu/radial_skill_menu.tscn"
const EDITOR_SCENE_PATH := "res://mods/radial_skill_menu/radial_skill_editor.tscn"
const MENU_NODE_NAME := "RadialSkillMenu"
const EDITOR_NODE_NAME := "RadialSkillEditor"


func _init() -> void:
	print("[radial_mod] _init immediate start")
	var main_loop = Engine.get_main_loop()
	print("[radial_mod] main_loop=", main_loop)
	if main_loop == null:
		return
	var root = main_loop.root
	print("[radial_mod] root=", root)
	if root == null:
		return

	_attach_scene(root, MENU_SCENE_PATH, MENU_NODE_NAME)
	_attach_scene(root, EDITOR_SCENE_PATH, EDITOR_NODE_NAME)
	print("[radial_mod] _init immediate end")


func _attach_scene(root: Node, scene_path: String, node_name: String) -> void:
	if root.get_node_or_null(node_name) != null:
		print("[radial_mod] already exists: ", node_name)
		return
	if not ResourceLoader.exists(scene_path):
		print("[radial_mod] scene not found: ", scene_path)
		return
	var packed = ResourceLoader.load(scene_path) as PackedScene
	if packed == null:
		print("[radial_mod] load failed: ", scene_path)
		return
	var inst = packed.instance()
	if inst == null:
		print("[radial_mod] instance failed: ", scene_path)
		return
	inst.name = node_name
	root.add_child(inst)
	print("[radial_mod] added: ", node_name)
