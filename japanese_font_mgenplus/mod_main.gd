extends ModData

const TRES_PATHS = [
	"res://assets/tres/fonts/alkhemikal_small.tres",
	"res://assets/tres/fonts/lana_pixel.tres",
	"res://assets/tres/fonts/lana_pixel_dialog_name.tres",
	"res://assets/tres/fonts/lana_pixel_dialog_text.tres",
	"res://assets/tres/fonts/lana_pixel_x2.tres",
	"res://assets/tres/fonts/venice_replace.tres",
]

func _init():
	for path in TRES_PATHS:
		# すでにメモリにキャッシュされている既存のリソースを取得する
		var cached_font = ResourceLoader.load(path, "DynamicFont")
		# mod用のリソースを取得する
		var mod_font = ResourceLoader.load(path, "DynamicFont", true)

		# mod用のリソースに差し替える
		cached_font.font_data = mod_font.font_data
		cached_font.size = mod_font.size
		cached_font.extra_spacing_top = mod_font.extra_spacing_top
		cached_font.extra_spacing_bottom = mod_font.extra_spacing_bottom
