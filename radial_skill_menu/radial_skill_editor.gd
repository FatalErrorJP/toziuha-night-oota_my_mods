extends "res://mods/radial_skill_menu/radial_skill_base.gd"

enum EditTarget { ALLOY, ACTION }

const TOGGLE_KEY_SCANCODE := KEY_F10
const STICK_THRESHOLD := 0.50
const LIST_ITEM_NORMAL_COLOR := Color.white
const LIST_ITEM_SELECTED_COLOR := Color.khaki

var _edit_target: int = EditTarget.ALLOY # 現在編集中の対象種別(元素結合/アクションスキル)
var _list_index: int = 0 # 中央リストで現在選択中の項目インデックス
var _list_rows: Array = [] # 中央リストに生成した行コンテナ(HBoxContainer)の参照配列
var _owned_alloys: Array = [] # 所持済みの元素結合データ一覧(先頭に「なし」を含む)
var _owned_skills: Array = [] # 所持済みのアクションスキルデータ一覧(先頭に「なし」を含む)

onready var _pointers_root: Node2D = $RootControl/Pointers
onready var _slots_container: Node2D = $RootControl/EditorSlotsContainer
onready var _target_alloy_circuit: Node2D = $RootControl/TargetAlloyBox/AlloyCircuit
onready var _target_alloy_icon: Sprite = $RootControl/TargetAlloyBox/AlloyIcon
onready var _target_alloy_attr_icon: Sprite = $RootControl/TargetAlloyBox/AlloyAttrIcon
onready var _target_skill_circuit: Node2D = $RootControl/TargetSkillBox/SkillCircuit
onready var _target_skill_attr_icon: Sprite = $RootControl/TargetSkillBox/SkillAttrIcon
onready var _target_mode_label: Label = $RootControl/TargetModeLabel
onready var _list_title_label: Label = $RootControl/ListPanel/ListTitleLabel
onready var _scroll_container: ScrollContainer = $RootControl/ListPanel/ScrollContainer
onready var _list_container: VBoxContainer = $RootControl/ListPanel/ScrollContainer/ListContainer
onready var _template_item_row: HBoxContainer = $RootControl/ListPanel/ScrollContainer/ListContainer/TemplateItemRow
onready var _preview_alloy_circuit: Node2D = $RootControl/PreviewPanel/PreviewVisual/AlloyCircuit
onready var _preview_alloy_icon: Sprite = $RootControl/PreviewPanel/PreviewVisual/AlloyIcon
onready var _preview_skill_circuit: Node2D = $RootControl/PreviewPanel/PreviewVisual/SkillCircuit
onready var _preview_attr_icon: Sprite = $RootControl/PreviewPanel/PreviewVisual/AttrIcon
onready var _name_label: Label = $RootControl/PreviewPanel/NameLabel
onready var _desc_label: Label = $RootControl/PreviewPanel/DescLabel

#####################################################################
# フレーム毎に発火するイベント
#####################################################################
func _process(_delta: float) -> void:
	if not visible:
		return

	_force_ui_lock()
	_handle_right_stick_slot()

#####################################################################
# キーが入力されたときに発火するイベント
#####################################################################
func _unhandled_input(event: InputEvent) -> void:
	# ラジアルメニューの編集画面の開閉および単発キー操作を行うためのイベント
	# 開閉は本来インプットマップで指定すべきだが、適切なアクションが存在しないためF10キー決め打ちで判定する
	if _is_toggle_key_pressed(event):
		_toggle_editor()
		get_tree().set_input_as_handled()
		return

	if not visible:
		return

	# 左スティック及び決定ボタンの操作内容に応じて再描画を行う
	if event.is_action_pressed("ui_left"):
		_switch_edit_target(EditTarget.ALLOY)
		get_tree().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_switch_edit_target(EditTarget.ACTION)
		get_tree().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_move_list_selection(-1)
		get_tree().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_move_list_selection(1)
		get_tree().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_set_slot_item()
		get_tree().set_input_as_handled()

#####################################################################
# ラジアルメニューの編集画面の開閉に関わる処理
#####################################################################
## ラジアルメニューの編集画面の開閉用のキーを入力したか
func _is_toggle_key_pressed(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return false
	return event.scancode == TOGGLE_KEY_SCANCODE

## ラジアルメニューの編集画面の開閉処理
func _toggle_editor() -> void:
	if visible:
		_close_editor()
	elif _can_use_ui("RadialSkillMenu"):
		_open_editor()

## ラジアルメニューの編集画面を閉じる
func _close_editor() -> void:
	visible = false
	_release_ui_lock()

## ラジアルメニューの編集画面を開く
func _open_editor() -> void:
	visible = true
	raise()
	_capture_menu_locks()
	_force_ui_lock()
	_load_editor_data()
	_sync_list_index()
	_rebuild_list_items()
	_refresh_all_slots(_slots_container)
	_refresh_ui()

## エディター画面に表示する情報を取得する
func _load_editor_data() -> void:
	_owned_alloys = _get_owned_alloys()
	_owned_skills = _get_owned_skills()
	_slots = _load_slots()

## 所有済の元素結合の一覧を取得する
func _get_owned_alloys() -> Array:
	var result := [_get_alloy_item("NONE")]
	var owned_alloys: Dictionary = VarsGlobal.game_data.get("player_ec_alloy", {})
	var keys := GVar.ALLOYS.keys()
	var values := GVar.ALLOYS.values()

	for item_id in owned_alloys.keys():
		if item_id == GVar.ALLOYS.NONE:
			continue
		var idx := values.find(item_id)
		if idx < 0:
			continue
		result.append(_get_alloy_item(keys[idx]))
	return result

## 所有済のアクションスキルの一覧を取得する
func _get_owned_skills() -> Array:
	var result := [_get_skill_item("NONE")]
	var owned_skills: Array = VarsGlobal.game_data.get("player_ec_action", [])
	var keys := GVar.EC_ACTION.keys()
	var values := GVar.EC_ACTION.values()

	for item_id in owned_skills:
		if item_id == GVar.EC_ACTION.NONE:
			continue
		var idx := values.find(item_id)
		if idx < 0:
			continue
		result.append(_get_skill_item(keys[idx]))
	return result

## 画面中央の元素結合/アクションスキルの一覧の選択状態を
## カレントスロットにセットしている元素結合/アクションスキルに同期する
func _sync_list_index() -> void:
	var selected_slot: Dictionary = _slots[_selected_slot_number]
	var items: Array
	var target_enum: String

	if _edit_target == EditTarget.ALLOY:
		items = _owned_alloys
		target_enum = selected_slot["alloy_enum"]
	else:
		items = _owned_skills
		target_enum = selected_slot["skill_enum"]

	for i in range(items.size()):
		if items[i]["enum_name"] == target_enum:
			_list_index = i
			return
	_list_index = 0

## 画面中央のリスト項目を再作成する
func _rebuild_list_items() -> void:
	# 古いリストをクリアする
	for child in _list_container.get_children():
		if child != _template_item_row:
			child.queue_free()
	_list_rows.clear()

	# 新しいリストを作成する
	var items := _get_current_items()
	for i in range(items.size()):
		var row := _template_item_row.duplicate() as HBoxContainer
		row.visible = true
		var name_label := row.get_node("NameLabel") as Label
		name_label.text = items[i]["name"]
		var attr_icon := row.get_node("AttrIconSlot/AttrIcon") as Sprite
		_apply_attr_icon(attr_icon, items[i]["attr_id"])
		_list_container.add_child(row)
		_list_rows.append(row)

## 編集中の元素結合/アクションスキルの一覧を取得する
func _get_current_items() -> Array:
	if _edit_target == EditTarget.ALLOY:
		return _owned_alloys
	return _owned_skills

## 画面全体の表示を最新状態に更新する
func _refresh_ui() -> void:
	# 左上の選択中のスロットの元素結合/アクションスキルを表示設定を更新し、再描画する
	var selected_slot: Dictionary = _slots[_selected_slot_number]
	var target_key: String = EditTarget.keys()[_edit_target]
	_target_mode_label.text = tr(target_key)
	_list_title_label.text = tr(target_key)
	_apply_alloy_visual(
		_target_alloy_circuit,
		_target_alloy_icon,
		_target_alloy_attr_icon,
		GVar.ALLOYS.get(selected_slot["alloy_enum"], -1)
	)
	_apply_skill_visual(
		_target_skill_circuit,
		_target_skill_attr_icon,
		GVar.EC_ACTION.get(selected_slot["skill_enum"], -1)
	)
	for i in range(MAX_SLOTS):
		_pointers_root.get_node("Pointer%d" % i).visible = (i == _selected_slot_number)

	# 画面中央のリスト項目の選択状態を更新し、再描画する
	var items := _get_current_items()
	for i in range(_list_rows.size()):
		var name_label := _list_rows[i].get_node("NameLabel") as Label
		if i == _list_index:
			name_label.modulate = LIST_ITEM_SELECTED_COLOR
		else:
			name_label.modulate = LIST_ITEM_NORMAL_COLOR
	_scroll_to_selected_item()

	# 画面右側の元素結合/アクションスキルの項目を再描画する
	var item: Dictionary = items[_list_index]
	_name_label.text = item["name"]
	_desc_label.text = item["desc"]
	if _edit_target == EditTarget.ALLOY:
		_preview_alloy_circuit.visible = true
		_preview_alloy_icon.visible = true
		_preview_skill_circuit.visible = false
		_apply_alloy_visual(_preview_alloy_circuit, _preview_alloy_icon, _preview_attr_icon, item["id"])
	else:
		_preview_alloy_circuit.visible = false
		_preview_alloy_icon.visible = false
		_preview_skill_circuit.visible = true
		_apply_skill_visual(_preview_skill_circuit, _preview_attr_icon, item["id"])

## 画面中央のリスト項目の描画を修正し、現在選択中の項目が見える位置までスクロールする
func _scroll_to_selected_item() -> void:
	yield(get_tree(), "idle_frame")
	var row = _list_rows[_list_index]
	if is_instance_valid(row):
		_scroll_container.ensure_control_visible(row)

#####################################################################
# ラジアルメニューの編集画面の操作に関わる処理
#####################################################################
## 左上の元素結合/アクションスキルの切替に伴う再描画処理
func _switch_edit_target(next_target: int) -> void:
	_edit_target = next_target
	_sync_list_index()
	_rebuild_list_items()
	_refresh_ui()

## 中央のリスト項目の選択の上下入力での切替に伴う再描画処理
func _move_list_selection(step: int) -> void:
	var items := _get_current_items()
	_list_index = wrapi(_list_index + step, 0, items.size())
	_refresh_ui()

## リストで選択中の項目を現在のスロットにセットする
func _set_slot_item() -> void:
	var selected_slot: Dictionary = _slots[_selected_slot_number]
	if _edit_target == EditTarget.ALLOY:
		selected_slot["alloy_enum"] = _owned_alloys[_list_index]["enum_name"]
	else:
		selected_slot["skill_enum"] = _owned_skills[_list_index]["enum_name"]
	VarsGlobal.game_data[MOD_KEY_RADIAL_SKILL_MENU_SLOTS] = _slots.duplicate(true)

	_refresh_all_slots(_slots_container)
	_refresh_ui()

## 選択中のスロットの切替に伴う再描画処理
func _handle_right_stick_slot() -> void:
	var r_vec := _read_right_stick()
	if r_vec.length() < STICK_THRESHOLD:
		return

	var next_slot_number := _vector_to_slot_number(r_vec)
	if next_slot_number == _selected_slot_number:
		return

	_selected_slot_number = next_slot_number
	_sync_list_index()
	_refresh_ui()
