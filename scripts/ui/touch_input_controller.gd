class_name TouchInputController
extends Control
## Translates touch/mouse drag input on the 7x12 board into orthogonal chains & Nadi Loops.

signal chain_updated(chain: Array[Vector2i])
signal chain_committed(chain: Array[Vector2i])
signal chain_cancelled(reason: String)

var board_renderer: BoardRenderer
var board_state: BoardState
var input_enabled: bool = false

var _is_dragging: bool = false
var _active_touch_idx: int = -1
var _chain: Array[Vector2i] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func bind(renderer: BoardRenderer) -> void:
	board_renderer = renderer


func set_board_state(state: BoardState) -> void:
	board_state = state
	cancel_drag(false)


func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	if not enabled and (_is_dragging or _active_touch_idx != -1 or not _chain.is_empty()):
		cancel_drag(false)


func cancel_active_gesture() -> void:
	cancel_drag(false)


func cancel_drag(emit_cancel: bool = false) -> void:
	_is_dragging = false
	_active_touch_idx = -1
	_chain.clear()
	if board_renderer != null and board_renderer.has_method("set_live_drag_pos"):
		board_renderer.set_live_drag_pos(Vector2.ZERO, false)
	if emit_cancel:
		chain_cancelled.emit("cancelled")
	var empty_chain: Array[Vector2i] = []
	chain_updated.emit(empty_chain)


var _last_touch_ms: int = -10000


func _is_recent_touch() -> bool:
	return _active_touch_idx >= 0 or (Time.get_ticks_msec() - _last_touch_ms) < 250


func reset_touch_guard_for_test() -> void:
	_last_touch_ms = -10000
	cancel_drag(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _is_dragging or _active_touch_idx != -1:
			cancel_drag(false)
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		if _is_dragging or _active_touch_idx != -1:
			cancel_drag(false)


func _input(event: InputEvent) -> void:
	if _active_touch_idx == -1 or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _active_touch_idx:
			var local_pt: Vector2 = get_global_transform_with_canvas().affine_inverse() * st.position
			if not Rect2(Vector2.ZERO, size).has_point(local_pt) or not input_enabled:
				_last_touch_ms = Time.get_ticks_msec()
				if input_enabled:
					_end_drag()
				else:
					cancel_drag(false)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _active_touch_idx == -99:
			var local_pt: Vector2 = get_global_transform_with_canvas().affine_inverse() * mb.position
			if not Rect2(Vector2.ZERO, size).has_point(local_pt) or not input_enabled:
				if input_enabled:
					_end_drag()
				else:
					cancel_drag(false)


func _gui_input(event: InputEvent) -> void:
	# Always process touch/mouse releases first even if input was just disabled mid-gesture
	if event is InputEventScreenTouch:
		var st_rel := event as InputEventScreenTouch
		if not st_rel.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if st_rel.index == _active_touch_idx:
				if input_enabled and board_renderer != null and board_state != null:
					_end_drag()
				else:
					cancel_drag(false)
				accept_event()
			return
	elif event is InputEventMouseButton:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT and not mb_rel.pressed:
			if not _is_recent_touch() and _active_touch_idx == -99:
				if input_enabled and board_renderer != null and board_state != null:
					_end_drag()
				else:
					cancel_drag(false)
				accept_event()
			return

	if not input_enabled or board_renderer == null or board_state == null:
		return

	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _active_touch_idx != -1:
				cancel_drag(false)
			_active_touch_idx = st.index
			_begin_drag(st.position)
			accept_event()
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if _is_dragging and sd.index == _active_touch_idx:
			_update_drag(sd.position)
			accept_event()
	elif not _is_recent_touch() and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _active_touch_idx != -1:
				cancel_drag(false)
			_active_touch_idx = -99
			_begin_drag(mb.position)
			accept_event()
	elif not _is_recent_touch() and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_dragging and _active_touch_idx == -99:
			_update_drag(mm.position)
			accept_event()


func _begin_drag(local_pos: Vector2) -> void:
	board_renderer.reset_idle_hint()
	var cell_pos := board_renderer.local_to_cell(local_pos, true)
	if not BoardState.is_in_bounds(cell_pos):
		_active_touch_idx = -1
		return
	if not ChainValidator.can_start_at(board_state, cell_pos):
		_active_touch_idx = -1
		AudioManager.play_sfx("invalid_path", 1.0, -3.0)
		return
	_is_dragging = true
	_chain = [cell_pos]
	if board_renderer.has_method("set_live_drag_pos"):
		board_renderer.set_live_drag_pos(local_pos, true)
	AudioManager.play_chain_step_sfx(1)
	GameManager.trigger_haptic(10)
	chain_updated.emit(_chain.duplicate())


func _update_drag(local_pos: Vector2) -> void:
	board_renderer.reset_idle_hint()
	if board_renderer.has_method("set_live_drag_pos"):
		board_renderer.set_live_drag_pos(local_pos, true)
	var cell_pos := board_renderer.local_to_cell(local_pos, false)
	if not BoardState.is_in_bounds(cell_pos):
		return
	if not _chain.is_empty():
		var last := _chain[_chain.size() - 1]
		if cell_pos != last:
			var center := board_renderer.cell_center(cell_pos)
			var half_cell := float(board_renderer.cell_px) * 0.48
			if absf(local_pos.x - center.x) > half_cell or absf(local_pos.y - center.y) > half_cell:
				return

	var res := ChainValidator.try_step(board_state, _chain, cell_pos)
	if res == "added":
		AudioManager.play_chain_step_sfx(_chain.size())
		GameManager.trigger_haptic(10 if _chain.size() < 6 else 18)
		chain_updated.emit(_chain.duplicate())
	elif res == "loop":
		AudioManager.play_sfx("loop_form")
		GameManager.trigger_haptic(35)
		chain_updated.emit(_chain.duplicate())
	elif res == "backtrack":
		AudioManager.play_chain_step_sfx(maxi(1, _chain.size()))
		GameManager.trigger_haptic(8)
		chain_updated.emit(_chain.duplicate())


func _end_drag() -> void:
	if not _is_dragging:
		_active_touch_idx = -1
		return
	_is_dragging = false
	_active_touch_idx = -1
	if board_renderer != null and board_renderer.has_method("set_live_drag_pos"):
		board_renderer.set_live_drag_pos(Vector2.ZERO, false)
	var committed := _chain.duplicate()
	_chain.clear()
	if ChainValidator.is_valid_commit(board_state, committed):
		AudioManager.play_sfx("valid_release")
		chain_committed.emit(committed)
	else:
		if committed.size() > 1:
			AudioManager.play_sfx("invalid_path", 1.0, -2.0)
		chain_cancelled.emit("too_short")
		var empty_chain: Array[Vector2i] = []
		chain_updated.emit(empty_chain)
