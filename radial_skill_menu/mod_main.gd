extends ModData

const MENU_SCENE_PATH := "res://mods/radial_skill_menu/radial_skill_menu.tscn"
const EDITOR_SCENE_PATH := "res://mods/radial_skill_menu/radial_skill_editor.tscn"
const MENU_NODE_NAME := "RadialSkillMenu"
const EDITOR_NODE_NAME := "RadialSkillEditor"


func _init() -> void:
	var main_loop = Engine.get_main_loop()
	var root = main_loop.root
	_attach_scene(root, MENU_SCENE_PATH, MENU_NODE_NAME)
	_attach_scene(root, EDITOR_SCENE_PATH, EDITOR_NODE_NAME)

func _attach_scene(root: Node, scene_path: String, node_name: String) -> void:
	var packed = ResourceLoader.load(scene_path)
	var inst = packed.instance()
	inst.name = node_name
	root.add_child(inst)
