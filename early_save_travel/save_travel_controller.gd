extends Node

const MOD_KEY_PROLOGUE_SCENE_VISITED := "mod_prologue_scene_visited"
const FLAG_SUPERSTATUE := "superstatue"
const MAP_INTERFACE_PATH := "res://stages/oota/map_full_travel_saves.tscn"

# map_full_travel_saves.tscn に登録されているプロローグエリア内の対象シーン名
const PROLOGUE_SCENES := [
	"grijayla_2",
	"grijayla_9b",
	"grijayla_4cb",
	"grijayla_13",
	"grijayla_24",
]


func _ready() -> void:
	_connect(get_tree(), "node_added", self, "_on_node_added")
	_connect(SceneChanger, "scene_changed", self, "_on_scene_changed")


###############################################################################
# 以下、SceneChanger(scene_changed)関連の処理
###############################################################################
## SceneChanger のシーン切替完了時に状態同期と到達記録を行う
func _on_scene_changed() -> void:
	if _is_not_game_data_ready():
		return
	if _is_atreu():
		return

	_sync_travel_saves_flag()
	_sync_current_scene_statues()
	_mark_prologue_save_visited()


## サンドリア(通常)の駅解禁状態と子供(smol_xandria)禁止条件に応じてセーブデータ間のファストトラベルの利用を制御する
func _sync_travel_saves_flag() -> void:
	if _is_smol_xandria():
		_erase_flag(FLAG_SUPERSTATUE)
		return

	if _has_flag("train_event_finished"):
		_add_flag(FLAG_SUPERSTATUE)
	else:
		_erase_flag(FLAG_SUPERSTATUE)


## フラグが未設定の場合のみ追加する
func _add_flag(flag_name: String) -> void:
	if _has_not_flag(flag_name):
		VarsGlobal.add_flag(flag_name)


## フラグが存在する場合のみ削除する
func _erase_flag(flag_name: String) -> void:
	if _has_flag(flag_name):
		VarsGlobal.erase_flag(flag_name)


## 現在のシーン内にあるStatueSaveに対して表示とUIを補完する
func _sync_current_scene_statues() -> void:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return

	_sync_statues_recursive(current_scene)


## シーンツリー配下を再帰的に走査してStatueSaveを補完する
func _sync_statues_recursive(node: Node) -> void:
	if _is_statue_save_node(node):
		_ensure_statue_save_ready(node)

	for child in node.get_children():
		_sync_statues_recursive(child)


## superstatue が有効な場合にStatueSaveの表示とUIを補完する
func _ensure_statue_save_ready(statue: Node) -> void:
	if _has_not_flag(FLAG_SUPERSTATUE):
		return

	var node2d := statue.get_node_or_null("Node2D")
	if node2d != null:
		node2d.visible = true
	var interact_tp := statue.get_node_or_null("InteractTeleport")
	if interact_tp != null:
		interact_tp.visible = true

	_attach_travel_interface_if_needed(statue)


## StatueSave に MapTravelInterface が未生成であれば生成・接続する
func _attach_travel_interface_if_needed(statue: Node) -> void:
	if not ("MapTravelInterface" in statue) or statue.MapTravelInterface != null:
		return
	if not ResourceLoader.exists(MAP_INTERFACE_PATH):
		return

	var map_inst = ResourceLoader.load(MAP_INTERFACE_PATH).instance()
	get_tree().current_scene.add_child(map_inst)
	for n in get_tree().get_nodes_in_group("map_full_travel_interface"):
		_connect(n, "closed", statue, "_on_travel_interface_closed")
		statue.MapTravelInterface = n


## プロローグ終了後に対象セーブポイントへ到達した場合、記録配列へ追加する
func _mark_prologue_save_visited() -> void:
	if _has_not_flag("prologue_finished"):
		return

	var scene_name := _get_current_scene_name()
	if scene_name.empty() or _is_not_prologue_scene(scene_name):
		return

	var visited := _get_prologue_visited_list()
	if scene_name in visited:
		return

	visited.append(scene_name)
	VarsGlobal.game_data[MOD_KEY_PROLOGUE_SCENE_VISITED] = visited


## 現在のメインシーンから拡張子を除いたベース名を取得する
func _get_current_scene_name() -> String:
	var current_scene := get_tree().current_scene
	if current_scene == null or current_scene.filename.empty():
		return ""
	return _extract_scene_name(current_scene.filename)


###############################################################################
# 以下、SceneTree(node_added)関連の処理
###############################################################################
## ツリーへのノード追加時にファストトラベルUIのフックを設定する
func _on_node_added(node: Node) -> void:
	if _is_not_game_data_ready():
		return
	if _is_atreu():
		return

	if _is_save_travel_map_node(node):
		call_deferred("_setup_travel_map_hook", node)


## 対象ノードがセーブポイント(StatueSave)であるかを判定する
func _is_statue_save_node(node: Node) -> bool:
	var raw_name := node.name.trim_prefix("@")
	return raw_name.begins_with("StatueSave")


## 対象ノードがセーブポイント間のファストトラベル用のノードであるかを判定する
func _is_save_travel_map_node(node: Node) -> bool:
	# セーブポイント間のファストトラベルの処理は駅のファストトラベルの処理と共通になっており
	# どちらのノードもmap_full_travel_interfaceグループに所属している
	# どちらのノードかはis_trainプロパティで区別できる。trueが駅用で、falseがセーブポイント用
	if not node.is_in_group("map_full_travel_interface"):
		return false
	return ("is_train" in node) and node.is_train == false


## ファストトラベル選択UIの表示切り替えイベントを監視する
func _setup_travel_map_hook(map_ui: CanvasLayer) -> void:
	_connect(map_ui, "visibility_changed", self, "_on_travel_map_visibility_changed", [map_ui])


## ファストトラベル選択UIの表示を制御する
func _on_travel_map_visibility_changed(map_ui: CanvasLayer) -> void:
	if not map_ui.visible:
		return
	if _is_atreu():
		return

	_filter_prologue_save_buttons(map_ui)


## 未到達の対象セーブポイントボタンを非表示にする
func _filter_prologue_save_buttons(map_ui: CanvasLayer) -> void:
	if not ("ButtonsNode" in map_ui) or map_ui.ButtonsNode.is_empty():
		return

	var buttons_container := map_ui.get_node(map_ui.ButtonsNode)
	var visited := _get_prologue_visited_list()

	for btn in buttons_container.get_children():
		if not ("scene_path" in btn):
			continue

		# プロローグ完了後にまだプロローグエリアのセーブポイントに到達していない場合は
		# ファストトラベル先として選択不可
		var btn_base := _extract_scene_name(btn.scene_path)
		if _is_prologue_scene(btn_base) and not (btn_base in visited):
			btn.visible = false


###############################################################################
# 共通関数
###############################################################################
## 未接続の場合のみシグナルを接続する
func _connect(source: Object, signal_name: String, target: Object, method_name: String, binds: Array = []) -> void:
	if not source.is_connected(signal_name, target, method_name):
		source.connect(signal_name, target, method_name, binds)


## フラグが設定されているかを判定する
func _has_flag(flag_name: String) -> bool:
	return VarsGlobal.has_flag(flag_name)


## フラグが設定されていないかを判定する
func _has_not_flag(flag_name: String) -> bool:
	return not _has_flag(flag_name)


## シーンパスから拡張子を除いたベース名を取得する
func _extract_scene_name(scene_path: String) -> String:
	return scene_path.get_file().replace(".tscn", "")


## セーブデータ内の対象シーン到達配列を取得する
func _get_prologue_visited_list() -> Array:
	var game_data: Dictionary = VarsGlobal.game_data
	return game_data.get(MOD_KEY_PROLOGUE_SCENE_VISITED, [])


## 主人公が子供のサンドリアであるかを判定する
func _is_smol_xandria() -> bool:
	return VarsGlobal.current_player_char == "smol_xandria"


## 主人公がアトレイユであるかを判定する
func _is_atreu() -> bool:
	return VarsGlobal.current_player_char == "atreu"


## 対象シーンが制限対象セーブポイントかを判定する
func _is_prologue_scene(scene_base: String) -> bool:
	return scene_base in PROLOGUE_SCENES


## 対象シーンが制限対象セーブポイントではないかを判定する
func _is_not_prologue_scene(scene_name: String) -> bool:
	return not _is_prologue_scene(scene_name)


# ゲーム起動直後などだとまだメモリに展開されていない可能性があるので、念のための防止措置
func _is_game_data_ready() -> bool:
	return "game_data" in VarsGlobal and VarsGlobal.game_data is Dictionary


# ゲーム起動直後などだとまだメモリに展開されていない可能性があるので、念のための防止措置
func _is_not_game_data_ready() -> bool:
	return not _is_game_data_ready()
