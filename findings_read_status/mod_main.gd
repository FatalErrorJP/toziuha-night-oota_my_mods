extends ModData

func _init() -> void:
	# _init()内にコードを書いてもすぐにGCされて消されてしまうので、
	# GC対策としてroot直下にNodeをぶら下げる形で対応する
	var status_script = load("res://mods/findings_read_status/read_status.gd")
	var status_node = Node.new()
	status_node.name = "FindingsReadStatusNode"
	status_node.pause_mode = Node.PAUSE_MODE_PROCESS
	status_node.set_script(status_script)
	Engine.get_main_loop().root.call_deferred("add_child", status_node)
