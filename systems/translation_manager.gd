class_name TranslationManager
extends Node

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_SETTINGS := "settings"
const LANGUAGE_KEY := "language"

const SUPPORTED_LOCALES: PackedStringArray = [
	"en",
	"id",
	"hi",
	"zh",
	"fil",
	"th",
	"ja",
	"ko",
	"pt_BR"
]

const TRANSLATION_MESSAGES := {
	"en": {
		"menu_title": "Endless Runner",
		"play": "Play",
		"shop": "Shop",
		"leaderboard": "Leaderboard",
		"settings": "Settings",
		"exit": "Exit",
		"music_volume": "Music Volume",
		"sfx_volume": "SFX Volume",
		"language": "Language",
		"control": "Control",
		"back": "Back",
		"shop_description": "Shop\nSkins and power-ups coming soon",
		"leaderboard_description": "Leaderboard\nNo records yet",
		"settings_description": "Settings\nAudio and language options",
		"control_tap": "Tap",
		"control_swipe": "Swipe",
		"control_keyboard": "Keyboard",
		"game_over": "Game Over",
		"gameplay_title": "Gameplay UI",
		"retry": "Retry",
		"score": "Score"
	},
	"id": {
		"menu_title": "Endless Runner",
		"play": "Main",
		"shop": "Toko",
		"leaderboard": "Papan Peringkat",
		"settings": "Pengaturan",
		"exit": "Keluar",
		"music_volume": "Volume Musik",
		"sfx_volume": "Volume Efek",
		"language": "Bahasa",
		"control": "Kontrol",
		"back": "Kembali",
		"shop_description": "Toko\nSkin dan power-up segera hadir",
		"leaderboard_description": "Papan Peringkat\nBelum ada rekor",
		"settings_description": "Pengaturan\nOpsi audio dan bahasa",
		"control_tap": "Ketuk",
		"control_swipe": "Geser",
		"control_keyboard": "Keyboard",
		"game_over": "Permainan Selesai",
		"gameplay_title": "UI Gameplay",
		"retry": "Main Lagi",
		"score": "Skor"
	},
	"hi": {
		"menu_title": "एंडलेस रनर",
		"play": "खेलें",
		"shop": "दुकान",
		"leaderboard": "लीडरबोर्ड",
		"settings": "सेटिंग्स",
		"exit": "बाहर निकलें",
		"music_volume": "संगीत वॉल्यूम",
		"sfx_volume": "इफेक्ट वॉल्यूम",
		"language": "भाषा",
		"control": "नियंत्रण",
		"back": "वापस",
		"shop_description": "दुकान\nस्किन और पावर-अप जल्द आ रहे हैं",
		"leaderboard_description": "लीडरबोर्ड\nअभी कोई रिकॉर्ड नहीं",
		"settings_description": "सेटिंग्स\nऑडियो और भाषा विकल्प",
		"control_tap": "टैप",
		"control_swipe": "स्वाइप",
		"control_keyboard": "कीबोर्ड",
		"game_over": "गेम ओवर",
		"gameplay_title": "गेमप्ले UI",
		"retry": "फिर से खेलें",
		"score": "स्कोर"
	},
	"zh": {
		"menu_title": "无尽跑酷",
		"play": "开始",
		"shop": "商店",
		"leaderboard": "排行榜",
		"settings": "设置",
		"exit": "退出",
		"music_volume": "音乐音量",
		"sfx_volume": "音效音量",
		"language": "语言",
		"control": "控制",
		"back": "返回",
		"shop_description": "商店\n皮肤和道具即将上线",
		"leaderboard_description": "排行榜\n暂无记录",
		"settings_description": "设置\n音频和语言选项",
		"control_tap": "点击",
		"control_swipe": "滑动",
		"control_keyboard": "键盘",
		"game_over": "游戏结束",
		"gameplay_title": "游戏界面",
		"retry": "重试",
		"score": "分数"
	},
	"fil": {
		"menu_title": "Endless Runner",
		"play": "Maglaro",
		"shop": "Tindahan",
		"leaderboard": "Leaderboard",
		"settings": "Mga Setting",
		"exit": "Lumabas",
		"music_volume": "Lakas ng Musika",
		"sfx_volume": "Lakas ng Effects",
		"language": "Wika",
		"control": "Kontrol",
		"back": "Bumalik",
		"shop_description": "Tindahan\nPaparating na ang skins at power-ups",
		"leaderboard_description": "Leaderboard\nWala pang tala",
		"settings_description": "Mga Setting\nMga opsyon sa audio at wika",
		"control_tap": "Tap",
		"control_swipe": "Swipe",
		"control_keyboard": "Keyboard",
		"game_over": "Game Over",
		"gameplay_title": "Gameplay UI",
		"retry": "Ulitin",
		"score": "Iskor"
	},
	"th": {
		"menu_title": "เอนด์เลสรันเนอร์",
		"play": "เล่น",
		"shop": "ร้านค้า",
		"leaderboard": "กระดานผู้นำ",
		"settings": "การตั้งค่า",
		"exit": "ออก",
		"music_volume": "ระดับเสียงเพลง",
		"sfx_volume": "ระดับเสียงเอฟเฟกต์",
		"language": "ภาษา",
		"control": "การควบคุม",
		"back": "ย้อนกลับ",
		"shop_description": "ร้านค้า\nสกินและพาวเวอร์อัปกำลังมา",
		"leaderboard_description": "กระดานผู้นำ\nยังไม่มีสถิติ",
		"settings_description": "การตั้งค่า\nตัวเลือกเสียงและภาษา",
		"control_tap": "แตะ",
		"control_swipe": "ปัด",
		"control_keyboard": "คีย์บอร์ด",
		"game_over": "จบเกม",
		"gameplay_title": "หน้าจอเกม",
		"retry": "เล่นอีกครั้ง",
		"score": "คะแนน"
	},
	"ja": {
		"menu_title": "エンドレスランナー",
		"play": "プレイ",
		"shop": "ショップ",
		"leaderboard": "ランキング",
		"settings": "設定",
		"exit": "終了",
		"music_volume": "音楽の音量",
		"sfx_volume": "効果音の音量",
		"language": "言語",
		"control": "操作",
		"back": "戻る",
		"shop_description": "ショップ\nスキンとパワーアップは近日追加",
		"leaderboard_description": "ランキング\n記録はまだありません",
		"settings_description": "設定\nオーディオと言語オプション",
		"control_tap": "タップ",
		"control_swipe": "スワイプ",
		"control_keyboard": "キーボード",
		"game_over": "ゲームオーバー",
		"gameplay_title": "ゲームプレイUI",
		"retry": "リトライ",
		"score": "スコア"
	},
	"ko": {
		"menu_title": "엔들리스 러너",
		"play": "플레이",
		"shop": "상점",
		"leaderboard": "리더보드",
		"settings": "설정",
		"exit": "종료",
		"music_volume": "음악 볼륨",
		"sfx_volume": "효과음 볼륨",
		"language": "언어",
		"control": "조작",
		"back": "뒤로",
		"shop_description": "상점\n스킨과 파워업이 곧 제공됩니다",
		"leaderboard_description": "리더보드\n기록이 없습니다",
		"settings_description": "설정\n오디오 및 언어 옵션",
		"control_tap": "탭",
		"control_swipe": "스와이프",
		"control_keyboard": "키보드",
		"game_over": "게임 오버",
		"gameplay_title": "게임플레이 UI",
		"retry": "다시하기",
		"score": "점수"
	},
	"pt_BR": {
		"menu_title": "Corredor Infinito",
		"play": "Jogar",
		"shop": "Loja",
		"leaderboard": "Placar",
		"settings": "Configurações",
		"exit": "Sair",
		"music_volume": "Volume da Música",
		"sfx_volume": "Volume de Efeitos",
		"language": "Idioma",
		"control": "Controle",
		"back": "Voltar",
		"shop_description": "Loja\nSkins e power-ups em breve",
		"leaderboard_description": "Placar\nNenhum recorde ainda",
		"settings_description": "Configurações\nOpções de áudio e idioma",
		"control_tap": "Toque",
		"control_swipe": "Deslizar",
		"control_keyboard": "Teclado",
		"game_over": "Fim de Jogo",
		"gameplay_title": "UI de Gameplay",
		"retry": "Jogar Novamente",
		"score": "Pontuação"
	}
}

var _translations_loaded: bool = false


func _ready() -> void:
	load_translations()
	apply_saved_language()


func load_translations() -> void:
	if _translations_loaded:
		return

	for locale in SUPPORTED_LOCALES:
		var translation := Translation.new()
		translation.locale = locale

		var messages: Dictionary = TRANSLATION_MESSAGES.get(locale, {})
		for message_key in messages.keys():
			translation.add_message(str(message_key), str(messages[message_key]))

		TranslationServer.add_translation(translation)

	_translations_loaded = true


func get_saved_language(default_language: String = "en") -> String:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return default_language

	var language: String = str(config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, default_language))
	if SUPPORTED_LOCALES.has(language):
		return language

	return default_language


func apply_saved_language(default_language: String = "en") -> void:
	set_language(get_saved_language(default_language))


func save_language(language: String) -> void:
	if not SUPPORTED_LOCALES.has(language):
		return

	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, language)
	config.save(SETTINGS_PATH)


func set_language(locale: String) -> void:
	if not SUPPORTED_LOCALES.has(locale):
		return

	TranslationServer.set_locale(locale)
