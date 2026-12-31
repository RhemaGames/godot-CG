extends SceneTree
## The charts' numbers, places and input. No display needed.
var fails := 0
var checks := 0

func ok(what:String, cond:bool, detail = "") -> void:
	checks += 1
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", what, str(detail) if !cond else ""])
	if !cond: fails += 1

func near(a:float, b:float) -> bool: return absf(a - b) < 0.01

func add(chart:Control, s := Vector2(400, 200)) -> Control:
	root.add_child(chart)
	chart.size = s
	return chart

func _init():
	await process_frame
	await values()
	await bars()
	await pies()
	await input()
	print("SUMMARY %d checked, %d failed" % [checks, fails])
	quit(1 if fails else 0)

func values() -> void:
	var c = add(CGBarChart.new())
	c.prefix = "$"
	for x in [[1250.5, "$1,250.5"], [12.0, "$12"], [0, "$0"], [-3.25, "-$3.25"], [1234567, "$1,234,567"], [100, "$100"], [-0.001, "$0"], [999.999, "$1,000"]]:
		ok("%s is written %s" % x, c.value_text(x[0]) == x[1], c.value_text(x[0]))
	c.decimals = 1
	ok("a set number of decimals", c.value_text(5) == "$5.0", c.value_text(5))
	c.decimals = 2
	ok("money", c.value_text(1250.5) == "$1,250.50", c.value_text(1250.5))
	c.format = func(v): return "%d min" % v
	ok("your own way", c.value_text(5) == "5 min")
	var mine = {"a": 1}
	c.data = mine
	c.set_value("b", 2, Color.RED)
	ok("the data is copied", mine == {"a": 1} and c.data.size() == 2)
	ok("a color of its own", c.color_of("b", Color.BLUE) == Color.RED and c.color_of("a", Color.BLUE) == Color.BLUE)
	ok("in words", c.accessibility_description == "a: 1 min, b: 2 min", c.accessibility_description)
	c.accessibility_description = "Mine"
	c.set_value("a", 4)
	ok("your own words stay", c.accessibility_description == "Mine")
	c.data = {"nan": NAN, "inf": INF, "text": "x", "none": [], "null": null}
	ok("what isn't a number is 0", c.data.keys().all(func(k): return c.value_of(k) == 0.0))
	await process_frame
	c.free()

func bars() -> void:
	for x in [[100, 4, 25], [221.5, 4, 100], [7, 5, 2], [0.9, 3, 0.5], [0, 4, 1], [1e7, 5, 2e6]]:
		ok("a round step for %s in %s" % [x[0], x[1]], near(CGBarChart.nice_step(x[0], x[1]), x[2]), CGBarChart.nice_step(x[0], x[1]))
	var c = add(CGBarChart.new())
	c.show_labels = false
	c.data = {"a": 50, "b": 100, "c": 0, "d": 0.001}
	var b = c.bars()
	ok("the biggest fills it, half is half", near(b[1].size.y, 200) and near(b[0].size.y, 100), b)
	ok("0 has no bar, very little is still seen", b[2].size.y == 0.0 and near(b[3].size.y, 2), b)
	ok("on one line", near(b[0].end.y, 200) and near(b[1].end.y, 200) and near(b[3].end.y, 200))
	c.max_value = 200
	ok("a set end of the scale", near(c.bars()[1].size.y, 100))
	c.data = {"a": 500}
	ok("more than the scale stays inside", near(c.bars()[0].size.y, 200))
	c.max_value = 0
	c.data = {"up": 30, "down": -10}
	b = c.bars()
	ok("below zero hangs under the line", near(b[0].end.y, b[1].position.y) and near(b[0].size.y, 150) and near(b[1].size.y, 50), b)
	c.data = {"a": -5, "b": -10}
	ok("only below zero", near(c.bars()[1].size.y, 200) and near(c.bars()[1].position.y, 0), c.bars())
	c.show_grid = true
	c.data = {"a": 87}
	ok("the scale ends at round numbers", c.ticks()[0] == 0.0 and c.ticks()[-1] == 100.0, c.ticks())
	c.data = {"a": 0}
	ok("only zeros", c.ticks().size() >= 2 and c.bars()[0].size.y == 0.0, c.ticks())
	c.horizontal = true
	c.show_labels = true
	c.data = {"a very long name that has no room here at all, whatever happens": 5, "b": 10}
	b = c.bars()
	ok("lying down", near(b[0].position.x, b[1].position.x) and near(b[1].size.x, b[0].size.x * 2) and b[1].end.x <= 400, b)
	ok("a long name leaves room for the bars", b[1].size.x > 180, b)
	for s in [Vector2(400, 200), Vector2(80, 60), Vector2(1, 1), Vector2(0, 0)]:
		for h in [true, false]:
			c.horizontal = h
			c.size = s
			await process_frame
	ok("tiny sizes", c.bars().all(func(r): return r.is_finite() and r.size.x >= 0 and r.size.y >= 0), c.bars())
	var t = Theme.new()
	t.set_constant("max_bar_width", "CGBarChart", 10)
	t.default_font_size = 16
	c.theme = t
	ok("a default size isn't the chart's own", c._font_size(&"center_font_size", 30) == 30)
	t.set_font_size("center_font_size", "CGChart", 22)
	ok("the theme's own size", c._font_size(&"center_font_size", 30) == 22)
	c.horizontal = false
	c.size = Vector2(400, 200)
	await process_frame
	ok("the theme decides the width", near(c.bars()[0].size.x, 10), c.bars())
	c.clear()
	ok("nothing to show", c.bars().is_empty() and c.part_at(Vector2(5, 5)) == -1)
	await process_frame
	c.free()

func pies() -> void:
	var c = add(CGPieChart.new())
	c.data = {"a": 1, "b": 3, "none": 0, "less": -4, "odd": NAN}
	var s = c.slices()
	ok("shares of the total, only for what there is", s.size() == 2 and near(s[0].share, 0.25) and near(s[1].share, 0.75), s)
	ok("clockwise from the top, all the way round", s[0].from == 0.0 and near(s[0].to, TAU / 4) and s[1].to == TAU, s)
	c.legend = CGPieChart.Legend.NONE
	c.size = Vector2(200, 200)
	ok("which slice is where", c.part_at(Vector2(150, 50)) == 0 and c.part_at(Vector2(50, 50)) == 1 and c.part_at(Vector2(2, 2)) == -1)
	c.hole = 0.5
	ok("a ring's middle is no slice", c.part_at(Vector2(110, 90)) == -1 and c.part_at(Vector2(160, 40)) == 0)
	ok("small shares", CGPieChart.share_text(0.001) == "<1%" and CGPieChart.share_text(0.354) == "35%" and CGPieChart.share_text(1.0) == "100%")
	var many = {}
	for i in 12: many["n%d" % i] = i + 1
	c.data = many
	s = c.slices()
	ok("the smallest become Other", s.size() == 8 and s[-1].label == "Other" and s[-1].value == 1 + 2 + 3 + 4 + 5 and s[0].label == "n5", s.map(func(x): return [x.label, x.value]))
	ok("eight colors, none twice", s.map(func(x): return x.color).reduce(func(d, x): d[x] = 1; return d, {}).size() == 8)
	for legend in [0, 1, 2]:
		for size_ in [Vector2(400, 200), Vector2(80, 60), Vector2(1, 1)]:
			c.legend = legend
			c.size = size_
			await process_frame
	ok("tiny sizes", c.slices().size() == 8)
	for x in [[0.0, TAU, 0.0], [0.0, 0.0001, 2.0], [0.0, 5.0, 2.0], [1.0, 1.3, 40.0]]:
		for hole in [0.0, 30.0, 95.0]:
			var o = CGPieChart.outline(x[0], x[1], x[2], 100.0, hole)
			var all = o.outer + o.inner
			ok("a slice from %s to %s, hole %s" % [x[0], x[1], hole], o.outer.size() > 2 and !o.inner.is_empty() and Array(all).all(func(p): return p.is_finite() and p.length() < 100.01), o)
	c.data = {"all": 5}
	await process_frame
	ok("one value is the whole ring", near(c.slices()[0].to - c.slices()[0].from, TAU))
	c.data = {"a": 0}
	c.empty_text = "Nothing yet"
	await process_frame
	ok("nothing to show", c.parts().is_empty() and c.part_at(Vector2(5, 5)) == -1)
	c.free()

func input() -> void:
	var c = add(CGBarChart.new())
	c.data = {"a": 1, "b": 2, "c": 3, "d": 4}
	c.focus_mode = Control.FOCUS_ALL
	var over = []
	var chosen = []
	c.hovered.connect(func(l): over.append(l))
	c.selected.connect(func(l): chosen.append(l))
	var move = InputEventMouseMotion.new()
	move.position = Vector2(150, 5)
	c._gui_input(move)
	c._gui_input(move)
	ok("pointing at a bar's place, once", over == ["b"], over)
	ok("the tooltip has the value", c._get_tooltip(Vector2(150, 5)) == "b: 2", c._get_tooltip(Vector2(150, 5)))
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(350, 100)
	c._gui_input(click)
	ok("a click", chosen == ["d"], chosen)
	c.grab_focus()
	for a in ["ui_right", "ui_accept"]:
		var key = InputEventAction.new()
		key.action = a
		key.pressed = true
		c._gui_input(key)
	ok("the keyboard", over[-1] == "c" and chosen == ["d", "c"], [over, chosen])
	c.data = {"a": 1}
	ok("fewer bars: nothing is pointed at", c._at == -1)
	await process_frame
	c.free()
