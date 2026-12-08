class_name MugicParser
extends Node
# This script was written by Claude

signal flick                              # fired once per energy spike
signal flick_direction(delta: Dictionary) # ~150 ms after a flick: {roll, pitch, yaw} signed degrees

# Float layout (from the JS): 0-2 acc, 3-5 euler, 6-8 gyro, 9-11 mag, 12-15 quat, 16 battery volts
const BATT_VOLTS := 16
const FLICK_BEFORE_MS := 100
const FLICK_AFTER_MS := 150
const HISTORY_MS := 500
const COOLDOWN_MS := 250

# As mounted in the MUGIC: euler X (idx 3) = yaw, Y (idx 4) = pitch, Z (idx 5) = roll (inverted)
var settings := {
	"yaw_axis": 3, "pitch_axis": 4, "roll_axis": 5,
	"invert_yaw": false, "invert_pitch": false, "invert_roll": true,
	"thresh": 60.0,
}

var flicks := 0
var last_flick_ms := -1000000000

var _raw := {}
var _zero := {"yaw": 0.0, "pitch": 0.0, "roll": 0.0, "energy": 0.0}
var _armed := true
var _history: Array = []   # recent {t, roll, pitch, yaw}


func calibrate() -> void:
	# Call once the MUGIC is held in its neutral pose (the JS does this 0.5 s after connecting).
	if not _raw.is_empty():
		_zero = _raw.duplicate()


func process_packet(f: PackedFloat32Array) -> Dictionary:
	if f.size() < 6:
		return {}
	var now := Time.get_ticks_msec()
	var ax := f[0]
	var ay := f[1]
	var az := f[2]
	var acc := Vector3(ax, ay, az)

	_raw = {"energy": ax * ax + ay * ay + az * az, "acc": acc}
	var out := {}
	for a in ["yaw", "pitch", "roll"]:
		_raw[a] = f[settings[a + "_axis"]]
		var v := _wrap(_raw[a] - _zero[a])
		if settings["invert_" + a]:
			v = -v
		out[a] = v

	# energy = |acc|^2 minus its calibrated at-rest value
	var energy := absf(_raw["energy"] - _zero["energy"])
	out["energy"] = energy

	# keep ~500 ms of angle history for flick direction
	_history.append({"t": now, "roll": out["roll"], "pitch": out["pitch"], "yaw": out["yaw"]})
	_history = _history.filter(func(h): return now - h["t"] < HISTORY_MS)

	var flicked := _trigger(energy, now)
	if flicked:
		out["rest_acc"] = _zero.get("acc", Vector3.ZERO)
		flicks += 1
		last_flick_ms = now
		flick.emit()
		get_tree().create_timer(FLICK_AFTER_MS / 1000.0).timeout.connect(
			func(): flick_direction.emit(_flick_delta(now)), CONNECT_ONE_SHOT)
	out["flick"] = flicked
	out["flicks"] = flicks

	# battery: 3.7 V or less = 5 %, 4.13 V or more = 100 %; no voltage yet = null
	var volts := f[BATT_VOLTS] if f.size() > BATT_VOLTS else 0.0
	if volts > 0.0:
		out["battery_volts"] = volts
		out["battery"] = roundi(5.0 + (clampf(volts, 3.7, 4.13) - 3.7) / (4.13 - 3.7) * 95.0)
	else:
		out["battery_volts"] = null
		out["battery"] = null

	# extras, in case you want them
	out["acc"] = acc
	if f.size() >= 16:
		out["gyro"] = Vector3(f[6], f[7], f[8])
		out["mag"] = Vector3(f[9], f[10], f[11])
		out["quat"] = Quaternion(f[12], f[13], f[14], f[15])  # check component order if you use this
	return out


# Wrap an angle difference into (-180, 180]
func _wrap(a: float) -> float:
	return fposmod(a + 540.0, 360.0) - 180.0


# Hysteresis + cooldown edge detector: true once when energy reaches the threshold,
# re-armed when it drops below half the threshold and 250 ms have passed since the last fire.
func _trigger(value: float, now: int) -> bool:
	var t: float = settings["thresh"]
	if _armed and value >= t and now - last_flick_ms > COOLDOWN_MS:
		_armed = false
		return true
	if value < t * 0.5:
		_armed = true
	return false


# Largest signed change of each angle from just before the flick, over the flick window.
func _flick_delta(t0: int) -> Dictionary:
	var d := {"roll": 0.0, "pitch": 0.0, "yaw": 0.0}
	var win := _history.filter(func(h): return h["t"] >= t0 - FLICK_BEFORE_MS and h["t"] <= t0 + FLICK_AFTER_MS)
	if win.is_empty():
		return d
	for a in d.keys():
		for h in win:
			var v := _wrap(h[a] - win[0][a])
			if absf(v) > absf(d[a]):
				d[a] = v
	return d
