extends Node

const MOD_KEY_PROLOGUE_SCENE_VISITED := "mod_prologue_scene_visited"
const FLAG_SUPERSTATUE := "superstatue"
const MAP_INTERFACE_PATH := "res://stages/oota/map_full_travel_saves.tscn"
const POSITION_BUTTON_SCENE_PATH := "res://src/ui_elements/_map_full_position_button.tscn"

const CONDITION_BIRSTALL := "birstall"
const CONDITION_CLOCK10 := "clock10"

# map_full_travel_saves.tscn に登録されているプロローグエリア内の対象シーン名
const PROLOGUE_SCENES := [
	"grijayla_2",
	"grijayla_9b",
	"grijayla_4cb",
	"grijayla_13",
	"grijayla_24",
]

# バニラの map_full_travel_saves.tscn に未登録のセーブポイント定義
const EXTRA_SAVE_BUTTONS := [
	{
		"scene_path": "res://stages/oota/clock_tower/clock10.tscn",
		"pos": Vector2(23.5, 55.5),
		"condition": CONDITION_CLOCK10,
	},
	{
		"scene_path": "res://stages/oota/birstall/path_normal/birstall6.tscn",
		"pos": Vector2(-34.5, 10.0),
		"condition": CONDITION_BIRSTALL,
	},
	{
		"scene_path": "res://stages/oota/birstall/path_normal/birstall13b.tscn",
		"pos": Vector2(-19.0, -14.0),
		"condition": CONDITION_BIRSTALL,
	},
	{
		"scene_path": "res://stages/oota/birstall/path_normal/birstall16.tscn",
		"pos": Vector2(5.0, -17.5),
		"condition": CONDITION_BIRSTALL,
	},
	{
		"scene_path": "res://stages/oota/birstall/path_normal/birstall17.tscn",
		"pos": Vector2(-34.5, -5.0),
		"condition": CONDITION_BIRSTALL,
	},
	{
		"scene_path": "res://stages/oota/birstall/path_normal/birstall17b.tscn",
		"pos": Vector2(-19.0, 1.0),
		"condition": CONDITION_BIRSTALL,
	},
	{
		"scene_path": "res://stages/oota/birstall/path_normal/birstall21.tscn",
		"pos": Vector2(-7.0, 25.5),
		"condition": CONDITION_BIRSTALL,
	},
]


## 常駐ノード起動時にシーン追加とシーン切替の監視を開始する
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
		_setup_statue_save(node)

	for child in node.get_children():
		_sync_statues_recursive(child)


## superstatue が有効な場合にStatueSaveの表示とUIを補完する
func _setup_statue_save(statue: Node) -> void:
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


## ファストトラベル選択UIへ追加ボタンを配置し、表示切り替えイベントを監視する
func _setup_travel_map_hook(map_ui: CanvasLayer) -> void:
	if not is_instance_valid(map_ui):
		return

	_add_extra_save_buttons(map_ui)
	_connect(map_ui, "visibility_changed", self, "_on_travel_map_visibility_changed", [map_ui])


## バニラ未登録のセーブポイント用ボタンをButtonsコンテナへ動的追加する
func _add_extra_save_buttons(map_ui: CanvasLayer) -> void:
	if not ("ButtonsNode" in map_ui) or map_ui.ButtonsNode.is_empty():
		return

	var buttons_container := map_ui.get_node(map_ui.ButtonsNode)
	var button_scene := ResourceLoader.load(POSITION_BUTTON_SCENE_PATH) as PackedScene
	if button_scene == null:
		return

	for entry in EXTRA_SAVE_BUTTONS:
		if _has_button_for_scene(buttons_container, entry["scene_path"]):
			continue

		var btn := button_scene.instance() as TextureButton
		var pos: Vector2 = entry["pos"]
		btn.margin_left = pos.x
		btn.margin_top = pos.y
		btn.margin_right = pos.x + 8.0
		btn.margin_bottom = pos.y + 8.0
		btn.show_button_sprite = false
		btn.scene_path = entry["scene_path"]
		buttons_container.add_child(btn)
		_connect(btn, "focus_entered", map_ui, "_on_focus_button", [btn])


## 指定したscene_pathのボタンがすでにコンテナ内に存在するか判定する
func _has_button_for_scene(buttons_container: Node, scene_path: String) -> bool:
	for btn in buttons_container.get_children():
		if ("scene_path" in btn) and btn.scene_path == scene_path:
			return true
	return false


## ファストトラベル選択UIの表示を制御する
func _on_travel_map_visibility_changed(map_ui: CanvasLayer) -> void:
	if not map_ui.visible:
		return
	if _is_atreu():
		return

	_update_save_buttons_visibility(map_ui)


## プロローグ制限および追加セーブポイントの解放条件に応じてボタンの表示を更新する
func _update_save_buttons_visibility(map_ui: CanvasLayer) -> void:
	if not ("ButtonsNode" in map_ui) or map_ui.ButtonsNode.is_empty():
		return

	var buttons_container := map_ui.get_node(map_ui.ButtonsNode)
	var prologue_visited := _get_prologue_visited_list()
	var visited_rooms: Array = VarsGlobal.game_data["visited_rooms"]
	var need_refocus := false

	for btn in buttons_container.get_children():
		if not ("scene_path" in btn):
			continue

		var btn_base := _extract_scene_name(btn.scene_path)
		if _is_prologue_scene(btn_base) and not (btn_base in prologue_visited):
			if btn.has_focus():
				need_refocus = true
			btn.visible = false
			continue

		var extra_condition := _get_extra_button_condition(btn.scene_path)
		if extra_condition.empty():
			continue

		var can_show := (btn_base in visited_rooms) and _is_extra_condition_met(extra_condition)
		if not can_show and btn.has_focus():
			need_refocus = true
		btn.visible = can_show

	if need_refocus:
		_focus_first_visible_button(buttons_container)


## 追加ボタンの解放条件キーを取得する(対象外なら空文字を返す)
func _get_extra_button_condition(scene_path: String) -> String:
	for entry in EXTRA_SAVE_BUTTONS:
		if entry["scene_path"] == scene_path:
			return entry["condition"]
	return ""


## 追加セーブポイントの解放条件を満たしているか判定する
func _is_extra_condition_met(condition: String) -> bool:
	if condition == CONDITION_BIRSTALL:
		return _can_travel_birstall()
	if condition == CONDITION_CLOCK10:
		return _can_travel_clock10()
	return false


## birstallのセーブポイント解放条件(SKULLKEYとGASMASKSULFURの所持)を判定する
func _can_travel_birstall() -> bool:
	var has_skull_key: bool = VarsGlobal.game_data["player_key_objects"].has(GVar.KEYS_OBJECTS.SKULLKEY)
	var has_gas_mask: bool = VarsGlobal.game_data["player_equip_items"].has(GVar.EQUIPMENT.GASMASKSULFUR)
	return has_skull_key and has_gas_mask


## clock10のセーブポイント解放条件(2つのスイッチ作動)を判定する
func _can_travel_clock10() -> bool:
	return _has_flag("stairclock10BlockA") and _has_flag("stairclock10BlockB")


## 表示中のボタンのうち最初の1つへフォーカスを移す
func _focus_first_visible_button(buttons_container: Node) -> void:
	for btn in buttons_container.get_children():
		if btn is Control and btn.visible:
			btn.grab_focus()
			return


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


## ゲームデータがメモリに展開済みかを判定する
func _is_game_data_ready() -> bool:
	return "game_data" in VarsGlobal and VarsGlobal.game_data is Dictionary


## ゲームデータが未展開かを判定する
func _is_not_game_data_ready() -> bool:
	return not _is_game_data_ready()
