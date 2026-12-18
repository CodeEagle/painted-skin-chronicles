class_name HD2DAnimatedActor
extends AnimatedSprite3D
## Universal Godot 4.8 HD-2D AnimatedSprite3D Actor Component
## Enforces crisp nearest-neighbor shading, Fixed-Y billboarding, bottom-center ground
## anchoring (feet flush at local y = 0), state/oneshot animation control, and HDR hit-flash.

var _base_modulate: Color = Color.WHITE
var _pending_oneshot_anim: StringName = &""
var _hit_flash_tween: Tween = null


func _init() -> void:
	_apply_hd2d_defaults()


func _ready() -> void:
	_apply_hd2d_defaults()
	_sync_bottom_anchor_offset()
	if not animation_finished.is_connected(_on_animation_finished):
		animation_finished.connect(_on_animation_finished)


func _apply_hd2d_defaults() -> void:
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	double_sided = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	centered = true


func _sync_bottom_anchor_offset() -> void:
	if sprite_frames == null:
		return
	var frame_h: float = _detect_frame_height()
	if frame_h > 0.0:
		# With centered = true and +Y up in 3D, offset.y = frame_h * 0.5 places the bottom
		# edge of the sprite frame flush at local y = 0 on the ground plane.
		offset = Vector2(0.0, frame_h * 0.5)


func _detect_frame_height() -> float:
	if sprite_frames == null:
		return 0.0
	var probe_anim: StringName = &"idle"
	if not sprite_frames.has_animation(probe_anim):
		var names := sprite_frames.get_animation_names()
		if names.is_empty():
			return 0.0
		probe_anim = names[0]
	if sprite_frames.get_frame_count(probe_anim) <= 0:
		return 0.0
	var tex: Texture2D = sprite_frames.get_frame_texture(probe_anim, 0)
	if tex == null:
		return 0.0
	return float(tex.get_height())


static func create_from_frames(tres_path: String, px_size: float = 0.0096) -> HD2DAnimatedActor:
	var actor := HD2DAnimatedActor.new()
	actor.pixel_size = px_size
	var loaded := ResourceLoader.load(tres_path)
	var frames := loaded as SpriteFrames
	if frames == null:
		push_warning("HD2DAnimatedActor: failed to load SpriteFrames at %s" % tres_path)
		return actor
	actor.sprite_frames = frames
	actor._apply_hd2d_defaults()
	actor._sync_bottom_anchor_offset()
	if not actor.animation_finished.is_connected(actor._on_animation_finished):
		actor.animation_finished.connect(actor._on_animation_finished)
	if frames.has_animation(&"idle"):
		actor.play_state("idle", true)
	else:
		var names := frames.get_animation_names()
		if not names.is_empty():
			actor.play_state(String(names[0]), true)
	return actor


func play_state(anim_name: String, force_restart: bool = false) -> void:
	if sprite_frames == null:
		return
	var target := StringName(anim_name)
	if not sprite_frames.has_animation(target):
		if sprite_frames.has_animation(&"idle"):
			push_warning("HD2DAnimatedActor: animation '%s' not found; falling back to 'idle'." % anim_name)
			target = &"idle"
		else:
			push_warning("HD2DAnimatedActor: animation '%s' not found." % anim_name)
			return
	_pending_oneshot_anim = &""
	if not force_restart and is_playing() and animation == target:
		return
	if force_restart:
		stop()
		animation = target
		frame = 0
		frame_progress = 0.0
	play(target)


func play_oneshot_then_idle(anim_name: String) -> void:
	if sprite_frames == null:
		return
	var target := StringName(anim_name)
	if not sprite_frames.has_animation(target):
		push_warning("HD2DAnimatedActor: oneshot animation '%s' not found." % anim_name)
		return
	if not animation_finished.is_connected(_on_animation_finished):
		animation_finished.connect(_on_animation_finished)
	_pending_oneshot_anim = target
	stop()
	animation = target
	frame = 0
	frame_progress = 0.0
	play(target)


func flash_hit(color: Color = Color(2.5, 2.5, 2.5, 1.0), duration: float = 0.12) -> void:
	if _hit_flash_tween != null and is_instance_valid(_hit_flash_tween):
		_hit_flash_tween.kill()
		_hit_flash_tween = null
	modulate = color
	if not is_inside_tree():
		modulate = _base_modulate
		return
	var safe_dur := maxf(0.02, duration)
	_hit_flash_tween = create_tween()
	_hit_flash_tween.tween_property(self, "modulate", _base_modulate, safe_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_animation_finished() -> void:
	if _pending_oneshot_anim != &"" and animation == _pending_oneshot_anim:
		_pending_oneshot_anim = &""
		if sprite_frames != null and sprite_frames.has_animation(&"idle"):
			play_state("idle", true)
