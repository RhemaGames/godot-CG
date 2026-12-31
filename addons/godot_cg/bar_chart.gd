@tool
@icon("icon_bar.svg")
class_name CGBarChart
extends CGChart
## A bar for each value, upright or lying down.
##
## Theme colors: [code]bar[/code], [code]bar_highlight[/code], [code]bar_hover[/code], [code]label[/code], [code]value[/code],
## [code]grid[/code], [code]axis[/code]. Constants: [code]corner_radius[/code], [code]max_bar_width[/code], [code]gap[/code]
## (between bars, in percent of a bar's place). Font: [code]font[/code], [code]font_size[/code].

enum Values { NONE, HIGHLIGHT, ALL }

## Bars that lie down, under each other: better for long names.
@export var horizontal := false:
	set(v):
		horizontal = v
		_changed()
## The label of the bar that stands out, such as "Today". Empty: all bars look alike.
@export var highlight := "":
	set(v):
		highlight = v
		_changed()
## Which bars have their value written at their end. One that doesn't fit is left out; the tooltip has them all.
@export var show_values := Values.NONE:
	set(v):
		show_values = v
		_changed()
@export var show_labels := true:
	set(v):
		show_labels = v
		_changed()

@export_group("Scale")
## Lines across the chart, with their values.
@export var show_grid := false:
	set(v):
		show_grid = v
		_changed()
## About how many lines. They're put at round numbers.
@export_range(2, 10) var grid_lines := 4:
	set(v):
		grid_lines = v
		_changed()
## The value at the end of the scale, for charts that are compared with each other. 0: the biggest value decides.
@export var max_value := 0.0:
	set(v):
		max_value = v
		_changed()

const PAD := 6.0  # between a bar's end or the scale, and its text

var _bars:Array[Rect2] = []
var _ticks:Array[float] = []
var _low := 0.0
var _high := 1.0
var _plot := Rect2()

func parts() -> Array:
	return data.keys()

## Where each bar is, in this node's coordinates.
func bars() -> Array[Rect2]:
	_layout()
	return _bars

## The scale's lines, by value.
func ticks() -> Array[float]:
	_layout()
	return _ticks

## The whole place of a bar counts, so a small one can be pointed at too.
func part_at(at:Vector2) -> int:
	_layout()
	if data.is_empty() or !Rect2(Vector2.ZERO, size).has_point(at):
		return -1
	var along = at.y - _plot.position.y if horizontal else at.x - _plot.position.x
	var whole = _plot.size.y if horizontal else _plot.size.x
	return int(along / whole * data.size()) if along >= 0.0 and along < whole else -1

## A round step that divides a range in about so many parts: 1, 2, 2.5 or 5 times a power of ten.
static func nice_step(range_:float, parts_:int) -> float:
	if range_ <= 0.0 or !is_finite(range_):
		return 1.0
	var raw = range_ / maxi(parts_, 1)
	var ten = pow(10.0, floorf(log(raw) / log(10.0)))
	for m in [1.0, 2.0, 2.5, 5.0]:
		if raw <= ten * m * 1.0001:
			return ten * m
	return ten * 10.0

func _tick_text(v:float) -> String:
	if format.is_valid():
		return value_text(v)
	if maxf(absf(_low), absf(_high)) < 10000.0:  # no decimals when no line needs them
		return _number(v, -1 if _ticks.all(func(t): return is_equal_approx(t, roundf(t))) else decimals)
	for unit in [[1e9, "B"], [1e6, "M"], [1e3, "K"]]:
		if absf(v) >= unit[0]:
			return _number(v / unit[0], -1).trim_suffix(suffix) + unit[1] + suffix
	return _number(v, -1)

func _shows(i:int) -> bool:
	return show_values == Values.ALL or (show_values == Values.HIGHLIGHT and str(data.keys()[i]) == highlight)

func _layout() -> void:
	if !_stale:
		return
	_stale = false
	_bars.clear()
	_ticks.clear()
	if data.is_empty():
		return
	var f = _font()
	var s = _font_size()
	var line = f.get_height(s)
	var keys = data.keys()
	var values = keys.map(func(k): return value_of(k))
	_high = max_value if max_value > 0.0 else maxf(values.max(), 0.0)
	_low = minf(values.min(), 0.0)
	if show_grid:
		var step = nice_step(_high - _low, grid_lines)
		_low = floorf(_low / step + 0.0001) * step
		if max_value <= 0.0:
			_high = ceilf(_high / step - 0.0001) * step
		if _high <= _low:
			_high = _low + step
		for i in int(roundf(floorf((_high - _low) / step + 0.0001))) + 1:
			_ticks.append(_low + i * step)
	elif _high <= _low:
		_high = _low + 1.0
	# The room the texts need
	var left := 0.0
	var right := 0.0
	var top := 0.0
	var bottom := 0.0
	var tick_wide = _ticks.reduce(func(m, t): return maxf(m, _wide(_tick_text(t), f, s)), 0.0)
	var value_wide := 0.0
	for i in keys.size():
		if _shows(i):
			value_wide = maxf(value_wide, _wide(value_text(values[i]), f, s))
	if horizontal:
		if show_labels:
			left = minf(keys.reduce(func(m, k): return maxf(m, _wide(str(k), f, s)), 0.0), size.x * 0.4) + PAD * 1.5
		right = maxf(value_wide + PAD if value_wide > 0.0 else 0.0, tick_wide / 2)
		if _low < 0.0 and value_wide > 0.0:
			left += value_wide + PAD
		bottom = line + PAD if show_grid else 0.0
	else:
		left = tick_wide + PAD * 1.5 if show_grid else 0.0
		top = line + 2.0 if value_wide > 0.0 else (line / 2 if show_grid else 0.0)
		bottom = (line + PAD if show_labels else (line / 2 if show_grid else 0.0)) + (line if _low < 0.0 and value_wide > 0.0 else 0.0)
	_plot = Rect2(left, top, maxf(size.x - left - right, 1.0), maxf(size.y - top - bottom, 1.0))
	var place = (_plot.size.y if horizontal else _plot.size.x) / keys.size()
	var thick = clampf(place * (1.0 - clampf(_constant(&"gap", 20), 0, 95) / 100.0), 1.0, maxf(_constant(&"max_bar_width", 72), 1.0))
	for i in keys.size():
		var a = _to(0.0)
		var b = _to(clampf(values[i], _low, _high))
		if values[i] != 0.0 and absf(b - a) < 2.0:  # a small value is still seen
			b = a + signf(values[i]) * (2.0 if horizontal else -2.0)
		var side = (_plot.position.y if horizontal else _plot.position.x) + place * i + (place - thick) / 2
		_bars.append(Rect2(minf(a, b), side, absf(b - a), thick) if horizontal else Rect2(side, minf(a, b), thick, absf(b - a)))

## Where a value is on the scale: x when lying down, else y.
func _to(v:float) -> float:
	var part = (v - _low) / (_high - _low)
	return _plot.position.x + _plot.size.x * part if horizontal else _plot.end.y - _plot.size.y * part

func _draw_chart() -> void:
	_layout()
	var f = _font()
	var s = _font_size()
	var ink = _ink()
	var strong = _color(&"value", ink)
	var pal = _palette()
	var bar = _color(&"bar", pal[0])
	var lit = _color(&"bar_highlight", bar)
	if highlight != "" and data.has(highlight) and lit == bar:  # no color for it: the others step back instead
		bar = Color(bar, bar.a * 0.45)
	var grid = _color(&"grid", Color(ink, 0.15))
	var middle = f.get_ascent(s) - f.get_height(s) / 2
	for t in _ticks:
		var p = roundf(_to(t)) + 0.5
		var text = _tick_text(t)
		if horizontal:
			draw_line(Vector2(p, _plot.position.y), Vector2(p, _plot.end.y), grid, 1.0)
			draw_string(f, Vector2(p - _wide(text, f, s) / 2, _plot.end.y + PAD + f.get_ascent(s)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, ink)
		else:
			draw_line(Vector2(_plot.position.x, p), Vector2(_plot.end.x, p), grid, 1.0)
			draw_string(f, Vector2(_plot.position.x - PAD * 1.5 - _wide(text, f, s), p + middle), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, ink)
	var keys = data.keys()
	var place = (_plot.size.y if horizontal else _plot.size.x) / keys.size()
	var every = _label_step(keys, place, f, s)
	var free := INF  # where the last written name starts
	for i in range(keys.size() - 1, -1, -1):
		var r = _bars[i]
		var c = color_of(keys[i], lit if highlight != "" and str(keys[i]) == highlight else bar)
		if i == _at:
			c = _color(&"bar_hover", c.lerp(Color(strong, 1.0), 0.2))
		var under = value_of(keys[i]) < 0.0
		_draw_bar(r, c, under)
		if _shows(i):
			_draw_value(r, value_text(value_of(keys[i])), place, under, f, s, strong)
		if !show_labels:
			continue
		if horizontal:
			var wide = _plot.position.x - PAD * 1.5
			var text = _fit(str(keys[i]), minf(wide, size.x * 0.4), f, s)
			draw_string(f, Vector2(0, r.get_center().y + middle), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, ink)
		elif (keys.size() - 1 - i) % every == 0:  # counted from the last one, the newest
			var text = _fit(str(keys[i]), place * every - 2.0, f, s)
			var x = clampf(r.get_center().x - _wide(text, f, s) / 2, 0, maxf(size.x - _wide(text, f, s), 0))
			if x + _wide(text, f, s) + 4.0 > free:  # the last one was moved in from the edge
				continue
			free = x
			draw_string(f, Vector2(x, size.y - f.get_descent(s)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, ink)
	var zero = roundf(_to(0.0)) + 0.5
	if show_grid or _low < 0.0:
		var axis = _color(&"axis", Color(ink, 0.4))
		if horizontal:
			draw_line(Vector2(zero, _plot.position.y), Vector2(zero, _plot.end.y), axis, 1.0)
		else:
			draw_line(Vector2(_plot.position.x, zero), Vector2(_plot.end.x, zero), axis, 1.0)
	if has_focus() and _at >= 0:
		draw_rect(_bars[_at].grow(3.0), strong, false, 2.0)

## Names that don't fit next to each other: every second one is shown, or every third, and so on.
func _label_step(keys:Array, place:float, f:Font, s:int) -> int:
	var wide = keys.reduce(func(m, k): return maxf(m, _wide(str(k), f, s)), 0.0) + 6.0
	wide += maxf(wide - place, 0.0) / 2  # the last one is moved in from the edge
	return clampi(ceili(wide / place), 1, maxi(ceili(keys.size() / 2.0), 1)) if keys.size() > 7 else 1

## Round at its end, square where it starts.
func _draw_bar(r:Rect2, c:Color, under:bool) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var box = StyleBoxFlat.new()
	box.bg_color = c
	var round_ = int(minf(_constant(&"corner_radius", 4), minf(r.size.x if horizontal else r.size.y, (r.size.y if horizontal else r.size.x) / 3)))
	if horizontal:
		box.corner_radius_top_left = round_ if under else 0
		box.corner_radius_bottom_left = round_ if under else 0
		box.corner_radius_top_right = 0 if under else round_
		box.corner_radius_bottom_right = 0 if under else round_
	else:
		box.corner_radius_top_left = 0 if under else round_
		box.corner_radius_top_right = 0 if under else round_
		box.corner_radius_bottom_left = round_ if under else 0
		box.corner_radius_bottom_right = round_ if under else 0
	draw_style_box(box, r)

func _draw_value(r:Rect2, text:String, place:float, under:bool, f:Font, s:int, c:Color) -> void:
	var wide = _wide(text, f, s)
	var at := Vector2()
	if horizontal:
		if f.get_height(s) > place + 4.0:
			return
		at = Vector2(r.position.x - PAD - wide if under else r.end.x + PAD, r.get_center().y + f.get_ascent(s) - f.get_height(s) / 2)
	else:
		if wide > place and show_values == Values.ALL:
			return
		at = Vector2(clampf(r.get_center().x - wide / 2, 0, maxf(size.x - wide, 0)), r.end.y + f.get_ascent(s) if under else r.position.y - 2.0 - f.get_descent(s))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
