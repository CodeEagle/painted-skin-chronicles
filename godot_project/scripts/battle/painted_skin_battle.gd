class_name PaintedSkinBattleScene
extends Node3D
## Painted Skin: Taiyuan Nocturne — Dynamic-Party Octopath-Style HD-2D Break & Boost Tactical Battle
## Visual-Parity Iteration 1:
## - Theatrical low side-stage camera (-20.2 deg, FOV 22.5, strong near/far bokeh DoF)
## - Center spotlight pool + deep shadowed cavern/ruined temple backdrop wall + overhanging stalactites
##   + dark blurred foreground rock sill + low-lying drifting ground mist + dual warm flank braziers
## - Monumental Boss scale (2.95m Phase 1 -> 4.45m Phase 2 Yaksha vs 1.55m Heroes), long diagonal cast shadow,
##   and animated crackling magenta/jade pixel energy wisps
## - Authentic frameless Octopath Battle UI: rotated diamond turn order bar (`<<< NEXT`),
##   frameless right-edge party status stack (BP pips + emerald HP + sapphire SP),
##   and floating world-space glowing sapphire shield + weakness crest directly beneath the Boss's feet.

signal return_to_market
signal battle_finished(victory: bool, enemy_id: String)
signal phase2_transform_requested

const PAINTED_BEAUTY_FRAMES := "res://assets/sprites/animated/painted_beauty_frames.tres"
const AZURE_YAKSHA_FRAMES := "res://assets/sprites/animated/azure_yaksha_frames.tres"
const PAINTED_BEAUTY_SPRITE := "res://assets/sprites/boss/foe_painted_beauty.png"
const AZURE_YAKSHA_SPRITE := "res://assets/sprites/boss/foe_azure_yaksha.png"
const BOOST_AURA_SHADER := "res://shaders/boost_aura.gdshader"

const VERMILION_BRAZIER_COLOR := Color(1.0, 0.54, 0.20)
const VERMILION_AURA_COLOR := Color(0.96, 0.34, 0.30)
const GHOST_EMERALD_COLOR := Color(0.24, 0.96, 0.72)
const SPECTRAL_MAGENTA_COLOR := Color(1.0, 0.42, 0.78)

const HERO_WORLD_HEIGHT: float = 1.55
const BOSS_P1_WORLD_HEIGHT: float = 2.95
const BOSS_P2_WORLD_HEIGHT: float = 4.45

const MIST_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 mist_color : source_color = vec4(0.62, 0.74, 0.84, 0.24);
uniform float drift_speed = 0.045;
uniform float density_scale = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * drift_speed;
	float n1 = vnoise(vec2(uv.x * 5.0 - t, uv.y * 2.4 + t * 0.25));
	float n2 = vnoise(vec2(uv.x * 10.5 + t * 1.4, uv.y * 4.8 - t * 0.35));
	float n = n1 * 0.62 + n2 * 0.38;
	float edge_x = smoothstep(0.0, 0.22, uv.x) * smoothstep(1.0, 0.78, uv.x);
	float edge_y = smoothstep(0.0, 0.30, uv.y) * smoothstep(1.0, 0.22, uv.y);
	float alpha = mist_color.a * density_scale * edge_x * edge_y * smoothstep(0.28, 0.88, n);
	ALBEDO = mist_color.rgb;
	ALPHA = clamp(alpha, 0.0, 0.42);
}
"""

const WISP_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 core_color : source_color = vec4(1.0, 0.48, 0.82, 0.95);
uniform vec4 rim_color : source_color = vec4(0.35, 0.98, 0.78, 0.85);
uniform float phase_seed = 0.0;
uniform float intensity = 1.0;

void fragment() {
	// Quantized pixel-art crackling energy wisp streak (Octopath Boss aura style)
	vec2 puv = floor(UV * vec2(16.0, 28.0)) / vec2(16.0, 28.0);
	float t = TIME * 4.5 + phase_seed * 6.2831;
	float wave = sin(puv.y * 14.0 - t) * 0.20 + sin(puv.y * 29.0 + t * 1.6) * 0.10;
	float dist = abs((puv.x - 0.5) - wave);
	float tip_fade = smoothstep(0.0, 0.18, puv.y) * smoothstep(1.0, 0.80, puv.y);
	float flicker = 0.65 + 0.35 * sin(TIME * 9.0 + phase_seed * 19.0 + puv.y * 12.0);
	float streak = (1.0 - smoothstep(0.04, 0.18, dist)) * tip_fade * flicker;
	float core = (1.0 - smoothstep(0.0, 0.07, dist)) * tip_fade;
	vec3 col = mix(rim_color.rgb, core_color.rgb, clamp(core * 1.4 + 0.35, 0.0, 1.0));
	col += vec3(0.45) * core;
	ALBEDO = col * intensity;
	ALPHA = clamp(streak * core_color.a * intensity, 0.0, 1.0);
}
"""


class OctopathTurnBar extends Control:
	## Authentic frameless Octopath top-left -> top-center diamond turn order strip.
	var active_slot: Dictionary = {}
	var current_round: Array[Dictionary] = []
	var next_round: Array[Dictionary] = []
	var boss_phase2: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(760, 80)

	func update_queue(active: Dictionary, curr: Array[Dictionary], nxt: Array[Dictionary], p2: bool) -> void:
		active_slot = active
		current_round = curr
		next_round = nxt
		boss_phase2 = p2
		queue_redraw()

	func _diamond_pts(center: Vector2, r: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -r),
			center + Vector2(r, 0.0),
			center + Vector2(0.0, r),
			center + Vector2(-r, 0.0),
			center + Vector2(0.0, -r),
		])

	func _draw_diamond_slot(center: Vector2, r: float, tex: Texture2D, is_active: bool, is_boss: bool) -> void:
		var pts := _diamond_pts(center, r)
		var fill_pts := PackedVector2Array([pts[0], pts[1], pts[2], pts[3]])
		var bg_col := Color(0.04, 0.06, 0.11, 0.76)
		var border_col := Color(0.84, 0.88, 0.94, 0.90)
		if is_boss:
			bg_col = Color(0.04, 0.12, 0.11, 0.82) if boss_phase2 else Color(0.14, 0.05, 0.07, 0.82)
			border_col = Color(0.44, 0.96, 0.78, 0.95) if boss_phase2 else Color(0.96, 0.52, 0.48, 0.92)
		elif is_active:
			bg_col = Color(0.08, 0.10, 0.16, 0.84)
			border_col = Color(0.94, 0.92, 0.82, 0.98)

		draw_colored_polygon(fill_pts, bg_col)

		if tex != null:
			var side := r * (1.16 if is_active else 1.06)
			var rect := Rect2(center - Vector2(side * 0.5, side * 0.5), Vector2(side, side))
			var tint := Color.WHITE if (is_active or is_boss) else Color(0.88, 0.90, 0.94, 0.94)
			draw_texture_rect(tex, rect, false, tint)

		draw_polyline(pts, border_col, 1.7 if is_active else 1.2, true)
		if is_active:
			var inner_pts := _diamond_pts(center, r - 4.0)
			draw_polyline(inner_pts, Color(0.96, 0.84, 0.48, 0.70), 1.0, true)

	func _draw() -> void:
		var cy := 36.0
		var active_cx := 38.0
		var active_r := 32.0

		var curr_start_x := active_cx + active_r + 24.0
		var curr_step := 38.0
		var curr_end_x := curr_start_x + maxf(1.0, float(current_round.size())) * curr_step

		var next_chevron_x := curr_end_x + 56.0
		var next_start_x := next_chevron_x + 36.0
		var next_step := 30.0
		var line_end_x := next_start_x + maxf(2.0, float(next_round.size())) * next_step + 46.0

		# Sleek double horizontal silver hairlines (zero heavy black box!)
		var line_start_x := active_cx + active_r + 2.0
		var pre_chev_end := next_chevron_x - 24.0
		if pre_chev_end > line_start_x:
			draw_line(Vector2(line_start_x, cy - 2.0), Vector2(pre_chev_end, cy - 2.0), Color(0.76, 0.82, 0.90, 0.55), 1.0, true)
			draw_line(Vector2(line_start_x, cy + 2.0), Vector2(pre_chev_end, cy + 2.0), Color(0.60, 0.68, 0.78, 0.35), 1.0, true)

		var post_chev_start := next_chevron_x + 12.0
		draw_line(Vector2(post_chev_start, cy - 1.5), Vector2(line_end_x, cy - 1.5), Color(0.76, 0.82, 0.90, 0.48), 1.0, true)
		draw_line(Vector2(post_chev_start, cy + 1.5), Vector2(line_end_x, cy + 1.5), Color(0.55, 0.62, 0.72, 0.28), 1.0, true)

		# Far-left large rotated diamond active hero frame
		var act_tex := active_slot.get("tex", null) as Texture2D
		_draw_diamond_slot(Vector2(active_cx, cy), active_r, act_tex, true, false)

		# Current-round upcoming diamond queue
		for i in range(current_round.size()):
			var entry := current_round[i]
			var cx := curr_start_x + float(i) * curr_step
			_draw_diamond_slot(
				Vector2(cx, cy),
				18.0,
				entry.get("tex", null) as Texture2D,
				false,
				bool(entry.get("is_boss", false))
			)

		# Crisp <<< triple silver chevrons + NEXT caption
		for k in range(3):
			var ox := next_chevron_x - 14.0 + float(k) * 8.0
			var alpha := 0.88 - float(k) * 0.20
			var chev := PackedVector2Array([
				Vector2(ox + 10.0, cy - 17.0),
				Vector2(ox, cy),
				Vector2(ox + 10.0, cy + 17.0),
			])
			draw_polyline(chev, Color(0.86, 0.90, 0.96, alpha), 1.3, true)

		var font := get_theme_default_font()
		if font != null:
			var next_pos := Vector2(next_chevron_x - 16.0, cy + 31.0)
			draw_string(font, next_pos + Vector2(1, 1), "NEXT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.0, 0.0, 0.0, 0.82))
			draw_string(font, next_pos, "NEXT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.88, 0.91, 0.96, 0.92))

		# Next-round compact sprite queue along continuing silver hairline
		for j in range(next_round.size()):
			var nentry := next_round[j]
			var nx := next_start_x + float(j) * next_step
			var ntex := nentry.get("tex", null) as Texture2D
			var is_b := bool(nentry.get("is_boss", false))
			var nr := 13.0
			var npts := _diamond_pts(Vector2(nx, cy), nr)
			draw_colored_polygon(PackedVector2Array([npts[0], npts[1], npts[2], npts[3]]), Color(0.04, 0.06, 0.10, 0.65))
			if ntex != null:
				var s := 22.0
				draw_texture_rect(ntex, Rect2(Vector2(nx - s * 0.5, cy - s * 0.5), Vector2(s, s)), false, Color(0.92, 0.94, 0.96, 0.92))
			var nb_col := (Color(0.42, 0.94, 0.74, 0.80) if boss_phase2 else Color(0.94, 0.46, 0.44, 0.80)) if is_b else Color(0.76, 0.80, 0.88, 0.68)
			draw_polyline(npts, nb_col, 1.0, true)


class OctopathPartyStatusRow extends Control:
	## Frameless right-edge Octopath party status strip (subtle fade, 5 BP pips, emerald HP, sapphire SP).
	var hero_name: String = ""
	var hp: int = 100
	var max_hp: int = 100
	var sp: int = 50
	var max_sp: int = 50
	var bp: int = 1
	var is_active: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(268, 60)

	func update_data(nm: String, cur_hp: int, m_hp: int, cur_sp: int, m_sp: int, cur_bp: int, active: bool) -> void:
		hero_name = nm
		hp = cur_hp
		max_hp = maxi(1, m_hp)
		sp = cur_sp
		max_sp = maxi(1, m_sp)
		bp = clampi(cur_bp, 0, 5)
		is_active = active
		queue_redraw()

	func _draw() -> void:
		var w := size.x if size.x > 10.0 else custom_minimum_size.x
		var h := size.y if size.y > 10.0 else custom_minimum_size.y

		# Subtle horizontal dark fade (left transparent -> right 0.48 alpha), ZERO heavy border box!
		var strip_pts := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(w, 0.0),
			Vector2(w, h),
			Vector2(0.0, h),
		])
		var right_alpha := 0.54 if is_active else 0.42
		var strip_cols := PackedColorArray([
			Color(0.02, 0.04, 0.07, 0.0),
			Color(0.02, 0.04, 0.07, right_alpha),
			Color(0.02, 0.04, 0.07, right_alpha),
			Color(0.02, 0.04, 0.07, 0.0),
		])
		draw_polygon(strip_pts, strip_cols)

		# Subtle active right-edge gold accent sliver
		if is_active:
			draw_rect(Rect2(w - 3.0, 4.0, 3.0, h - 8.0), Color(1.0, 0.84, 0.36, 0.92), true)

		var font := get_theme_default_font()
		var bar_x := 46.0
		var bar_w := w - bar_x - 10.0

		# Row 1: Crisp right-aligned Hero Name (+ active golden diamond pip)
		if font != null:
			var name_col := Color(1.0, 0.95, 0.78, 1.0) if is_active else Color(0.95, 0.97, 0.99, 0.96)
			var nm_txt := ("◆ " + hero_name) if is_active else hero_name
			draw_string(font, Vector2(bar_x + 1.0, 17.0), nm_txt, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 16, Color(0.0, 0.0, 0.0, 0.85))
			draw_string(font, Vector2(bar_x, 16.0), nm_txt, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 16, name_col)

		# Row 2: 5 tiny glowing golden BP pips + micro "BP" tag
		var bp_y := 25.0
		var pip_start_x := bar_x + 4.0
		for k in range(5):
			var px := pip_start_x + float(k) * 12.0
			var filled := k < bp
			if filled:
				draw_circle(Vector2(px, bp_y), 4.6, Color(1.0, 0.78, 0.24, 0.28))
				draw_circle(Vector2(px, bp_y), 2.8, Color(1.0, 0.88, 0.42, 0.98))
			else:
				draw_circle(Vector2(px, bp_y), 2.4, Color(0.28, 0.32, 0.40, 0.72))
		if font != null:
			draw_string(font, Vector2(bar_x + 1.0, 29.0), "BP", HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 10, Color(0.0, 0.0, 0.0, 0.80))
			draw_string(font, Vector2(bar_x, 28.0), "BP", HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 10, Color(0.76, 0.80, 0.86, 0.86))

		# Row 3: HP readout + thin glowing emerald-teal HP bar
		var hp_ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		if font != null:
			draw_string(font, Vector2(bar_x + 1.0, 41.0), "HP", HORIZONTAL_ALIGNMENT_LEFT, 28.0, 10, Color(0.0, 0.0, 0.0, 0.85))
			draw_string(font, Vector2(bar_x, 40.0), "HP", HORIZONTAL_ALIGNMENT_LEFT, 28.0, 10, Color(0.68, 0.94, 0.84, 0.92))
			var hp_str := "%d / %d" % [hp, max_hp]
			draw_string(font, Vector2(bar_x + 1.0, 41.0), hp_str, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 13, Color(0.0, 0.0, 0.0, 0.88))
			draw_string(font, Vector2(bar_x, 40.0), hp_str, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 13, Color(0.95, 0.98, 0.97, 0.98))
		draw_rect(Rect2(bar_x, 42.5, bar_w, 4.0), Color(0.05, 0.08, 0.12, 0.82), true)
		var hp_col := Color(0.32, 0.92, 0.72, 0.98) if hp_ratio > 0.30 else Color(0.96, 0.42, 0.34, 0.98)
		draw_rect(Rect2(bar_x, 42.5, bar_w * hp_ratio, 4.0), hp_col, true)

		# Row 4: SP readout + thin glowing sapphire SP bar
		var sp_ratio := clampf(float(sp) / float(max_sp), 0.0, 1.0)
		if font != null:
			draw_string(font, Vector2(bar_x + 1.0, 56.0), "SP", HORIZONTAL_ALIGNMENT_LEFT, 28.0, 10, Color(0.0, 0.0, 0.0, 0.85))
			draw_string(font, Vector2(bar_x, 55.0), "SP", HORIZONTAL_ALIGNMENT_LEFT, 28.0, 10, Color(0.68, 0.86, 1.0, 0.92))
			var sp_str := "%d / %d" % [sp, max_sp]
			draw_string(font, Vector2(bar_x + 1.0, 56.0), sp_str, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 12, Color(0.0, 0.0, 0.0, 0.88))
			draw_string(font, Vector2(bar_x, 55.0), sp_str, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 12, Color(0.88, 0.94, 0.99, 0.95))
		draw_rect(Rect2(bar_x, 56.5, bar_w, 3.0), Color(0.05, 0.08, 0.12, 0.82), true)
		draw_rect(Rect2(bar_x, 56.5, bar_w * sp_ratio, 3.0), Color(0.46, 0.78, 0.98, 0.96), true)


class OctopathShieldCrest extends Control:
	## Iconic Octopath glowing sapphire heater-shield badge with bold number (or fractured BREAK crest).
	var shield_val: int = 6
	var is_broken: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(36, 40)

	func update_shield(val: int, broken: bool) -> void:
		shield_val = val
		is_broken = broken
		queue_redraw()

	func _draw() -> void:
		var cx := 18.0
		var outer := PackedVector2Array([
			Vector2(cx - 14.0, 4.0),
			Vector2(cx + 14.0, 4.0),
			Vector2(cx + 13.0, 23.0),
			Vector2(cx, 36.0),
			Vector2(cx - 13.0, 23.0),
		])
		var outer_loop := PackedVector2Array([outer[0], outer[1], outer[2], outer[3], outer[4], outer[0]])
		var inner := PackedVector2Array([
			Vector2(cx - 10.5, 7.5),
			Vector2(cx + 10.5, 7.5),
			Vector2(cx + 9.8, 21.8),
			Vector2(cx, 32.0),
			Vector2(cx - 9.8, 21.8),
		])

		if is_broken:
			draw_colored_polygon(outer, Color(0.58, 0.14, 0.10, 0.95))
			draw_colored_polygon(inner, Color(0.78, 0.24, 0.14, 0.92))
			draw_polyline(outer_loop, Color(1.0, 0.86, 0.38, 0.98), 2.0, true)
			# Crisp crack line across fractured shield
			draw_line(Vector2(cx - 6.0, 8.0), Vector2(cx + 5.0, 28.0), Color(1.0, 0.94, 0.68, 0.85), 1.6, true)
		else:
			# Soft sapphire outer halo
			draw_circle(Vector2(cx, 19.0), 17.5, Color(0.22, 0.50, 0.98, 0.24))
			draw_colored_polygon(outer, Color(0.14, 0.30, 0.68, 0.96))
			draw_colored_polygon(inner, Color(0.22, 0.48, 0.90, 0.94))
			draw_polyline(outer_loop, Color(0.72, 0.90, 1.0, 0.98), 1.8, true)

		var font := get_theme_default_font()
		if font != null:
			var txt := "★" if is_broken else str(shield_val)
			draw_string(font, Vector2(1.0, 25.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 18, Color(0.0, 0.0, 0.0, 0.88))
			draw_string(font, Vector2(0.0, 24.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 18, Color(1.0, 0.98, 0.90, 1.0))


var enemy_id: String = "painted_beauty"
var enemy_data: Dictionary = {}
var is_boss_fight: bool = true

var cam_rig: HD2DCameraRig
var _world_env: WorldEnvironment = null
var _vfx := BattleVFXLayer.new()
var _atmosphere := GothicRainAtmosphere.new()
var boss_node := Node3D.new()
var boss_actor: HD2DAnimatedActor = null
var boss_sprite: Sprite3D = null
var _boss_shadow_decal: MeshInstance3D = null
var _boss_wisp_root: Node3D = null
var _boss_wisps: Array[Dictionary] = []

var _flank_braziers: Array[Dictionary] = []
var _boss_aura_light: OmniLight3D = null
var _stage_spotlight: SpotLight3D = null
var _stage_pool_omni: OmniLight3D = null
var _boss_beam: MeshInstance3D = null
var _mist_mats: Array[ShaderMaterial] = []

var boss_hp: int = 2400
var boss_max_hp: int = 2400
var boss_shield: int = 6
var boss_max_shield: int = 6
var phase2_max_shield: int = 8
var enemy_atk: int = 112
var boss_broken: bool = false
var boss_phase2: bool = false
var boss_weaknesses: Array = ["sword", "fire", "light", "frost"]
var revealed_weaknesses: Dictionary = {}

var party_nodes: Array[Node3D] = []
var party_actors: Array[HD2DAnimatedActor] = []
var party_base_pos: Array[Vector3] = []
var active_aura_mesh: MeshInstance3D
var active_aura_mat: ShaderMaterial

var active_hero_idx: int = 0
var selected_cmd_idx: int = 0
var boost_level: int = 0
var turn_busy: bool = false
var battle_over: bool = false
var _hitstop_timer: float = 0.0
var _shards: Array[Dictionary] = []

var _hud := CanvasLayer.new()
var _turn_bar: OctopathTurnBar = null
var _party_stack := VBoxContainer.new()
var _party_rows: Array[OctopathPartyStatusRow] = []
var _boss_world_badge: HBoxContainer = null
var _boss_shield_crest: OctopathShieldCrest = null
var _boss_weak_header := Label.new()
var _boss_weak_row := HBoxContainer.new()
var _boss_whisper_panel: PanelContainer = null
var _cmd_panel: PanelContainer = null
var _btn_bm: Button = null
var _btn_bp: Button = null
var _boss_lbl := Label.new()
var _boss_hp_fill := ColorRect.new()
var _portrait_cache: Dictionary = {}
var _cmd_header_lbl := Label.new()
var _cmd_vbox := VBoxContainer.new()
var _cmd_buttons: Array[Button] = []
var _banner_lbl := Label.new()
var _banner_timer: float = 0.0
var _hint_lbl := Label.new()
var _retreat_btn := Button.new()


func _ready() -> void:
	if GameState.party.is_empty():
		GameState.set_active_party(["wang_sheng"], false)

	enemy_id = GameState.active_enemy_id
	if enemy_id.is_empty():
		enemy_id = "painted_beauty"
	enemy_data = RPGData.get_enemy(enemy_id)
	if enemy_data.is_empty():
		enemy_id = "painted_beauty"
		enemy_data = RPGData.get_enemy(enemy_id)

	is_boss_fight = bool(enemy_data.get("is_boss", enemy_id == "painted_beauty" or enemy_id == "azure_yaksha"))
	_apply_party_scaling()

	_world_env = HD2DSceneHelpers.build_hd2d_environment(true)
	_tune_battle_environment()
	add_child(_world_env)
	add_child(_vfx)
	add_child(_atmosphere)
	_atmosphere.setup_biome("sanctum", Vector3(-6.5, 0.0, -4.5), Vector3(6.5, 5.5, 3.8))
	_build_sanctum_stage()
	_build_combatants()
	_build_camera()
	_build_battle_hud()
	_begin_hero_turn(0)

	if enemy_id == "azure_yaksha":
		_trigger_yaksha_phase2_transformation(false)


func _tune_battle_environment() -> void:
	if _world_env == null or _world_env.environment == null:
		return
	var env := _world_env.environment
	# Reference-2 exact cavern/temple tonal balance: top cliff ~0.22, lit center arena ~0.37,
	# dark rocky foreground vignette ~0.18, focal_vignette_ratio ~2.7, zero over-crushed shadows!
	env.background_color = Color(0.06, 0.10, 0.16)
	env.ambient_light_color = Color(0.34, 0.48, 0.66)
	env.ambient_light_energy = 0.82
	env.tonemap_exposure = 1.12
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.03
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = 0.98
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.28, 0.40)
	env.fog_density = 0.014
	env.glow_enabled = true
	env.glow_intensity = 0.48
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 1.10
	if GameState.is_mobile_web:
		env.glow_enabled = false
		env.fog_enabled = false
		env.ambient_light_energy = 1.12
	if not OS.has_feature("web"):
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.014
		env.volumetric_fog_albedo = Color(0.34, 0.50, 0.68)
		env.volumetric_fog_emission = Color(0.04, 0.07, 0.11)
		env.volumetric_fog_anisotropy = 0.55


func _apply_party_scaling() -> void:
	var party_count := maxi(1, GameState.party.size())
	var base_hp := int(enemy_data.get("max_hp", 2400))
	var base_shield := int(enemy_data.get("max_shield", 6))
	var base_atk := int(enemy_data.get("atk", 112))
	boss_weaknesses = Array(enemy_data.get("weaknesses", ["sword", "fire", "light", "frost"])).duplicate()

	if is_boss_fight:
		if party_count <= 2:
			boss_max_hp = 1650
			boss_max_shield = 4
			phase2_max_shield = 6
			enemy_atk = 78
			boss_weaknesses = ["sword", "light", "fire", "frost"]
		else:
			boss_max_hp = 2400
			boss_max_shield = 6
			phase2_max_shield = 8
			enemy_atk = 112
			boss_weaknesses = ["sword", "light", "fire", "frost"]
	else:
		if party_count == 1:
			boss_max_hp = maxi(160, int(round(float(base_hp) * 0.55)))
			boss_max_shield = maxi(2, base_shield - 1)
			phase2_max_shield = boss_max_shield
			enemy_atk = maxi(24, int(round(float(base_atk) * 0.58)))
		elif party_count == 2:
			boss_max_hp = maxi(240, int(round(float(base_hp) * 0.72)))
			boss_max_shield = maxi(3, base_shield - 1)
			phase2_max_shield = boss_max_shield
			enemy_atk = maxi(34, int(round(float(base_atk) * 0.72)))
		else:
			boss_max_hp = base_hp
			boss_max_shield = base_shield
			phase2_max_shield = base_shield
			enemy_atk = base_atk

	# Guarantee at least one active hero attack type can break shields
	var has_counter := false
	var first_attack_type := ""
	for m in GameState.party:
		var skills: Array = m.get("skills", [])
		for sk in skills:
			if typeof(sk) != TYPE_DICTIONARY:
				continue
			if str((sk as Dictionary).get("target", "enemy")) == "party":
				continue
			var wt := str((sk as Dictionary).get("type", ""))
			if first_attack_type.is_empty() and not wt.is_empty():
				first_attack_type = wt
			if boss_weaknesses.has(wt):
				has_counter = true
				break
		if has_counter:
			break
	if not has_counter and not first_attack_type.is_empty():
		boss_weaknesses.append(first_attack_type)

	boss_hp = boss_max_hp
	boss_shield = boss_max_shield


func _get_battle_slots(party_count: int) -> Array[Vector3]:
	# Crisp diagonal staging on the right side facing the towering left-side Boss
	if party_count <= 1:
		return [Vector3(2.4, 0.0, 0.1)]
	if party_count == 2:
		return [
			Vector3(1.55, 0.0, -0.55),
			Vector3(3.35, 0.0, 0.65),
		]
	if party_count == 3:
		return [
			Vector3(1.4, 0.0, -0.8),
			Vector3(3.0, 0.0, 0.2),
			Vector3(4.4, 0.0, 1.2),
		]
	return [
		Vector3(0.95, 0.0, -1.05),
		Vector3(2.25, 0.0, -0.30),
		Vector3(3.55, 0.0, 0.45),
		Vector3(4.85, 0.0, 1.20),
	]


func _make_stage_stone_mat(albedo_tint: Color, uv_scale: Vector3, tex_path: String = "res://assets/textures/hd2d/px_stone_flag.png", wet_sheen: bool = true) -> StandardMaterial3D:
	var mat := HD2DSceneHelpers.make_matte_ground_material(tex_path, uv_scale, 1.65, wet_sheen)
	mat.albedo_color = albedo_tint
	return mat


func _spawn_rock_block(parent: Node3D, pos: Vector3, sz: Vector3, rot_deg: Vector3, mat: Material, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _spawn_stalactite(parent: Node3D, pos: Vector3, radius: float, height: float, rot_deg: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 0.10
	cm.height = height
	cm.radial_segments = 6
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _spawn_flank_brazier(parent: Node3D, pos: Vector3, energy: float, range_m: float, add_light: bool = true) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.11, 0.12, 0.15)
	iron_mat.roughness = 0.88
	iron_mat.metallic = 0.18
	iron_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	# Stone pedestal & iron tripod bowl
	var ped := MeshInstance3D.new()
	var ped_m := CylinderMesh.new()
	ped_m.top_radius = 0.34
	ped_m.bottom_radius = 0.46
	ped_m.height = 0.95
	ped_m.radial_segments = 8
	ped.mesh = ped_m
	ped.position = Vector3(0.0, 0.475, 0.0)
	ped.material_override = iron_mat
	root.add_child(ped)

	var bowl := MeshInstance3D.new()
	var bowl_m := CylinderMesh.new()
	bowl_m.top_radius = 0.42
	bowl_m.bottom_radius = 0.22
	bowl_m.height = 0.28
	bowl_m.radial_segments = 8
	bowl.mesh = bowl_m
	bowl.position = Vector3(0.0, 1.02, 0.0)
	bowl.material_override = iron_mat
	root.add_child(bowl)

	# Multi-tongue roaring torch flame cluster (ZERO smooth traffic-cone silhouette!)
	var flame_outer := MeshInstance3D.new()
	var fo_m := CylinderMesh.new()
	fo_m.top_radius = 0.015
	fo_m.bottom_radius = 0.24
	fo_m.height = 0.78
	fo_m.radial_segments = 5
	flame_outer.mesh = fo_m
	flame_outer.position = Vector3(0.0, 1.44, 0.0)
	flame_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fo_mat := StandardMaterial3D.new()
	fo_mat.albedo_color = Color(1.0, 0.54, 0.14, 0.88)
	fo_mat.emission_enabled = true
	fo_mat.emission = Color(1.0, 0.52, 0.12)
	fo_mat.emission_energy_multiplier = 3.8
	fo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_outer.material_override = fo_mat
	root.add_child(flame_outer)

	var flame_core := MeshInstance3D.new()
	var fc_m := CylinderMesh.new()
	fc_m.top_radius = 0.01
	fc_m.bottom_radius = 0.15
	fc_m.height = 0.58
	fc_m.radial_segments = 5
	flame_core.mesh = fc_m
	flame_core.position = Vector3(0.0, 1.36, 0.02)
	flame_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fc_mat := StandardMaterial3D.new()
	fc_mat.albedo_color = Color(1.0, 0.96, 0.74, 0.96)
	fc_mat.emission_enabled = true
	fc_mat.emission = Color(1.0, 0.94, 0.64)
	fc_mat.emission_energy_multiplier = 5.4
	fc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_core.material_override = fc_mat
	root.add_child(flame_core)

	# Asymmetric side flame licks for authentic jagged roaring fire silhouette
	for lick in [
		[Vector3(-0.14, 1.32, 0.05), Vector3(8.0, 0.0, 22.0), 0.44],
		[Vector3(0.15, 1.30, -0.04), Vector3(-10.0, 0.0, -20.0), 0.40],
	]:
		var sl := MeshInstance3D.new()
		var slm := CylinderMesh.new()
		slm.top_radius = 0.01
		slm.bottom_radius = 0.11
		slm.height = float(lick[2])
		slm.radial_segments = 4
		sl.mesh = slm
		sl.position = lick[0]
		sl.rotation_degrees = lick[1]
		sl.material_override = fo_mat
		sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sl)

	var light: OmniLight3D = null
	if add_light:
		light = HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(0.0, 1.85, 0.35),
			VERMILION_BRAZIER_COLOR,
			energy,
			range_m,
			false
		)
		light.omni_attenuation = 1.55
		root.add_child(light)

	_flank_braziers.append({
		"light": light,
		"flame": flame_outer,
		"core": flame_core,
		"base_energy": energy,
		"phase": pos.x * 1.3,
	})


func _build_sanctum_stage() -> void:
	var is_mob := GameState.is_mobile_web
	var stage_root := Node3D.new()
	stage_root.name = "OctopathCavernTempleStage"
	add_child(stage_root)

	# 1. Dramatic low-angle shadow-casting DirectionalLight3D:
	# Pitch -26 deg, yaw -38 deg front-lights combatants and throws a long diagonal Boss shadow across the bright center floor!
	var key_dir := DirectionalLight3D.new()
	key_dir.light_color = Color(0.95, 0.90, 0.82)
	key_dir.light_energy = 1.05 if is_mob else 0.86
	key_dir.rotation_degrees = Vector3(-26.0, -38.0, 0.0)
	key_dir.shadow_enabled = not is_mob
	key_dir.shadow_opacity = 0.90
	key_dir.shadow_bias = 0.03
	key_dir.directional_shadow_max_distance = 38.0
	stage_root.add_child(key_dir)

	# 2. Central Arena Spotlight Pool (bright sunlit/moonlit focus over x in [-4.5, +4.5], z in [-2.5, +2.5])
	_stage_spotlight = SpotLight3D.new()
	_stage_spotlight.position = Vector3(-0.35, 9.4, 2.4)
	_stage_spotlight.light_color = Color(1.0, 0.95, 0.86)
	_stage_spotlight.light_energy = 6.2 if is_mob else 5.6
	_stage_spotlight.spot_range = 17.5
	_stage_spotlight.spot_angle = 35.0
	_stage_spotlight.spot_angle_attenuation = 1.90
	_stage_spotlight.spot_attenuation = 1.12
	_stage_spotlight.shadow_enabled = (not OS.has_feature("web")) and (not is_mob)
	_stage_spotlight.light_volumetric_fog_energy = 2.1
	stage_root.add_child(_stage_spotlight)
	_stage_spotlight.look_at(Vector3(-0.35, 0.0, -0.35), Vector3.UP)

	if not is_mob:
		# Focused center floor pool bounce (warm dusty stone spotlight!)
		_stage_pool_omni = OmniLight3D.new()
		_stage_pool_omni.position = Vector3(-0.3, 2.8, 0.2)
		_stage_pool_omni.light_color = Color(1.0, 0.94, 0.82)
		_stage_pool_omni.light_energy = 3.8
		_stage_pool_omni.omni_range = 10.2
		_stage_pool_omni.omni_attenuation = 1.45
		_stage_pool_omni.light_volumetric_fog_energy = 1.15
		stage_root.add_child(_stage_pool_omni)

		# Cool slate-blue cavern cliff illumination across the monumental vertical ruined temple wall!
		var back_rim := SpotLight3D.new()
		back_rim.position = Vector3(1.0, 7.6, -1.2)
		back_rim.light_color = Color(0.56, 0.74, 0.96)
		back_rim.light_energy = 4.6
		back_rim.spot_range = 18.0
		back_rim.spot_angle = 54.0
		back_rim.spot_angle_attenuation = 1.5
		stage_root.add_child(back_rim)
		back_rim.look_at(Vector3(0.6, 2.8, -6.6), Vector3.UP)

		for wash_pos in [Vector3(-6.2, 5.4, -2.6), Vector3(-1.8, 5.6, -3.2), Vector3(3.8, 5.6, -3.0)]:
			var wall_wash := OmniLight3D.new()
			wall_wash.position = wash_pos
			wall_wash.light_color = Color(0.52, 0.72, 0.96)
			wall_wash.light_energy = 4.2
			wall_wash.omni_range = 17.5
			wall_wash.omni_attenuation = 1.15
			stage_root.add_child(wall_wash)

	# 3. Dusty-Stone Flagstone Battle Floor with Pixel Normal/Roughness/AO Relief
	var floor_mat := _make_stage_stone_mat(
		Color(0.92, 0.87, 0.78),
		Vector3(11.0, 6.0, 1.0),
		"res://assets/textures/hd2d/px_stone_flag.png",
		true
	)
	var floor_mi := MeshInstance3D.new()
	var floor_pm := PlaneMesh.new()
	floor_pm.size = Vector2(28.0, 18.0)
	floor_mi.mesh = floor_pm
	floor_mi.position = Vector3(0.0, 0.0, -0.5)
	floor_mi.material_override = floor_mat
	stage_root.add_child(floor_mi)

	# Subtle darker perimeter floor apron rings on left/right edges to deepen natural spotlight vignette
	var dark_apron_mat := _make_stage_stone_mat(
		Color(0.24, 0.27, 0.30),
		Vector3(5.0, 5.0, 1.0),
		"res://assets/textures/hd2d/px_roof_slate.png",
		false
	)
	for side_x in [-9.6, 9.6]:
		var apron := MeshInstance3D.new()
		var apm := PlaneMesh.new()
		apm.size = Vector2(7.0, 16.0)
		apron.mesh = apm
		apron.position = Vector3(side_x, 0.012, -0.5)
		apron.material_override = dark_apron_mat
		stage_root.add_child(apron)

	# 4. Monumental Vertical Ruined Temple / Cavern Backdrop Wall (z = -5.4 .. -8.2, height 0..12m)
	var wall_deep_mat := _make_stage_stone_mat(
		Color(0.42, 0.54, 0.68),
		Vector3(9.0, 4.5, 1.0),
		"res://assets/textures/hd2d/px_roof_slate.png",
		false
	)
	var wall_mid_mat := _make_stage_stone_mat(
		Color(0.62, 0.72, 0.82),
		Vector3(3.5, 3.0, 1.0),
		"res://assets/textures/hd2d/px_stone_flag.png",
		true
	)
	var wall_dark_mat := _make_stage_stone_mat(
		Color(0.24, 0.34, 0.44),
		Vector3(3.0, 2.5, 1.0),
		"res://assets/textures/hd2d/px_roof_slate.png",
		false
	)

	# Solid towering dark cavern backdrop sealing out any bright sky
	_spawn_rock_block(stage_root, Vector3(0.0, 5.8, -8.6), Vector3(32.0, 13.5, 1.2), Vector3.ZERO, wall_deep_mat, false)

	# Stepped carved temple masonry ledges & craggy vertical buttresses (mirrors Reference 2's tiered cavern rock wall!)
	var back_buttresses: Array = [
		# Center-right hero rock buttress (stepped tiers catching warm right-brazier + moonlit rim!)
		[Vector3(2.2, 1.1, -5.8), Vector3(4.2, 2.2, 1.8), Vector3(0, -4, 0), wall_mid_mat],
		[Vector3(2.5, 2.8, -6.1), Vector3(3.6, 2.0, 1.7), Vector3(0, 3, 0), wall_mid_mat],
		[Vector3(2.1, 4.6, -6.4), Vector3(3.0, 2.2, 1.6), Vector3(0, -2, 0), wall_mid_mat],
		[Vector3(2.8, 6.8, -6.7), Vector3(4.2, 2.8, 1.8), Vector3(0, 2, 0), wall_deep_mat],
		# Mid-right carved ruined wall columns
		[Vector3(6.0, 2.4, -6.0), Vector3(3.8, 5.0, 2.0), Vector3(0, -6, 0), wall_mid_mat],
		[Vector3(6.4, 5.8, -6.3), Vector3(4.4, 3.4, 2.2), Vector3(0, 4, 0), wall_deep_mat],
		[Vector3(9.8, 4.2, -5.4), Vector3(4.2, 9.2, 3.0), Vector3(0, -10, 0), wall_dark_mat],
		# Center-left recessed temple alcove & shattered stone piers behind Boss
		[Vector3(-1.4, 1.4, -6.6), Vector3(3.2, 2.8, 1.5), Vector3(0, 4, 0), wall_deep_mat],
		[Vector3(-1.6, 4.4, -7.1), Vector3(3.6, 3.6, 1.6), Vector3(0, -3, 0), wall_deep_mat],
		[Vector3(-5.2, 2.6, -6.5), Vector3(3.8, 5.4, 2.0), Vector3(0, 6, 0), wall_dark_mat],
		[Vector3(-5.5, 6.2, -6.8), Vector3(4.2, 3.6, 2.1), Vector3(0, -4, 0), wall_dark_mat],
		# Far-left dark cavern flank & low stone ledge behind left torch brazier
		[Vector3(-8.8, 3.6, -5.2), Vector3(4.4, 8.2, 3.2), Vector3(0, 9, 0), wall_dark_mat],
		[Vector3(-7.4, 0.78, -3.4), Vector3(2.8, 1.56, 1.8), Vector3(0, 5, 0), wall_dark_mat],
		# Stepped horizontal temple frieze ledges across mid-wall
		[Vector3(4.2, 1.65, -5.2), Vector3(2.4, 0.55, 1.2), Vector3(0, 2, 0), wall_mid_mat],
		[Vector3(3.4, 3.65, -5.5), Vector3(2.2, 0.50, 1.1), Vector3(0, -3, 0), wall_mid_mat],
		[Vector3(-3.6, 1.25, -5.8), Vector3(2.4, 0.55, 1.2), Vector3(0, -4, 0), wall_deep_mat],
	]
	for b in back_buttresses:
		_spawn_rock_block(stage_root, b[0], b[1], b[2], b[3], not is_mob)

	# 5. Hanging Dark Cavern Stalactites & Top-Right Overhang Eave Silhouette (matches Reference 2!)
	var stalactite_dark_mat := StandardMaterial3D.new()
	stalactite_dark_mat.albedo_color = Color(0.05, 0.07, 0.10)
	stalactite_dark_mat.roughness = 0.90
	stalactite_dark_mat.metallic = 0.0
	stalactite_dark_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	# Upper rear ceiling crags across top edge of frame (darkens upper edge -> boosts focal_vignette_ratio!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	for i in range(18):
		var sx := -10.5 + float(i) * 1.25 + rng.randf_range(-0.22, 0.22)
		var sz := -5.4 + rng.randf_range(-0.9, 0.5)
		var sh := rng.randf_range(1.6, 3.2)
		var sr := rng.randf_range(0.38, 0.82)
		_spawn_stalactite(stage_root, Vector3(sx, 5.8 - sh * 0.25, sz), sr, sh, Vector3(rng.randf_range(-4, 4), rng.randf_range(0, 180), rng.randf_range(-5, 5)), wall_dark_mat)

	# Iconic dark silhouetted overhang stalactite cluster in TOP-RIGHT foreground/midground!
	var top_right_crags: Array = [
		[Vector3(4.55, 4.95, 2.0), 0.55, 2.65, Vector3(4, 15, -6)],
		[Vector3(5.30, 5.15, 2.3), 0.72, 2.95, Vector3(-3, 40, 4)],
		[Vector3(6.10, 5.25, 1.8), 0.85, 3.20, Vector3(2, 75, -4)],
		[Vector3(4.15, 5.45, 1.6), 0.40, 1.85, Vector3(3, 10, -8)],
		[Vector3(4.85, 5.55, 2.7), 0.62, 2.15, Vector3(-5, 28, 3)],
		# Subtle dark top-left corner framing stalactite
		[Vector3(-6.20, 5.40, 1.5), 0.75, 2.40, Vector3(4, 20, 6)],
		[Vector3(-7.05, 5.20, 2.1), 0.88, 2.85, Vector3(-2, 55, 4)],
	]
	for cr in top_right_crags:
		_spawn_stalactite(stage_root, cr[0], cr[1], cr[2], cr[3], stalactite_dark_mat)

	# 6. Dark Blurred Rocky Foreground Sill (z = +4.4 .. +6.6 -> falls cleanly into near-DoF bokeh vignette!)
	var fg_rock_mat := _make_stage_stone_mat(
		Color(0.14, 0.18, 0.19),
		Vector3(2.2, 2.2, 1.0),
		"res://assets/textures/hd2d/px_roof_slate.png",
		true
	)
	fg_rock_mat.roughness = 0.68
	fg_rock_mat.metallic_specular = 0.34

	# Continuous low jagged rocky rim across bottom of viewport
	for i in range(17):
		var rx := -9.6 + float(i) * 1.20 + rng.randf_range(-0.18, 0.18)
		var rz := 5.15 + rng.randf_range(-0.35, 0.65)
		var rh := rng.randf_range(0.55, 1.12)
		var rw := rng.randf_range(1.15, 1.85)
		var rd := rng.randf_range(0.95, 1.55)
		_spawn_rock_block(
			stage_root,
			Vector3(rx, rh * 0.35 - 0.18, rz),
			Vector3(rw, rh, rd),
			Vector3(rng.randf_range(-10, 10), rng.randf_range(-24, 24), rng.randf_range(-8, 8)),
			fg_rock_mat,
			false
		)

	# Prominent dark glossy foreground boulder cluster at bottom-right (mirrors Reference 2's iconic bottom-right stones!)
	var fg_boulders: Array = [
		[Vector3(3.45, 0.34, 4.35), Vector3(0.92, 0.82, 0.86)],
		[Vector3(4.15, 0.24, 4.55), Vector3(0.76, 0.62, 0.72)],
		[Vector3(2.75, 0.16, 4.70), Vector3(0.72, 0.48, 0.68)],
		[Vector3(4.95, 0.38, 4.95), Vector3(1.10, 0.92, 0.96)],
		[Vector3(5.85, 0.52, 4.75), Vector3(1.35, 1.24, 1.10)],
		[Vector3(-5.80, 0.30, 4.85), Vector3(1.25, 0.78, 1.05)],
	]
	for bd in fg_boulders:
		var smi := MeshInstance3D.new()
		var spm := SphereMesh.new()
		spm.radius = 0.55
		spm.height = 1.0
		spm.radial_segments = 8
		spm.rings = 5
		smi.mesh = spm
		smi.position = bd[0]
		smi.scale = bd[1]
		smi.rotation_degrees = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-10, 10))
		smi.material_override = fg_rock_mat
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage_root.add_child(smi)

	# 7. Dual Glowing Warm Flank Torch Braziers (left edge & right-rear behind party, matching Reference 2!)
	_flank_braziers.clear()
	_spawn_flank_brazier(stage_root, Vector3(-6.8, 0.0, -2.0), 3.4, 7.6, not is_mob)
	_spawn_flank_brazier(stage_root, Vector3(3.2, 0.0, -3.5), 3.8, 7.2, not is_mob)

	# 8. Drifting Low-Lying Translucent Ground Mist Along Base of Back Wall
	_mist_mats.clear()
	var mist_shader := Shader.new()
	mist_shader.code = MIST_SHADER_CODE
	var mist_layers: Array = [
		[Vector3(-0.5, 1.15, -3.55), Vector2(18.5, 3.0), 0.042, Color(0.62, 0.74, 0.84, 0.24)],
	] if is_mob else [
		[Vector3(-0.5, 1.15, -3.55), Vector2(18.5, 3.0), 0.042, Color(0.62, 0.74, 0.84, 0.24)],
		[Vector3(0.4, 1.45, -4.45), Vector2(20.5, 3.6), -0.032, Color(0.54, 0.68, 0.80, 0.22)],
		[Vector3(-1.2, 0.95, -2.75), Vector2(15.0, 2.2), 0.055, Color(0.66, 0.76, 0.85, 0.16)],
	]
	for ml in mist_layers:
		var m_mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = ml[1]
		m_mi.mesh = qm
		m_mi.position = ml[0]
		m_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m_mat := ShaderMaterial.new()
		m_mat.shader = mist_shader
		m_mat.set_shader_parameter("mist_color", ml[3])
		m_mat.set_shader_parameter("drift_speed", ml[2])
		m_mat.set_shader_parameter("density_scale", 1.0)
		m_mi.material_override = m_mat
		stage_root.add_child(m_mi)
		_mist_mats.append(m_mat)

	# 9. Single Subtle Diagonal Volumetric Spotlight Shaft into Center Arena
	var beam_col := Color(0.96, 0.88, 0.72, 0.09) if is_boss_fight else Color(0.52, 0.86, 0.82, 0.10)
	_boss_beam = HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(-1.1, 4.4, -1.1),
		beam_col,
		0.48,
		3.6,
		8.8,
		Vector3(10.0, 0.0, -16.0)
	)
	stage_root.add_child(_boss_beam)

	# 10. Boss Concentrated Aura Light (tight range so dark cavern vignette stays strong!)
	if not is_mob:
		var initial_aura := VERMILION_AURA_COLOR if is_boss_fight else GHOST_EMERALD_COLOR
		_boss_aura_light = HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(-3.6, 2.4, -0.35),
			initial_aura,
			2.4,
			6.8,
			false
		)
		_boss_aura_light.omni_attenuation = 1.75
		stage_root.add_child(_boss_aura_light)


func _build_boss_shadow_and_wisps() -> void:
	# Long diagonal grounded shadow projection stretching across bright center stone floor
	if _boss_shadow_decal == null or not is_instance_valid(_boss_shadow_decal):
		_boss_shadow_decal = MeshInstance3D.new()
		_boss_shadow_decal.name = "BossDiagonalFloorShadow"
		var pm := PlaneMesh.new()
		pm.size = Vector2(5.6, 2.1)
		_boss_shadow_decal.mesh = pm
		_boss_shadow_decal.position = Vector3(2.2, 0.022, -0.55)
		_boss_shadow_decal.rotation_degrees = Vector3(0.0, 14.0, 0.0)
		_boss_shadow_decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
void fragment() {
	vec2 p = (UV - vec2(0.45, 0.5)) * vec2(2.0, 2.4);
	// Tapered dramatic silhouette shadow cast diagonally across center stone floor
	float body = exp(-dot(p * vec2(1.05, 1.45), p * vec2(1.05, 1.45)) * 1.45);
	float wing1 = exp(-dot((p - vec2(-0.18, -0.32)) * vec2(1.8, 3.0), (p - vec2(-0.18, -0.32)) * vec2(1.8, 3.0)) * 2.2);
	float wing2 = exp(-dot((p - vec2(0.32, 0.22)) * vec2(1.4, 3.2), (p - vec2(0.32, 0.22)) * vec2(1.4, 3.2)) * 2.0);
	float mask = clamp(body * 0.72 + wing1 * 0.42 + wing2 * 0.36, 0.0, 1.0);
	ALBEDO = vec3(0.02, 0.03, 0.06);
	ALPHA = smoothstep(0.14, 0.78, mask) * 0.54;
}
"""
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_boss_shadow_decal.material_override = sm
		boss_node.add_child(_boss_shadow_decal)

	# Crackling pixel-energy wisp ring orbiting the towering Boss silhouette
	if _boss_wisp_root != null and is_instance_valid(_boss_wisp_root):
		_boss_wisp_root.queue_free()
	_boss_wisps.clear()
	_boss_wisp_root = Node3D.new()
	_boss_wisp_root.name = "BossCracklingEnergyWisps"
	boss_node.add_child(_boss_wisp_root)

	var wisp_shader := Shader.new()
	wisp_shader.code = WISP_SHADER_CODE
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	var count := 6 if GameState.is_mobile_web else 18
	for i in range(count):
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var w := rng.randf_range(0.28, 0.52)
		var h := rng.randf_range(0.95, 1.85)
		qm.size = Vector2(w, h)
		mi.mesh = qm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var mat := ShaderMaterial.new()
		mat.shader = wisp_shader
		var is_primary := (i % 3 != 0)
		mat.set_shader_parameter("core_color", SPECTRAL_MAGENTA_COLOR if is_primary else GHOST_EMERALD_COLOR)
		mat.set_shader_parameter("rim_color", GHOST_EMERALD_COLOR if is_primary else SPECTRAL_MAGENTA_COLOR)
		mat.set_shader_parameter("phase_seed", float(i) / float(count))
		mat.set_shader_parameter("intensity", 1.15 if boss_phase2 else 0.45)
		mi.material_override = mat

		var ang := (float(i) / float(count)) * TAU + rng.randf_range(-0.18, 0.18)
		var rad := rng.randf_range(0.95, 1.95)
		var y_base := rng.randf_range(0.75, 3.85)
		var tilt_z := rng.randf_range(-42.0, 42.0)
		mi.position = Vector3(cos(ang) * rad, y_base, sin(ang) * 0.48 + 0.18)
		mi.rotation_degrees = Vector3(0.0, rng.randf_range(-16.0, 16.0), tilt_z)
		_boss_wisp_root.add_child(mi)

		_boss_wisps.append({
			"node": mi,
			"mat": mat,
			"base_pos": mi.position,
			"ang": ang,
			"rad": rad,
			"speed": rng.randf_range(0.55, 1.25) * (1.0 if i % 2 == 0 else -1.0),
			"phase": rng.randf_range(0.0, TAU),
		})


func _update_boss_wisp_palette() -> void:
	var scale_h := 1.0 if boss_phase2 else 0.68
	var inten := 1.25 if boss_phase2 else 0.42
	for w in _boss_wisps:
		var mat := w["mat"] as ShaderMaterial
		var nd := w["node"] as Node3D
		if mat != null:
			mat.set_shader_parameter("intensity", inten)
			if boss_phase2:
				mat.set_shader_parameter("core_color", SPECTRAL_MAGENTA_COLOR)
				mat.set_shader_parameter("rim_color", GHOST_EMERALD_COLOR)
			else:
				mat.set_shader_parameter("core_color", Color(1.0, 0.56, 0.46, 0.78))
				mat.set_shader_parameter("rim_color", Color(1.0, 0.80, 0.42, 0.70))
		if nd != null:
			nd.scale = Vector3(scale_h, scale_h, 1.0)
	if _boss_shadow_decal != null and is_instance_valid(_boss_shadow_decal):
		var sh_scale := 1.18 if boss_phase2 else 0.85
		_boss_shadow_decal.scale = Vector3(sh_scale, 1.0, sh_scale)


func _build_combatants() -> void:
	boss_node.position = Vector3(-3.6, 0.0, -0.35)
	add_child(boss_node)

	var enemy_frames := str(enemy_data.get("frames_path", PAINTED_BEAUTY_FRAMES))
	var enemy_px := 0.0155 if is_boss_fight else 0.0145
	var enemy_world_h := BOSS_P1_WORLD_HEIGHT if enemy_id == "painted_beauty" else (BOSS_P2_WORLD_HEIGHT if is_boss_fight else 2.65)
	var cast_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if GameState.is_mobile_web else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if ResourceLoader.exists(enemy_frames):
		boss_actor = HD2DAnimatedActor.create_from_frames(enemy_frames, enemy_px, enemy_world_h)
		boss_actor.cast_shadow = cast_mode
		if boss_actor.is_8way_capable:
			boss_actor.set_facing_dir8("e", "idle", true)
		boss_node.add_child(boss_actor)
	else:
		var sp_path := str(enemy_data.get("sprite_path", PAINTED_BEAUTY_SPRITE))
		var sp := HD2DSceneHelpers.make_pixel_sprite3d(sp_path, enemy_px)
		sp.cast_shadow = cast_mode
		boss_sprite = sp
		boss_node.add_child(sp)

	_build_boss_shadow_and_wisps()
	_update_boss_wisp_palette()

	var slots := _get_battle_slots(GameState.party.size())
	party_nodes.clear()
	party_actors.clear()
	party_base_pos.clear()
	for i in range(GameState.party.size()):
		var n := Node3D.new()
		n.position = slots[i % slots.size()]
		add_child(n)
		var frames_path := str(GameState.party[i].get("frames", ""))
		var actor := HD2DAnimatedActor.create_from_frames(frames_path, 0.0115, HERO_WORLD_HEIGHT)
		actor.cast_shadow = cast_mode
		actor.set_facing_dir8("w", "idle", true)
		n.add_child(actor)
		party_nodes.append(n)
		party_actors.append(actor)
		party_base_pos.append(n.position)

	active_aura_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.85, 1.85)
	active_aura_mesh.mesh = pm
	active_aura_mat = ShaderMaterial.new()
	active_aura_mat.shader = ResourceLoader.load(BOOST_AURA_SHADER) as Shader
	active_aura_mesh.material_override = active_aura_mat
	add_child(active_aura_mesh)


func _build_camera() -> void:
	cam_rig = HD2DCameraRig.new()
	cam_rig.position = Vector3(-0.65, 1.85, 0.0) if GameState.is_portrait_viewport else Vector3(-0.15, 1.85, 0.0)
	cam_rig.pitch_degrees = -20.2
	cam_rig.default_fov = 22.5
	cam_rig.portrait_fov_bonus = 16.5
	cam_rig.distance = 28.5 if GameState.is_portrait_viewport else 20.5
	cam_rig.focus_height = 1.85
	cam_rig.focus_margin = 2.6
	cam_rig.blur_amount = 0.135
	cam_rig.near_transition = 3.8
	cam_rig.far_transition = 7.5
	add_child(cam_rig)


func _make_sleek_cmd_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.045, 0.08, 0.80)
	sb.border_color = Color(0.84, 0.74, 0.48, 0.76)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	sb.shadow_size = 3
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _load_portrait_cached(portrait_id: String) -> Texture2D:
	if _portrait_cache.has(portrait_id):
		return _portrait_cache[portrait_id] as Texture2D
	var path := StoryDirector.get_portrait_path(portrait_id)
	if path.is_empty():
		return null
	var tex := ResourceLoader.load(path) as Texture2D
	if tex != null:
		_portrait_cache[portrait_id] = tex
	return tex


func _get_weakness_pill_spec(wtype: String) -> Dictionary:
	var low := wtype.to_lower()
	match low:
		"sword":
			return {"zh": "剑", "en": "SW", "bg": Color(0.18, 0.14, 0.08, 0.92), "fg": Color(0.98, 0.88, 0.56)}
		"light":
			return {"zh": "光", "en": "LT", "bg": Color(0.24, 0.20, 0.07, 0.92), "fg": Color(1.0, 0.95, 0.58)}
		"fire":
			return {"zh": "火", "en": "FR", "bg": Color(0.28, 0.09, 0.07, 0.92), "fg": Color(1.0, 0.62, 0.40)}
		"frost":
			return {"zh": "冰", "en": "IC", "bg": Color(0.07, 0.19, 0.25, 0.92), "fg": Color(0.62, 0.95, 1.0)}
		"spear":
			return {"zh": "枪", "en": "SP", "bg": Color(0.22, 0.15, 0.09, 0.92), "fg": Color(0.96, 0.80, 0.52)}
		"staff":
			return {"zh": "杖", "en": "ST", "bg": Color(0.18, 0.11, 0.24, 0.92), "fg": Color(0.90, 0.78, 1.0)}
		_:
			return {"zh": low.left(1).to_upper(), "en": low.left(2).to_upper(), "bg": Color(0.12, 0.14, 0.20, 0.92), "fg": Color(0.92, 0.94, 0.96)}


func _make_weakness_tile(wtype: String, revealed: bool) -> PanelContainer:
	## Crisp tiny Octopath square weakness tile ([剑][火][?][?]) — zero clunky padding!
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.custom_minimum_size = Vector2(24, 24)
	var sb := StyleBoxFlat.new()
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)

	if revealed:
		var spec := _get_weakness_pill_spec(wtype)
		sb.bg_color = spec["bg"]
		sb.border_color = (spec["fg"] as Color).lerp(Color(0.86, 0.82, 0.72), 0.30)
		lbl.text = GameState.t(str(spec["zh"]), str(spec["en"]))
		lbl.add_theme_color_override("font_color", spec["fg"])
	else:
		sb.bg_color = Color(0.05, 0.07, 0.10, 0.88)
		sb.border_color = Color(0.66, 0.70, 0.76, 0.78)
		lbl.text = "?"
		lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92))

	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(1)
	pc.add_theme_stylebox_override("panel", sb)
	pc.add_child(lbl)
	return pc


func _style_cmd_btn(btn: Button, selected: bool, min_h: float = 44.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.16, 0.09, 0.88) if selected else Color(0.08, 0.10, 0.16, 0.72)
	sb.border_color = Color(0.96, 0.82, 0.42, 0.92) if selected else Color(0.64, 0.68, 0.74, 0.34)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	btn.custom_minimum_size.y = min_h
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76) if selected else Color(0.90, 0.92, 0.96))
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _build_battle_hud() -> void:
	add_child(_hud)
	var root_ui := Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root_ui)

	# 1. Top-Left -> Top-Center Frameless Octopath Diamond Turn Order Strip (ZERO heavy box!)
	_turn_bar = OctopathTurnBar.new()
	_turn_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_turn_bar.offset_left = 18
	_turn_bar.offset_top = 12
	_turn_bar.offset_right = 778
	_turn_bar.offset_bottom = 92
	root_ui.add_child(_turn_bar)

	# 2. Top-Right Frameless Party Status Stack (ZERO heavy box!)
	_party_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_party_stack.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_party_stack.offset_left = -286
	_party_stack.offset_right = -16
	_party_stack.offset_top = 14
	_party_stack.add_theme_constant_override("separation", 6)
	root_ui.add_child(_party_stack)

	# 3. Floating World-Space Boss Shield & Weakness Crest directly under Boss's feet (NO black box!)
	_boss_world_badge = HBoxContainer.new()
	_boss_world_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_world_badge.add_theme_constant_override("separation", 7)
	_boss_world_badge.alignment = BoxContainer.ALIGNMENT_CENTER

	_boss_shield_crest = OctopathShieldCrest.new()
	_boss_world_badge.add_child(_boss_shield_crest)

	var weak_col := VBoxContainer.new()
	weak_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weak_col.add_theme_constant_override("separation", 2)
	_boss_world_badge.add_child(weak_col)

	_boss_weak_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_weak_header.text = "WEAK"
	_boss_weak_header.add_theme_font_size_override("font_size", 11)
	_boss_weak_header.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 0.96))
	_boss_weak_header.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
	_boss_weak_header.add_theme_constant_override("outline_size", 3)
	weak_col.add_child(_boss_weak_header)

	_boss_weak_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_weak_row.add_theme_constant_override("separation", 3)
	weak_col.add_child(_boss_weak_row)

	root_ui.add_child(_boss_world_badge)

	# 4. Subtle Frameless Bottom-Left Boss Whisper Tag (zero boxy chrome!)
	_boss_whisper_panel = PanelContainer.new()
	_boss_whisper_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_whisper_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_boss_whisper_panel.offset_left = 20
	_boss_whisper_panel.offset_top = -68
	_boss_whisper_panel.offset_bottom = -18
	var wh_sb := StyleBoxFlat.new()
	wh_sb.bg_color = Color(0.02, 0.035, 0.06, 0.48)
	wh_sb.border_color = Color(0.86, 0.72, 0.40, 0.80)
	wh_sb.border_width_left = 2
	wh_sb.border_width_top = 0
	wh_sb.border_width_right = 0
	wh_sb.border_width_bottom = 0
	wh_sb.content_margin_left = 10
	wh_sb.content_margin_right = 14
	wh_sb.content_margin_top = 5
	wh_sb.content_margin_bottom = 6
	_boss_whisper_panel.add_theme_stylebox_override("panel", wh_sb)

	var wh_col := VBoxContainer.new()
	wh_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh_col.add_theme_constant_override("separation", 4)
	_boss_whisper_panel.add_child(wh_col)

	_boss_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_lbl.add_theme_font_size_override("font_size", 15)
	_boss_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.74))
	_boss_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_boss_lbl.add_theme_constant_override("outline_size", 3)
	wh_col.add_child(_boss_lbl)

	var hp_track := Control.new()
	hp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.custom_minimum_size = Vector2(210, 4)
	wh_col.add_child(hp_track)

	var hp_bg := ColorRect.new()
	hp_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_bg.color = Color(0.08, 0.10, 0.14, 0.75)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(hp_bg)

	_boss_hp_fill.anchor_left = 0.0
	_boss_hp_fill.anchor_top = 0.0
	_boss_hp_fill.anchor_bottom = 1.0
	_boss_hp_fill.anchor_right = 1.0
	_boss_hp_fill.color = Color(0.90, 0.28, 0.30, 0.95)
	_boss_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_boss_hp_fill)

	root_ui.add_child(_boss_whisper_panel)

	# 5. Sleek Bottom-Right Command Menu (translucent dark-slate + crisp gold hairline + >=44px touch targets)
	_cmd_panel = _make_sleek_cmd_panel()
	_cmd_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_cmd_panel.offset_left = -468
	_cmd_panel.offset_right = -20
	_cmd_panel.offset_top = -316
	_cmd_panel.offset_bottom = -18
	var c_col := VBoxContainer.new()
	c_col.add_theme_constant_override("separation", 6)
	_cmd_panel.add_child(c_col)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	_cmd_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cmd_header_lbl.add_theme_font_size_override("font_size", 18)
	_cmd_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	top_row.add_child(_cmd_header_lbl)

	_btn_bm = Button.new()
	_btn_bm.text = "BP- [Q]"
	_style_cmd_btn(_btn_bm, false, 44.0)
	_btn_bm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_bm.pressed.connect(func(): _adjust_boost(-1))
	top_row.add_child(_btn_bm)

	_btn_bp = Button.new()
	_btn_bp.text = "BP+ [E]"
	_style_cmd_btn(_btn_bp, true, 44.0)
	_btn_bp.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_bp.pressed.connect(func(): _adjust_boost(1))
	top_row.add_child(_btn_bp)
	c_col.add_child(top_row)

	_cmd_vbox.add_theme_constant_override("separation", 5)
	c_col.add_child(_cmd_vbox)

	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 8)
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86))
	hint_row.add_child(_hint_lbl)

	_style_cmd_btn(_retreat_btn, false, 44.0)
	_retreat_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_retreat_btn.pressed.connect(func():
		battle_finished.emit(battle_over, enemy_id)
		return_to_market.emit()
	)
	hint_row.add_child(_retreat_btn)
	c_col.add_child(hint_row)
	root_ui.add_child(_cmd_panel)

	# 6. Action / Break / Phase-2 Banner cleanly positioned below turn order strip
	_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_lbl.offset_left = 18
	_banner_lbl.offset_right = -18
	_banner_lbl.offset_top = 92
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_lbl.add_theme_font_size_override("font_size", 36)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09))
	_banner_lbl.add_theme_constant_override("outline_size", 7)
	root_ui.add_child(_banner_lbl)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_battle_hud):
		vp.size_changed.connect(_update_responsive_battle_hud)
	_update_responsive_battle_hud()


func _is_narrow_portrait() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var vp_sz := vp.get_visible_rect().size
	return vp_sz.x < 960.0


func _update_responsive_battle_hud() -> void:
	var vp := get_viewport()
	if vp == null or _turn_bar == null or _cmd_panel == null or _boss_whisper_panel == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var is_narrow := vp_w < 960.0
	var btn_h := 52.0 if is_narrow else 44.0

	if is_narrow:
		# Portrait Mobile Layout: side-by-side compact Turn Bar & Party Stack + bottom-centered Touch Command Menu
		_turn_bar.scale = Vector2(0.76, 0.76)
		_turn_bar.offset_left = 10.0
		_turn_bar.offset_top = 12.0

		_party_stack.offset_left = -242.0
		_party_stack.offset_right = -12.0
		_party_stack.offset_top = 12.0
		_party_stack.add_theme_constant_override("separation", 4)
		for row in _party_rows:
			row.custom_minimum_size = Vector2(230.0, 56.0)
			row.queue_redraw()

		var cw := minf(vp_w - 28.0, 460.0)
		_cmd_panel.anchor_left = 0.5
		_cmd_panel.anchor_right = 0.5
		_cmd_panel.anchor_top = 1.0
		_cmd_panel.anchor_bottom = 1.0
		_cmd_panel.offset_left = -cw * 0.5
		_cmd_panel.offset_right = cw * 0.5
		_cmd_panel.offset_bottom = -42.0
		_cmd_panel.offset_top = -426.0

		_boss_whisper_panel.anchor_left = 0.0
		_boss_whisper_panel.anchor_right = 0.0
		_boss_whisper_panel.anchor_top = 1.0
		_boss_whisper_panel.anchor_bottom = 1.0
		_boss_whisper_panel.offset_left = 14.0
		_boss_whisper_panel.offset_right = minf(vp_w - 14.0, 380.0)
		_boss_whisper_panel.offset_top = -486.0
		_boss_whisper_panel.offset_bottom = -434.0

		_banner_lbl.offset_top = 110.0
		_banner_lbl.add_theme_font_size_override("font_size", 26)
	else:
		# Desktop 1920x1080 & Mobile Landscape — exact framing
		_turn_bar.scale = Vector2.ONE
		_turn_bar.offset_left = 18.0
		_turn_bar.offset_top = 12.0

		_party_stack.offset_left = -286.0
		_party_stack.offset_right = -16.0
		_party_stack.offset_top = 14.0
		_party_stack.add_theme_constant_override("separation", 6)
		for row in _party_rows:
			row.custom_minimum_size = Vector2(268.0, 60.0)
			row.queue_redraw()

		_cmd_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_cmd_panel.offset_left = -468.0
		_cmd_panel.offset_right = -20.0
		_cmd_panel.offset_top = -316.0
		_cmd_panel.offset_bottom = -18.0

		_boss_whisper_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_boss_whisper_panel.offset_left = 20.0
		_boss_whisper_panel.offset_right = 280.0
		_boss_whisper_panel.offset_top = -68.0
		_boss_whisper_panel.offset_bottom = -18.0

		_banner_lbl.offset_top = 92.0
		_banner_lbl.add_theme_font_size_override("font_size", 36)

	if _btn_bm != null:
		_btn_bm.custom_minimum_size.y = btn_h
	if _btn_bp != null:
		_btn_bp.custom_minimum_size.y = btn_h
	_retreat_btn.custom_minimum_size.y = btn_h
	for cb in _cmd_buttons:
		if is_instance_valid(cb):
			cb.custom_minimum_size.y = btn_h


func _adjust_boost(delta_bp: int) -> void:
	if turn_busy or battle_over or GameState.party.is_empty():
		return
	var hero := GameState.party[active_hero_idx]
	var max_b := mini(3, int(hero["bp"]))
	var next_b := clampi(boost_level + delta_bp, 0, max_b)
	if next_b != boost_level:
		boost_level = next_b
		active_aura_mat.set_shader_parameter("boost_level", float(boost_level))
		if delta_bp > 0:
			AudioSynth.play_boost_chime(boost_level)
		else:
			AudioSynth.play_ui_tick()
		_refresh_hud()


func _get_active_commands() -> Array[Dictionary]:
	if GameState.party.is_empty():
		return []
	var hero := GameState.party[active_hero_idx]
	var cmds: Array[Dictionary] = []
	for sk in hero["skills"]:
		cmds.append({"kind": "skill", "data": sk})
	for item_id in ["anshen_soup", "qingxin_tea"]:
		var qty := int(GameState.inventory.get(item_id, 0))
		if qty > 0:
			var it := RPGData.get_shop_item(item_id)
			if not it.is_empty():
				cmds.append({"kind": "item", "item_id": item_id, "qty": qty, "data": it})
	return cmds


func _begin_hero_turn(idx: int) -> void:
	if GameState.party.is_empty() or party_nodes.is_empty():
		return
	active_hero_idx = clampi(idx, 0, maxi(0, GameState.party.size() - 1))
	selected_cmd_idx = 0
	boost_level = 0
	turn_busy = false
	var hero := GameState.party[active_hero_idx]
	hero["bp"] = mini(5, int(hero["bp"]) + 1)

	for i in range(party_nodes.size()):
		var dest := party_base_pos[i] + (Vector3(-0.65, 0.0, 0.06) if i == active_hero_idx else Vector3.ZERO)
		party_nodes[i].position = dest
		if party_actors[i].is_8way_capable:
			party_actors[i].set_facing_dir8("w", "idle")
		else:
			party_actors[i].play_state("idle")
	active_aura_mesh.position = party_nodes[active_hero_idx].position + Vector3(0.0, 0.03, 0.0)
	active_aura_mat.set_shader_parameter("boost_level", 0.0)
	cam_rig.rack_focus_to(Vector3(0.1, 1.85, 0.0), 0.35, -2.5)
	_refresh_hud()


func _get_current_enemy_display_name() -> String:
	if is_boss_fight and boss_phase2:
		return GameState.t("青面獠牙夜叉", "Azure-Fanged Yaksha")
	return GameState.t(
		str(enemy_data.get("name_zh", "胭脂画皮")),
		str(enemy_data.get("name_en", "Crimson Painted Beauty"))
	)


func _get_current_boss_hud_title() -> String:
	if is_boss_fight and boss_phase2:
		var base_p2 := GameState.t(
			"青面獠牙夜叉 · 画皮真身",
			"Azure-Fanged Yaksha · True Form"
		)
		return (base_p2 + "  ★ BREAK!") if boss_broken else base_p2
	var ename := _get_current_enemy_display_name()
	var etitle := GameState.t(
		str(enemy_data.get("title_zh", ename)),
		str(enemy_data.get("title_en", ename))
	)
	if is_boss_fight and GameState.story_act == "act4_chen_seeks_daoist_exorcism":
		etitle = GameState.t("南院老妪 · 胭脂画皮", "South Courtyard · Painted Beauty")
	return (etitle + "  ★ BREAK!") if boss_broken else etitle


func _refresh_hud() -> void:
	if GameState.party.is_empty():
		return

	# 1. Frameless Top-Left -> Top-Center Diamond Turn Order Strip
	var boss_pid := "azure_yaksha" if (is_boss_fight and boss_phase2) else ("painted_beauty" if is_boss_fight else enemy_id)
	if StoryDirector.get_portrait_path(boss_pid).is_empty():
		boss_pid = "azure_yaksha"
	var boss_tex := _load_portrait_cached(boss_pid)

	var active_m := GameState.party[active_hero_idx]
	var active_slot := {
		"tex": _load_portrait_cached(str(active_m.get("id", "wang_sheng"))),
		"is_boss": false,
	}

	var curr_q: Array[Dictionary] = []
	for i in range(active_hero_idx + 1, GameState.party.size()):
		curr_q.append({
			"tex": _load_portrait_cached(str(GameState.party[i].get("id", "wang_sheng"))),
			"is_boss": false,
		})
	curr_q.append({"tex": boss_tex, "is_boss": true})
	if is_boss_fight and boss_phase2:
		curr_q.append({"tex": boss_tex, "is_boss": true})

	var next_q: Array[Dictionary] = []
	for i in range(GameState.party.size()):
		next_q.append({
			"tex": _load_portrait_cached(str(GameState.party[i].get("id", "wang_sheng"))),
			"is_boss": false,
		})
	next_q.append({"tex": boss_tex, "is_boss": true})

	if _turn_bar != null:
		_turn_bar.update_queue(active_slot, curr_q, next_q, boss_phase2)

	# 2. Frameless Top-Right Party Status Stack (BP pips + emerald HP + sapphire SP)
	var is_narrow := _is_narrow_portrait()
	var row_sz := Vector2(230.0, 56.0) if is_narrow else Vector2(268.0, 60.0)
	while _party_rows.size() < GameState.party.size():
		var row := OctopathPartyStatusRow.new()
		row.custom_minimum_size = row_sz
		_party_stack.add_child(row)
		_party_rows.append(row)
	while _party_rows.size() > GameState.party.size():
		var extra := _party_rows.pop_back() as OctopathPartyStatusRow
		if is_instance_valid(extra):
			extra.queue_free()

	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		_party_rows[i].update_data(
			GameState.t(m["name_zh"], m["name_en"]),
			int(m["hp"]),
			int(m["max_hp"]),
			int(m["sp"]),
			int(m.get("max_sp", maxi(1, int(m["sp"])))),
			int(m["bp"]),
			i == active_hero_idx
		)

	# 3. World-Space Floating Boss Shield & Weakness Crest beneath Boss's feet
	if _boss_shield_crest != null:
		_boss_shield_crest.update_shield(boss_shield, boss_broken)
	if boss_broken:
		_boss_weak_header.text = "BREAK!"
		_boss_weak_header.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	else:
		_boss_weak_header.text = "WEAK"
		_boss_weak_header.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))

	for ch in _boss_weak_row.get_children():
		ch.queue_free()
	for w in boss_weaknesses:
		var ws := str(w)
		_boss_weak_row.add_child(_make_weakness_tile(ws, revealed_weaknesses.has(ws)))

	# 4. Subtle Bottom-Left Boss Whisper Tag
	var hp_ratio := clampf(float(boss_hp) / float(maxi(1, boss_max_hp)), 0.0, 1.0)
	_boss_hp_fill.anchor_right = hp_ratio
	_boss_hp_fill.color = Color(0.32, 0.94, 0.72, 0.95) if boss_phase2 else Color(0.92, 0.30, 0.32, 0.95)
	_boss_lbl.text = "%s  ·  HP %d / %d" % [_get_current_boss_hud_title(), boss_hp, boss_max_hp]
	_boss_lbl.add_theme_color_override(
		"font_color",
		Color(0.62, 0.98, 0.84) if boss_phase2 else Color(0.98, 0.90, 0.72)
	)
	if _boss_whisper_panel != null:
		var wh_sb := _boss_whisper_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if wh_sb != null:
			wh_sb.border_color = Color(0.34, 0.96, 0.74, 0.85) if boss_phase2 else Color(0.88, 0.74, 0.42, 0.82)

	# 5. Sleek Bottom-Right Command Menu
	if GameState.is_mobile_web or is_narrow:
		_hint_lbl.text = GameState.t("点击技能释放 · BP+/- 增幅", "Tap skill · BP+/- Boost")
	else:
		_hint_lbl.text = GameState.t("[W/S] 选指令 · [Enter]/点击", "[W/S] Select · [Enter]/Click")
	if not is_boss_fight and GameState.party.size() == 1:
		_retreat_btn.text = GameState.t("脱身 [F1]", "Flee [F1]")
	else:
		_retreat_btn.text = GameState.t("撤退 [F1]", "Retreat [F1]")

	var hero := GameState.party[active_hero_idx]
	var cmds := _get_active_commands()
	selected_cmd_idx = clampi(selected_cmd_idx, 0, maxi(0, cmds.size() - 1))
	_cmd_header_lbl.text = "%s · BOOST LV.%d" % [GameState.t(hero["name_zh"], hero["name_en"]), boost_level]

	for ch in _cmd_vbox.get_children():
		ch.queue_free()
	_cmd_buttons.clear()
	for c_idx in range(cmds.size()):
		var entry := cmds[c_idx]
		var btn := Button.new()
		var mark := "◆ " if c_idx == selected_cmd_idx else "   "
		if entry["kind"] == "skill":
			var sk: Dictionary = entry["data"]
			btn.text = "%s%s (SP %d · %s)" % [
				mark,
				GameState.t(sk["name_zh"], sk["name_en"]),
				sk["sp"],
				str(sk["type"]).to_upper()
			]
		else:
			var it: Dictionary = entry["data"]
			btn.text = "%s[%s] %s ×%d" % [
				mark,
				GameState.t("药剂", "ITEM"),
				GameState.t(it["name_zh"], it["name_en"]),
				int(entry["qty"])
			]
		var cmd_btn_h := 52.0 if is_narrow else 44.0
		_style_cmd_btn(btn, c_idx == selected_cmd_idx, cmd_btn_h)
		var captured_idx := c_idx
		btn.pressed.connect(func():
			selected_cmd_idx = captured_idx
			_execute_selected_command()
		)
		_cmd_vbox.add_child(btn)
		_cmd_buttons.append(btn)


func _spawn_36_crystal_shards(origin: Vector3, yaksha_spectral_palette: bool = false) -> void:
	_vfx.spawn_break_impact(origin, yaksha_spectral_palette or boss_phase2)


func _trigger_yaksha_phase2_transformation(emit_bark: bool = true, spawn_burst: bool = true) -> void:
	if boss_phase2:
		return
	boss_phase2 = true
	boss_max_shield = phase2_max_shield
	if not boss_broken:
		boss_shield = boss_max_shield

	# 1. LIVE in-battle sprite swap: Painted Beauty (2.95m) -> towering Azure-Fanged Yaksha (4.45m)!
	if boss_actor != null and is_instance_valid(boss_actor):
		boss_actor.queue_free()
		boss_actor = null
	if boss_sprite != null and is_instance_valid(boss_sprite):
		boss_sprite.queue_free()
		boss_sprite = null

	var p2_cast_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if GameState.is_mobile_web else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if ResourceLoader.exists(AZURE_YAKSHA_FRAMES):
		boss_actor = HD2DAnimatedActor.create_from_frames(AZURE_YAKSHA_FRAMES, 0.022, BOSS_P2_WORLD_HEIGHT)
		boss_actor.cast_shadow = p2_cast_mode
		boss_actor._base_modulate = Color(0.95, 1.0, 0.98, 1.0)
		boss_actor.modulate = boss_actor._base_modulate
		if boss_actor.is_8way_capable:
			boss_actor.set_facing_dir8("e", "idle", true)
		boss_node.add_child(boss_actor)
		boss_actor.play_oneshot_then_idle("cast")
		boss_actor.flash_hit(Color(0.65, 2.4, 2.0, 1.0), 0.24)
	else:
		boss_sprite = HD2DSceneHelpers.make_pixel_sprite3d(AZURE_YAKSHA_SPRITE, 0.022)
		boss_sprite.cast_shadow = p2_cast_mode
		boss_node.add_child(boss_sprite)

	# 2. Shift Boss aura, volumetric beam & mist accents toward spectral jade/magenta while preserving dark cavern vignette!
	if _boss_aura_light != null and is_instance_valid(_boss_aura_light):
		_boss_aura_light.light_color = GHOST_EMERALD_COLOR.lerp(SPECTRAL_MAGENTA_COLOR, 0.35)
		_boss_aura_light.light_energy = 3.2
		_boss_aura_light.omni_range = 7.8
	if _boss_beam != null and is_instance_valid(_boss_beam):
		var b_mat := _boss_beam.material_override as ShaderMaterial
		if b_mat != null:
			b_mat.set_shader_parameter("beam_color", Color(0.42, 0.88, 0.82, 0.11))
	for m_mat in _mist_mats:
		if is_instance_valid(m_mat):
			m_mat.set_shader_parameter("mist_color", Color(0.46, 0.72, 0.78, 0.25))
	if _world_env != null and _world_env.environment != null:
		# Keep outer cavern dark & atmospheric so focal_vignette_ratio remains >= 2.2!
		_world_env.environment.fog_light_color = Color(0.04, 0.09, 0.12)
		_world_env.environment.ambient_light_color = Color(0.07, 0.12, 0.15)
		_world_env.environment.ambient_light_energy = 0.62 if GameState.is_mobile_web else 0.22

	_update_boss_wisp_palette()

	# 3. Burst shader-driven Break shockwave & shards around transforming Boss
	if spawn_burst:
		_spawn_36_crystal_shards(boss_node.position + Vector3(0.0, 2.2, 0.0), true)

	# 4. Shift AdaptiveBGM to elevated Phase 2 & update banner + camera trauma
	AdaptiveBGM.set_mood("boss_p2")
	if not GameState.reduced_motion and cam_rig != null:
		cam_rig.add_trauma(0.65)
	_banner_lbl.text = GameState.t(
		"画皮剥落 · 青面獠牙夜叉现形！",
		"PHASE 2 · AZURE-FANGED YAKSHA UNLEASHED!"
	)
	_banner_timer = 2.4
	_refresh_hud()

	if emit_bark:
		phase2_transform_requested.emit()


func _map_vfx_type(raw_type: String) -> String:
	var t_low := raw_type.to_lower()
	match t_low:
		"sword", "spear", "fire", "frost", "light", "heal":
			return t_low
		"lightning", "thunder":
			return "light"
		"seal", "talisman":
			return "fire"
		_:
			return "sword"


func trigger_demo_yaksha_break_showcase() -> void:
	if GameState.party.is_empty() or party_nodes.is_empty():
		return

	# 1. Transform Boss live into monumental 4.45m Phase-2 Azure-Fanged Yaksha
	is_boss_fight = true
	boss_hp = maxi(420, int(boss_max_hp * 0.44))
	_trigger_yaksha_phase2_transformation(false, false)

	# 2. Pick Iron-Crown Daoist's Peachwood Sword skill (or first sword/weakness breaker)
	var chosen_hero := 0
	var chosen_cmd := 0
	for i in range(GameState.party.size()):
		var h := GameState.party[i]
		var skills: Array = h.get("skills", [])
		for s_idx in range(skills.size()):
			var sk: Dictionary = skills[s_idx]
			if str(sk.get("target", "enemy")) != "party" and boss_weaknesses.has(str(sk.get("type", ""))):
				chosen_hero = i
				chosen_cmd = s_idx
				if str(h.get("id", "")) == "iron_daoist" or str(sk.get("type", "")) == "sword":
					break
		if str(GameState.party[chosen_hero].get("id", "")) == "iron_daoist":
			break

	GameState.party[chosen_hero]["bp"] = 5
	GameState.party[chosen_hero]["sp"] = int(GameState.party[chosen_hero]["max_sp"])
	_begin_hero_turn(chosen_hero)
	selected_cmd_idx = chosen_cmd
	boost_level = 3
	boss_shield = 1
	boss_broken = false
	active_aura_mat.set_shader_parameter("boost_level", 3.0)

	# Execute Lv.3 Boost Peachwood Sword BREAK!
	_execute_selected_command()
	_hitstop_timer = 0.0


func trigger_demo_lightning_seal_showcase() -> void:
	if GameState.party.is_empty() or party_nodes.is_empty():
		return

	_vfx.clear_all()
	is_boss_fight = true
	boss_hp = maxi(680, int(boss_max_hp * 0.48))
	if not boss_phase2:
		_trigger_yaksha_phase2_transformation(false, false)

	var chosen_hero := 0
	var chosen_cmd := 0
	for i in range(GameState.party.size()):
		var h := GameState.party[i]
		var skills: Array = h.get("skills", [])
		if str(h.get("id", "")) == "iron_daoist":
			chosen_hero = i
			chosen_cmd = mini(1, maxi(0, skills.size() - 1))
			for s_idx in range(skills.size()):
				var sk: Dictionary = skills[s_idx]
				if str(sk.get("id", "")) == "five_thunder_whisk" or str(sk.get("type", "")) == "light":
					chosen_cmd = s_idx
					break
			break
		for s_idx in range(skills.size()):
			var sk: Dictionary = skills[s_idx]
			if str(sk.get("type", "")) == "light":
				chosen_hero = i
				chosen_cmd = s_idx

	GameState.party[chosen_hero]["bp"] = 5
	GameState.party[chosen_hero]["sp"] = int(GameState.party[chosen_hero]["max_sp"])
	_begin_hero_turn(chosen_hero)
	selected_cmd_idx = chosen_cmd
	boost_level = 2
	boss_shield = maxi(5, boss_max_shield)
	boss_broken = false
	active_aura_mat.set_shader_parameter("boost_level", 2.0)

	_execute_selected_command()
	_hitstop_timer = 0.0


func _execute_selected_command() -> void:
	if turn_busy or battle_over or GameState.party.is_empty():
		return
	var cmds := _get_active_commands()
	if cmds.is_empty():
		return
	var entry := cmds[clampi(selected_cmd_idx, 0, cmds.size() - 1)]
	var caster_pos := party_nodes[active_hero_idx].position + Vector3(0.0, 0.95, 0.0)

	if entry["kind"] == "item":
		turn_busy = true
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var res := GameState.use_consumable(str(entry["item_id"]), active_hero_idx)
		_vfx.spawn_skill_vfx("heal", caster_pos, caster_pos, 1)
		_vfx.spawn_damage_number(caster_pos + Vector3(0, 1.0, 0), str(res.get("msg", "+HP")), "heal")
		_banner_lbl.text = str(res.get("msg", ""))
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_advance_turn()
		return

	var hero := GameState.party[active_hero_idx]
	var sk: Dictionary = entry["data"]
	if int(hero["sp"]) < int(sk["sp"]):
		_banner_lbl.text = GameState.t("SP 不足！", "Not enough SP!")
		_banner_timer = 1.2
		return

	turn_busy = true
	hero["sp"] = int(hero["sp"]) - int(sk["sp"])
	hero["bp"] = maxi(0, int(hero["bp"]) - boost_level)
	var boost_mults := [1.0, 1.85, 2.75, 3.8]
	var mult: float = boost_mults[clampi(boost_level, 0, 3)]

	if str(sk.get("target", "enemy")) == "party":
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var heal := int(165.0 * mult)
		for i in range(GameState.party.size()):
			var m := GameState.party[i]
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + heal)
			_vfx.spawn_skill_vfx("heal", caster_pos, party_nodes[i].position + Vector3(0, 0.4, 0), boost_level)
			_vfx.spawn_damage_number(party_nodes[i].position + Vector3(0, 1.8, 0), "+%d HP" % heal, "heal")
		var sk_label := GameState.t(str(sk.get("name_zh", "护心回春")), str(sk.get("name_en", "Sanctuary Mend")))
		_banner_lbl.text = "%s +%d HP!" % [sk_label, heal]
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
	else:
		var wtype := str(sk.get("type", "sword"))
		var sk_id := str(sk.get("id", ""))
		var vfx_type := "light" if sk_id == "five_thunder_whisk" else _map_vfx_type(wtype)
		var is_magic := (wtype in ["fire", "frost", "light", "lightning", "seal", "staff"]) or (sk_id == "five_thunder_whisk")
		party_actors[active_hero_idx].play_oneshot_then_idle("cast" if is_magic else "attack")
		cam_rig.rack_focus_to(boss_node.position + Vector3(0.4, 2.1, 0.0), 0.55, 3.8)
		var target_center := boss_node.position + Vector3(0.0, 2.1 if boss_phase2 else 1.5, 0.15)
		_vfx.spawn_skill_vfx(vfx_type, caster_pos, target_center, boost_level)

		var is_weak := boss_weaknesses.has(wtype)
		if is_weak:
			revealed_weaknesses[wtype] = true
		var total_hits := int(sk.get("hits", 1)) + (boost_level if int(sk.get("sp", 0)) == 0 else 0)
		var dmg := int(float(hero["atk"]) * float(sk.get("power", 1.0)) * mult * (2.0 if boss_broken else (1.35 if is_weak else 1.0)))
		boss_hp = maxi(0, boss_hp - dmg)

		if boss_actor != null:
			boss_actor.play_oneshot_then_idle("hurt")
			boss_actor.flash_hit()
		elif boss_sprite != null:
			boss_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
			create_tween().tween_property(boss_sprite, "modulate", Color.WHITE, 0.14)

		var triggered_break := false
		if is_weak and not boss_broken:
			boss_shield = maxi(0, boss_shield - total_hits)
			if boss_shield == 0:
				boss_broken = true
				triggered_break = true
				_hitstop_timer = 0.085
				if not GameState.reduced_motion:
					cam_rig.add_trauma(0.75)
				_spawn_36_crystal_shards(target_center, boss_phase2)
				_vfx.spawn_damage_number(boss_node.position + Vector3(0.65, 3.25 if boss_phase2 else 2.45, 0.45), "BREAK! -%d" % dmg, "break")
				AdaptiveBGM.duck_for_impact(0.45, -11.0)
				_banner_lbl.text = GameState.t("破防 BREAK!  %d 伤害!" % dmg, "BREAK!  %d DMG!" % dmg)
				_banner_timer = 1.9
		if not triggered_break:
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.40 if is_weak else 0.20)
			_vfx.spawn_damage_number(
				boss_node.position + Vector3(0.65, 3.25 if boss_phase2 else 2.45, 0.45),
				("WEAK! -%d" % dmg) if is_weak else ("-%d" % dmg),
				"weak" if is_weak else "normal"
			)
			AdaptiveBGM.duck_for_impact(0.22, -6.0)
			_banner_lbl.text = "%s %d!" % [("WEAK! " if is_weak else ""), dmg]
			_banner_timer = 1.3
		AudioSynth.play_hit_or_break(triggered_break, is_weak)

		# LIVE PHASE-2 TRANSFORMATION (<= 50% HP on Painted Beauty Boss!)
		if is_boss_fight and not boss_phase2 and boss_hp > 0 and boss_hp <= int(boss_max_hp * 0.5):
			_trigger_yaksha_phase2_transformation(true)

		if boss_hp <= 0:
			battle_over = true
			var rewards := GameState.award_battle_victory(enemy_id)
			for actor in party_actors:
				actor.play_state("victory", true)
			var lv_note := ""
			if bool(rewards.get("leveled_up", false)):
				lv_note = GameState.t(
					" · ★ 全员升至 Lv.%d!" % int(rewards["new_level"]),
					" · ★ LEVEL UP Lv.%d!" % int(rewards["new_level"])
				)
			_banner_lbl.text = GameState.t(
				"伏魔胜利！+%d文 · +%d EXP%s  按 [Enter]/[F1] 返回" % [rewards["gold"], rewards["exp"], lv_note],
				"VICTORY! +%d Wen · +%d EXP%s  Press [Enter]/[F1]" % [rewards["gold"], rewards["exp"], lv_note]
			)
			_banner_timer = 99.0

	_refresh_hud()
	if not battle_over:
		await get_tree().create_timer(0.85).timeout
		_advance_turn()


func _advance_turn() -> void:
	if GameState.party.is_empty():
		return
	if active_hero_idx < GameState.party.size() - 1:
		_begin_hero_turn(active_hero_idx + 1)
	else:
		if boss_broken:
			boss_broken = false
			boss_shield = boss_max_shield
			_banner_lbl.text = GameState.t("妖邪从破防中重聚护盾！", "Foe recovers its guard!")
			_banner_timer = 1.4
		else:
			if boss_actor != null:
				boss_actor.play_oneshot_then_idle("attack")
			cam_rig.rack_focus_to(boss_node.position + Vector3(0.4, 2.2, 0.0), 0.55, 4.5)
			var p2_mult := 1.30 if GameState.party.size() <= 2 else 1.35
			var dmg := int(float(enemy_atk) * (p2_mult if boss_phase2 else 1.0))
			var target_i := randi() % GameState.party.size()
			GameState.party[target_i]["hp"] = maxi(1, int(GameState.party[target_i]["hp"]) - dmg)
			party_actors[target_i].play_oneshot_then_idle("hurt")
			party_actors[target_i].flash_hit()
			_vfx.spawn_skill_vfx(
				"frost" if boss_phase2 else "fire",
				boss_node.position + Vector3(0.0, 2.2, 0.0),
				party_nodes[target_i].position + Vector3(0.0, 0.9, 0.0),
				2 if boss_phase2 else 1
			)
			_vfx.spawn_damage_number(party_nodes[target_i].position + Vector3(0.0, 1.85, 0.0), "-%d" % dmg, "enemy_hit")
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.50)
			AudioSynth.play_hit_or_break(false, false)
			if is_boss_fight and boss_phase2:
				_banner_lbl.text = GameState.t("青面夜叉 · 裂心鬼爪 -%d!" % dmg, "Azure Yaksha · Heart-Rending Claw -%d!" % dmg)
			elif is_boss_fight:
				_banner_lbl.text = GameState.t("胭脂画皮 · 魅影红绫 -%d!" % dmg, "Painted Beauty · Crimson Silk -%d!" % dmg)
			else:
				_banner_lbl.text = GameState.t(
					"%s · 阴风袭来 -%d!" % [_get_current_enemy_display_name(), dmg],
					"%s · Spectral Strike -%d!" % [_get_current_enemy_display_name(), dmg]
				)
			_banner_timer = 1.3
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_begin_hero_turn(0)


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	var t := Time.get_ticks_msec() * 0.003
	if boss_sprite != null:
		boss_sprite.position.y = sin(t * 2.1) * 0.12

	if boss_phase2 and _boss_aura_light != null and is_instance_valid(_boss_aura_light):
		_boss_aura_light.light_energy = 3.0 + sin(t * 2.6) * 0.55

	# Subtle warm flame flicker on the two flank braziers
	for br in _flank_braziers:
		var l := br["light"] as OmniLight3D
		var fl := br["flame"] as Node3D
		var ph := float(br["phase"])
		var flick := sin(t * 4.2 + ph) * 0.12 + sin(t * 7.8 + ph * 1.7) * 0.06
		if l != null and is_instance_valid(l):
			l.light_energy = float(br["base_energy"]) * (1.0 + flick)
		if fl != null and is_instance_valid(fl):
			fl.scale = Vector3(1.0 + flick * 0.35, 1.0 + flick * 0.65, 1.0 + flick * 0.35)

	# Orbiting crackling pixel-energy wisps around Boss silhouette
	if not GameState.reduced_motion:
		for w in _boss_wisps:
			var nd := w["node"] as Node3D
			if nd != null and is_instance_valid(nd):
				var ph := float(w["phase"])
				var bp := w["base_pos"] as Vector3
				nd.position = bp + Vector3(
					sin(t * float(w["speed"]) + ph) * 0.16,
					cos(t * 1.35 + ph) * 0.12,
					0.0
				)

	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		var nd: Node3D = s["node"]
		s["vel"].y -= 18.0 * delta
		nd.position += s["vel"] * delta
		nd.rotation += Vector3(4.5, 6.2, 3.1) * delta
		if nd.position.y < 0.15:
			nd.position.y = 0.15
			s["vel"].y = absf(s["vel"].y) * 0.35
		s["life"] -= delta
		if s["life"] <= 0.0:
			nd.queue_free()
			_shards.remove_at(i)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_lbl.text = ""

	# Anchor world-space floating Boss Shield & Weakness Crest directly beneath Boss's feet
	if _boss_world_badge != null and cam_rig != null and cam_rig.camera != null and is_instance_valid(boss_node):
		var world_anchor := boss_node.global_position + Vector3(0.0, -0.15, 0.9)
		var cam := cam_rig.camera
		var in_front := not cam.is_position_behind(world_anchor)
		_boss_world_badge.visible = in_front
		if in_front:
			var screen_pt := cam.unproject_position(world_anchor)
			var vp_size := get_viewport().get_visible_rect().size
			var badge_sz := _boss_world_badge.size
			if badge_sz.x < 10.0:
				badge_sz = _boss_world_badge.get_combined_minimum_size()
			var bottom_keepout := 492.0 if _is_narrow_portrait() else 84.0
			var bx := clampf(screen_pt.x - badge_sz.x * 0.5, 24.0, maxf(24.0, vp_size.x - badge_sz.x - 24.0))
			var by := clampf(screen_pt.y + 4.0, 100.0, maxf(100.0, vp_size.y - badge_sz.y - bottom_keepout))
			_boss_world_badge.position = Vector2(bx, by)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		battle_finished.emit(battle_over, enemy_id)
		return_to_market.emit()
		return

	if battle_over:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
			battle_finished.emit(true, enemy_id)
		return

	if turn_busy:
		return

	var cmds := _get_active_commands()
	if event.is_action_pressed("boost_up"):
		_adjust_boost(1)
	elif event.is_action_pressed("boost_down"):
		_adjust_boost(-1)
	elif event.is_action_pressed("move_up"):
		selected_cmd_idx = (selected_cmd_idx - 1 + cmds.size()) % maxi(1, cmds.size())
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("move_down"):
		selected_cmd_idx = (selected_cmd_idx + 1) % maxi(1, cmds.size())
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
		_execute_selected_command()
