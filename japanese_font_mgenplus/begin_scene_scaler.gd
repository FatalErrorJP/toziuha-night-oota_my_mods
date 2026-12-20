extends Node

const BEGIN_SCENE_PATH := "res://stages/oota/prologue/begin_scene.tscn"
const VIEWPORT_PATH := "ViewportContainer/Viewport"
const BASE_VIEWPORT_SIZE := Vector2(341, 192)

var _target_viewport: Viewport = null # 高解像度化対象のBeginScene側Viewport

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
func _ready() -> void:
	var tree := get_tree()
	tree.connect("node_added", self, "_on_node_added")
	tree.get_root().connect("size_changed", self, "_on_root_size_changed")

#####################################################################
# シーン追加・画面サイズ変更時に発火するイベント
#####################################################################
## BeginSceneの追加を検知してViewportを登録し、高解像度化を適用する
func _on_node_added(node: Node) -> void:
	if node.filename != BEGIN_SCENE_PATH:
		return
	_target_viewport = node.get_node(VIEWPORT_PATH) as Viewport
	call_deferred("_apply_scaling")

## ウィンドウサイズ変更時にBeginScene側Viewportのサイズを再適用する
func _on_root_size_changed() -> void:
	call_deferred("_apply_scaling")

#####################################################################
# Viewport解像度の調整処理
#####################################################################
## 対象Viewportにscreen_scaling相当の設定を適用する
func _apply_scaling() -> void:
	# シーン遷移後の解放済みインスタンス参照を防ぐため、生存確認を残す
	if not is_instance_valid(_target_viewport):
		_target_viewport = null
		return
	_target_viewport.size = get_tree().get_root().size
	_target_viewport.set_size_override(true, BASE_VIEWPORT_SIZE)
	_target_viewport.set_size_override_stretch(true)
