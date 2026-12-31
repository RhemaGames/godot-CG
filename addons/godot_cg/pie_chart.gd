@tool
@icon("icon_pie.svg")
class_name CGPieChart
extends CGChart
## Parts of a whole, as a pie or a ring. The values can be anything: each part's share is worked out from their total.
##
## Theme colors: [code]slice_1[/code] to [code]slice_8[/code], [code]other[/code], [code]label[/code], [code]value[/code].
## Constant: [code]gap[/code] (pixels between slices). Font: [code]font[/code], [code]font_size[/code],
## [code]center_font_size[/code].

enum Legend { NONE, RIGHT, BOTTOM }

## How much of the middle is open: 0 is a pie, 0.6 a ring.
@export_range(0.0, 0.95, 0.01) var hole := 0.0:
	set(v):
		hole = clampf(v, 0.0, 0.95)
		queue_redraw()
## The slices' names, with their shares.
@export var legend := Legend.RIGHT:
	set(v):
		legend = v
		_changed()
## Shows each value in the legend instead of its share.
@export var legend_values := false:
	set(v):
		legend_values = v
		_changed()
## With more values than this, the smallest ones become one gray slice, [member other_text].
@export_range(2, 8) var max_slices := 8:
	set(v):
		max_slices = clampi(v, 2, 8)
		_changed()
@export var other_text := "Other":
	set(v):
		other_text = v
		_changed()

@export_group("Middle")
## In a ring's middle, such as the total.
@export var center_text := "":
	set(v):
		center_text = v
		queue_redraw()
## Smaller, under it.
@export var center_note := "":
	set(v):
		center_note = v
		queue_redraw()

const STEP := 0.05  # radians between the points of a round edge
const SWATCH := 12.0

var _slices := []  # {label, value, share, color, from, to}
var _rows:Array[Rect2] = []  # each slice's place in the legend
var _middle := Vector2()
var _radius := 0.0

func _is_empty() -> bool:
	return slices().is_empty()

func parts() -> Array:
	return slices().map(func(s): return s.label)

## Every slice, clockwise from the top: {label, value, share (0 to 1), color, from, to (radians)}. Values of 0 and less have none.
func slices() -> Array:
	_layout()
	return _slices

func part_at(at:Vector2) -> int:
	_layout()
	for i in _rows.size():
		if _rows[i].has_point(at):
			return i
	var d = at - _middle
	if d.length() > _radius or d.length() < _radius * hole:
		return -1
	var angle = fposmod(d.angle() + PI / 2, TAU)
	for i in _slices.size():
		if angle >= _slices[i].from and angle < _slices[i].to:
			return i
	return -1

func describe() -> String:
	var all = data.keys().filter(func(k): return value_of(k) > 0.0)
	var total = all.reduce(func(sum, k): return sum + value_of(k), 0.0)
	return ", ".join(all.map(func(k): return "%s: %s (%s)" % [k, value_text(value_of(k)), share_text(value_of(k) / total)]))

## "35%", and "<1%" for something too small to round to one.
static func share_text(share:float) -> String:
	return "<1%" if share > 0.0 and share < 0.005 else "%d%%" % roundi(share * 100.0)

func _tip(i:int) -> String:
	return "%s: %s (%s)" % [_slices[i].label, value_text(_slices[i].value), share_text(_slices[i].share)]

func _layout() -> void:
	if !_stale:
		return
	_stale = false
	_slices.clear()
	_rows.clear()
	var keys = data.keys().filter(func(k): return value_of(k) > 0.0)
	var total = keys.reduce(func(sum, k): return sum + value_of(k), 0.0)
	var rest := 0.0
	if keys.size() > max_slices:
		var by_size = keys.duplicate()
		by_size.sort_custom(func(a, b): return value_of(a) > value_of(b))
		for k in by_size.slice(max_slices - 1):
			rest += value_of(k)
			keys.erase(k)
	var pal = _palette()
	for i in keys.size():
		_slices.append({"label": str(keys[i]), "value": value_of(keys[i]), "color": color_of(keys[i], _color("slice_%d" % (i + 1), pal[i]))})
	if rest > 0.0:
		_slices.append({"label": other_text, "value": rest, "color": _color(&"other", Color(_ink(), 0.45))})
	var angle := 0.0
	for s in _slices:
		s.share = s.value / total
		s.from = angle
		angle += s.share * TAU
		s.to = angle
	if !_slices.is_empty():
		_slices[-1].to = TAU
	# The legend first, and the pie in what's left
	var room = Rect2(Vector2.ZERO, size)
	if legend != Legend.NONE and !_slices.is_empty():
		var f = _font()
		var fs = _font_size()
		var high = maxf(f.get_height(fs), SWATCH) + 6.0
		var wide = _slices.reduce(func(m, s): return maxf(m, _wide(s.label, f, fs) + _wide(_beside(s), f, fs)), 0.0) + SWATCH + 8.0 + 14.0
		if legend == Legend.RIGHT:
			wide = minf(wide, size.x * 0.6)
			room.size.x -= wide + 16.0
			room.size.x = minf(room.size.x, room.size.y + maxf(size.x - wide - 16.0 - size.y, 0.0) / 2)
			var y = (size.y - high * _slices.size()) / 2
			for i in _slices.size():
				_rows.append(Rect2(room.end.x + 16.0, y + high * i, wide, high))
		else:
			var columns = clampi(int((size.x + 16.0) / (wide + 16.0)), 1, _slices.size())
			var lines = ceili(float(_slices.size()) / columns)
			wide = minf(wide, size.x)
			var left = (size.x - columns * wide - (columns - 1) * 16.0) / 2
			room.size.y -= lines * high + 10.0
			for i in _slices.size():
				_rows.append(Rect2(left + (i % columns) * (wide + 16.0), room.end.y + 10.0 + (i / columns) * high, wide, high))
	_middle = room.get_center()
	_radius = maxf(minf(room.size.x, room.size.y) / 2 - 1.0, 0.0)
	if legend == Legend.RIGHT:  # against the legend, not floating in the middle of a wide place
		_middle.x = room.end.x - _radius - 1.0

func _beside(s:Dictionary) -> String:
	return value_text(s.value) if legend_values else share_text(s.share)

func _draw_chart() -> void:
	_layout()
	var ink = _ink()
	var strong = _color(&"value", ink)
	var gap = float(_constant(&"gap", 2)) if _slices.size() > 1 else 0.0
	for i in _slices.size():
		var s = _slices[i]
		_draw_slice(s.from, s.to, gap, s.color.lerp(Color(strong, 1.0), 0.2) if i == _at else s.color)
	var f = _font()
	var fs = _font_size()
	var middle = f.get_ascent(fs) - f.get_height(fs) / 2
	for i in _rows.size():
		var s = _slices[i]
		var r = _rows[i]
		var y = r.get_center().y
		var value = _beside(s)
		var end = r.end.x - _wide(value, f, fs)
		draw_rect(Rect2(r.position.x, y - SWATCH / 2, SWATCH, SWATCH), s.color)
		draw_string(f, Vector2(r.position.x + SWATCH + 8.0, y + middle), _fit(s.label, end - r.position.x - SWATCH - 16.0, f, fs), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, strong if i == _at else ink)
		draw_string(f, Vector2(end, y + middle), value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, strong)
	if hole > 0.0:
		_draw_middle(f, fs, strong, ink)

func _draw_middle(f:Font, small:int, strong:Color, ink:Color) -> void:
	var wide = _radius * hole * 1.7
	var big = _font_size(&"center_font_size", roundi(small * 1.6))
	var high = (f.get_height(big) if center_text != "" else 0.0) + (f.get_height(small) if center_note != "" else 0.0)
	var y = _middle.y - high / 2
	for t in [[center_text, big, strong], [center_note, small, ink]]:
		if t[0] == "":
			continue
		var text = _fit(t[0], wide, f, t[1])
		draw_string(f, Vector2(_middle.x - _wide(text, f, t[1]) / 2, y + f.get_ascent(t[1])), text, HORIZONTAL_ALIGNMENT_LEFT, -1, t[1], strong if t[1] == big else ink)
		y += f.get_height(t[1])

## One slice, with straight gaps that are as wide at the middle as at the edge.
func _draw_slice(from:float, to:float, gap:float, c:Color) -> void:
	var edge = outline(from, to, gap + 1.5 if gap > 0.0 else 0.0, _radius, _radius * hole)  # the smooth edge takes 1.5
	if edge.outer.size() < 2:
		return
	var n = edge.outer.size()
	for i in n - 1:  # strips, so no shape has to be cut in triangles, however thin or round it is
		var a = edge.inner[mini(i, edge.inner.size() - 1)]
		var b = edge.inner[mini(i + 1, edge.inner.size() - 1)]
		var strip = PackedVector2Array([a, edge.outer[i], edge.outer[i + 1]]) if a.is_equal_approx(b) else PackedVector2Array([a, edge.outer[i], edge.outer[i + 1], b])
		for j in strip.size():
			strip[j] += _middle
		draw_primitive(strip, PackedColorArray([c]), PackedVector2Array())
	var around = edge.outer.duplicate()  # smooth edges
	var back = edge.inner.duplicate()
	back.reverse()
	if to - from >= TAU - 0.0001:
		_smooth(around, c)
		if hole > 0.0:
			_smooth(back, c)
		return
	around.append_array(back)
	around.append(around[0])
	_smooth(around, c)

func _smooth(line:PackedVector2Array, c:Color) -> void:
	for i in line.size():
		line[i] += _middle
	if c.a == 1.0:  # see-through colors would show it twice
		draw_polyline(line, c, 1.0, true)

## The points of a slice around (0, 0): {outer, inner}. inner is one point for a pie.
static func outline(from:float, to:float, gap:float, radius:float, hole_radius:float) -> Dictionary:
	var out = {"outer": PackedVector2Array(), "inner": PackedVector2Array()}
	var span = to - from
	if span <= 0.0 or radius <= 0.0:
		return out
	var half = minf(gap / 2, radius * sin(minf(span, PI) / 2) * 0.5)  # a thin slice keeps half of itself
	var points = maxi(ceili(span / STEP), 2) + 1
	var cut = asin(clampf(half / radius, 0.0, 1.0))
	for i in points:
		out.outer.append(Vector2.from_angle(lerpf(from + cut, to - cut, i / float(points - 1)) - PI / 2) * radius)
	var cut_in = asin(clampf(half / hole_radius, 0.0, 1.0)) if hole_radius > 0.0 else PI
	if hole_radius > 0.0 and cut_in < span / 2:
		for i in points:
			out.inner.append(Vector2.from_angle(lerpf(from + cut_in, to - cut_in, i / float(points - 1)) - PI / 2) * hole_radius)
	else:
		var tip = half / maxf(sin(minf(span, PI) / 2), 0.0001) if half > 0.0 else 0.0
		out.inner.append(Vector2.from_angle((from + to) / 2 - PI / 2) * maxf(tip, hole_radius))
	return out
