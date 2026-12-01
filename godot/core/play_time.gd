# Time played per day for one player, and the grown-up's optional daily limit.
# Lives in the player's own save as `play`: {"days": {"2026-12-01": seconds},
# "extra": {"2026-12-01": minutes a grown-up added that day}}. Days are the
# device's local dates; only the last two weeks are kept. Pure functions on that
# Dictionary, so tests can drive them without a clock. Loaded with preload (no
# class_name), so an autoload can use it before the class cache is rebuilt.
extends RefCounted

const LIMITS := [0, 15, 30, 45, 60]   # minutes a day; 0 is Off (the default)
const EXTRA := [15, 30]               # what a grown-up can add on a rest day
const KEEP_DAYS := 14

static func today() -> String:
	return Time.get_date_string_from_system()

## The date n days before `day` ("YYYY-MM-DD"), counted on the calendar.
static func days_back(day: String, n: int) -> String:
	var t := Time.get_unix_time_from_datetime_string(day + "T12:00:00")
	return Time.get_date_string_from_unix_time(t - n * 86400)

## A usable `play` table from whatever the save holds (missing, broken or old).
static func clean(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	for k in ["days", "extra"]:
		if not (d.get(k) is Dictionary):
			d[k] = {}
	return d

## A daily limit setting as whole minutes; anything odd counts as Off.
static func minutes(v: Variant) -> int:
	return maxi(0, int(v)) if (v is int or v is float) else 0

static func _num(m: Dictionary, day: String) -> float:
	var v = m.get(day, 0)
	return float(v) if (v is int or v is float) else 0.0

static func add(d: Dictionary, day: String, secs: float) -> void:
	d.days[day] = _num(d.days, day) + maxf(0.0, secs)
	_prune(d, day)

static func add_extra(d: Dictionary, day: String, mins: int) -> void:
	d.extra[day] = int(_num(d.extra, day)) + maxi(0, mins)
	_prune(d, day)

static func _prune(d: Dictionary, day: String) -> void:
	var oldest := days_back(day, KEEP_DAYS - 1)
	for m in [d.days, d.extra]:
		for k in (m as Dictionary).keys():
			if String(k) < oldest:
				m.erase(k)

static func day_secs(raw: Variant, day: String) -> float:
	return _num(clean(raw).days, day)

## Today and the six days before it.
static func week_secs(raw: Variant, day: String) -> float:
	var days: Dictionary = clean(raw).days
	var total := 0.0
	for i in 7:
		total += _num(days, days_back(day, i))
	return total

## Seconds allowed on `day` (the limit plus any time a grown-up added), or -1 with no limit.
static func allowed_secs(raw: Variant, day: String, limit_min: int) -> float:
	if limit_min <= 0:
		return -1.0
	return (limit_min + int(_num(clean(raw).extra, day))) * 60.0

static func time_up(raw: Variant, day: String, limit_min: int) -> bool:
	var a := allowed_secs(raw, day, limit_min)
	return a >= 0.0 and day_secs(raw, day) >= a

## "under 1 min", "12 min", "1 hr", "1 hr 5 min".
static func fmt(secs: float) -> String:
	var m := int(secs / 60.0)
	if m < 1:
		return "under 1 min"
	if m < 60:
		return "%d min" % m
	var h := floori(m / 60.0)
	return "%d hr" % h if m % 60 == 0 else "%d hr %d min" % [h, m % 60]
