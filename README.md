# Godot CG

Charts and graphs for Godot 4.6, in GDScript, as nodes you drop into a scene: a bar chart, and a pie chart that can be a
ring. They follow your theme, work with the mouse and the keyboard, and describe themselves to screen readers.

![Bar charts, a pie and a ring](images/demo-light.png)

## Install

Copy `addons/godot_cg` into your project's `addons` folder. There's nothing to turn on: `CGBarChart` and `CGPieChart` are in
the Create Node dialog.

## Use

Fill in `data` in the inspector, or in code:

```gdscript
$Earned.data = {"Fri": 82, "Sat": 221.5, "Today": 85}
$Earned.prefix = "$"
$Earned.decimals = 2

$Earned.set_value("Today", 91.5)                 # one value
$Earned.set_value("Refunds", 12, Color.CRIMSON)  # with a color of its own
```

Every chart has:

- `data`: `{label: value}` or `{label: [value, color]}`, shown in that order. Each label can be there once. It's copied, so
  change it with `set_value`, `remove_value` and `clear`.
- `prefix`, `suffix` and `decimals`, or `format`, a function that writes a value your way
- `empty_text`, for when there's nothing to show
- the signals `hovered(label)` and `selected(label)`, and a tooltip with the value
- the keyboard, once you set `focus_mode` to All: arrows walk along the parts, and Enter chooses one
- `describe()`, the chart in words. It's also given to screen readers, unless you write an `accessibility_description`.

### CGBarChart

- `highlight`: the label of the bar that stands out
- `show_values`: no values, only the highlighted one's, or all
- `show_grid` and `grid_lines`: a scale at round numbers
- `max_value`: a fixed end of the scale, to compare charts
- `horizontal`: bars that lie down, better for long names

Values below zero go the other way. When names don't fit next to each other, only some are written, always with the last one.

### CGPieChart

- Values can be anything: the shares come from their total. Those of 0 and less are left out.
- `hole`: 0 is a pie, 0.6 a ring. `center_text` and `center_note` go in a ring's middle.
- `legend`: to the right, below, or none. `legend_values` shows values there instead of shares.
- `max_slices`: with more values than this, 8 at most, the smallest become one gray slice, "Other"

## Style

Set these in your theme on the type `CGBarChart` or `CGPieChart`, or on `CGChart` for both. A chart's `theme_type_variation`
is looked at first. What you leave out has a default that suits a light or a dark background, whichever your labels are for.

| | Both | `CGBarChart` | `CGPieChart` |
|---|---|---|---|
| Colors | `label`, `value` | `bar`, `bar_highlight`, `bar_hover`, `grid`, `axis` | `slice_1` to `slice_8`, `other` |
| Constants | | `corner_radius`, `max_bar_width`, `gap` (percent of a bar's place) | `gap` (pixels) |
| Fonts | `font`, `font_size` | | `center_font_size` |

The default slice colors are in an order that keeps neighbors apart for people who are color-blind.

## Test

```sh
GODOT=/path/to/godot-4.6 tests/run.sh
```

Open the project and run it for the demo.

## License

MIT.
