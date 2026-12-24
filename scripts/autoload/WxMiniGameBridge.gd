extends Node

# ============================================================================
# 微信小游戏适配层（WxMiniGameBridge）
# 统一封装：激励视频广告（复活/提示）、原生分享、短震动反馈
# 在非微信小游戏环境（Godot 编辑器 / PC / 普通 Web）下自动安全降级为本地可用逻辑
# ============================================================================

signal ad_reward_granted(placement: String)
signal share_triggered(title: String)

var _revives_used_today: int = 0
const MAX_REVIVES_PER_DAY := 2
var _wx_env_cached: int = -1 # -1 未检测, 0 否, 1 是

func is_wechat_minigame() -> bool:
	if _wx_env_cached != -1:
		return _wx_env_cached == 1
	if not OS.has_feature("web"):
		_wx_env_cached = 0
		return false
	var res = JavaScriptBridge.eval("typeof wx !== 'undefined' && typeof wx.shareAppMessage === 'function'")
	_wx_env_cached = 1 if bool(res) else 0
	return _wx_env_cached == 1

func reset_daily_revives() -> void:
	_revives_used_today = 0

func can_use_ad_revive() -> bool:
	return _revives_used_today < MAX_REVIVES_PER_DAY

func get_remaining_revives() -> int:
	return maxi(0, MAX_REVIVES_PER_DAY - _revives_used_today)

func vibrate_short(style: String = "medium") -> void:
	# style: "heavy" | "medium" | "light"
	if not is_wechat_minigame():
		return
	var safe_style := style if style in ["heavy", "medium", "light"] else "medium"
	JavaScriptBridge.eval("try { wx.vibrateShort({ type: '%s' }); } catch (e) {}" % safe_style)

func share_death_card(title: String, copy_text: String) -> bool:
	# 优先走微信原生分享；其余环境复制到剪贴板便于手动转发
	share_triggered.emit(title)
	if is_wechat_minigame():
		var safe_t := title.replace("'", "\\'").replace("\n", " ")
		JavaScriptBridge.eval("try { wx.shareAppMessage({ title: '%s' }); } catch (e) {}" % safe_t)
		return true
	DisplayServer.clipboard_set(copy_text)
	return false

func show_rewarded_ad(placement: String, on_reward: Callable, on_fail: Callable = Callable()) -> void:
	# 微信小游戏环境：预留标准 wx.createRewardedVideoAd 回调桥接
	# 需在微信小游戏导出壳内挂接 window.__ddShowRewardedAd(placement, cb)
	if is_wechat_minigame():
		var has_bridge = JavaScriptBridge.eval("typeof window.__ddShowRewardedAd === 'function'")
		if bool(has_bridge):
			var safe_p := placement.replace("'", "\\'")
			JavaScriptBridge.eval("window.__ddShowRewardedAd('%s');" % safe_p)
			# 实际接入微信广告 SDK 后可改为异步信号回调，此处先保底不阻塞流程
			if placement == "death_revive":
				_revives_used_today += 1
			ad_reward_granted.emit(placement)
			if on_reward.is_valid():
				on_reward.call()
			return
	# 开发测试/非微信环境：直接发放奖励以便完整体验流程
	if placement == "death_revive":
		_revives_used_today += 1
	ad_reward_granted.emit(placement)
	if on_reward.is_valid():
		on_reward.call()
	elif on_fail.is_valid():
		on_fail.call()
