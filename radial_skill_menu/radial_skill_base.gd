extends Control

const MOD_KEY_RADIAL_SKILL_MENU_SLOTS := "mod_radial_skill_menu_slots"
const MAX_SLOTS := 8
const CARDINAL_HALF_ANGLE_DEG := 20.0 # 上下左右の片側許容角度(22.5で均等、小さくするほど斜めが広い)

var _paused_by_self: bool = false # この画面自身でゲームを一時停止したか
var _prev_inv_disabled: bool = false # 画面を開く前のインベントリ無効状態の退避用
var _prev_map_disabled: bool = false # 画面を開く前のマップ無効状態の退避用
var _selected_slot_number: int = 0 # 現在選択中のスロット番号(0〜7)
var _slots: Array = [] # 全スロット(0〜7)に設定済みの元素結合・スキルのenum名配列

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	visible = false

#####################################################################
# 画面のロック・競合判定に関わる共通処理
#####################################################################
## このUI(ラジアルメニュー/エディター)を利用可能か
func _can_use_ui(sibling_name: String) -> bool:
	if _is_sibling_ui_busy(sibling_name):
		return false
	if VarsGlobal.Player == null or VarsGlobal.GameInterface == null:
		return false
	if not (VarsGlobal.game_data is Dictionary):
		return false
	if not _has_multiple_equipment():
		return false
	if VarsGlobal.game_data.get("player_hp_now", 0) < 1:
		return false
	if VarsGlobal.GameInterface.dialog_active:
		return false
	if not visible and get_tree().paused:
		return false
	return true

## 兄弟ノードとして配置された別UI(エディター/メニュー)が稼働中か
func _is_sibling_ui_busy(sibling_name: String) -> bool:
	var parent := get_parent()
	if parent == null:
		return false
	var sibling := parent.get_node_or_null(sibling_name)
	if sibling == null:
		return false
	if sibling.visible:
		return true
	if "_paused_by_self" in sibling and sibling._paused_by_self:
		return true
	return false

## 複数装備(MULTIPLE_EQUIPMENT)のアビリティを入手済みか
func _has_multiple_equipment() -> bool:
	return ElementalCircuits.was_obtained(
		GVar.EC_MODE.ABILITY,
		GVar.EC_ABILITY.MULTIPLE_EQUIPMENT
	)

## 現在のインベントリやマップへの切り替え可否の状態を保存する
func _capture_menu_locks() -> void:
	_prev_inv_disabled = VarsGlobal.inventory_disabled
	_prev_map_disabled = VarsGlobal.map_button_disabled

## 現在のUI以外を触れないようにロックする
func _force_ui_lock() -> void:
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_self = true
	_lock_game_menus()

## マップやインベントリの開閉をできないようにロックする
func _lock_game_menus() -> void:
	VarsGlobal.inventory_disabled = true
	VarsGlobal.map_button_disabled = true

## マップやインベントリの開閉の可否の状態を元に戻す
func _restore_game_menus() -> void:
	VarsGlobal.inventory_disabled = _prev_inv_disabled
	VarsGlobal.map_button_disabled = _prev_map_disabled

## マップ・インベントリのロックと自身でかけた一時停止を解除する
func _release_ui_lock() -> void:
	_restore_game_menus()
	if _paused_by_self:
		get_tree().paused = false
		_paused_by_self = false

#####################################################################
# スロットデータと訳語の取得に関わる共通処理
#####################################################################
## ラジアルメニューの各スロットにセットしている情報を取得する
func _load_slots() -> Array:
	var saved_list: Array = VarsGlobal.game_data.get(MOD_KEY_RADIAL_SKILL_MENU_SLOTS, [])
	var slots := []

	for i in range(MAX_SLOTS):
		var alloy_enum := "NONE"
		var skill_enum := "NONE"
		if i < saved_list.size():
			var entry: Dictionary = saved_list[i]
			alloy_enum = entry.get("alloy_enum", "NONE")
			skill_enum = entry.get("skill_enum", "NONE")

		slots.append({
			"alloy_enum": alloy_enum,
			"skill_enum": skill_enum
		})

	return slots

## enum名から元素結合の表示用データ(id/enum_name/name/desc/attr_id)を取得する
func _get_alloy_item(enum_name: String) -> Dictionary:
	var item_id: int = GVar.ALLOYS.get(enum_name, GVar.ALLOYS.NONE)
	if enum_name == "NONE" or item_id < 0:
		return {
			"id": GVar.ALLOYS.NONE,
			"enum_name": "NONE",
			"name": tr("NONE"),
			"desc": tr("ABOUT_ALLOY"),
			"attr_id": -1
		}
	return {
		"id": item_id,
		"enum_name": enum_name,
		"name": tr(enum_name + "_TITLE"),
		"desc": tr(enum_name + "_DESC"),
		"attr_id": _get_alloy_attr_id(item_id)
	}

## enum名からアクションスキルの表示用データ(id/enum_name/name/desc/attr_id)を取得する
func _get_skill_item(enum_name: String) -> Dictionary:
	var item_id: int = GVar.EC_ACTION.get(enum_name, GVar.EC_ACTION.NONE)
	if enum_name == "NONE" or item_id < 0:
		return {
			"id": GVar.EC_ACTION.NONE,
			"enum_name": "NONE",
			"name": tr("NONE"),
			"desc": tr("ABOUT_ACTION"),
			"attr_id": -1
		}
	return {
		"id": item_id,
		"enum_name": enum_name,
		"name": ElementalCircuits.get_circuit_string(GVar.EC_MODE.ACTION, item_id, true),
		"desc": tr(enum_name + "_DESC"),
		"attr_id": _get_skill_attr_id(item_id)
	}

## 元素結合IDから属性アイコンのフレーム番号(GVar.ATTRB_ELEMENTAL、無属性は-1)を取得する
func _get_alloy_attr_id(alloy_id: int) -> int:
	if alloy_id < 0:
		return -1
	return _parse_first_attr_id(Alloys.get_attrbs_elemental(alloy_id + 1))

## アクションスキルIDから属性アイコンのフレーム番号(GVar.ATTRB_ELEMENTAL、無属性は-1)を取得する
func _get_skill_attr_id(skill_id: int) -> int:
	if skill_id < 0:
		return -1
	return _parse_first_attr_id(ElementalCircuits.get_attrbs_elemental(skill_id))

## 属性名配列から最初に一致したGVar.ATTRB_ELEMENTALの値を返す(該当なしは-1)
func _parse_first_attr_id(attrs: Array) -> int:
	for attr_name in attrs:
		var attr_id: int = GVar.ATTRB_ELEMENTAL.get(attr_name, -1)
		if attr_id >= 0:
			return attr_id
	return -1

#####################################################################
# スロット表示更新に関わる共通処理
#####################################################################
## ラジアルメニューの各スロットの表示設定を更新する
func _refresh_all_slots(slots_container: Node2D) -> void:
	for i in range(MAX_SLOTS):
		var slot_node := slots_container.get_node("Slot%d" % i)
		var data: Dictionary = _slots[i]
		_apply_alloy_visual(
			slot_node.get_node("AlloyCircuit") as Node2D,
			slot_node.get_node("AlloyIcon") as Sprite,
			slot_node.get_node("AlloyAttrIcon") as Sprite,
			GVar.ALLOYS.get(data["alloy_enum"], -1)
		)
		_apply_skill_visual(
			slot_node.get_node("SkillCircuit") as Node2D,
			slot_node.get_node("SkillAttrIcon") as Sprite,
			GVar.EC_ACTION.get(data["skill_enum"], -1)
		)

## 元素結合の見た目を設定値に応じて調整する
func _apply_alloy_visual(circuit: Node2D, icon: Sprite, attr_icon: Sprite, alloy_id: int) -> void:
	circuit.action = -1
	circuit.ability = -1
	circuit.subweapon = -1
	circuit.circuit_mode = -1
	icon.visible = (alloy_id >= 0)
	if alloy_id >= 0:
		icon.frame = alloy_id
	_apply_attr_icon(attr_icon, _get_alloy_attr_id(alloy_id))

## アクションスキルの見た目を設定値に応じて調整する
func _apply_skill_visual(circuit: Node2D, attr_icon: Sprite, skill_id: int) -> void:
	circuit.circuit_mode = GVar.EC_MODE.ACTION
	circuit.action = skill_id
	_apply_attr_icon(attr_icon, _get_skill_attr_id(skill_id))

## 属性アイコンの表示状態とフレーム番号を更新する
func _apply_attr_icon(attr_icon: Sprite, attr_id: int) -> void:
	if attr_icon == null:
		return
	attr_icon.visible = (attr_id >= 0)
	if attr_id >= 0:
		attr_icon.frame = attr_id

#####################################################################
# 右スティック入力に関わる共通処理
#####################################################################
## 右スティックの傾きの方向や強さの情報を取得する
func _read_right_stick() -> Vector2:
	return Vector2(
		Input.get_action_raw_strength("r_joy_right") - Input.get_action_raw_strength("r_joy_left"),
		Input.get_action_raw_strength("r_joy_down") - Input.get_action_raw_strength("r_joy_up")
	)

## 傾きベクトルから最寄りの8方向スロット番号(0〜7)を算出する
func _vector_to_slot_number(vec: Vector2) -> int:
	# 右(3時)を0度とした時計回りの角度(0〜360度)を取得
	var deg := fposmod(rad2deg(atan2(vec.y, vec.x)), 360.0)
	# 90度ごとの象限(0:右下, 1:左下, 2:左上, 3:右上)と象限内の角度(0〜90度)に分解
	var quadrant := int(deg / 90.0) % 4
	var local_deg := fmod(deg, 90.0)

	if local_deg < CARDINAL_HALF_ANGLE_DEG:
		return quadrant * 2
	if local_deg >= 90.0 - CARDINAL_HALF_ANGLE_DEG:
		return wrapi(quadrant * 2 + 2, 0, MAX_SLOTS)
	return quadrant * 2 + 1
	
