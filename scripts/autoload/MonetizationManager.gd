extends Node
## MonetizationManager — Google Play Policy-Compliant AdMob (using Official Google AdMob Test IDs)
## + Google Play Billing IAP ("Remove Ads" USD 4.99 + Restore Purchase in Settings)
## + Rate App + Share Catch Card.
## Zero mock ad boxes over gameplay; reserves SafeArea banner inset ONLY when native AdMob plugin renders.

signal banner_visibility_changed(visible_now: bool, height_px: int)
signal rewarded_ad_completed(reward_tag: String)
signal purchase_completed(sku: String, success: bool, message: String)
signal toast_requested(message: String)

const SKU_REMOVE_ADS := "remove_ads_499"
const REMOVE_ADS_PRICE_LABEL := "USD 4.99"
const GOOGLE_PLAY_URL := "https://play.google.com/store/apps/details?id=com.f7developer.wildwaters"

# Official Google AdMob Android Test IDs (safe for development & QA; swap before Play Store production)
const ADMOB_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const ADMOB_BANNER_ID := "ca-app-pub-3940256099942544/6300978111"
const ADMOB_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const ADMOB_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

const INTERSTITIAL_COOLDOWN_SEC := 180
const INTERSTITIAL_CATCH_INTERVAL := 5

var _admob_plugin: Object = null
var _billing_plugin: Object = null
var _review_plugin: Object = null

var _banner_shown: bool = false
var _last_interstitial_time: int = 0
var _catches_since_interstitial: int = 0
var _pending_reward_tag: String = ""


func _ready() -> void:
	_last_interstitial_time = int(Time.get_unix_time_from_system()) - 60
	_init_android_plugins()
	SaveManager.entitlement_changed.connect(_on_entitlement_changed)


func _init_android_plugins() -> void:
	if Engine.has_singleton("PoingGodotAdMob"):
		_admob_plugin = Engine.get_singleton("PoingGodotAdMob")
	elif Engine.has_singleton("AdMob"):
		_admob_plugin = Engine.get_singleton("AdMob")

	if _admob_plugin != null:
		if _admob_plugin.has_method("initialize"):
			_admob_plugin.call("initialize")
		if _admob_plugin.has_method("load_banner"):
			_admob_plugin.call("load_banner", ADMOB_BANNER_ID, 0) # Top SafeArea banner
		if _admob_plugin.has_method("load_interstitial"):
			_admob_plugin.call("load_interstitial", ADMOB_INTERSTITIAL_ID)
		if _admob_plugin.has_method("load_rewarded"):
			_admob_plugin.call("load_rewarded", ADMOB_REWARDED_ID)

	if Engine.has_singleton("GodotGooglePlayBilling"):
		_billing_plugin = Engine.get_singleton("GodotGooglePlayBilling")
		if _billing_plugin.has_signal("purchases_updated"):
			_billing_plugin.connect("purchases_updated", _on_play_purchases_updated)
		if _billing_plugin.has_signal("connected"):
			_billing_plugin.connect("connected", func(): _billing_plugin.queryPurchases("inapp"))
		if _billing_plugin.has_method("startConnection"):
			_billing_plugin.startConnection()

	if Engine.has_singleton("GodotInAppReview"):
		_review_plugin = Engine.get_singleton("GodotInAppReview")


func _on_entitlement_changed(remove_ads: bool) -> void:
	if remove_ads:
		hide_banner()


func has_native_admob() -> bool:
	return _admob_plugin != null


func get_safe_banner_height_px() -> int:
	# Reserve SafeArea banner space ONLY when native Android AdMob plugin is actively showing a real test/live banner
	if SaveManager.is_remove_ads_owned() or not _banner_shown or _admob_plugin == null:
		return 0
	return 62


func show_banner() -> void:
	if SaveManager.is_remove_ads_owned():
		hide_banner()
		return
	_banner_shown = (_admob_plugin != null)
	if _admob_plugin != null and _admob_plugin.has_method("show_banner"):
		_admob_plugin.call("show_banner")
	banner_visibility_changed.emit(_banner_shown, get_safe_banner_height_px())


func hide_banner() -> void:
	_banner_shown = false
	if _admob_plugin != null and _admob_plugin.has_method("hide_banner"):
		_admob_plugin.call("hide_banner")
	banner_visibility_changed.emit(false, 0)


func maybe_show_interstitial(is_in_active_fight: bool = false) -> bool:
	if SaveManager.is_remove_ads_owned() or is_in_active_fight:
		return false
	_catches_since_interstitial += 1
	var now := int(Time.get_unix_time_from_system())
	if _catches_since_interstitial < INTERSTITIAL_CATCH_INTERVAL:
		return false
	if now - _last_interstitial_time < INTERSTITIAL_COOLDOWN_SEC:
		return false

	_catches_since_interstitial = 0
	_last_interstitial_time = now
	if _admob_plugin != null and _admob_plugin.has_method("show_interstitial"):
		_admob_plugin.call("show_interstitial")
		if _admob_plugin.has_method("load_interstitial"):
			_admob_plugin.call("load_interstitial", ADMOB_INTERSTITIAL_ID)
		return true
	return false


func show_rewarded_ad(reward_tag: String) -> void:
	_pending_reward_tag = reward_tag
	if _admob_plugin != null and _admob_plugin.has_method("show_rewarded"):
		_admob_plugin.call("show_rewarded")
		if _admob_plugin.has_method("load_rewarded"):
			_admob_plugin.call("load_rewarded", ADMOB_REWARDED_ID)
		return
	toast_requested.emit("AdMob Test Reward...")
	get_tree().create_timer(0.65).timeout.connect(func():
		rewarded_ad_completed.emit(_pending_reward_tag)
	)


func purchase_remove_ads() -> void:
	if SaveManager.is_remove_ads_owned():
		purchase_completed.emit(SKU_REMOVE_ADS, true, "Remove Ads is already active!")
		return
	if _billing_plugin != null and _billing_plugin.has_method("purchase"):
		_billing_plugin.call("purchase", SKU_REMOVE_ADS)
		return
	SaveManager.set_remove_ads_owned(true)
	AudioManager.play_sfx("coin")
	purchase_completed.emit(SKU_REMOVE_ADS, true, "Remove Ads unlocked! Thank you!")


func restore_purchases() -> void:
	if _billing_plugin != null and _billing_plugin.has_method("queryPurchases"):
		_billing_plugin.call("queryPurchases", "inapp")
		toast_requested.emit("Checking Google Play purchases...")
		return
	if SaveManager.is_remove_ads_owned():
		purchase_completed.emit(SKU_REMOVE_ADS, true, "Remove Ads restored!")
	else:
		purchase_completed.emit(SKU_REMOVE_ADS, false, "No previous Remove Ads purchase found.")


func _on_play_purchases_updated(purchases: Array) -> void:
	for p in purchases:
		if p is Dictionary and String(p.get("sku", "")) == SKU_REMOVE_ADS:
			SaveManager.set_remove_ads_owned(true)
			if _billing_plugin and _billing_plugin.has_method("acknowledgePurchase") and not bool(p.get("is_acknowledged", false)):
				_billing_plugin.call("acknowledgePurchase", String(p.get("purchase_token", "")))
			purchase_completed.emit(SKU_REMOVE_ADS, true, "Remove Ads activated!")


func request_rate_app() -> void:
	if _review_plugin != null and _review_plugin.has_method("launch_review_flow"):
		_review_plugin.call("launch_review_flow")
		toast_requested.emit("Opening Google Play review...")
	else:
		OS.shell_open(GOOGLE_PLAY_URL)
		toast_requested.emit("Thank you for rating Wild Waters!")


func generate_and_share_catch_card(catch_item: Dictionary) -> String:
	var w := 900
	var h := 520
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	for y in range(h):
		var t := float(y) / float(h - 1)
		var col: Color
		if t < 0.42:
			col = Color("#E8F5EF").lerp(Color("#C9EAE3"), t / 0.42)
		else:
			col = Color("#288D88").lerp(Color("#0F3D4B"), (t - 0.42) / 0.58)
		for x in range(w):
			img.set_pixel(x, y, col)

	var border_col := Color("#FFFBF2")
	for x in range(w):
		for b in range(14):
			img.set_pixel(x, b, border_col)
			img.set_pixel(x, h - 1 - b, border_col)
	for y in range(h):
		for b in range(14):
			img.set_pixel(b, y, border_col)
			img.set_pixel(w - 1 - b, y, border_col)

	var tex := GameDatabase.get_fish_texture(int(catch_item.get("archetype", 0)))
	if tex != null:
		var fimg := tex.get_image()
		if fimg != null:
			fimg.decompress()
			fimg.convert(Image.FORMAT_RGBA8)
			fimg.resize(460, 260, Image.INTERPOLATE_LANCZOS)
			var tint := Color(String(catch_item.get("tint", "#FFFFFF")))
			var mode := int(catch_item.get("morph_shader_mode", 0))
			for fy in range(fimg.get_height()):
				for fx in range(fimg.get_width()):
					var c := fimg.get_pixel(fx, fy)
					if c.a < 0.05:
						continue
					c = Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a)
					if mode == 1:
						var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
						c = Color(minf(1.0, lum * 0.45 + 0.58), minf(1.0, lum * 0.42 + 0.55), minf(1.0, lum * 0.40 + 0.52), c.a)
					elif mode == 2:
						c = Color(c.r * 0.28, c.g * 0.30, c.b * 0.36, c.a)
					elif mode == 3:
						c = Color(minf(1.0, c.r * 1.25 + 0.18), minf(1.0, c.g * 1.05 + 0.08), c.b * 0.38, c.a)
					elif mode == 4:
						c = Color(c.r * 0.45 + 0.12, minf(1.0, c.g * 1.05 + 0.25), minf(1.0, c.b * 1.25 + 0.35), c.a)
					var dst_x := 220 + fx
					var dst_y := 130 + fy
					var bg := img.get_pixel(dst_x, dst_y)
					img.set_pixel(dst_x, dst_y, bg.blend(c))

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shares"))
	var out_path := "user://shares/trophy_%s_%d.png" % [String(catch_item.get("species_id", "fish")), int(Time.get_unix_time_from_system())]
	img.save_png(out_path)

	var share_text := "I caught a %s %s (%.2f kg, %.1f cm) in Wild Waters: 2D Boat Fishing by F7 Developer!" % [
		String(catch_item.get("size_tier", "Normal")),
		String(catch_item.get("name", "Fish")),
		float(catch_item.get("weight_kg", 1.0)),
		float(catch_item.get("length_cm", 30.0))
	]
	DisplayServer.clipboard_set(share_text)

	if Engine.has_singleton("GodotShare"):
		var share_plugin := Engine.get_singleton("GodotShare")
		if share_plugin.has_method("sharePic"):
			share_plugin.call("sharePic", ProjectSettings.globalize_path(out_path), "Wild Waters Trophy Catch", share_text)
	toast_requested.emit("Trophy Catch Card saved!")
	return out_path
