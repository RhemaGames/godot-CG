@tool
@abstract
class_name CGChart
extends Control
## What every chart shares: its data, how a value is written, its colors, and what the mouse and the keyboard point at.
##
## Colors, fonts and sizes come from the theme. A name is looked for under the chart's [member Control.theme_type_variation],
## then its own type ([code]CGBarChart[/code] or [code]CGPieChart[/code]), then [code]CGChart[/code].

## The mouse or the keyboard points at another part of the chart, or at none ([code]""[/code]).
signal hovered(label:String)
## A part of the chart was clicked, or chosen with Enter or Space.
signal selected(label:String)

## For a light and a dark background. Neighbors stay apart for people who are color-blind too, so keep the order.
const LIGHT:Array[Color] = [Color("257de0"), Color("f47230"), Color("00b894"), Color("f2a600"), Color("ee7fac"), Color("008a17"), Color("6a4ce2"), Color("ec4647")]
const DARK:Array[Color] = [Color("338ced"), Color("e76624"), Color("00a888"), Color("d28e05"), Color("e24d8b"), Color("0aac23"), Color("9887ef"), Color("eb6263")]

## What's shown, in this order: [code]{"Sat": 12.5}[/code], or [code]{"Sat": [12.5, Color.RED]}[/code] for a color of its own.
## It's copied: to change one value later, use [method set_value].
@export var data:Dictionary = {}:
	set(v):
		data = v.duplicate(true)
		_changed()

@export_group("Values")
## Before each value, such as [code]$[/code].
@export var prefix := "":
	set(v):
		prefix = v
		_changed()
## After each value, such as [code] h[/code].
@export var suffix := "":
	set(v):
		suffix = v
		_changed()
## How many decimals. -1 shows up to two, only those it needs. Set 2 for money.
@export_range(-1, 6) var decimals := -1:
	set(v):
		decimals = v
		_changed()

@export_group("")
## Shown in the middle when there's nothing to draw.
@export var empty_text := "":
	set(v):
		empty_text = v
		queue_redraw()

## Writes a value in your own way: [code]func(value:float) -> String[/code]. It replaces the prefix, suffix and decimals.
var format := Callable():
	set(v):
		format = v
		_changed()

var _stale := true  # the layout has to be worked out again
var _at := -1       # the part pointed at
var _told := ""     # the description this chart gave itself

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS

#### Data

## Sets one value, and its color if one is given. A label that's new goes last.
func set_value(label:String, value:float, color = null) -> void:
	data[label] = [value, color] if color is Color else value
	_changed()

func remove_value(label:String) -> void:
	data.erase(label)
	_changed()

func clear() -> void:
	data.clear()
	_changed()

## A label's value. 0 if it has none, or one that isn't a number.
func value_of(label) -> float:
	var v = data.get(label)
	if v is Array:
		v = v[0] if !v.is_empty() else null
	return float(v) if (v is int or v is float) and is_finite(v) else 0.0

## The color a label was given, or [param other].
func color_of(label, other:Color) -> Color:
	var v = data.get(label)
	return v[1] if v is Array and v.size() > 1 and v[1] is Color else other

## A value as people read it: [code]$1,250.50[/code].
func value_text(value:float) -> String:
	if format.is_valid():
		return str(format.call(value))
	return _number(value, decimals)

## The whole chart in words, for a screen reader or a table next to it.
func describe() -> String:
	return ", ".join(data.keys().map(func(k): return "%s: %s" % [k, value_text(value_of(k))]))

func _number(value:float, places:int) -> String:
	var a = absf(value)
	var s = String.num(a, 2) if places < 0 else String.num(a, places).pad_decimals(places)
	if places < 0 and s.contains("."):
		s = s.rstrip("0").rstrip(".")
	var whole = s.get_slice(".", 0)
	for i in range(whole.length() - 3, 0, -3):
		whole = whole.insert(i, ",")
	var out = whole + ("." + s.get_slice(".", 1) if s.contains(".") else "")
	return ("-" if value < 0.0 and out.trim_prefix("0").lstrip(".0") != "" else "") + prefix + out + suffix

#### The theme

func _color(name_:StringName, other:Color) -> Color:
	for t in _types():
		if has_theme_color(name_, t):
			return get_theme_color(name_, t)
	return other

func _constant(name_:StringName, other:int) -> int:
	for t in _types():
		if has_theme_constant(name_, t):
			return get_theme_constant(name_, t)
	return other

func _font() -> Font:
	for t in _types():
		if _sets(func(theme_): return theme_.get_font_list(t).has("font")):
			return get_theme_font(&"font", t)
	return get_theme_font(&"font", &"Label")

func _font_size(name_:StringName = &"font_size", other := 0) -> int:
	for t in _types():
		if _sets(func(theme_): return theme_.get_font_size_list(t).has(name_)):
			return get_theme_font_size(name_, t)
	return other if other > 0 else get_theme_font_size(&"font_size", &"Label")

## True if a theme that counts here has it. has_theme_font and has_theme_font_size say yes to every name, for the theme's default font.
func _sets(has:Callable) -> bool:
	var n:Node = self
	while n is Control or n is Window:
		if n.theme != null and has.call(n.theme):
			return true
		n = n.get_parent()
	var project = ThemeDB.get_project_theme()
	return project != null and has.call(project)

func _types() -> Array:
	var own = StringName(get_script().get_global_name())
	return [own, &"CGChart"] if theme_type_variation.is_empty() else [theme_type_variation, own, &"CGChart"]

## The text's color. Labels' own when the theme says nothing about charts.
func _ink() -> Color:
	return _color(&"label", get_theme_color(&"font_color", &"Label"))

## Light text means a dark background.
func _palette() -> Array[Color]:
	return DARK if _ink().get_luminance() > 0.5 else LIGHT

#### Drawing

@abstract func _draw_chart() -> void
## The part at a place: its number, or -1.
@abstract func part_at(at:Vector2) -> int
## The label of each part, in order.
@abstract func parts() -> Array

func _changed() -> void:
	_stale = true
	if _at >= data.size():
		_at = -1
	var was = accessibility_description
	if was == "" or was == _told:  # yours stays
		_told = describe()
		accessibility_description = _told
	queue_redraw()

func _is_empty() -> bool:
	return data.is_empty()

func _draw() -> void:
	if _is_empty():
		if empty_text != "":
			var f = _font()
			var s = _font_size()
			var t = _fit(empty_text, size.x, f, s)
			draw_string(f, Vector2(0, (size.y - f.get_height(s)) / 2 + f.get_ascent(s)), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, s, _ink())
		return
	_draw_chart()

## A text cut to a width, with "…".
static func _fit(text:String, width:float, f:Font, s:int) -> String:
	if _wide(text, f, s) <= width:
		return text
	while text != "" and _wide(text + "…", f, s) > width:
		text = text.left(-1)
	return text.strip_edges(false) + "…" if text != "" else ""

static func _wide(text:String, f:Font, s:int) -> float:
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x

func _notification(what:int) -> void:
	match what:
		NOTIFICATION_RESIZED, NOTIFICATION_THEME_CHANGED:
			_stale = true
			queue_redraw()
		NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_EXIT:
			_point(-1)

func _get_minimum_size() -> Vector2:
	return Vector2(80, 60)

#### The mouse and the keyboard

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(part_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i = part_at(event.position)
		if i >= 0:
			selected.emit(str(parts()[i]))
	elif has_focus() and !_is_empty():  # with focus_mode on All: arrows walk along the parts, and leave at the ends
		var step = int(event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_down", true)) \
				- int(event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_up", true))
		if step != 0:
			var to = _at + step if _at >= 0 else (0 if step > 0 else parts().size() - 1)
			if to >= 0 and to < parts().size():
				_point(to)
				accept_event()
		elif _at >= 0 and event.is_action_pressed(&"ui_accept"):
			selected.emit(str(parts()[_at]))
			accept_event()

func _point(i:int) -> void:
	if i == _at:
		return
	_at = i
	queue_redraw()
	hovered.emit(str(parts()[i]) if i >= 0 else "")

func _get_tooltip(at:Vector2) -> String:
	var i = part_at(at)
	return _tip(i) if i >= 0 else tooltip_text

func _tip(i:int) -> String:
	var k = parts()[i]
	return "%s: %s" % [k, value_text(value_of(k))]
