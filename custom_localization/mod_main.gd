extends ModData

# 差し替え対象の翻訳ファイルの拡張子（例: ".ja.translation", ".en.translation"）
const TRANSLATION_SUFFIX = ".ja.translation"

# Mod側の追加翻訳ファイルを配置するディレクトリ
const MOD_LOCALIZATION_DIR = "res://mods/custom_localization/localization/"

# 本体側の翻訳ファイルディレクトリ
const GAME_LOCALIZATION_DIR = "res://localization/"

func _init():
	# 1. Mod固有ディレクトリ内の翻訳ファイルを登録する
	for f in FuncsFiles.get_files(MOD_LOCALIZATION_DIR):
		if f.ends_with(TRANSLATION_SUFFIX):
			var mod_tr = ResourceLoader.load(MOD_LOCALIZATION_DIR + f, "Translation", true)
			TranslationServer.add_translation(mod_tr)

	# 2. 本体側の翻訳ファイルを再登録する
	for f in FuncsFiles.get_files(GAME_LOCALIZATION_DIR):
		if f.ends_with(TRANSLATION_SUFFIX):
			var path = GAME_LOCALIZATION_DIR + f
			var cached_game_tr = ResourceLoader.load(path, "Translation")
			var game_tr = ResourceLoader.load(path, "Translation", true)
			TranslationServer.remove_translation(cached_game_tr)
			TranslationServer.add_translation(game_tr)
