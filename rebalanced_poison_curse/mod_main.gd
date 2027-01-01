extends ModData

const CONTROLLER_SCRIPT_PATH := "res://mods/rebalanced_poison_curse/status_rebalance_controller.gd"
const CONTROLLER_NODE_NAME := "RebalancedPoisonCurseNode"

## Mod初期化時に常駐コントローラノードをroot直下へ追加する
func _init() -> void:
	# _init()内で生成したノードがGCで破棄されないよう、root直下に常駐させる
	var controller_script := ResourceLoader.load(CONTROLLER_SCRIPT_PATH) as Script
	var controller_node := Node.new()
	controller_node.name = CONTROLLER_NODE_NAME
	controller_node.pause_mode = Node.PAUSE_MODE_PROCESS
	controller_node.set_script(controller_script)
	Engine.get_main_loop().root.call_deferred("add_child", controller_node)
