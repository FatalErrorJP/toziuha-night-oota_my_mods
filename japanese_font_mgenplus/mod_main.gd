extends ModData

const TRES_PATHS = [
	"res://assets/tres/fonts/alkemikal_small.tres",
	"res://assets/tres/fonts/lana_pixel.tres",
	"res://assets/tres/fonts/lana_pixel_dialog_name.tres",
	"res://assets/tres/fonts/lana_pixel_dialog_text.tres",
	"res://assets/tres/fonts/lana_pixel_x2.tres",
	"res://assets/tres/fonts/venice_replace.tres",
]

const BEGIN_SCENE_SCALER_PATH := "res://mods/japanese_font_mgenplus/begin_scene_scaler.gd"
const BEGIN_SCENE_SCALER_NODE_NAME := "BeginSceneScaler"
const VENICE_FONT_REPLACER_PATH := "res://mods/japanese_font_mgenplus/venice_font_replacer.gd"
const VENICE_FONT_REPLACER_NODE_NAME := "VeniceFontReplacer"

func _init() -> void:
	_replace_fonts()
	_attach_resident_node(BEGIN_SCENE_SCALER_PATH, BEGIN_SCENE_SCALER_NODE_NAME)
	_attach_resident_node(VENICE_FONT_REPLACER_PATH, VENICE_FONT_REPLACER_NODE_NAME)

## 各フォントリソースをMod側のMgen+定義で上書きする
func _replace_fonts() -> void:
	for path in TRES_PATHS:
		# すでにメモリにキャッシュされている既存のリソースを取得する
		var cached_font := ResourceLoader.load(path, "DynamicFont")
		# mod用のリソースを取得する
		var mod_font := ResourceLoader.load(path, "DynamicFont", true)
		if cached_font == null or mod_font == null:
			continue

		cached_font.font_data = mod_font.font_data
		cached_font.size = mod_font.size
		cached_font.extra_spacing_top = mod_font.extra_spacing_top
		cached_font.extra_spacing_bottom = mod_font.extra_spacing_bottom
		_sync_fallbacks(cached_font, mod_font)

## DynamicFontのフォールバック配列をMod側の定義に合わせる
func _sync_fallbacks(target: DynamicFont, source: DynamicFont) -> void:
	var target_count := target.get_fallback_count()
	for i in range(target_count - 1, -1, -1):
		target.remove_fallback(i)

	var source_count := source.get_fallback_count()
	for i in range(source_count):
		var fb := source.get_fallback(i)
		if fb != null:
			target.add_fallback(fb)

## GC対策のため、常駐スクリプトをroot直下のNodeとして追加する
func _attach_resident_node(script_path: String, node_name: String) -> void:
	var root = Engine.get_main_loop().root
	var node_script = ResourceLoader.load(script_path)
	var node: Node = node_script.new()
	node.name = node_name
	root.call_deferred("add_child", node)
