extends RefCounted
# Optional, local-only diagnostics. Measure monotonic frame intervals rather
# than scaled physics delta. A paused/background interval is never counted.
const WINDOW_US: int = 1000000
const SLOW_US: int = 33334
const MAX_SAMPLES: int = 600
const REPORT_PATH: String = "user://rocky-performance.json"
var enabled: bool = false
var stage: int = 0
var last_usec: int = -1
var frames: int = 0
var elapsed_us: int = 0
var worst_us: int = 0
var slow_frames: int = 0
var window_frames: int = 0
var window_elapsed_us: int = 0
var window_worst_us: int = 0
var window_slow: int = 0
var history: Array[Dictionary] = []
var latest: Dictionary = {}
var dropped_samples: int = 0

func suspend() -> void:
	last_usec = -1

func set_enabled(value: bool) -> void:
	enabled = value
	suspend()

func reset_stage(number: int) -> void:
	stage = number
	suspend()
	frames = 0
	elapsed_us = 0
	worst_us = 0
	slow_frames = 0
	clear_window()
	history.clear()
	latest.clear()
	dropped_samples = 0

func clear_window() -> void:
	window_frames = 0
	window_elapsed_us = 0
	window_worst_us = 0
	window_slow = 0

static func frame_stats(count: int, usec: int, worst: int, slow: int) -> Dictionary:
	var avg: float = float(usec)/float(count)/1000.0 if count>0 else 0.0
	return {"frames":count,"duration_s":float(usec)/1000000.0,
		"fps":float(count)*1000000.0/float(usec) if usec>0 else 0.0,
		"avg_frame_ms":avg,"max_frame_ms":float(worst)/1000.0,"frames_over_33_3_ms":slow}

static func engine_monitors() -> Dictionary:
	# These are engine-reported monitor values, not process RSS or total
	# device memory, CPU utilization, GPU time or temperature. Zero memory
	# or draw-call counters may be unavailable in release/headless builds.
	var memory: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	var calls: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	return {"engine_process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,
		"engine_physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,
		"engine_static_memory_mib":memory/1048576.0 if memory>0.0 else null,
		"draw_calls":int(calls) if calls>0.0 else null,
		"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))}

func observe(now_usec: int) -> bool:
	if not enabled:
		return false
	if last_usec<0 or now_usec<=last_usec:
		last_usec = now_usec
		return false
	var interval: int = now_usec-last_usec
	last_usec = now_usec
	frames += 1
	elapsed_us += interval
	worst_us = maxi(worst_us,interval)
	window_frames += 1
	window_elapsed_us += interval
	window_worst_us = maxi(window_worst_us,interval)
	if interval>SLOW_US:
		slow_frames += 1
		window_slow += 1
	if window_elapsed_us<WINDOW_US:
		return false
	latest = frame_stats(window_frames,window_elapsed_us,window_worst_us,window_slow)
	latest["session_elapsed_s"] = float(elapsed_us)/1000000.0
	latest["engine"] = engine_monitors()
	history.append(latest.duplicate(true))
	if history.size()>MAX_SAMPLES:
		history.pop_front()
		dropped_samples += 1
	clear_window()
	return true

func summary() -> Dictionary:
	return frame_stats(frames,elapsed_us,worst_us,slow_frames)

func hud_lines() -> Array[String]:
	if latest.is_empty():
		return ["DIAGNÓSTICO","Medindo quadros..."]
	var engine: Dictionary = latest["engine"]
	var memory: String = "%.1f MiB" % float(engine["engine_static_memory_mib"]) if engine["engine_static_memory_mib"]!=null else "n/d"
	var calls: String = str(engine["draw_calls"]) if engine["draw_calls"]!=null else "n/d"
	return ["%.0f FPS · %.1f ms máx." % [latest["fps"],latest["max_frame_ms"]],
		"Proc. %.1f / Fís. %.1f ms" % [engine["engine_process_ms"],engine["engine_physics_ms"]],
		"Mem. %s · Draw %s" % [memory,calls]]

func report(metadata: Dictionary = {}) -> Dictionary:
	return {"schema":1,"stage":stage,"metadata":metadata.duplicate(true),
		"summary":summary(),"latest":latest.duplicate(true),"samples":history.duplicate(true),
		"dropped_oldest_samples":dropped_samples,"window_target_s":1,
		"slow_threshold_ms":float(SLOW_US)/1000.0,
		"notes":"Active-play frame intervals; paused/background gaps excluded. Engine memory is not RSS. Monitor values are snapshots, not utilization."}

func save_report(path: String, metadata: Dictionary = {}) -> Error:
	if frames<=0:
		return ERR_UNAVAILABLE
	var file: FileAccess = FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(report(metadata),"  "))
	file.flush()
	var result: Error = file.get_error()
	file.close()
	return result
