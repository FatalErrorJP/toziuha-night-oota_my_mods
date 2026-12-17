extends Node

enum ItemType { ALLOY, ACTION }

const ALCHEMY_BTN_SCRIPT := preload("res://src/ui_elements/button_alchemy_list_pause.gd")
const ATTR_ICON_TEXTURE := preload("res://assets/sprites/attributes/elemental_color.png")

func _ready() -> void:
	get_tree().connect("node_added", self, "_on_node_added")

func _on_node_added(node: Node) -> void:
	if node.get_script() != ALCHEMY_BTN_SCRIPT:
		return

	var attr_id := _get_attr_id(node.type, node.ide)
	if attr_id < 0:
		return

	node.add_child(_create_icon_slot(attr_id))

## ボタンの種別とIDから属性フレーム番号を取得する(対象外・無属性は-1)
func _get_attr_id(item_type: int, item_id: int) -> int:
	if item_id < 0:
		return -1

	var attrs: Array
	match item_type:
		ItemType.ALLOY:
			attrs = Alloys.get_attrbs_elemental(item_id + 1)
		ItemType.ACTION:
			attrs = ElementalCircuits.get_attrbs_elemental(item_id)
		_:
			return -1

	return GVar.ATTRB_ELEMENTAL.get(attrs[0], -1)

## ボタン右端中央に配置する8x8の属性アイコンノードを作成する
func _create_icon_slot(attr_id: int) -> Control:
	var slot := Control.new()
	slot.name = "ElementalAttrIconSlot"
	slot.anchor_left = 1.0
	slot.anchor_right = 1.0
	slot.anchor_top = 0.5
	slot.anchor_bottom = 0.5
	slot.margin_left = -8.0
	slot.margin_right = 0.0
	slot.margin_top = -4.0
	slot.margin_bottom = 4.0
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var icon := Sprite.new()
	icon.name = "AttrIcon"
	icon.texture = ATTR_ICON_TEXTURE
	icon.hframes = 8
	icon.frame = attr_id
	icon.light_mask = 0
	icon.position = Vector2(4.0, 4.0)
	icon.scale = Vector2(0.5, 0.5)
	slot.add_child(icon)
	return slot
