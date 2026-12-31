extends Control
## Every chart, in light and dark. OUT=folder saves a picture of each and quits.

func _ready() -> void:
	%Hours.data = _month()
	for chart in find_children("*", "CGChart"):
		chart.selected.connect(func(label): %Said.text = "Clicked " + label)
	if OS.get_environment("OUT") != "":
		for dark in [false, true]:
			_on_dark_toggled(dark)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT").path_join("demo-%s.png" % ("dark" if dark else "light")))
		get_tree().quit()

## 30 days, to show how names make room
func _month() -> Dictionary:
	var out = {}
	for i in 30:
		out["Dec %d" % (i + 1)] = 30 + (i * 37) % 53 + (40 if i % 7 in [5, 6] else 0)
	return out

func _on_dark_toggled(on:bool) -> void:
	var t = Theme.new()
	t.set_color("font_color", "Label", Color("e8efee") if on else Color("33443f"))
	t.set_color("value", "CGChart", Color.WHITE if on else Color("12201d"))
	t.set_color("bar", "CGBarChart", Color("4d6f69") if on else Color("95a7a5"))
	t.set_color("bar_highlight", "CGBarChart", Color("9ee0d2") if on else Color("143c37"))
	t.set_constant("corner_radius", "CGBarChart", 6)
	theme = t
	%Back.color = Color("14201d") if on else Color.WHITE
