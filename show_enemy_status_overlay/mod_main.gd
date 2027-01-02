extends ModData

const CONTROLLER_SCRIPT := preload("res://mods/show_enemy_status_overlay/enemy_status_controller.gd")
const CONTROLLER_NODE_NAME := "ShowEnemyStatusOverlayNode"

## Mod読み込み時に常駐ノードをシーンツリーへ追加する
func _init() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var controller := Node.new()
	controller.name = CONTROLLER_NODE_NAME
	controller.set_script(CONTROLLER_SCRIPT)
	tree.root.call_deferred("add_child", controller)
