extends "res://mods/radial_skill_menu/radial_skill_base.gd"

const OPEN_STICK_THRESHOLD := 0.70 # メニューを開くスティック傾き
const SELECT_STICK_THRESHOLD := 0.55 # 開いている間に選択スロットを切り替える傾き
const RELEASE_STICK_THRESHOLD := 0.30 # メニューを閉じて確定する傾き
const REOPEN_COOLDOWN_SEC := 0.15 # 閉じた直後に跳ね戻りで再オープンしないための待機秒数
var _reopen_cooldown: float = 0.0 # 再オープン禁止の残り時間(秒)
var _wait_stick_neutral: bool = false # 無効化後に誤爆オープンしないよう、ニュートラル復帰を待つか

onready var _pointer_line: Line2D = $WheelCanvas/PointerLine
onready var _slots_container: Node2D = $WheelCanvas/SlotsContainer
onready var _left_alloy_circuit: Node2D = $WheelCanvas/LeftPanel/AlloyVisual/AlloyCircuit
onready var _left_alloy_icon: Sprite = $WheelCanvas/LeftPanel/AlloyVisual/AlloyIcon
onready var _left_alloy_attr_icon: Sprite = $WheelCanvas/LeftPanel/AlloyVisual/AlloyAttrIcon
onready var _left_title: Label = $WheelCanvas/LeftPanel/TitleLabel
onready var _left_desc: Label = $WheelCanvas/LeftPanel/DescLabel
onready var _right_skill_circuit: Node2D = $WheelCanvas/RightPanel/SkillVisual/SkillCircuit
onready var _right_skill_attr_icon: Sprite = $WheelCanvas/RightPanel/SkillVisual/SkillAttrIcon
onready var _right_title: Label = $WheelCanvas/RightPanel/TitleLabel
onready var _right_desc: Label = $WheelCanvas/RightPanel/DescLabel

#####################################################################
# フレーム毎に発火するイベント
#####################################################################
func _process(delta: float) -> void:
	if _reopen_cooldown > 0.0:
		_reopen_cooldown = max(0.0, _reopen_cooldown - delta)

	if not _can_use_ui("RadialSkillEditor"):
		if visible:
			_close_menu(false)
		return

	if visible:
		_force_ui_lock()

	_handle_right_stick_menu()

#####################################################################
# ラジアルメニューの開閉に関わる処理
#####################################################################
## ラジアルメニューを開く
func _open_menu(slot_number: int) -> void:
	visible = true
	raise()
	_selected_slot_number = slot_number
	_capture_menu_locks()
	_force_ui_lock()
	_slots = _load_slots()
	_refresh_all_slots(_slots_container)
	_refresh_ui()

## ラジアルメニューを閉じる
func _close_menu(confirm: bool) -> void:
	var confirmed_slot := _selected_slot_number
	visible = false
	_reopen_cooldown = REOPEN_COOLDOWN_SEC
	_release_ui_lock()
	if confirm:
		_apply_selected_slot(confirmed_slot)

## 選択したスロットの元素結合とアクションスキルを現在のセットに適用する
func _apply_selected_slot(slot_number: int) -> void:
	var selected_slot: Dictionary = _slots[slot_number]
	var current_set: int = VarsGlobal.game_data["player_current_set"]
	var alloy_id: int = GVar.ALLOYS.get(selected_slot["alloy_enum"], GVar.ALLOYS.NONE)
	var skill_id: int = GVar.EC_ACTION.get(selected_slot["skill_enum"], GVar.EC_ACTION.NONE)

	var alloy_changed := _apply_selected_alloy(current_set, alloy_id)
	var skill_changed := _apply_selected_skill(current_set, skill_id)

	if alloy_changed or skill_changed:
		Audio.play_sfx("ui_success")
		VarsGlobal.GameInterface.update_set_info_quick()

## 元素結合を現在のセットに適用し、変更があればシグナルを発火する
func _apply_selected_alloy(current_set: int, alloy_id: int) -> bool:
	var selected_alloys: Array = VarsGlobal.game_data["player_ec_alloy_selected"]
	if selected_alloys[current_set] == alloy_id:
		return false
	selected_alloys[current_set] = alloy_id
	VarsGlobal.GameInterface.emit_signal("alloy_changed")
	return true

## アクションスキルを現在のセットに適用し、変更があればシグナルを発火する
func _apply_selected_skill(current_set: int, skill_id: int) -> bool:
	var selected_actions: Array = VarsGlobal.game_data["player_ec_action_selected"]
	if selected_actions[current_set] == skill_id:
		return false
	selected_actions[current_set] = skill_id
	VarsGlobal.GameInterface.emit_signal("set_changed")
	return true

#####################################################################
# ラジアルメニューの表示更新に関わる処理
#####################################################################
## ポインター線と左右パネルを現在選択中のスロット内容に更新する
func _refresh_ui() -> void:
	_update_pointer_line()

	var selected_slot: Dictionary = _slots[_selected_slot_number]
	var alloy_item := _get_alloy_item(selected_slot["alloy_enum"])
	var skill_item := _get_skill_item(selected_slot["skill_enum"])

	_left_title.text = alloy_item["name"]
	_left_desc.text = alloy_item["desc"]
	_apply_alloy_visual(_left_alloy_circuit, _left_alloy_icon, _left_alloy_attr_icon, alloy_item["id"])

	_right_title.text = skill_item["name"]
	_right_desc.text = skill_item["desc"]
	_apply_skill_visual(_right_skill_circuit, _right_skill_attr_icon, skill_item["id"])

## 中央から選択中スロットへ向かうポインター線を更新する
func _update_pointer_line() -> void:
	var center := _slots_container.position
	var selected_slot := _slots_container.get_node("Slot%d" % _selected_slot_number) as Node2D
	_pointer_line.points = PoolVector2Array([center, center + selected_slot.position])

#####################################################################
# ラジアルメニューの操作に関わる処理
#####################################################################
## 右スティックの入力状態に応じて開閉と選択スロットの切替を行う
func _handle_right_stick_menu() -> void:
	var r_vec := _read_right_stick()
	var stick_length := r_vec.length()

	if stick_length < RELEASE_STICK_THRESHOLD:
		_wait_stick_neutral = false

	if _is_disable_key_pressed():
		if visible:
			_close_menu(true)
		if stick_length >= RELEASE_STICK_THRESHOLD:
			_wait_stick_neutral = true
		return

	if not visible:
		if _wait_stick_neutral:
			return
		if _reopen_cooldown <= 0.0 and stick_length >= OPEN_STICK_THRESHOLD:
			_open_menu(_vector_to_slot_number(r_vec))
		return

	if stick_length < RELEASE_STICK_THRESHOLD:
		_close_menu(true)
		return

	if stick_length < SELECT_STICK_THRESHOLD:
		return

	var next_slot_number := _vector_to_slot_number(r_vec)
	if next_slot_number == _selected_slot_number:
		return

	_selected_slot_number = next_slot_number
	_refresh_ui()

## ui_focus_next / ui_focus_prev が押されているか
func _is_disable_key_pressed() -> bool:
	return Input.is_action_pressed("ui_focus_next") or Input.is_action_pressed("ui_focus_prev")
