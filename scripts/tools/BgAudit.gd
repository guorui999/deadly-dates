extends Node2D

const OUT_DIR := "res://screenshots/bg_audit_fixed/"

const BG_IDS := [
	"apartment_1402", "apartment_bedroom", "elevator", "street_zebra",
	"office_starabyss", "hotel_alley", "storage_room", "shenman_villa",
	"rainy_school", "red_rose_manor", "eden_aesthetics", "shabby_hotel",
	"old_rental", "eden_abyss"
]

var _cur_bg: Texture2D = null
var _cur_id: String = ""
var _cur_floor: float = 612.0
var _cur_scale: float = 1.36
var _char_sp: CharacterSprite = null

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_char_sp = CharacterSprite.new()
	_char_sp.char_id = "luchen"
	_char_sp.display_name = "陆沉"
	add_child(_char_sp)
	call_deferred("_run_audit")

func _draw() -> void:
	if _cur_bg:
		var y_off: float = -52.0 if _cur_id == "apartment_bedroom" else -36.0
		draw_texture_rect(_cur_bg, Rect2(0.0, y_off, 1280.0, 730.0 - y_off), false)
	var font := ThemeDB.fallback_font
	draw_line(Vector2(0, _cur_floor), Vector2(1280, _cur_floor), Color(0.25, 0.96, 0.55, 0.72), 1.6)
	draw_rect(Rect2(10, 10, 560, 34), Color(0, 0, 0, 0.78))
	draw_string(font, Vector2(20, 33), "%s | floor_y=%d | scale=%.2fx" % [_cur_id, int(_cur_floor), _cur_scale], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.55, 0.98, 0.72))

func _run_audit() -> void:
	for i in range(BG_IDS.size()):
		var bid: String = BG_IDS[i]
		var metric_key: String = "apartment_1402" if bid == "apartment_bedroom" else bid
		var m: Dictionary = RoomArtDrawer.ROOM_METRICS.get(metric_key, {"floor_y": 630.0, "char_scale": 1.26})
		_cur_id = bid
		_cur_bg = GameAssets.get_bg(bid)
		_cur_floor = float(m["floor_y"])
		_cur_scale = float(m["char_scale"])
		_char_sp.position = Vector2(640.0, _cur_floor)
		_char_sp.scene_scale = _cur_scale
		queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.save_jpg(ProjectSettings.globalize_path(OUT_DIR + "fixed_%02d_%s.jpg" % [i + 1, bid]), 0.85)
	print("BG_FIXED_AUDIT_DONE")
	get_tree().quit()
