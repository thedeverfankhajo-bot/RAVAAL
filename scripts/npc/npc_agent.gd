extends CharacterBody3D

const DialogueAI = preload("res://scripts/npc/npc_dialogue_ai.gd")
const GRAVITY := 17.0

var display_name := "شهروند"
var personality := "friendly"
var mood := "neutral"
var dialogue = DialogueAI.new()
var model_root: Node3D
var animation_player: AnimationPlayer
var speech_label: Label3D
var target_position := Vector3.ZERO
var player_ref: Node3D
var wander_timer := 0.0
var greeting_cooldown := 0.0
var speaking := false
var voice_id := ""
var voice_pitch := 1.0
var voice_rate := 1.0
var npc_index := 0


func configure(model_path: String, index: int, player: Node3D) -> void:
    npc_index = index
    player_ref = player
    display_name = _name_for_index(index)
    personality = ["friendly", "curious", "proud", "reserved"][index % 4]
    voice_pitch = 0.90 + float(index % 7) * 0.035
    voice_rate = 0.92 + float(index % 5) * 0.035

    var model_resource := load(model_path)
    if model_resource is PackedScene:
        model_root = (model_resource as PackedScene).instantiate()
        model_root.scale = Vector3.ONE
        add_child(model_root)
        animation_player = _find_animation_player(model_root)
        _play_animation("parado")
    _create_collision()
    _create_speech_label()
    _choose_voice()
    add_to_group("isfahan_npc")


func _name_for_index(index: int) -> String:
    var names := ["رضا", "مریم", "حسین", "نرگس", "امیر", "زهرا", "علی", "سارا", "مجید", "فاطمه", "آرش", "ندا"]
    return names[index % names.size()]


func _create_collision() -> void:
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.31
    shape.height = 1.68
    shape_node.shape = shape
    shape_node.position.y = 0.84
    add_child(shape_node)


func _create_speech_label() -> void:
    speech_label = Label3D.new()
    speech_label.position = Vector3(0.0, 2.45, 0.0)
    speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech_label.no_depth_test = true
    speech_label.font_size = 34
    speech_label.outline_size = 8
    speech_label.modulate = Color("#fff1cb")
    speech_label.outline_modulate = Color("#243a43")
    speech_label.visible = false
    add_child(speech_label)


func _find_animation_player(root: Node) -> AnimationPlayer:
    if root is AnimationPlayer:
        return root
    for child in root.get_children():
        var found: AnimationPlayer = _find_animation_player(child)
        if found:
            return found
    return null


func _play_animation(keyword: String) -> void:
    if not animation_player:
        return
    var candidates := animation_player.get_animation_list()
    var desired := ""
    for animation_name in candidates:
        var lower := String(animation_name).to_lower()
        if lower.contains(keyword.to_lower()):
            desired = animation_name
            break
    if desired.is_empty():
        var fallback := "idle" if keyword == "parado" else "walk"
        for animation_name in candidates:
            if String(animation_name).to_lower().contains(fallback):
                desired = animation_name
                break
    if not desired.is_empty() and animation_player.current_animation != desired:
        animation_player.play(desired)


func _choose_voice() -> void:
    var fa_voices: Array = []
    for voice in DisplayServer.tts_get_voices():
        var language := String(voice.get("language", "")).to_lower()
        if language.begins_with("fa"):
            fa_voices.append(voice)
    if not fa_voices.is_empty():
        var chosen: Dictionary = fa_voices[npc_index % fa_voices.size()]
        voice_id = String(chosen.get("id", ""))


func _physics_process(delta: float) -> void:
    greeting_cooldown = maxf(0.0, greeting_cooldown - delta)
    wander_timer -= delta

    if not speaking and is_instance_valid(player_ref):
        var distance := global_position.distance_to(player_ref.global_position)
        if distance < 5.0:
            _face_player(delta)
            if greeting_cooldown <= 0.0:
                greeting_cooldown = 14.0 + float(npc_index % 6) * 2.0
                mood = "happy"
                _say(dialogue.answer("سلام", mood, personality))
                _play_animation("acenar")
        elif wander_timer <= 0.0 or global_position.distance_to(target_position) < 1.4:
            _pick_wander_target()

    if not speaking and global_position.distance_to(target_position) > 1.3:
        var direction := target_position - global_position
        direction.y = 0.0
        if direction.length_squared() > 0.01:
            direction = direction.normalized()
            velocity.x = direction.x * (1.1 + float(npc_index % 4) * 0.22)
            velocity.z = direction.z * (1.1 + float(npc_index % 4) * 0.22)
            rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 3.0)
            _play_animation("andar")
        else:
            velocity.x = move_toward(velocity.x, 0.0, delta * 3.0)
            velocity.z = move_toward(velocity.z, 0.0, delta * 3.0)
            _play_animation("parado")
    else:
        velocity.x = move_toward(velocity.x, 0.0, delta * 4.0)
        velocity.z = move_toward(velocity.z, 0.0, delta * 4.0)
        if not speaking:
            _play_animation("parado")

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    else:
        velocity.y = -0.1
    move_and_slide()


func _pick_wander_target() -> void:
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    target_position = Vector3(rng.randf_range(-50.0, 50.0), 0.0, rng.randf_range(-205.0, 205.0))
    wander_timer = rng.randf_range(8.0, 18.0)


func _face_player(delta: float) -> void:
    var direction := player_ref.global_position - global_position
    direction.y = 0.0
    if direction.length_squared() > 0.01:
        var target_yaw := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(rotation.y, target_yaw, delta * 4.0)


func interact() -> void:
    if speaking:
        return
    mood = "happy"
    _say(dialogue.answer("سلام", mood, personality))
    _play_animation("acenar")


func respond(player_message: String) -> void:
    if speaking:
        return
    mood = "happy" if player_message.contains("ممنون") else "neutral"
    var line: String = dialogue.answer(player_message, mood, personality)
    _say(line)
    if line.contains("جالبه") or line.contains("تعریف"):
        _play_animation("apontar")
    elif line.contains("به سلامت") or line.contains("خداحافظ"):
        _play_animation("acenar")
    else:
        _play_animation("parado")


func _say(line: String) -> void:
    speaking = true
    speech_label.text = line
    speech_label.visible = true
    if DisplayServer.tts_is_speaking():
        DisplayServer.tts_stop()
    DisplayServer.tts_speak(line, voice_id, 84, voice_pitch, voice_rate, npc_index, true)
    var duration := clampf(float(line.length()) * 0.075, 2.4, 8.0)
    get_tree().create_timer(duration).timeout.connect(_finish_speaking, CONNECT_ONE_SHOT)


func _finish_speaking() -> void:
    speaking = false
    speech_label.visible = false
    _play_animation("parado")
