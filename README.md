# Valeria

Valeria is a UI library for Roblox scripts, in the style of Linoria and Orion. It works on PC and mobile.

## Usage

```lua
local Valeria = loadstring(game:HttpGet("https://raw.githubusercontent.com/d4vestein/Valeria/main/dist/Valeria.lua"))()

local Window = Valeria:CreateWindow({ Title = "My Hub", Subtitle = "v1.0" })
local Tab = Window:AddTab("Main", "house")
local Group = Tab:AddGroupbox("Player")

Group:AddToggle("GodMode", {
	Text = "God mode",
	Default = false,
	Callback = function(value)
		print("God mode:", value)
	end,
})

Group:AddSlider("Speed", { Text = "Walk speed", Min = 16, Max = 200, Default = 16, Rounding = 1 })

Valeria:Notify({ Title = "My Hub", Text = "Loaded", Duration = 4, Type = "Success" })
```

The full API is described in [API.md](API.md).

## Features

- Window with dragging, minimizing, a toggle key and a floating toggle button on touch devices.
- Tabs and two-column groupboxes. On narrow screens the layout switches to a tab strip and a single column.
- Elements: Label, Button, Toggle, Slider, Dropdown (single and multi), Input, Keybind and ColorPicker.
- Lucide icons on tabs, the window badge and notifications (1573 icons, downloaded once on first use).
- A player card with avatar and name at the bottom of the sidebar.
- Notifications with Info, Success, Warning and Error styles.
- Config save, load, delete and list, through the executor file functions.
- Elegant visual style: title badge, background and accent gradients, hover and press feedback and short animations.
- Themes: Default, Midnight, Rose and Light, plus custom themes.
- Every executor function is checked before use, so missing functions never stop the library from loading.

## Project layout

| Path | Content |
| --- | --- |
| `src/` | Library source, one module per file. |
| `dist/Valeria.lua` | Single-file bundle built from `src/`. This is the file that scripts load. |
| `build.py` | Bundler. Rejects comments in `src/` and unknown `require` calls. |
| `tests/` | Luau test suites, a minimal Roblox mock, a layout preview renderer and an executor self-test. `tests/lucide/` holds a few Lucide SVGs (ISC license) used only to draw icons in previews. |

## Development

Requirements: Python 3, the standalone Luau runtime (`luau`, `luau-analyze`) and Pillow for previews.

```
python3 build.py            # builds dist/Valeria.lua
python3 tests/run.py        # runs every test suite against the Roblox mock
python3 tests/preview.py    # renders layout previews to tests/preview/*.png
```

Rebuild and commit `dist/Valeria.lua` after every change in `src/`, because scripts load that file directly.

## Testing on a real executor

The mock tests verify logic only. To check rendering and executor behavior, run this in your executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/d4vestein/Valeria/main/tests/executor.lua"))()
```

The self-test builds a window with every element, checks layout, values, themes, notifications and configs, and prints a pass or fail report. When the executor supports `setclipboard`, the report is also copied to the clipboard.

## Status

Version 0.10.2: content scaled to 85% on phones (window keeps its size, `Scale` option), no flicker when minimizing, Lucide icons, player card, typed notifications, and an elegant visual style: a title badge, soft background gradient, accent gradients, hover and press feedback, opening and tab animations, and refined typography.

| Executor | Device | Self-test |
| --- | --- | --- |
| Delta 1.0.750.2046 | Mobile, touch only, 750x390 (GUI area 750x332 below the top bar) | 27 of 27 passed on 0.8.1 and on 0.9.0; 30 of 30 on 0.10.2, including Lucide icon images loading |

The self-test does not cover how dragging and tapping feel by hand. For that, run the manual test, follow the six numbered groupboxes, then press "Copy report":

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/d4vestein/Valeria/main/tests/manual.lua"))()
```
