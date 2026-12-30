extends CanvasLayer
class_name GameHUD
## Clean Minimap-Free Warcraft-style RTS HUD:
## - Top resource & Day/Night bar (Wood, Scrap, Food, Supply, HQ Tier, Commander cap)
## - Bottom centered selection portrait & command card (zero classic minimap!)
## - Starting Commander Picker modal (all 6 Commander variants with gold-rimmed portraits)
## - Toggleable F3 Open-World Frustum Culling telemetry overlay
## - RTS drag-selection marquee overlay

signal commander_chosen(commander_id: String)
signal toggle_gate_requested()
signal toggle_day_night_requested()
signal center_hq_requested()
signal stop_units_requested()

var _wood_lbl: Label
var _scrap_lbl: Label
var _food_lbl: Label
var _supply_lbl: Label
var _tier_lbl: Label
var _clock_lbl: Label
var _phase_lbl: Label
var _phase_icon: TextureRect
var _gate_btn: Button

var _portrait_tex: TextureRect
var _sel_name_lbl: Label
var _sel_role_lbl: Label
var _sel_stats_lbl: Label
var _abilities_lbl: Label

var _debug_panel: PanelContainer
var _debug_lbl: Label
var _picker_overlay: Control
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
	_build_bottom_bar()
	_build_debug_overlay()
	_build_commander_picker()

	GameState.resources_changed.connect(_refresh_resources)
	GameState.day_night_changed.connect(_refresh_clock)
	GameState.selection_changed.connect(_refresh_selection)
	_refresh_resources()
	_refresh_clock(GameState.day_number, GameState.time_of_day, GameState.is_night)
	_refresh_selection([])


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


func set_gate_state(is_open: bool) -> void:
	if _gate_btn != null:
		_gate_btn.text = "Close Gate [G]" if is_open else "Open Gate [G]"


func toggle_debug_overlay() -> void:
	if _debug_panel != null:
		_debug_panel.visible = not _debug_panel.visible


func update_debug_stats(text: String) -> void:
	if _debug_lbl != null and _debug_panel.visible:
		_debug_lbl.text = text


func _build_styles() -> void:
	_panel_style = StyleBoxTexture.new()
	_panel_style.texture = AssetCatalog.get_ui_texture("ui_panel_frame")
	_panel_style.texture_margin_left = 12
	_panel_style.texture_margin_right = 12
	_panel_style.texture_margin_top = 12
	_panel_style.texture_margin_bottom = 12
	_panel_style.content_margin_left = 14
	_panel_style.content_margin_right = 14
	_panel_style.content_margin_top = 8
	_panel_style.content_margin_bottom = 8

	_btn_normal_style = StyleBoxTexture.new()
	_btn_normal_style.texture = AssetCatalog.get_ui_texture("ui_button_normal")
	_btn_normal_style.texture_margin_left = 10
	_btn_normal_style.texture_margin_right = 10
	_btn_normal_style.texture_margin_top = 10
	_btn_normal_style.texture_margin_bottom = 10
	_btn_normal_style.content_margin_left = 10
	_btn_normal_style.content_margin_right = 10
	_btn_normal_style.content_margin_top = 6
	_btn_normal_style.content_margin_bottom = 6

	_btn_hover_style = StyleBoxTexture.new()
	_btn_hover_style.texture = AssetCatalog.get_ui_texture("ui_button_hover")
	_btn_hover_style.texture_margin_left = 10
	_btn_hover_style.texture_margin_right = 10
	_btn_hover_style.texture_margin_top = 10
	_btn_hover_style.texture_margin_bottom = 10
	_btn_hover_style.content_margin_left = 10
	_btn_hover_style.content_margin_right = 10
	_btn_hover_style.content_margin_top = 6
	_btn_hover_style.content_margin_bottom = 6


func _apply_button_style(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _btn_normal_style)
	btn.add_theme_stylebox_override("hover", _btn_hover_style)
	btn.add_theme_stylebox_override("pressed", _btn_hover_style)
	btn.add_theme_stylebox_override("focus", _btn_hover_style)
	btn.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	btn.add_theme_font_size_override("font_size", 13)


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
	top_container.add_theme_constant_override("margin_left", 14)
	top_container.add_theme_constant_override("margin_right", 14)
	top_container.add_theme_constant_override("margin_top", 10)
	top_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_container)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_container.add_child(hbox)

	# Left resource bar (Wood, Scrap, Food, Supply, HQ Tier & Commander Slots)
	var res_panel := PanelContainer.new()
	res_panel.add_theme_stylebox_override("panel", _panel_style)
	hbox.add_child(res_panel)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 16)
	res_panel.add_child(res_row)

	_wood_lbl = _add_resource_chip(res_row, "icon_wood", "Wood", Color(0.87, 0.72, 0.45))
	_scrap_lbl = _add_resource_chip(res_row, "icon_scrap", "Scrap", Color(0.75, 0.83, 0.90))
	_food_lbl = _add_resource_chip(res_row, "icon_food", "Food", Color(0.96, 0.68, 0.40))
	_supply_lbl = _add_resource_chip(res_row, "icon_supply", "Supply", Color(0.42, 0.76, 1.0))

	_tier_lbl = Label.new()
	_tier_lbl.add_theme_font_size_override("font_size", 14)
	_tier_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	res_row.add_child(_tier_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	# Right Day/Night & Threat bar (No classic minimap!)
	var time_panel := PanelContainer.new()
	time_panel.add_theme_stylebox_override("panel", _panel_style)
	hbox.add_child(time_panel)

	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 10)
	time_panel.add_child(time_row)

	_phase_icon = TextureRect.new()
	_phase_icon.texture = AssetCatalog.get_ui_texture("icon_wave")
	_phase_icon.custom_minimum_size = Vector2(26, 26)
	_phase_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_phase_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	time_row.add_child(_phase_icon)

	var time_col := VBoxContainer.new()
	time_col.add_theme_constant_override("separation", 0)
	time_row.add_child(time_col)

	_clock_lbl = Label.new()
	_clock_lbl.add_theme_font_size_override("font_size", 14)
	_clock_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	time_col.add_child(_clock_lbl)

	_phase_lbl = Label.new()
	_phase_lbl.add_theme_font_size_override("font_size", 11)
	time_col.add_child(_phase_lbl)

	var day_btn := Button.new()
	day_btn.text = "Day/Night [T]"
	_apply_button_style(day_btn)
	day_btn.pressed.connect(func(): toggle_day_night_requested.emit())
	time_row.add_child(day_btn)


func _add_resource_chip(parent: HBoxContainer, icon_id: String, title: String, color: Color) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)

	var icon := TextureRect.new()
	icon.texture = AssetCatalog.get_ui_texture(icon_id)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)

	var lbl := Label.new()
	lbl.text = "%s: 0" % title
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", color)
	box.add_child(lbl)
	return lbl


func _build_bottom_bar() -> void:
	var bottom_wrap := MarginContainer.new()
	bottom_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_wrap.offset_top = -142
	bottom_wrap.add_theme_constant_override("margin_left", 18)
	bottom_wrap.add_theme_constant_override("margin_right", 18)
	bottom_wrap.add_theme_constant_override("margin_bottom", 12)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_wrap)

	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 14)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_wrap.add_child(center)

	# Selection Card (Portrait + Unit/Commander Info)
	var sel_panel := PanelContainer.new()
	sel_panel.custom_minimum_size = Vector2(450, 120)
	sel_panel.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(sel_panel)

	var sel_row := HBoxContainer.new()
	sel_row.add_theme_constant_override("separation", 14)
	sel_panel.add_child(sel_row)

	_portrait_tex = TextureRect.new()
	_portrait_tex.texture = AssetCatalog.get_ui_texture("portrait_hq")
	_portrait_tex.custom_minimum_size = Vector2(92, 92)
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sel_row.add_child(_portrait_tex)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 3)
	sel_row.add_child(info_col)

	_sel_name_lbl = Label.new()
	_sel_name_lbl.add_theme_font_size_override("font_size", 17)
	_sel_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	info_col.add_child(_sel_name_lbl)

	_sel_role_lbl = Label.new()
	_sel_role_lbl.add_theme_font_size_override("font_size", 12)
	_sel_role_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 0.98))
	info_col.add_child(_sel_role_lbl)

	_sel_stats_lbl = Label.new()
	_sel_stats_lbl.add_theme_font_size_override("font_size", 13)
	_sel_stats_lbl.add_theme_color_override("font_color", Color(0.86, 0.92, 0.88))
	info_col.add_child(_sel_stats_lbl)

	_abilities_lbl = Label.new()
	_abilities_lbl.add_theme_font_size_override("font_size", 11)
	_abilities_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	_abilities_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(_abilities_lbl)

	# Command Card (Clean quick actions — no minimap!)
	var cmd_panel := PanelContainer.new()
	cmd_panel.custom_minimum_size = Vector2(360, 120)
	cmd_panel.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(cmd_panel)

	var cmd_col := VBoxContainer.new()
	cmd_col.add_theme_constant_override("separation", 6)
	cmd_panel.add_child(cmd_col)

	var hint := Label.new()
	hint.text = "LMB Drag: Select  |  RMB: Move  |  WASD / Q-E / Wheel: Camera"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.70, 0.78, 0.86))
	cmd_col.add_child(hint)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	cmd_col.add_child(grid)

	_gate_btn = Button.new()
	_gate_btn.text = "Open Gate [G]"
	_gate_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(_gate_btn)
	_gate_btn.pressed.connect(func(): toggle_gate_requested.emit())
	grid.add_child(_gate_btn)

	var stop_btn := Button.new()
	stop_btn.text = "Halt Units [X]"
	stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(stop_btn)
	stop_btn.pressed.connect(func(): stop_units_requested.emit())
	grid.add_child(stop_btn)

	var hq_btn := Button.new()
	hq_btn.text = "Focus Base [Space]"
	hq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(hq_btn)
	hq_btn.pressed.connect(func(): center_hq_requested.emit())
	grid.add_child(hq_btn)

	var dbg_btn := Button.new()
	dbg_btn.text = "Culling Stats [F3]"
	dbg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_style(dbg_btn)
	dbg_btn.pressed.connect(toggle_debug_overlay)
	grid.add_child(dbg_btn)


func _build_debug_overlay() -> void:
	_debug_panel = PanelContainer.new()
	_debug_panel.position = Vector2(14, 68)
	_debug_panel.add_theme_stylebox_override("panel", _panel_style)
	_debug_panel.visible = true # Visible by default in Milestone 1 so player can watch chunk culling live!
	add_child(_debug_panel)

	_debug_lbl = Label.new()
	_debug_lbl.add_theme_font_size_override("font_size", 12)
	_debug_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.78))
	_debug_lbl.text = "Infinite Open-World Culling Initializing..."
	_debug_panel.add_child(_debug_lbl)


func _build_commander_picker() -> void:
	_picker_overlay = ColorRect.new()
	_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker_overlay.color = Color(0.03, 0.04, 0.07, 0.78)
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
		_apply_button_style(pick_btn)
		var cid: String = def["id"]
		pick_btn.pressed.connect(func():
			_picker_overlay.visible = false
			commander_chosen.emit(cid)
		)
		cv.add_child(pick_btn)


func _refresh_resources() -> void:
	if _wood_lbl == null:
		return
	_wood_lbl.text = "Wood: %d" % GameState.wood
	_scrap_lbl.text = "Scrap: %d" % GameState.scrap
	_food_lbl.text = "Food: %d" % GameState.food
	_supply_lbl.text = "Supply: %d/%d" % [GameState.supply_used, GameState.supply_max]
	_tier_lbl.text = "HQ Tier %d  |  Cmd: %s" % [GameState.hq_tier, GameState.get_commander_limit_label()]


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
	if entities.is_empty():
		_portrait_tex.texture = AssetCatalog.get_ui_texture("portrait_hq")
		_sel_name_lbl.text = "Frontier Command Settlement"
		_sel_role_lbl.text = "Infinite Open World  •  No Minimap Mode"
		_sel_stats_lbl.text = "Tier 1 Wooden Palisade  |  5-Seat Army Jeep Parked"
		_abilities_lbl.text = "Drag-select your Commander & troops, then Right-Click to scout the open world!"
		return

	var lead: UnitEntity = entities[0] as UnitEntity
	if lead == null:
		return
	_portrait_tex.texture = AssetCatalog.get_ui_texture(lead.portrait_id)
	if entities.size() == 1:
		_sel_name_lbl.text = lead.display_name + (" (Lv.%d)" % lead.level if lead.is_commander else "")
		_sel_role_lbl.text = lead.role_label
		_sel_stats_lbl.text = "HP: %d/%d   |   DMG: %d   |   RNG: %.1fm   |   SPD: %.1f" % [lead.hp, lead.max_hp, lead.damage, lead.attack_range, lead.move_speed]
		if lead.abilities.size() > 0:
			_abilities_lbl.text = "Abilities: " + "  •  ".join(lead.abilities)
		else:
			_abilities_lbl.text = "Right-Click ground to move out into the infinite open world."
	else:
		_sel_name_lbl.text = "Squad Selected (%d Units)" % entities.size()
		_sel_role_lbl.text = "Lead: %s" % lead.display_name
		_sel_stats_lbl.text = "Ready for open-world expedition & base defense orders."
		_abilities_lbl.text = "Right-Click anywhere to march in formation  |  Press [G] to open/close South Gate."
