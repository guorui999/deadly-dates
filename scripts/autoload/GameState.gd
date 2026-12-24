extends Node

signal state_changed
signal death_triggered(death_id: int)
signal ending_triggered(ending_id: String)
signal clue_unlocked(clue_text: String)
signal inventory_changed

const SAVE_PATH := "user://deadly_dates_meta.json"

# 跨轮回持久化数据
var loop_count: int = 1
var max_day_reached: int = 1
var discovered_deaths: Dictionary = {} # String(id) -> true
var discovered_endings: Dictionary = {} # ending_id -> true
var unlocked_locations: Dictionary = {"apartment_1402": true} # loc_id -> true
var discovered_clues: Dictionary = {} # clue_id -> {day, title, detail, heroine}
var phone_replies: Dictionary = {} # ping_id -> choice_idx
var exposed_contradictions: Dictionary = {} # contra_id -> true
var clue_breakthroughs: Dictionary = {} # interact_id -> true
var phone_unlocked_ever: bool = false

# 隐藏真相线索（跨轮回保留）
var clue_0414_photo: bool = false
var clue_monitor_pencil: bool = false
var clue_seat10_scar: bool = false
var clue_0414_audio: bool = false

# 当前轮回状态
var current_day: int = 1
var current_time_label: String = "23:45"
var current_location_name: String = "云景公馆 1402"
var current_objective: String = "在地板碎片中起身，察看主卧动静"
var phone_unlocked: bool = false
var body_decay: float = 0.0 # 0.0 ~ 1.0，随天数递增（七日机能枯竭）
var last_death_id: int = 0
var last_death_was_new: bool = false

# === 六位女主和解条件（严格对应设计文档 3.3） ===
# 1. 林微
var linwei_thanked: bool = false
var linwei_cooked_bandaged: bool = false
var linwei_protected_zhixia: bool = false
var linwei_kitchen_honest: bool = false
var linwei_answered_phone: bool = false
var paid_720k_debt: bool = false

# 2. 夏小满
var xiaoman_hotel_settled: bool = false
var xiaoman_saved_cat_cleaned: bool = false
var xiaoman_er_stayed: bool = false
var xiaoman_scolded: bool = false

# 3. 纪绯
var jifei_stayed_compensated: bool = false

# 4. 许清欢
var qinghuan_found_usb: bool = false
var qinghuan_school_bullying: bool = false

# 5. 苏棠
var sutang_saved_cat: bool = false
var sutang_saved_truck: bool = false
var sutang_exposed_blueprint: bool = false
var sutang_ambiguous_promise: bool = false
var sutang_heard_theme_song: bool = false

# 6. 沈曼
var shenman_storage_face_saved: bool = false
var shenman_villa_passed: bool = false
var shenman_brought_team_eden: bool = false
var shenman_heard_theme_song: bool = false

# 顾青岚（不在六人之列）
var confessed_past_to_zhixia: bool = false

# 戏中戏《七日情债》开发进度
var game_step_proposal: bool = false # Day 2
var game_step_drafts: bool = false   # Day 3
var game_step_promo: bool = false    # Day 5
var game_step_theme_song: bool = false # Day 6

# 运行中临时标志与随身物理道具背包（当轮回内拾取、携带并在场景目标处使用）
var saw_password_door_crack: bool = false
var knows_baijin_eden_intel: bool = false
var mirrors_sealed_count: int = 0
var inventory_items: Dictionary = {} # item_id -> {name, icon, desc, day}
var used_items: Dictionary = {} # item_id -> true

# === 方案 A 核心玩法资源（Lighthouse Log 七日行动点 + Last Light 手电电量 + Jingyang Ridge 完美破招） ===
var torch_battery: float = 100.0
var composure: float = 100.0
var action_points: int = 3
var max_action_points: int = 3
var perfect_counters: int = 0

var ui_theme: Theme

func _ready() -> void:
	ui_theme = StoryData.build_horror_theme()
	load_meta()
	_apply_web_mobile_guards()

func _apply_web_mobile_guards() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(function(){
			if (window.__ddMobileGuardInstalled) return;
			window.__ddMobileGuardInstalled = true;
			var block = function(e){
				if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA')) return;
				e.preventDefault();
			};
			['contextmenu','selectstart','dragstart','dblclick','gesturestart','gesturechange','gestureend'].forEach(function(ev){
				window.addEventListener(ev, block, {passive: false, capture: true});
				document.addEventListener(ev, block, {passive: false, capture: true});
			});
			var c = document.getElementById('canvas') || document.querySelector('canvas');
			if (c) {
				c.oncontextmenu = function(e){ e.preventDefault(); return false; };
				c.style.webkitTouchCallout = 'none';
				c.style.webkitUserSelect = 'none';
				c.style.userSelect = 'none';
				c.style.touchAction = 'none';
				c.style.webkitTapHighlightColor = 'transparent';
			}
		})();
	""")

func reset_run(start_day: int = 1) -> void:
	current_day = clampi(start_day, 1, 7)
	max_day_reached = maxi(max_day_reached, current_day)
	phone_unlocked = phone_unlocked_ever and start_day >= 2
	_seed_unlocked_locations_for_day(current_day)
	body_decay = clampf(float(current_day - 1) / 7.0, 0.0, 0.88)

	# 如果直接从某一天跳转开局，默认前置主线已完成以便完整体验该天实操
	var pre := start_day > 1
	linwei_thanked = pre
	linwei_cooked_bandaged = start_day > 2
	linwei_protected_zhixia = start_day > 2
	linwei_kitchen_honest = start_day > 3
	linwei_answered_phone = start_day > 5
	paid_720k_debt = false

	xiaoman_hotel_settled = start_day > 2
	xiaoman_saved_cat_cleaned = start_day > 2
	xiaoman_er_stayed = start_day > 4
	xiaoman_scolded = false

	jifei_stayed_compensated = start_day > 5
	qinghuan_found_usb = start_day > 4
	qinghuan_school_bullying = start_day > 5

	sutang_saved_cat = start_day > 2
	sutang_saved_truck = start_day > 3
	sutang_exposed_blueprint = start_day > 4
	sutang_ambiguous_promise = false
	sutang_heard_theme_song = start_day > 6

	shenman_storage_face_saved = start_day > 3
	shenman_villa_passed = start_day > 4
	shenman_brought_team_eden = start_day > 6
	shenman_heard_theme_song = start_day > 6

	confessed_past_to_zhixia = false

	game_step_proposal = start_day > 2
	game_step_drafts = start_day > 3
	game_step_promo = start_day > 5
	game_step_theme_song = start_day > 6

	saw_password_door_crack = pre
	knows_baijin_eden_intel = false
	mirrors_sealed_count = 0
	torch_battery = 100.0
	composure = 100.0
	action_points = max_action_points
	perfect_counters = 0
	inventory_items.clear()
	used_items.clear()
	inventory_changed.emit()
	state_changed.emit()

func set_day_meta(day: int, time_str: String, loc_name: String, objective: String) -> void:
	var day_changed: bool = (day != current_day)
	current_day = day
	max_day_reached = maxi(max_day_reached, day)
	current_time_label = time_str
	current_location_name = loc_name
	current_objective = objective
	body_decay = clampf(float(day - 1) / 7.5, 0.0, 0.85)
	if day_changed:
		action_points = max_action_points
		torch_battery = minf(100.0, torch_battery + 30.0)
	save_meta()
	state_changed.emit()

func consume_battery(amount: float) -> bool:
	if amount <= 0.0:
		return true
	var prev: float = torch_battery
	torch_battery = maxf(0.0, torch_battery - amount)
	if absf(prev - torch_battery) >= 0.5 or torch_battery <= 0.0:
		state_changed.emit()
	return torch_battery > 0.0

func restore_battery(amount: float) -> void:
	torch_battery = clampf(torch_battery + amount, 0.0, 100.0)
	state_changed.emit()

func adjust_composure(delta_val: float) -> void:
	composure = clampf(composure + delta_val, 0.0, 100.0)
	state_changed.emit()

func consume_ap(cost: int = 1) -> bool:
	if action_points < cost:
		return false
	action_points -= cost
	state_changed.emit()
	return true

func register_perfect_counter() -> void:
	perfect_counters += 1
	torch_battery = clampf(torch_battery + 18.0, 0.0, 100.0)
	composure = clampf(composure + 12.0, 0.0, 100.0)
	state_changed.emit()

func unlock_phone() -> void:
	phone_unlocked = true
	phone_unlocked_ever = true
	save_meta()
	state_changed.emit()

func unlock_location(loc_id: String) -> bool:
	if loc_id == "":
		return false
	var is_new: bool = not unlocked_locations.has(loc_id)
	if is_new:
		unlocked_locations[loc_id] = true
		save_meta()
		state_changed.emit()
	return is_new

func is_location_unlocked(loc_id: String) -> bool:
	return unlocked_locations.has(loc_id)

func add_clue(clue_id: String, day: int, title: String, detail: String, heroine: String = "") -> bool:
	if clue_id == "":
		return false
	var is_new: bool = not discovered_clues.has(clue_id)
	discovered_clues[clue_id] = {"day": day, "title": title, "detail": detail, "heroine": heroine}
	if is_new:
		torch_battery = clampf(torch_battery + 22.0, 0.0, 100.0)
		composure = clampf(composure + 8.0, 0.0, 100.0)
		save_meta()
		clue_unlocked.emit(title)
		state_changed.emit()
	return is_new

func has_clue(clue_id: String) -> bool:
	return discovered_clues.has(clue_id)

func get_clue_count() -> int:
	return discovered_clues.size()

func add_item(item_id: String, item_name: String, icon_tag: String, desc: String, day: int = 1) -> bool:
	if item_id == "" or inventory_items.has(item_id) or used_items.has(item_id):
		return false
	inventory_items[item_id] = {"id": item_id, "name": item_name, "icon": icon_tag, "desc": desc, "day": day}
	torch_battery = clampf(torch_battery + 16.0, 0.0, 100.0)
	inventory_changed.emit()
	state_changed.emit()
	return true

func has_item(item_id: String) -> bool:
	return inventory_items.has(item_id)

func is_item_used(item_id: String) -> bool:
	return used_items.has(item_id)

func use_item(item_id: String) -> bool:
	if not inventory_items.has(item_id):
		return false
	inventory_items.erase(item_id)
	used_items[item_id] = true
	inventory_changed.emit()
	state_changed.emit()
	return true

func get_inventory_list() -> Array:
	var out: Array = []
	for k in inventory_items.keys():
		out.append(inventory_items[k])
	return out

func _seed_unlocked_locations_for_day(day: int) -> void:
	unlocked_locations["apartment_1402"] = true
	if day >= 2:
		unlocked_locations["elevator"] = true
	if day >= 3:
		unlocked_locations["street_zebra"] = true
		unlocked_locations["office_starabyss"] = true
		unlocked_locations["hotel_alley"] = true
	if day >= 4:
		unlocked_locations["storage_room"] = true
	if day >= 5:
		unlocked_locations["shenman_villa"] = true
		unlocked_locations["rainy_school"] = true
		unlocked_locations["red_rose_manor"] = true
	if day >= 6:
		unlocked_locations["eden_aesthetics"] = true
	if day >= 7:
		unlocked_locations["shabby_hotel"] = true

func trigger_death(death_id: int) -> void:
	last_death_id = death_id
	last_death_was_new = not discovered_deaths.has(str(death_id))
	discovered_deaths[str(death_id)] = true
	loop_count += 1

	# 16, 17, 18, 27 兼为结局
	if death_id == 16:
		discovered_endings["twisted_sutang"] = true
	elif death_id == 17:
		discovered_endings["twisted_baijin"] = true
	elif death_id == 18:
		discovered_endings["dark_loop"] = true
	elif death_id == 27:
		discovered_endings["bad_end"] = true

	save_meta()
	state_changed.emit()
	death_triggered.emit(death_id)

func trigger_ending(ending_id: String) -> void:
	discovered_endings[ending_id] = true
	if ending_id == "twisted_sutang":
		discovered_deaths["16"] = true
	elif ending_id == "twisted_baijin":
		discovered_deaths["17"] = true
	elif ending_id == "dark_loop":
		discovered_deaths["18"] = true
	elif ending_id == "bad_end":
		discovered_deaths["27"] = true
	save_meta()
	state_changed.emit()
	ending_triggered.emit(ending_id)

func is_linwei_forgiven() -> bool:
	return linwei_cooked_bandaged and linwei_protected_zhixia and linwei_kitchen_honest and linwei_answered_phone and paid_720k_debt

func is_xiaoman_forgiven() -> bool:
	return xiaoman_hotel_settled and xiaoman_saved_cat_cleaned and xiaoman_er_stayed

func is_jifei_forgiven() -> bool:
	return jifei_stayed_compensated

func is_qinghuan_forgiven() -> bool:
	return qinghuan_found_usb and qinghuan_school_bullying

func is_sutang_forgiven() -> bool:
	return sutang_saved_cat and sutang_saved_truck and sutang_exposed_blueprint and (not sutang_ambiguous_promise) and sutang_heard_theme_song

func is_shenman_forgiven() -> bool:
	return shenman_storage_face_saved and shenman_villa_passed and shenman_brought_team_eden and shenman_heard_theme_song

func is_guqinglan_resolved() -> bool:
	return linwei_protected_zhixia and confessed_past_to_zhixia

func is_game_completed() -> bool:
	return game_step_proposal and game_step_drafts and game_step_promo and game_step_theme_song

func get_forgiven_heroines() -> Array[String]:
	var arr: Array[String] = []
	if is_linwei_forgiven(): arr.append("林微")
	if is_xiaoman_forgiven(): arr.append("夏小满")
	if is_jifei_forgiven(): arr.append("纪绯")
	if is_qinghuan_forgiven(): arr.append("许清欢")
	if is_sutang_forgiven(): arr.append("苏棠")
	if is_shenman_forgiven(): arr.append("沈曼")
	return arr

func get_unforgiven_heroines() -> Array[String]:
	var all_h: Array[String] = ["林微", "夏小满", "纪绯", "许清欢", "苏棠", "沈曼"]
	var forgiven := get_forgiven_heroines()
	var res: Array[String] = []
	for h in all_h:
		if not forgiven.has(h):
			res.append(h)
	return res

func get_helper_count() -> int:
	var c := get_forgiven_heroines().size()
	if paid_720k_debt:
		c += 1 # 周晚晴
	if is_guqinglan_resolved():
		c += 1 # 顾青岚
	return c

func resolve_final_ending(survived_boss: bool) -> String:
	if not paid_720k_debt:
		return "dark_loop"
	if not survived_boss or get_helper_count() < 2:
		return "bad_end"
	var forgiven_n := get_forgiven_heroines().size()
	if forgiven_n == 6 and is_game_completed() and is_guqinglan_resolved():
		return "true_end"
	if is_linwei_forgiven() and forgiven_n >= 4 and is_game_completed():
		return "good_end"
	return "twisted_linwei"

func record_phone_reply(ping_id: String, choice_idx: int) -> void:
	phone_replies[ping_id] = choice_idx
	save_meta()
	state_changed.emit()

func has_phone_reply(ping_id: String) -> bool:
	return phone_replies.has(ping_id)

func get_phone_reply(ping_id: String) -> int:
	return int(phone_replies.get(ping_id, -1))

func expose_contradiction(cid: String) -> bool:
	var is_new := not exposed_contradictions.has(cid)
	exposed_contradictions[cid] = true
	if is_new:
		save_meta()
		state_changed.emit()
	return is_new

func has_contradiction(cid: String) -> bool:
	return exposed_contradictions.has(cid)

func record_breakthrough(interact_id: String) -> bool:
	var is_new := not clue_breakthroughs.has(interact_id)
	clue_breakthroughs[interact_id] = true
	if is_new:
		save_meta()
		state_changed.emit()
	return is_new

func has_breakthrough(interact_id: String) -> bool:
	return clue_breakthroughs.has(interact_id)

func get_death_count() -> int:
	return discovered_deaths.size()

func get_deja_vu_hint(death_id: int) -> String:
	if discovered_deaths.has(str(death_id)) and StoryData.DEATHS.has(death_id):
		return "【既视感】" + StoryData.DEATHS[death_id]["deja_vu"]
	return ""

func save_meta() -> void:
	var payload := {
		"loop_count": loop_count,
		"max_day_reached": max_day_reached,
		"discovered_deaths": discovered_deaths,
		"discovered_endings": discovered_endings,
		"unlocked_locations": unlocked_locations,
		"discovered_clues": discovered_clues,
		"phone_replies": phone_replies,
		"exposed_contradictions": exposed_contradictions,
		"clue_breakthroughs": clue_breakthroughs,
		"phone_unlocked_ever": phone_unlocked_ever,
		"clue_0414_photo": clue_0414_photo,
		"clue_monitor_pencil": clue_monitor_pencil,
		"clue_seat10_scar": clue_seat10_scar,
		"clue_0414_audio": clue_0414_audio
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()

func load_meta() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	loop_count = int(parsed.get("loop_count", 1))
	max_day_reached = int(parsed.get("max_day_reached", 1))
	discovered_deaths = parsed.get("discovered_deaths", {})
	discovered_endings = parsed.get("discovered_endings", {})
	unlocked_locations = parsed.get("unlocked_locations", {"apartment_1402": true})
	if not unlocked_locations.has("apartment_1402"):
		unlocked_locations["apartment_1402"] = true
	discovered_clues = parsed.get("discovered_clues", {})
	phone_replies = parsed.get("phone_replies", {})
	exposed_contradictions = parsed.get("exposed_contradictions", {})
	clue_breakthroughs = parsed.get("clue_breakthroughs", {})
	phone_unlocked_ever = bool(parsed.get("phone_unlocked_ever", false))
	clue_0414_photo = bool(parsed.get("clue_0414_photo", false))
	clue_monitor_pencil = bool(parsed.get("clue_monitor_pencil", false))
	clue_seat10_scar = bool(parsed.get("clue_seat10_scar", false))
	clue_0414_audio = bool(parsed.get("clue_0414_audio", false))
