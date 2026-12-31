extends Node

signal hint_setting_changed(enabled)

const XANDRIA_HOUSE_SCENE_PATH := "res://stages/oota/eldralis_woods/xandria_house.tscn"
const INTERACT_INDICATOR_PATH := "res://src/game_objects/interactable_area2d_indicator.tscn"
const HINT_DIALOG_SCENE_PATH := "res://mods/quest_hint_guide/ui/dialog/xandria_house_hint_dialog.tscn"
const SHELF_NODE_NAME := "VillageAInterior2"
const HOOK_INDICATOR_NAME := "QuestHintShelfInteract"

var _hint_dialog = null

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## 常駐ノード起動時にシーン追加の監視を開始する
func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	get_tree().connect("node_added", self, "_on_node_added")

## xandria_houseのシーン追加を検知して棚のインタラクトを差し込む
func _on_node_added(node: Node) -> void:
	if node.filename == XANDRIA_HOUSE_SCENE_PATH:
		call_deferred("_attach_shelf_indicator", node)

## VillageAInterior2(サンドリアの家の棚)付近にインタラクト判定を追加する
func _attach_shelf_indicator(scene_root: Node) -> void:
	if not is_instance_valid(scene_root) or VarsGlobal.current_player_char == "atreu":
		return

	var scenario := scene_root.get_node("GameScenario")
	if scenario.get_node_or_null(HOOK_INDICATOR_NAME) != null:
		return

	# インタラクト判定を追加する
	var shelf := scenario.get_node(SHELF_NODE_NAME)
	var indicator_scene := ResourceLoader.load(INTERACT_INDICATOR_PATH)
	var indicator = indicator_scene.instance()
	indicator.name = HOOK_INDICATOR_NAME
	indicator.position = shelf.position

	# インタラクト判定の範囲指定の調整をする
	var shape := RectangleShape2D.new()
	shape.extents = Vector2(18, 12)
	var col := CollisionShape2D.new()
	col.position = Vector2(0, 12)
	col.shape = shape
	indicator.add_child(col)

	# インタラクト操作のヘルパーアイコンの表示位置の調整をする
	var helper = indicator.get_node("HelperIconBtn")
	helper.rect_position.y += 48.0

	scenario.add_child(indicator)
	indicator.connect("interact_requested", self, "_on_shelf_interact_requested")

#####################################################################
# VillageAInterior2(サンドリアの家の棚)をインタラクトした時に発火するイベント
#####################################################################
## 棚を調べたときのイベント
func _on_shelf_interact_requested() -> void:
	if _is_hint_dialog_open():
		return

	_init_hint_dialog()
	_lock_player_and_pause()
	_hint_dialog.clear_dialog_focus()
	_hint_dialog.set_dialog_visible(true)

## ダイアログの初期化
func _init_hint_dialog() -> void:
	if _hint_dialog != null:
		return

	var scene := ResourceLoader.load(HINT_DIALOG_SCENE_PATH)
	var layer = scene.instance()

	_hint_dialog = layer
	_hint_dialog.connect("hint_dialog_answered", self, "_on_hint_dialog_answered")
	get_tree().root.add_child(layer)

## プレイヤー入力とポーズ状態をロックする
func _lock_player_and_pause() -> void:
	VarsGlobal.GameInterface.can_pause = false
	VarsGlobal.Player.set_enabled_input(false)
	VarsGlobal.Player.stop_move()
	get_tree().paused = true

#####################################################################
# ダイアログ内のボタン選択し、決定を押したときに発火するイベント
#####################################################################
## ダイアログの回答結果を確定する
func _on_hint_dialog_answered(enabled: bool) -> void:
	if _is_hint_dialog_open():
		_confirm_hint_dialog(enabled)

## 回答を確定してダイアログを閉じ、ロックを解除してコントローラーへ通知する
func _confirm_hint_dialog(enabled: bool) -> void:
	_hide_hint_dialog()
	Audio.play_sfx("ui_accept")
	emit_signal("hint_setting_changed", enabled)
	_unlock_player_and_pause()

## ダイアログを非表示にし、フォーカス状態を初期化する
func _hide_hint_dialog() -> void:
	_hint_dialog.clear_dialog_focus()
	_hint_dialog.set_dialog_visible(false)

## プレイヤー入力とポーズ状態を元に戻す
func _unlock_player_and_pause() -> void:
	get_tree().paused = false
	VarsGlobal.GameInterface.can_pause = true
	VarsGlobal.Player.set_enabled_input(true)

#####################################################################
# ボタンが押された時に発火するイベント
#####################################################################
## ダイアログ表示中の左右キーの入力に応じて「はい/いいえ」のフォーカスを切り替える
func _unhandled_input(event: InputEvent) -> void:
	if not _is_hint_dialog_open():
		return

	if not event.is_pressed() or event.is_echo():
		return

	if event.is_action("ui_left"):
		_focus_hint_dialog_button(true)
		get_tree().set_input_as_handled()
		return

	if event.is_action("ui_right"):
		_focus_hint_dialog_button(false)
		get_tree().set_input_as_handled()

## 指定した選択肢(true: はい, false: いいえ)へフォーカスを移す
func _focus_hint_dialog_button(is_yes: bool) -> void:
	_hint_dialog.focus_dialog_button(is_yes)
	Audio.play_sfx("ui_changed_value")

## ダイアログが開いているか
func _is_hint_dialog_open() -> bool:
	if _hint_dialog == null:
		return false
	return _hint_dialog.is_dialog_visible()
