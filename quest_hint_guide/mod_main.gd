extends ModData

const LOCALIZATION_DIR := "res://mods/quest_hint_guide/localization/"
const TRANSLATION_SUFFIX := ".translation"
const HINT_CONTROLLER_PATH := "res://mods/quest_hint_guide/core/hint_controller.gd"
const HINT_CONTROLLER_NODE_NAME := "QuestHintGuideNode"
const XANDRIA_HOOK_PATH := "res://mods/quest_hint_guide/ui/dialog/xandria_house_hint_dialog_hook.gd"
const XANDRIA_HOOK_NODE_NAME := "QuestHintXandriaHouseHook"

## Mod初期化時に翻訳登録と常駐ノードの生成・接続・追加を行う
func _init() -> void:
	_load_translations()
	_attach_mod_nodes()

## localizationフォルダ内の翻訳リソースを登録する
func _load_translations() -> void:
	for file_name in FuncsFiles.get_files(LOCALIZATION_DIR):
		if file_name.ends_with(TRANSLATION_SUFFIX):
			var file_path = LOCALIZATION_DIR + file_name
			var tr_res := ResourceLoader.load(file_path, "Translation", true)
			TranslationServer.add_translation(tr_res)

## Mod用のスクリプトがGCで破棄されないよう、root直下に常駐させる
func _attach_mod_nodes() -> void:
	var root = Engine.get_main_loop().root

	var controller_node := _build_mod_node(HINT_CONTROLLER_PATH, HINT_CONTROLLER_NODE_NAME)
	root.call_deferred("add_child", controller_node)

	var hook_node := _build_mod_node(XANDRIA_HOOK_PATH, XANDRIA_HOOK_NODE_NAME)
	hook_node.connect("hint_setting_changed", controller_node, "on_hint_setting_changed")
	root.call_deferred("add_child", hook_node)

## スクリプトを読み込んで常駐用Nodeインスタンスを生成する
func _build_mod_node(script_path: String, node_name: String) -> Node:
	var script := ResourceLoader.load(script_path) as Script
	var node := Node.new()
	node.name = node_name
	node.pause_mode = Node.PAUSE_MODE_PROCESS
	node.set_script(script)
	return node
