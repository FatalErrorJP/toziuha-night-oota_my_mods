extends Node

const VENICE_FONT_PATH := "res://assets/fonts/venice_red_outline.fnt"
const REPLACE_FONT_PATH := "res://assets/tres/fonts/venice_replace.tres"

var _replace_font: DynamicFont = null # 複製した差し替え先のDynamicFont(Mgen+、縁取りなし)

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
func _ready() -> void:
	var base_font := ResourceLoader.load(REPLACE_FONT_PATH, "DynamicFont") as DynamicFont
	_replace_font = base_font.duplicate() as DynamicFont
	_replace_font.outline_size = 0
	get_tree().connect("node_added", self, "_on_node_added")

#####################################################################
# ノード追加時に発火するイベント
#####################################################################
## 追加されたControlがvenice_red_outline.fntを参照していたらMgen+へ差し替える
func _on_node_added(node: Node) -> void:
	if not _uses_venice_font(node):
		return
	node.add_font_override("font", _replace_font)

#####################################################################
# 判定処理
#####################################################################
## 対象ノードがcustom_fonts/fontでvenice_red_outline.fntを使用しているか
func _uses_venice_font(node: Node) -> bool:
	var ctrl := node as Control
	if ctrl == null:
		return false
	if not ctrl.has_font_override("font"):
		return false
	var font := ctrl.get_font("font")
	return font != null and font.resource_path == VENICE_FONT_PATH
