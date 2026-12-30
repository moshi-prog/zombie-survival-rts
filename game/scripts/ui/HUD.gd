extends CanvasLayer
class_name GameHUD
## Complete Minimap-Free Warcraft-style RTS HUD (Milestones 1–5):
## - Top Bar: Wood, Scrap, Food, Supply, HQ Tier Upgrade, Mute toggle, Save/Load, Day/Night
## - Custom Tactical Horizon Compass (minimap replacement showing HQ, Commanders, Jeeps, Horde/Boss bearings!)
## - Crimson Zombie Overlord Boss HP Banner when an Undead Commander leads a Night Horde
## - Full Build Menu Drawer [F] (Economy & Livestock Farms / T1 Wood Walls / T2 Concrete Walls)
## - Barracks & Motor Pool Drawer [B] (8 Human Troops + 5-Seat Army Jeep)
## - Commander Recruitment Drawer [R] (Tier 1=1, Tier 2=2, Tier 3+=UNLIMITED)
## - Victory & Game Over Overlays

signal commander_chosen(commander_id: String)
signal recruit_commander_requested(commander_id: String)
signal train_troop_requested(troop_id: String)
signal build_jeep_requested()
signal upgrade_hq_requested()
signal build_selected(build_id: String)
signal ability_triggered(index: int)
signal unload_jeep_requested()
signal toggle_gate_requested()
signal toggle_day_night_requested()
signal center_hq_requested()
signal stop_units_requested()
signal save_requested()
signal load_requested()
signal shake_toggle_requested()
signal dof_toggle_requested()
signal summon_horde_requested()
signal restart_requested()

var _wood_lbl: Label
var _scrap_lbl: Label
var _food_lbl: Label
var _supply_lbl: Label
var _tier_lbl: Label
var _upgrade_btn: Button
var _mute_btn: Button
var _shake_btn: Button
var _dof_btn: Button
var _clock_lbl: Label
var _phase_lbl: Label
var _phase_icon: TextureRect
var _gate_btn: Button

# Custom Minimap-Free Tactical Horizon Compass
var _compass_ctrl: Control
var _compass_cam_pos: Vector3 = Vector3.ZERO
var _compass_cam_yaw: float = 0.0
var _compass_markers: Array[Dictionary] = []

# Boss HP Bar & Build Mode Banner
var _boss_panel: PanelContainer
var _boss_name_lbl: Label
var _boss_bar: ProgressBar
var _build_banner: PanelContainer
var _build_banner_lbl: Label

var _portrait_tex: TextureRect
var _sel_name_lbl: Label
var _sel_role_lbl: Label
var _sel_stats_lbl: Label
var _abilities_lbl: Label

var _ability_row: HBoxContainer
var _ability_btns: Array[Button] = []
var _unload_btn: Button

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _debug_panel: PanelContainer
var _debug_lbl: Label
var _picker_overlay: Control
var _build_drawer: PanelContainer
var _train_drawer: PanelContainer
var _recruit_drawer: PanelContainer
var _recruit_title_lbl: Label
var _troop_buttons: Array[Dictionary] = []
var _build_buttons: Array[Dictionary] = []

var _end_overlay: Control
var _end_title_lbl: Label
var _end_desc_lbl: Label
var _end_continue_btn: Button

var _marquee_control: Control
var _marquee_rect: Rect2 = Rect2()
var _marquee_active: bool = false

var _panel_style: StyleBoxTexture
var _btn_normal_style: StyleBoxTexture
var _btn_hover_style: StyleBoxTexture


func _ready() -> void:
	layer = 10
	_build_styles()
	_build_marquee_layer()
	_build_top_bar()
	_build_compass_bar()
	_build_boss_and_mode_banners()
	_build_toast_banner()
	_build_bottom_bar()
	_build_debug_overlay()
	_build_build_drawer()
	_build_train_drawer()
	_build_recruit_drawer()
	_build_end_overlay()
	_build_commander_picker()

	GameState.resources_changed.connect(_refresh_resources)
	GameState.hq_tier_changed.connect(func(_t): _refresh_resources())
	GameState.day_night_changed.connect(_refresh_clock)
	GameState.selection_changed.connect(_refresh_selection)
	GameState.status_message.connect(_show_toast)

	_refresh_resources()
	_refresh_clock(GameState.day_number, GameState.time_of_day, GameState.is_night)
	_refresh_selection([])


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func set_marquee(active: bool, rect: Rect2) -> void:
	_marquee_active = active
	_marquee_rect = rect
	if _marquee_control != null:
		_marquee_control.queue_redraw()


func is_picker_open() -> bool:
	return _picker_overlay != null and _picker_overlay.visible


func hide_picker() -> void:
	if _picker_overlay != null:
		_picker_overlay.visible = false


func close_all_drawers() -> void:
	if _build_drawer != null: _build_drawer.visible = false
	if _train_drawer != null: _train_drawer.visible = false
	if _recruit_drawer != null: _recruit_drawer.visible = false


func toggle_build_drawer() -> void:
	var next := not _build_drawer.visible
	close_all_drawers()
	_build_drawer.visible = next
	_refresh_resources()


func toggle_train_drawer() -> void:
	var next := not _train_drawer.visible
	close_all_drawers()
	_train_drawer.visible = next
	_refresh_resources()


func toggle_recruit_drawer() -> void:
	var next := not _recruit_drawer.visible
	close_all_drawers()
	_recruit_drawer.visible = next
	_refresh_resources()


func set_build_mode_banner(item_name: String, draggable: bool) -> void:
	if _build_banner == null:
		return
	if item_name == "":
		_build_banner.visible = false
	else:
		var mode_txt := "Hold & Drag LMB to paint auto-connecting line!" if draggable else "LMB to Place"
		_build_banner_lbl.text = "PLACING: %s  |  %s  |  [R] Rotate 90°  |  RMB / Esc Cancel" % [item_name.to_upper(), mode_txt]
		_build_banner.visible = true


func set_gate_state(is_open: bool) -> void:
	if _gate_btn != null:
		_gate_btn.text = "Close Gates [G]" if is_open else "Open Gates [G]"


func set_mute_state(muted: bool) -> void:
	if _mute_btn != null:
		_mute_btn.text = "SFX: OFF" if muted else "SFX: ON"


func set_shake_state(enabled: bool) -> void:
	if _shake_btn != null:
		_shake_btn.text = "Shake: ON" if enabled else "Shake: OFF"


func set_dof_state(enabled: bool) -> void:
	if _dof_btn != null:
		_dof_btn.text = "DoF: ON" if enabled else "DoF: OFF"


func toggle_debug_overlay() -> void:
	if _debug_panel != null:
		_debug_panel.visible = not _debug_panel.visible


func update_debug_stats(text: String) -> void:
	if _debug_lbl != null and _debug_panel.visible:
		_debug_lbl.text = text


func update_compass(cam_pos: Vector3, cam_yaw: float, markers: Array[Dictionary]) -> void:
	_compass_cam_pos = cam_pos
	_compass_cam_yaw = cam_yaw
	_compass_markers = markers
	if _compass_ctrl != null:
		_compass_ctrl.queue_redraw()


func update_boss_bar(boss: UnitEntity) -> void:
	if _boss_panel == null:
		return
	if boss == null or not is_instance_valid(boss) or boss.is_dead:
		_boss_panel.visible = false
		return
	_boss_panel.visible = true
	_boss_name_lbl.text = "ZOMBIE OVERLORD COMMANDER  —  HP: %d / %d" % [boss.hp, boss.max_hp]
	_boss_bar.max_value = boss.max_hp
	_boss_bar.value = boss.hp


func show_victory_banner(nights: int, slain: int) -> void:
	_end_title_lbl.text = "DAWN VICTORY — SETTLEMENT SURVIVED!"
	_end_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	_end_desc_lbl.text = "You survived %d deadly nights and defeated %d infected across the infinite open world.\nContinue expanding in Endless Survival or restart!" % [nights, slain]
	_end_continue_btn.visible = true
	_end_overlay.visible = true


func show_game_over_overlay(nights: int, slain: int) -> void:
	_end_title_lbl.text = "SETTLEMENT FALLEN"
	_end_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.30))
	_end_desc_lbl.text = "All Command HQs were overrun after %d night(s) and %d infected slain." % [nights, slain]
	_end_continue_btn.visible = false
	_end_overlay.visible = true


func hide_end_overlays() -> void:
	if _end_overlay != null:
		_end_overlay.visible = false


func refresh_live_selection_status() -> void:
	_refresh_selection(GameState.selected_entities)


func _show_toast(text: String, color: Color) -> void:
	if _toast_panel == null:
		return
	_toast_lbl.text = text
	_toast_lbl.add_theme_color_override("font_color", color)
	_toast_panel.visible = true
	_toast_timer = 3.4


func _build_styles() -> void:
	_panel_style = StyleBoxTexture.new()
	_panel_style.texture = AssetCatalog.get_ui_texture("ui_panel_frame")
	_panel_style.texture_margin_left = 12
	_panel_style.texture_margin_right = 12
	_panel_style.texture_margin_top = 12
	_panel_style.texture_margin_bottom = 12
	_panel_style.content_margin_left = 11
	_panel_style.content_margin_right = 11
	_panel_style.content_margin_top = 7
	_panel_style.content_margin_bottom = 7

	_btn_normal_style = StyleBoxTexture.new()
	_btn_normal_style.texture = AssetCatalog.get_ui_texture("ui_button_normal")
	_btn_normal_style.texture_margin_left = 10
	_btn_normal_style.texture_margin_right = 10
	_btn_normal_style.texture_margin_top = 10
	_btn_normal_style.texture_margin_bottom = 10
	_btn_normal_style.content_margin_left = 8
	_btn_normal_style.content_margin_right = 8
	_btn_normal_style.content_margin_top = 4
	_btn_normal_style.content_margin_bottom = 4

	_btn_hover_style = StyleBoxTexture.new()
	_btn_hover_style.texture = AssetCatalog.get_ui_texture("ui_button_hover")
	_btn_hover_style.texture_margin_left = 10
	_btn_hover_style.texture_margin_right = 10
	_btn_hover_style.texture_margin_top = 10
	_btn_hover_style.texture_margin_bottom = 10
	_btn_hover_style.content_margin_left = 8
	_btn_hover_style.content_margin_right = 8
	_btn_hover_style.content_margin_top = 4
	_btn_hover_style.content_margin_bottom = 4


func _apply_button_style(btn: Button, font_sz: int = 12) -> void:
	btn.add_theme_stylebox_override("normal", _btn_normal_style)
	btn.add_theme_stylebox_override("hover", _btn_hover_style)
	btn.add_theme_stylebox_override("pressed", _btn_hover_style)
	btn.add_theme_stylebox_override("focus", _btn_hover_style)
	btn.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)


func _build_marquee_layer() -> void:
	_marquee_control = Control.new()
	_marquee_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marquee_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee_control.draw.connect(_on_draw_marquee)
	add_child(_marquee_control)


func _on_draw_marquee() -> void:
	if not _marquee_active:
		return
	_marquee_control.draw_rect(_marquee_rect, Color(0.24, 0.65, 1.0, 0.16), true)
	_marquee_control.draw_rect(_marquee_rect, Color(0.38, 0.80, 1.0, 0.92), false, 2.0)


func _build_top_bar() -> void:
	var top_container := MarginContainer.new()
	top_container.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_container.add_theme_constant_override("margin_left", 10)
	top_container.add_theme_constant_override("margin_right", 10)
	top_container.add_theme_constant_override("margin_top", 6)
	top_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_container)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_container.add_child(hbox)

	var res_panel := PanelContainer.new()
	res_panel.add_theme_stylebox_override("panel", _panel_style)
	hbox.add_child(res_panel)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 10)
	res_panel.add_child(res_row)

	_wood_lbl = _add_resource_chip(res_row, "icon_wood", "Wood", Color(0.87, 0.72, 0.45))
	_scrap_lbl = _add_resource_chip(res_row, "icon_scrap", "Scrap", Color(0.75, 0.83, 0.90))
	_food_lbl = _add_resource_chip(res_row, "icon_food", "Food", Color(0.96, 0.68, 0.40))
	_supply_lbl = _add_resource_chip(res_row, "icon_supply", "Sup", Color(0.42, 0.76, 1.0))

	_tier_lbl = Label.new()
	_tier_lbl.add_theme_font_size_override("font_size", 12)
	_tier_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	res_row.add_child(_tier_lbl)

	_upgrade_btn = Button.new()
	_upgrade_btn.text = "Upgrade HQ -> T2"
	_apply_button_style(_upgrade_btn, 11)
	_upgrade_btn.pressed.connect(func(): upgrade_hq_requested.emit())
	res_row.add_child(_upgrade_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	var time_panel := PanelContainer.new()
	time_panel.add_theme_stylebox_override("panel", _panel_style)
	hbox.add_child(time_panel)

	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 6)
	time_panel.add_child(time_row)

	_phase_icon = TextureRect.new()
	_phase_icon.texture = AssetCatalog.get_ui_texture("icon_wave")
	_phase_icon.custom_minimum_size = Vector2(22, 22)
	_phase_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_phase_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	time_row.add_child(_phase_icon)

	var time_col := VBoxContainer.new()
	time_col.add_theme_constant_override("separation", 0)
	time_row.add_child(time_col)

	_clock_lbl = Label.new()
	_clock_lbl.add_theme_font_size_override("font_size", 12)
	_clock_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	time_col.add_child(_clock_lbl)

	_phase_lbl = Label.new()
	_phase_lbl.add_theme_font_size_override("font_size", 10)
	time_col.add_child(_phase_lbl)

	var day_btn := Button.new()
	day_btn.text = "Day/Night [T]"
	_apply_button_style(day_btn, 11)
	day_btn.pressed.connect(func(): toggle_day_night_requested.emit())
	time_row.add_child(day_btn)

	var save_btn := Button.new()
	save_btn.text = "Save [F5]"
	_apply_button_style(save_btn, 11)
	save_btn.pressed.connect(func(): save_requested.emit())
	time_row.add_child(save_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "SFX: ON"
	_apply_button_style(_mute_btn, 11)
	_mute_btn.pressed.connect(func(): set_mute_state(AudioSFX.toggle_mute()))
	time_row.add_child(_mute_btn)

	_shake_btn = Button.new()
	_shake_btn.text = "Shake: ON"
	_apply_button_style(_shake_btn, 11)
	_shake_btn.pressed.connect(func(): shake_toggle_requested.emit())
	time_row.add_child(_shake_btn)

	_dof_btn = Button.new()
	_dof_btn.text = "DoF: ON"
	_apply_button_style(_dof_btn, 11)
	_dof_btn.pressed.connect(func(): dof_toggle_requested.emit())
	time_row.add_child(_dof_btn)


func _build_compass_bar() -> void:
	# Sleek top-center rotating Tactical Horizon Compass (replaces classic RTS minimap!)
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_top = 52
	wrap.offset_bottom = 80
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wrap)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 26)
	panel.add_theme_stylebox_override("panel", _panel_style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(panel)

	_compass_ctrl = Control.new()
	_compass_ctrl.custom_minimum_size = Vector2(334, 14)
	_compass_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_ctrl.draw.connect(_on_draw_compass)
	panel.add_child(_compass_ctrl)


func _on_draw_compass() -> void:
	var w := _compass_ctrl.size.x
	var h := _compass_ctrl.size.y
	var cx := w * 0.5
	var font := ThemeDB.fallback_font
	var fwd := Vector2(-sin(_compass_cam_yaw), -cos(_compass_cam_yaw))
	var cam_heading := atan2(fwd.x, -fwd.y)

	# Draw subtle cardinal ticks (N, E, S, W)
	var cardinals := [["N", 0.0], ["NE", PI * 0.25], ["E", PI * 0.5], ["SE", PI * 0.75], ["S", PI], ["SW", -PI * 0.75], ["W", -PI * 0.5], ["NW", -PI * 0.25]]
	for c in cardinals:
		var rel := wrapf(float(c[1]) - cam_heading, -PI, PI)
		if absf(rel) <= 1.25:
			var px := cx + (rel / 1.25) * (w * 0.46)
			_compass_ctrl.draw_string(font, Vector2(px - 6.0, h - 1.0), String(c[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(0.68, 0.76, 0.86, 0.78))

	# Draw live directional pips for HQ, Commanders, Jeeps, Horde & Boss!
	for m in _compass_markers:
		var wp: Vector3 = m["pos"]
		var d2 := Vector2(wp.x - _compass_cam_pos.x, wp.z - _compass_cam_pos.z)
		if d2.length() < 8.0:
			continue
		var bearing := atan2(d2.x, -d2.y)
		var rel := wrapf(bearing - cam_heading, -PI, PI)
		var clamped := clampf(rel / 1.25, -1.0, 1.0)
		var px := cx + clamped * (w * 0.46)
		var col: Color = m["color"]
		_compass_ctrl.draw_circle(Vector2(px, h * 0.5), 4.0, col)
		if String(m["label"]) in ["BOSS", "HORDE", "HQ"]:
			_compass_ctrl.draw_string(font, Vector2(px - 10.0, h - 1.0), String(m["label"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 9, col)

	# Center reticle pip
	_compass_ctrl.draw_line(Vector2(cx, 0), Vector2(cx, h), Color(1.0, 0.90, 0.45, 0.65), 1.5)


func _build_boss_and_mode_banners() -> void:
	# Zombie Overlord Boss HP Bar
	var bwrap := CenterContainer.new()
	bwrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bwrap.offset_top = 84
	bwrap.offset_bottom = 132
	bwrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bwrap)

	_boss_panel = PanelContainer.new()
	_boss_panel.custom_minimum_size = Vector2(460, 44)
	_boss_panel.add_theme_stylebox_override("panel", _panel_style)
	_boss_panel.visible = false
	bwrap.add_child(_boss_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(bv)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_lbl.add_theme_font_size_override("font_size", 12)
	_boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.32))
	bv.add_child(_boss_name_lbl)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(420, 12)
	_boss_bar.show_percentage = false
	_boss_bar.modulate = Color(1.0, 0.28, 0.28)
	bv.add_child(_boss_bar)

	# Build Mode Banner
	var mwrap := CenterContainer.new()
	mwrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	mwrap.offset_top = -192
	mwrap.offset_bottom = -156
	mwrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mwrap)

	_build_banner = PanelContainer.new()
	_build_banner.add_theme_stylebox_override("panel", _panel_style)
	_build_banner.visible = false
	mwrap.add_child(_build_banner)

	_build_banner_lbl = Label.new()
	_build_banner_lbl.add_theme_font_size_override("font_size", 12)
	_build_banner_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62))
	_build_banner.add_child(_build_banner_lbl)


func _build_toast_banner() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_top = 134
	wrap.offset_bottom = 170
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _panel_style)
	_toast_panel.visible = false
	wrap.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_panel.add_child(_toast_lbl)


func _add_resource_chip(parent: HBoxContainer, icon_id: String, title: String, color: Color) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)

	var icon := TextureRect.new()
	icon.texture = AssetCatalog.get_ui_texture(icon_id)
	icon.custom_minimum_size = Vector2(20, 20)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)

	var lbl := Label.new()
	lbl.text = "%s: 0" % title
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	box.add_child(lbl)
	return lbl


func _build_bottom_bar() -> void:
	var bottom_wrap := MarginContainer.new()
	bottom_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_wrap.offset_top = -152
	bottom_wrap.add_theme_constant_override("margin_left", 14)
	bottom_wrap.add_theme_constant_override("margin_right", 14)
	bottom_wrap.add_theme_constant_override("margin_bottom", 8)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_wrap)

	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_wrap.add_child(center)

	# Left: Selection Portrait & Stats Card
	var sel_panel := PanelContainer.new()
	sel_panel.custom_minimum_size = Vector2(445, 134)
	sel_panel.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(sel_panel)

	var sel_row := HBoxContainer.new()
	sel_row.add_theme_constant_override("separation", 10)
	sel_panel.add_child(sel_row)

	_portrait_tex = TextureRect.new()
	_portrait_tex.texture = AssetCatalog.get_ui_texture("portrait_hq")
	_portrait_tex.custom_minimum_size = Vector2(92, 92)
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sel_row.add_child(_portrait_tex)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 2)
	sel_row.add_child(info_col)

	_sel_name_lbl = Label.new()
	_sel_name_lbl.add_theme_font_size_override("font_size", 15)
	_sel_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	info_col.add_child(_sel_name_lbl)

	_sel_role_lbl = Label.new()
	_sel_role_lbl.add_theme_font_size_override("font_size", 11)
	_sel_role_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 0.98))
	info_col.add_child(_sel_role_lbl)

	_sel_stats_lbl = Label.new()
	_sel_stats_lbl.add_theme_font_size_override("font_size", 12)
	_sel_stats_lbl.add_theme_color_override("font_color", Color(0.86, 0.94, 0.88))
	info_col.add_child(_sel_stats_lbl)

	_abilities_lbl = Label.new()
	_abilities_lbl.add_theme_font_size_override("font_size", 11)
	_abilities_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	_abilities_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(_abilities_lbl)

	# Right: Contextual Command & Ability Card (Zero minimap!)
	var cmd_panel := PanelContainer.new()
	cmd_panel.custom_minimum_size = Vector2(560, 134)
	cmd_panel.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(cmd_panel)

	var cmd_col := VBoxContainer.new()
	cmd_col.add_theme_constant_override("separation", 5)
	cmd_panel.add_child(cmd_col)

	_ability_row = HBoxContainer.new()
	_ability_row.add_theme_constant_override("separation", 6)
	cmd_col.add_child(_ability_row)

	var keys := ["Z", "C", "V"]
	for i in range(3):
		var ab_btn := Button.new()
		ab_btn.text = "[%s] Ability" % keys[i]
		ab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_button_style(ab_btn, 11)
		var idx := i
		ab_btn.pressed.connect(func(): ability_triggered.emit(idx))
		ab_btn.visible = false
		_ability_row.add_child(ab_btn)
		_ability_btns.append(ab_btn)

	_unload_btn = Button.new()
	_unload_btn.text = "Unload All Troops [U]"
	_unload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(_unload_btn, 11)
	_unload_btn.pressed.connect(func(): unload_jeep_requested.emit())
	_unload_btn.visible = false
	_ability_row.add_child(_unload_btn)

	# 2x4 Persistent Core RTS Command Grid
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	cmd_col.add_child(grid)

	var build_btn := Button.new()
	build_btn.text = "Build Base [F]"
	build_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(build_btn, 11)
	build_btn.pressed.connect(toggle_build_drawer)
	grid.add_child(build_btn)

	var train_btn := Button.new()
	train_btn.text = "Train Troops [B]"
	train_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(train_btn, 11)
	train_btn.pressed.connect(toggle_train_drawer)
	grid.add_child(train_btn)

	var recruit_btn := Button.new()
	recruit_btn.text = "Recruit Cmd [R]"
	recruit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(recruit_btn, 11)
	recruit_btn.pressed.connect(toggle_recruit_drawer)
	grid.add_child(recruit_btn)

	_gate_btn = Button.new()
	_gate_btn.text = "Open Gates [G]"
	_gate_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(_gate_btn, 11)
	_gate_btn.pressed.connect(func(): toggle_gate_requested.emit())
	grid.add_child(_gate_btn)

	var hq_btn := Button.new()
	hq_btn.text = "Focus HQ [Space]"
	hq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(hq_btn, 11)
	hq_btn.pressed.connect(func(): center_hq_requested.emit())
	grid.add_child(hq_btn)

	var horde_btn := Button.new()
	horde_btn.text = "Summon Horde [H]"
	horde_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(horde_btn, 11)
	horde_btn.pressed.connect(func(): summon_horde_requested.emit())
	grid.add_child(horde_btn)

	var load_btn := Button.new()
	load_btn.text = "Load World [F9]"
	load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(load_btn, 11)
	load_btn.pressed.connect(func(): load_requested.emit())
	grid.add_child(load_btn)

	var dbg_btn := Button.new()
	dbg_btn.text = "Stats [F3]"
	dbg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(dbg_btn, 11)
	dbg_btn.pressed.connect(toggle_debug_overlay)
	grid.add_child(dbg_btn)


func _build_build_drawer() -> void:
	_build_drawer = PanelContainer.new()
	_build_drawer.set_anchors_preset(Control.PRESET_CENTER)
	_build_drawer.offset_left = -490
	_build_drawer.offset_right = 490
	_build_drawer.offset_top = -255
	_build_drawer.offset_bottom = 195
	_build_drawer.add_theme_stylebox_override("panel", _panel_style)
	_build_drawer.visible = false
	add_child(_build_drawer)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_build_drawer.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var title := Label.new()
	title.text = "BUILD BASE, LIVESTOCK FARMS & AUTO-CONNECTING WALLS (4.0m SNAP GRID)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [F]"
	_apply_button_style(close_btn, 11)
	close_btn.pressed.connect(toggle_build_drawer)
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	for def in GameState.BUILD_DEFS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style)
		grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var tex := TextureRect.new()
		tex.texture = AssetCatalog.get_ui_texture(def["portrait_id"])
		tex.custom_minimum_size = Vector2(48, 48)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(tex)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)

		var n_lbl := Label.new()
		n_lbl.text = def["name"]
		n_lbl.add_theme_font_size_override("font_size", 12)
		n_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0) if def["tier_req"] == 1 else Color(0.56, 0.88, 1.0))
		col.add_child(n_lbl)

		var c: Dictionary = def["cost"]
		var c_lbl := Label.new()
		c_lbl.text = "%dW • %dS  (%s)" % [c["wood"], c["scrap"], def["desc"]]
		c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c_lbl.add_theme_font_size_override("font_size", 10)
		c_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 0.78))
		col.add_child(c_lbl)

		var btn := Button.new()
		var req: int = def["tier_req"]
		btn.text = "Place" if req == 1 else "Place (T%d)" % req
		_apply_button_style(btn, 11)
		var bid: String = def["id"]
		btn.pressed.connect(func(): build_selected.emit(bid))
		col.add_child(btn)
		_build_buttons.append({"btn": btn, "tier_req": req})


func _build_train_drawer() -> void:
	_train_drawer = PanelContainer.new()
	_train_drawer.set_anchors_preset(Control.PRESET_CENTER)
	_train_drawer.offset_left = -430
	_train_drawer.offset_right = 430
	_train_drawer.offset_top = -235
	_train_drawer.offset_bottom = 170
	_train_drawer.add_theme_stylebox_override("panel", _panel_style)
	_train_drawer.visible = false
	add_child(_train_drawer)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_train_drawer.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var title := Label.new()
	title.text = "BARRACKS & MOTOR POOL — TRAIN 8 TROOP CLASSES + 5-SEAT ARMY JEEP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [B]"
	_apply_button_style(close_btn, 11)
	close_btn.pressed.connect(toggle_train_drawer)
	hdr.add_child(close_btn)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	for def in GameState.TROOP_DEFS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style)
		grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var tex := TextureRect.new()
		tex.texture = AssetCatalog.get_ui_texture(def["portrait_id"])
		tex.custom_minimum_size = Vector2(54, 54)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(tex)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var n_lbl := Label.new()
		n_lbl.text = def["name"]
		n_lbl.add_theme_font_size_override("font_size", 13)
		n_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		col.add_child(n_lbl)

		var c: Dictionary = def["cost"]
		var c_lbl := Label.new()
		c_lbl.text = "%dW • %dS • %dF • %d Sup" % [c["wood"], c["scrap"], c["food"], c["supply"]]
		c_lbl.add_theme_font_size_override("font_size", 11)
		c_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 0.78))
		col.add_child(c_lbl)

		var btn := Button.new()
		var req: int = def["tier_req"]
		btn.text = "Train" if req == 1 else "Train (T%d)" % req
		_apply_button_style(btn, 11)
		var tid: String = def["id"]
		btn.pressed.connect(func(): train_troop_requested.emit(tid))
		col.add_child(btn)
		_troop_buttons.append({"btn": btn, "tier_req": req})

	var jcard := PanelContainer.new()
	jcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jcard.add_theme_stylebox_override("panel", _panel_style)
	grid.add_child(jcard)

	var jrow := HBoxContainer.new()
	jrow.add_theme_constant_override("separation", 8)
	jcard.add_child(jrow)

	var jtex := TextureRect.new()
	jtex.texture = AssetCatalog.get_ui_texture("portrait_vehicle_army_jeep")
	jtex.custom_minimum_size = Vector2(54, 54)
	jtex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	jtex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	jrow.add_child(jtex)

	var jcol := VBoxContainer.new()
	jcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jcol.add_theme_constant_override("separation", 2)
	jrow.add_child(jcol)

	var jn := Label.new()
	jn.text = "5-Seat Army Jeep"
	jn.add_theme_font_size_override("font_size", 13)
	jn.add_theme_color_override("font_color", Color(0.50, 0.92, 1.0))
	jcol.add_child(jn)

	var jc := Label.new()
	jc.text = "70W • 110S • 2 Sup (Carries 5!)"
	jc.add_theme_font_size_override("font_size", 11)
	jc.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96))
	jcol.add_child(jc)

	var jbtn := Button.new()
	jbtn.text = "Build Jeep"
	_apply_button_style(jbtn, 11)
	jbtn.pressed.connect(func(): build_jeep_requested.emit())
	jcol.add_child(jbtn)


func _build_recruit_drawer() -> void:
	_recruit_drawer = PanelContainer.new()
	_recruit_drawer.set_anchors_preset(Control.PRESET_CENTER)
	_recruit_drawer.offset_left = -430
	_recruit_drawer.offset_right = 430
	_recruit_drawer.offset_top = -230
	_recruit_drawer.offset_bottom = 175
	_recruit_drawer.add_theme_stylebox_override("panel", _panel_style)
	_recruit_drawer.visible = false
	add_child(_recruit_drawer)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_recruit_drawer.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	_recruit_title_lbl = Label.new()
	_recruit_title_lbl.text = "RECRUIT COMMANDERS"
	_recruit_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recruit_title_lbl.add_theme_font_size_override("font_size", 14)
	_recruit_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	hdr.add_child(_recruit_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [R]"
	_apply_button_style(close_btn, 11)
	close_btn.pressed.connect(toggle_recruit_drawer)
	hdr.add_child(close_btn)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	for def in GameState.COMMANDER_DEFS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style)
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var hrow := HBoxContainer.new()
		hrow.add_theme_constant_override("separation", 8)
		cv.add_child(hrow)

		var tex := TextureRect.new()
		tex.texture = AssetCatalog.get_ui_texture(def["portrait_id"])
		tex.custom_minimum_size = Vector2(58, 58)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hrow.add_child(tex)

		var hcol := VBoxContainer.new()
		hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hrow.add_child(hcol)

		var cn := Label.new()
		cn.text = def["name"]
		cn.add_theme_font_size_override("font_size", 13)
		cn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
		hcol.add_child(cn)

		var cr := Label.new()
		cr.text = def["role"]
		cr.add_theme_font_size_override("font_size", 11)
		cr.add_theme_color_override("font_color", Color(0.62, 0.84, 1.0))
		hcol.add_child(cr)

		var cc := Label.new()
		cc.text = "90W • 110S • 80F • 2 Sup"
		cc.add_theme_font_size_override("font_size", 11)
		cc.add_theme_color_override("font_color", Color(0.76, 0.92, 0.78))
		hcol.add_child(cc)

		var btn := Button.new()
		btn.text = "Recruit Commander"
		_apply_button_style(btn, 11)
		var cid: String = def["id"]
		btn.pressed.connect(func(): recruit_commander_requested.emit(cid))
		cv.add_child(btn)


func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.02, 0.03, 0.05, 0.76)
	_end_overlay.visible = false
	add_child(_end_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 220)
	panel.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	_end_title_lbl = Label.new()
	_end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title_lbl.add_theme_font_size_override("font_size", 24)
	vb.add_child(_end_title_lbl)

	_end_desc_lbl = Label.new()
	_end_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_desc_lbl.add_theme_font_size_override("font_size", 14)
	_end_desc_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	vb.add_child(_end_desc_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	_end_continue_btn = Button.new()
	_end_continue_btn.text = "Continue Endless Survival"
	_apply_button_style(_end_continue_btn, 13)
	_end_continue_btn.pressed.connect(hide_end_overlays)
	row.add_child(_end_continue_btn)

	var load_btn := Button.new()
	load_btn.text = "Load Saved World [F9]"
	_apply_button_style(load_btn, 13)
	load_btn.pressed.connect(func(): load_requested.emit())
	row.add_child(load_btn)

	var restart_btn := Button.new()
	restart_btn.text = "New Open World"
	_apply_button_style(restart_btn, 13)
	restart_btn.pressed.connect(func(): restart_requested.emit())
	row.add_child(restart_btn)


func _build_debug_overlay() -> void:
	_debug_panel = PanelContainer.new()
	_debug_panel.position = Vector2(10, 56)
	_debug_panel.add_theme_stylebox_override("panel", _panel_style)
	_debug_panel.visible = true
	add_child(_debug_panel)

	_debug_lbl = Label.new()
	_debug_lbl.add_theme_font_size_override("font_size", 10)
	_debug_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.78))
	_debug_lbl.text = "Infinite Open-World Culling Initializing..."
	_debug_panel.add_child(_debug_lbl)


func _build_commander_picker() -> void:
	_picker_overlay = ColorRect.new()
	_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker_overlay.color = Color(0.03, 0.04, 0.07, 0.80)
	add_child(_picker_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker_overlay.add_child(center)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(920, 560)
	frame.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	frame.add_child(vbox)

	var title := Label.new()
	title.text = "CHOOSE YOUR STARTING COMMANDER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.87, 0.42))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "HQ Tier 1: 1 Commander  |  HQ Tier 2: 2 Commanders  |  HQ Tier 3+: UNLIMITED Commanders"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.75, 0.86, 0.98))
	vbox.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	for def in GameState.COMMANDER_DEFS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style)
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 10)
		cv.add_child(header)

		var p_tex := TextureRect.new()
		p_tex.texture = AssetCatalog.get_ui_texture(def["portrait_id"])
		p_tex.custom_minimum_size = Vector2(72, 72)
		p_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header.add_child(p_tex)

		var hcol := VBoxContainer.new()
		hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(hcol)

		var cname := Label.new()
		cname.text = def["name"]
		cname.add_theme_font_size_override("font_size", 15)
		cname.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
		hcol.add_child(cname)

		var crole := Label.new()
		crole.text = def["role"]
		crole.add_theme_font_size_override("font_size", 12)
		crole.add_theme_color_override("font_color", Color(0.60, 0.80, 1.0))
		hcol.add_child(crole)

		var cstats := Label.new()
		cstats.text = "HP %d  •  DMG %d  •  RNG %.1fm" % [def["max_hp"], def["damage"], def["attack_range"]]
		cstats.add_theme_font_size_override("font_size", 11)
		cstats.add_theme_color_override("font_color", Color(0.78, 0.94, 0.80))
		hcol.add_child(cstats)

		var cdesc := Label.new()
		cdesc.text = def["summary"]
		cdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cdesc.add_theme_font_size_override("font_size", 11)
		cdesc.add_theme_color_override("font_color", Color(0.84, 0.87, 0.92))
		cdesc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(cdesc)

		var ab := Label.new()
		ab.text = "Skills: " + ", ".join(def["abilities"])
		ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ab.add_theme_font_size_override("font_size", 11)
		ab.add_theme_color_override("font_color", Color(0.95, 0.80, 0.44))
		cv.add_child(ab)

		var pick_btn := Button.new()
		pick_btn.text = "Deploy Commander"
		_apply_button_style(pick_btn, 13)
		var cid: String = def["id"]
		pick_btn.pressed.connect(func():
			_picker_overlay.visible = false
			commander_chosen.emit(cid)
		)
		cv.add_child(pick_btn)


func _refresh_resources() -> void:
	if _wood_lbl == null:
		return
	_wood_lbl.text = "W: %d" % GameState.wood
	_scrap_lbl.text = "S: %d" % GameState.scrap
	_food_lbl.text = "F: %d" % GameState.food
	_supply_lbl.text = "%d/%d" % [GameState.supply_used, GameState.supply_max]
	_tier_lbl.text = "T%d | Cmd: %s" % [GameState.hq_tier, GameState.get_commander_limit_label()]

	if _upgrade_btn != null:
		if GameState.hq_tier == 1:
			_upgrade_btn.text = "HQ -> T2 (180W/160S)"
			_upgrade_btn.disabled = false
		elif GameState.hq_tier == 2:
			_upgrade_btn.text = "HQ -> T3 (Cmd ∞)"
			_upgrade_btn.disabled = false
		else:
			_upgrade_btn.text = "HQ TIER 3 MAX (∞)"
			_upgrade_btn.disabled = true

	if _recruit_title_lbl != null:
		_recruit_title_lbl.text = "RECRUIT COMMANDERS — Slots: %s (Tier 3+ = UNLIMITED)" % GameState.get_commander_limit_label()

	for tb in _troop_buttons:
		(tb["btn"] as Button).disabled = GameState.hq_tier < int(tb["tier_req"])
	for bb in _build_buttons:
		(bb["btn"] as Button).disabled = GameState.hq_tier < int(bb["tier_req"])


func _refresh_clock(day_number: int, _hour: float, is_night: bool) -> void:
	if _clock_lbl == null:
		return
	_clock_lbl.text = "DAY %d  •  %s" % [day_number, GameState.get_formatted_clock()]
	_phase_lbl.text = GameState.get_phase_label()
	if is_night:
		_phase_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.34))
		_phase_icon.modulate = Color(1.0, 0.35, 0.35)
	else:
		_phase_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 0.64))
		_phase_icon.modulate = Color(0.85, 0.95, 0.82)


func _refresh_selection(entities: Array) -> void:
	if _sel_name_lbl == null:
		return
	for b in _ability_btns:
		b.visible = false
	_unload_btn.visible = false

	var valid: Array = []
	for e in entities:
		if is_instance_valid(e):
			valid.append(e)

	if valid.is_empty():
		_portrait_tex.texture = AssetCatalog.get_ui_texture("portrait_hq")
		_sel_name_lbl.text = "Frontier Command Settlement (HQ Tier %d)" % GameState.hq_tier
		_sel_role_lbl.text = "Infinite Open World  •  Tactical Horizon Compass Active"
		_sel_stats_lbl.text = "Nights Survived: %d  |  Infected Slain: %d  |  Cmd: %s" % [GameState.nights_survived, GameState.zombies_slain, GameState.get_commander_limit_label()]
		_abilities_lbl.text = "[F] Build Walls/Farms  |  [B] Train Troops  |  [R] Recruit Cmd  |  [H] Test Horde"
		return

	var lead = valid[0]
	if lead is BuildingEntity:
		var b := lead as BuildingEntity
		_portrait_tex.texture = AssetCatalog.get_ui_texture(b.portrait_id)
		_sel_name_lbl.text = "%s (%d / %d HP)" % [b.display_name, b.hp, b.max_hp]
		_sel_role_lbl.text = "Player Structure  •  Grid (%d, %d)" % [b.grid_cell.x, b.grid_cell.y]
		var extra := ""
		if b.food_rate > 0: extra += "+%d Food/4s  " % b.food_rate
		if b.scrap_rate > 0: extra += "+%d Scrap/4s  " % b.scrap_rate
		if b.tower_dmg > 0: extra += "Auto-Fire %d DMG (%.0fm)  " % [b.tower_dmg, b.tower_range]
		if b.heal_aura > 0: extra += "Passive Squad Heal Aura  "
		_sel_stats_lbl.text = extra if extra != "" else "Fortification / Outpost Structure"
		_abilities_lbl.text = "Right-click with Scavenger Workers to repair if damaged!"
		return

	if lead is VehicleEntity:
		var jeep := lead as VehicleEntity
		_portrait_tex.texture = AssetCatalog.get_ui_texture(jeep.portrait_id)
		_sel_name_lbl.text = "%s (%d / %d Seated)" % [jeep.display_name, jeep.passengers.size(), VehicleEntity.MAX_SEATS]
		_sel_role_lbl.text = jeep.role_label
		_sel_stats_lbl.text = "HP: %d/%d   |   Speed: %.1f m/s   |   Night Headlights: AUTO" % [jeep.hp, jeep.max_hp, jeep.move_speed]
		_abilities_lbl.text = "Right-Click anywhere to drive squad! Press [U] to deploy passengers."
		_unload_btn.visible = true
		_unload_btn.disabled = jeep.passengers.is_empty()
		_unload_btn.text = "Unload All Troops [U] (%d/%d)" % [jeep.passengers.size(), VehicleEntity.MAX_SEATS]
		return

	var unit := lead as UnitEntity
	if unit == null:
		return
	_portrait_tex.texture = AssetCatalog.get_ui_texture(unit.portrait_id)
	if valid.size() == 1:
		if unit.is_commander:
			_sel_name_lbl.text = "%s  (Lv.%d • XP %d/%d)" % [unit.display_name, unit.level, unit.xp, unit.xp_to_next]
		else:
			_sel_name_lbl.text = unit.display_name
		_sel_role_lbl.text = unit.role_label
		_sel_stats_lbl.text = "HP: %d/%d  |  DMG: %d  |  RNG: %.1fm  |  SPD: %.1f" % [
			unit.hp, unit.max_hp, unit.get_effective_damage(), unit.attack_range, unit.get_effective_speed()
		]
		if unit.is_commander and unit.ability_specs.size() > 0:
			var keys := ["Z", "C", "V"]
			for i in range(mini(3, unit.ability_specs.size())):
				var spec: Dictionary = unit.ability_specs[i]
				var cd := unit.ability_cooldowns[i]
				_ability_btns[i].visible = true
				_ability_btns[i].disabled = cd > 0.0
				_ability_btns[i].tooltip_text = spec.get("desc", "")
				_ability_btns[i].text = ("[%s] %s (%.0fs)" % [keys[i], spec["name"], ceil(cd)]) if cd > 0.0 else ("[%s] %s" % [keys[i], spec["name"]])
			_abilities_lbl.text = "Trigger skills [Z]/[C]/[V]  |  RMB Jeep to board!"
		elif unit.unit_id == "worker":
			_abilities_lbl.text = "RMB Trees/Cars: Harvest Wood/Scrap  |  RMB Damaged Walls: Repair!"
		else:
			_abilities_lbl.text = "RMB Ground: Move  |  RMB Zombie: Focus Fire  |  RMB Jeep: Board"
	else:
		_sel_name_lbl.text = "Squad Selected (%d Units)" % valid.size()
		_sel_role_lbl.text = "Lead: %s" % unit.display_name
		_sel_stats_lbl.text = "Ctrl+1..5 save group  |  RMB Trees/Wrecks harvest  |  RMB Jeep board!"
		var cmd: UnitEntity = null
		for e in valid:
			if e is UnitEntity and (e as UnitEntity).is_commander:
				cmd = e as UnitEntity
				break
		if cmd != null and cmd.ability_specs.size() > 0:
			var keys := ["Z", "C", "V"]
			for i in range(mini(3, cmd.ability_specs.size())):
				var spec: Dictionary = cmd.ability_specs[i]
				var cd := cmd.ability_cooldowns[i]
				_ability_btns[i].visible = true
				_ability_btns[i].disabled = cd > 0.0
				_ability_btns[i].text = ("[%s] %s (%.0fs)" % [keys[i], spec["name"], ceil(cd)]) if cd > 0.0 else ("[%s] %s" % [keys[i], spec["name"]])
			_abilities_lbl.text = "Commander %s active skills ready ([Z]/[C]/[V])!" % cmd.display_name
		else:
			_abilities_lbl.text = "RMB Ground: Formation Move  |  RMB Zombie: Focus Fire  |  RMB Jeep: Board"
