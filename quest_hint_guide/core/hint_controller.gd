extends Node

const HintDefinitions := preload("res://mods/quest_hint_guide/core/hint_definitions.gd")
const MapHintOverlayScene := preload("res://mods/quest_hint_guide/ui/map/map_hint_overlay.tscn")
const MinimapHintMarker := preload("res://mods/quest_hint_guide/ui/map/minimap_hint_marker.gd")
const SYNC_INTERVAL := 0.1

var _overlay_instance: Control = null
var _minimap_marker := MinimapHintMarker.new()
var _hint_definitions := HintDefinitions.new()
var _active_hint: Dictionary = {}
var _sync_elapsed: float = 0.0

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## 常駐ノード起動時に遷移シグナル監視を開始する
func _ready() -> void:
	_connect(get_tree(), "node_added", self, "_on_node_added")
	_connect(SceneChanger, "scene_changed", self, "_on_scene_changed")

## 未接続の場合のみシグナルを接続する
func _connect(source: Object, signal_name: String, target: Object, method_name: String) -> void:
	if not source.is_connected(signal_name, target, method_name):
		source.connect(signal_name, target, method_name)

## マップノード追加時: 新しいMapにオーバーレイがなければ差し込む
func _on_node_added(node: Node) -> void:
	if node.name == "Map":
		call_deferred("_attach_map_hint_overlay")

## Mapにヒント用のオーバーレイをアタッチする
func _attach_map_hint_overlay() -> void:
	if not _is_game_interface_ready() or _is_atreu_mode():
		return

	var ctrl_map := VarsGlobal.GameInterface.CtrlMap as Control
	if is_instance_valid(_overlay_instance) and _overlay_instance.get_parent() == ctrl_map:
		return

	var inst := MapHintOverlayScene.instance() as Control
	inst.name = "QuestHintMapOverlay"
	ctrl_map.add_child(inst)
	_overlay_instance = inst

#####################################################################
# シーンチェンジのタイミングで発火するイベント
#####################################################################
## シーン遷移完了時: ヒント再評価してから、今のCtrlMapに合わせて張り直し・同期する
func _on_scene_changed() -> void:
	if not _is_game_data_ready() or _is_atreu_mode():
		return
	_refresh_hints()
	call_deferred("_sync_after_scene_change")

## ヒントを再評価し、必要に応じて目標変更通知を出す
func _refresh_hints() -> void:
	var prev_id := _hint_definitions.get_last_hint_id()
	if _active_hint.get("id", "") != prev_id:
		_active_hint = {}

	_active_hint = _hint_definitions.select_active_hint(_active_hint)
	var next_id: String = _active_hint.get("id", "")

	var enabled := _hint_definitions.is_hint_enabled()
	if enabled and prev_id != next_id and prev_id != "" and next_id != "":
		Notification.show_notif(tr("QHG_OBJECTIVE_CHANGED"))

	_hint_definitions.set_last_hint_id(next_id)

## シーン遷移後: マップオーバーレイとミニマップマーカーをそれぞれ同期する
func _sync_after_scene_change() -> void:
	if not _is_game_interface_ready():
		return

	_sync_map_overlay()
	_sync_minimap_marker(_hint_definitions.is_hint_enabled())

## シーン遷移後: 今のCtrlMapに合わせてマップオーバーレイを張り直し・同期する
func _sync_map_overlay() -> void:
	var ctrl_map := VarsGlobal.GameInterface.CtrlMap as Control
	if is_instance_valid(_overlay_instance) and _overlay_instance.get_parent() != ctrl_map:
		_overlay_instance.queue_free()
		_overlay_instance = null

	if not is_instance_valid(_overlay_instance):
		var inst := MapHintOverlayScene.instance() as Control
		inst.name = "QuestHintMapOverlay"
		ctrl_map.add_child(inst)
		_overlay_instance = inst

	_overlay_instance.sync_display(_hint_definitions.is_hint_enabled(), _active_hint)

## ミニマップ側のマーカーを現在のヒント状態へ同期する
func _sync_minimap_marker(enabled: bool) -> void:
	_minimap_marker.sync_marker(enabled, _active_hint)

#####################################################################
# 毎フレーム発火するイベント
#####################################################################
## マップ表示中のズーム/タブ/ポップアップ追従とミニマップマーカーを間引き同期する
func _process(delta: float) -> void:
	if not _is_game_data_ready() or not _is_game_interface_ready() or _is_atreu_mode():
		return

	_sync_elapsed += delta
	if _sync_elapsed < SYNC_INTERVAL:
		return
	_sync_elapsed = 0.0

	_sync_minimap_marker(_hint_definitions.is_hint_enabled())

	var ctrl_map := VarsGlobal.GameInterface.CtrlMap as Control
	if not ctrl_map.visible:
		return

	if is_instance_valid(_overlay_instance):
		_overlay_instance.sync_display(_hint_definitions.is_hint_enabled(), _active_hint)

#####################################################################
# ヒント表示が切り替わったタイミングで発火するイベント
#####################################################################
## ヒント表示ON/OFFをセーブデータへ反映し、表示状態を更新する
func on_hint_setting_changed(enabled: bool) -> void:
	if not _is_game_data_ready():
		return

	_hint_definitions.set_hint_enabled(enabled)
	_active_hint = _hint_definitions.select_active_hint(_active_hint)
	var next_id: String = _active_hint.get("id", "")
	_hint_definitions.set_last_hint_id(next_id)

	if enabled:
		Notification.show_notif(tr("QHG_HINT_ENABLED"))
	else:
		Notification.show_notif(tr("QHG_HINT_DISABLED"))

	if is_instance_valid(_overlay_instance):
		_overlay_instance.sync_display(enabled, _active_hint)
	_sync_minimap_marker(enabled)

#####################################################################
# 共通処理
#####################################################################
## VarsGlobal.game_dataが利用可能かを判定する
func _is_game_data_ready() -> bool:
	return VarsGlobal.game_data is Dictionary

## VarsGlobal.GameInterfaceが利用可能かを判定する
func _is_game_interface_ready() -> bool:
	return is_instance_valid(VarsGlobal.GameInterface)

## アトレイユモードかどうかを判定する
func _is_atreu_mode() -> bool:
	return VarsGlobal.current_player_char == "atreu"
