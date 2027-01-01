# Valeria API

Valeria is a modular UI library for Roblox scripts. Its API follows the Linoria/Orion style: a window contains tabs, tabs contain groupboxes, and groupboxes contain elements.

Each section below is marked with its status. Sections marked **Planned** describe the intended design and are not implemented yet.

## Loading

```lua
local Valeria = loadstring(game:HttpGet("<url>"))()
```

Running the script a second time automatically unloads the previous instance, so only one Valeria interface exists at any moment. The only global that Valeria creates is `Valeria` inside `getgenv()`.

## Window (Implemented)

```lua
local Window = Valeria:CreateWindow({
	Title = "Valeria",
	Subtitle = "v0.10.2",
	ToggleKey = Enum.KeyCode.RightShift,
	Size = UDim2.fromOffset(560, 380),
	ToggleButton = nil,
})
```

| Field | Type | Default | Meaning |
| --- | --- | --- | --- |
| `Title` | string | `"Valeria"` | Main caption in the title bar. |
| `Subtitle` | string | `""` | Smaller caption shown next to the title. |
| `ToggleKey` | EnumItem | `Enum.KeyCode.RightShift` | Key that shows or hides the window. |
| `Size` | UDim2 | `UDim2.fromOffset(560, 380)` | Desired on-screen size. Only the offset values are used. The window shrinks automatically on small screens (at most 92% of the screen width and 85% of the screen height). |
| `Scale` | number | `1` on PC, `0.85` on touch-only devices | Size of the content inside the window: text, rows, spacing, sidebar and icons. The window itself keeps its size, so a smaller scale fits more content. Allowed range 0.5 to 1.5. |
| `Icon` | string or number | none | Lucide icon name or image asset shown in the title badge instead of the title initial. |
| `UserCard` | boolean | `true` | Shows the local player card (avatar, display name and handle) at the bottom of the sidebar. Hidden in the narrow layout. |
| `ToggleButton` | boolean or nil | `nil` | Floating button that shows or hides the window. When `nil`, it appears only on touch-only devices. It starts in the top-right corner. |

An invalid value raises an error that starts with `Valeria:` and names the offending field.

### Window behavior

- The window opens with a short fade and scale animation. Its background fades softly from the surface color at the top to the background color at the bottom.
- The title bar shows a small rounded badge with the first letter or digit of the title, filled with the accent gradient. The badge is hidden when the title contains no letter or digit. A thin accent line fades out along the bottom edge of the title bar.
- The selected tab has a soft accent tint and an accent marker. Groupbox titles carry a small accent marker.

- The title bar can be dragged with the mouse or a finger. The window can never be dragged completely off the screen.
- The minimize button collapses the window to its title bar. The close button destroys the window.
- On touch-only devices, a round floating button appears in the top-right corner, away from the notification area. Tap it to show or hide the window, or drag it to move it. A tap is a touch that moves less than 8 pixels.
- If the screen size changes (rotation, window resize), the window and the button are fitted back onto the screen.

### Window methods

| Method | Description |
| --- | --- |
| `Window:SetVisible(boolean)` | Shows or hides the window. |
| `Window:Toggle()` | Switches between visible and hidden. |
| `Window:SetMinimized(boolean)` | Collapses or expands the window. |
| `Window:SetScale(number)` | Changes the content scale (0.5 to 1.5). The window keeps its on-screen size. |
| `Window:SetPosition(x, y)` | Moves the window, in pixels from the top-left corner. The position is clamped to the screen. |
| `Window:SetTitle(string)` | Changes the title. |
| `Window:SetSubtitle(string)` | Changes the subtitle. |
| `Window:SetToggleKey(EnumItem)` | Changes the toggle key. |
| `Window:Destroy()` | Removes the window and disconnects all of its connections. Safe to call more than once. |

| `Window:AddTab(name, icon)` | Creates a tab and returns it. `icon` is optional (see Icons). The first tab is selected automatically. |
| `Window:SetIcon(icon)` | Changes or removes (`nil`) the title badge icon. |

`Window.Tabs` lists all tabs and `Window.ActiveTab` is the selected one.

## Tabs and groupboxes (Implemented)

```lua
local Tab = Window:AddTab("Main")
local Group = Tab:AddGroupbox("Player", "Left")
```

- On wide windows, tabs appear in a sidebar and each tab page has a left and a right column.
- On narrow windows (under 480 pixels wide, typically a phone in portrait), the sidebar becomes a horizontal, scrollable tab strip and the two columns stack vertically.
- When the page next to the sidebar is narrower than 380 content pixels, the sidebar stays and the two columns stack into one full-width column. Layout decisions use content pixels, so a smaller `Scale` leaves room for more.
- Long tab names and groupbox titles are truncated with an ellipsis.
- A page scrolls vertically when its content is taller than the window.

| Method | Description |
| --- | --- |
| `Tab:Select()` | Selects the tab. |
| `Tab:SetName(string)` | Renames the tab. |
| `Tab:SetIcon(icon)` | Changes or removes (`nil`) the tab icon. |
| `Tab:AddGroupbox(title, side)` | Adds a groupbox to `"Left"` (default) or `"Right"`. Any other side raises an error. |
| `Tab:Destroy()` | Removes the tab and its page. If it was selected, the first remaining tab is selected. |
| `Groupbox:SetTitle(string)` | Changes the title. |
| `Groupbox:Destroy()` | Removes the groupbox. |

`Groupbox.Container` is the frame that holds the elements.

## Library (Implemented)

| Member | Description |
| --- | --- |
| `Valeria:Unload()` | Destroys every window and disconnects every connection. Safe to call more than once. |
| `Valeria.Theme.Set(name)` | Switches the color theme. Built-in themes: `Default`, `Midnight`, `Rose`, `Light`. Returns `false` for an unknown name. |
| `Valeria.Theme.List()` | Returns the sorted names of all themes, including registered ones. |
| `Valeria.Theme.Register(name, colors)` | Adds a custom theme. Missing colors are taken from `Default`. |

Theme gradients are built from the accent pair, except the window background, which fades from `Surface` to `Background`. A theme defines these colors: `Background`, `Surface`, `Element`, `Outline`, `Accent`, `Accent2`, `Text`, `TextDim`, `Success`, `Warning`, `Danger`, `OnAccent`, `Hover`, `Pressed` and `Neutral`. Active parts (toggle tracks, slider fills, the selected tab marker, the notification timer and the floating button) use a gradient from `Accent` to `Accent2`. `OnAccent` is the color of text and knobs drawn on top of the accent. `Hover` and `Pressed` are the row colors under the mouse and while pressed. `Neutral` is the white base that the gradient tints; custom themes normally keep it white. Every built-in theme is tested for readable contrast: at least 4.5:1 for normal text and at least 3:1 for dimmed text and text on the accent color.
| `Valeria.Executor.Has` | Table of detected executor capabilities (`GetHui`, `ProtectGui`, `Files`, `Folders`, `ListFiles`). |
| `Valeria.Version` | Library version string. |

The GUI stays below the Roblox top bar, so windows, the floating button and notifications never sit under the Roblox menu buttons. The GUI is parented to `gethui()` when available, then to `CoreGui`, and finally to the local player's `PlayerGui`. Every executor function is checked before it is used, so a missing function never stops the library from loading.

## Elements

### Label, Button and Toggle (Implemented)

```lua
local Label = Group:AddLabel("Movement options")

local Button = Group:AddButton({
	Text = "Reset character",
	Callback = function() end,
})

local Toggle = Group:AddToggle("GodMode", {
	Text = "God mode",
	Default = false,
	Callback = function(value) end,
})

Toggle:SetValue(true)
Toggle:OnChanged(function(value) end)
print(Valeria.Toggles.GodMode.Value)
```

| Element | Options | Methods |
| --- | --- | --- |
| Label | the text itself (string) | `SetText`, `Destroy` |
| Button | `Text` (required), `Callback` | `SetText`, `Destroy` |
| Toggle | `Text` (required), `Default` (boolean, default `false`), `Callback` | `SetValue`, `OnChanged`, `SetText`, `Destroy`, plus the `Value` field |

Rules:
- A toggle's first argument is its unique index. It is stored in `Valeria.Toggles` under that index. Adding a second toggle with the same index raises an error. The index becomes free again after the toggle is destroyed.
- Unknown option names raise an error, which catches typos such as `Callbck`.
- A callback that raises an error never breaks the interface. The error and its traceback are reported with `warn`.
- A toggle's callback and `OnChanged` handlers run only when the value actually changes, never for the initial `Default`.
- `OnChanged` returns a connection. Call `connection:Disconnect()` to stop listening.
- Destroying a groupbox, a tab or a window also destroys its elements and removes toggles from `Valeria.Toggles`.
- Labels wrap onto several lines. Toggle captions are truncated with an ellipsis.
- Rows light up under the mouse on PC and darken while pressed. Touch devices show only the press feedback, so rows never stay highlighted after a tap.
- Groupbox titles are shown in small capitals to keep the focus on the elements.

### Slider, Dropdown, Input, Keybind and ColorPicker (Implemented)

```lua
local Speed = Group:AddSlider("Speed", {
	Text = "Speed", Min = 16, Max = 200, Default = 16, Rounding = 0, Suffix = " studs",
	Callback = function(value) end,
})

local Mode = Group:AddDropdown("Mode", {
	Text = "Mode", Values = { "A", "B" }, Default = "A", Multi = false,
	Callback = function(value) end,
})

local Name = Group:AddInput("Name", {
	Text = "Name", Default = "", Placeholder = "type here",
	Callback = function(text) end,
})

local Fly = Group:AddKeybind("Fly", {
	Text = "Fly", Default = Enum.KeyCode.F, Mode = "Toggle",
	Callback = function(active) end,
})

local Accent = Group:AddColorPicker("Accent", {
	Text = "Accent", Default = Color3.new(1, 1, 1),
	Callback = function(color) end,
})
```

| Element | Options | Methods and fields |
| --- | --- | --- |
| Slider | `Text`, `Min` and `Max` (required, `Max` must be greater than `Min`), `Default`, `Rounding`, `Suffix`, `Callback` | `Value`, `SetValue`, `OnChanged`, `SetText`, `Destroy` |
| Dropdown | `Text`, `Values` (required, strings or numbers), `Default`, `Multi` (boolean), `Callback` | `Value`, `GetValue`, `SetValue`, `SetValues`, `SetOpen`, `OnChanged`, `SetText`, `Destroy` |
| Input | `Text`, `Default`, `Placeholder`, `Callback` | `Value`, `SetValue`, `OnChanged`, `SetText`, `SetPlaceholder`, `Destroy` |
| Keybind | `Text`, `Default` (EnumItem), `Mode` (`"Toggle"` or `"Hold"`), `Callback` | `Value`, `Key`, `SetKey`, `OnKeyChanged`, `StartListening`, `SetValue`, `OnChanged`, `SetText`, `Destroy` |
| ColorPicker | `Text`, `Default` (Color3), `Callback` | `Value`, `SetValue`, `OnChanged`, `SetText`, `Destroy` |

Behavior notes:
- Every input element is stored in `Valeria.Options` under its index. Duplicate or empty indexes raise an error. Destroying an element frees its index.
- Slider: dragging or tapping the track sets the value. Mouse and touch are both supported. `Rounding` snaps to the nearest multiple. `Default` is clamped into the range. When `Rounding` is zero the slider keeps fractional values and displays two decimals.
- Dropdown: `Default` must be one of `Values`. With `Multi = true`, the value is a table of `index = true` and the list stays open while choosing. Clicking the button opens and closes the list. The list expands inside the layout of the groupbox and shows at most six options at once; longer lists scroll.
- Input: the value is committed when the text box loses focus. The callback runs only when the text actually changed.
- Keybind: `Callback` and `OnChanged` always receive a boolean (active or not). Changing the bound key fires `OnKeyChanged` with the new key instead. `Toggle` mode flips the value on each press. `Hold` mode sets the value to `true` while the key is held. Pressing the keybind button makes it listen for the next keyboard key. Input already processed by the game is ignored.
- ColorPicker: tapping the color swatch opens a palette of preset colors. It changes the color, updates the hex code and fires the callback.
- `OnChanged` returns a connection with `Disconnect`. Callbacks and `OnChanged` handlers run only when a value actually changes.

## Notifications (Implemented)

```lua
local notification = Valeria:Notify({
	Title = "Valeria",
	Text = "Loaded",
	Duration = 5,
})

notification:Dismiss()
```

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `Title` | string | `"Valeria"` | Bold heading. Truncated with an ellipsis when too long. |
| `Text` | string | required | Message body. Wraps onto several lines. |
| `Duration` | number | `5` | Seconds before the notification closes by itself. Must be positive. |
| `Type` | string | none | `"Info"`, `"Success"`, `"Warning"` or `"Error"`. Adds a matching icon (`info`, `circle-check`, `triangle-alert`, `circle-x`) and colors the icon and the timer bar. |
| `Icon` | string or number | none | Any icon (see Icons). Replaces the icon chosen by `Type`. |

Behavior notes:
- Notifications stack in the bottom-right corner, newest at the bottom, and are drawn above every window.
- A thin bar at the bottom shrinks to show the remaining time.
- Tapping or clicking a notification closes it immediately.
- At most five notifications are visible. Adding a sixth closes the oldest one.
- On screens narrower than 304 pixels, the notifications shrink to fit.
- `Valeria:Unload()` closes every notification. Calling `Notify` after `Unload` raises an error.

## Icons (Implemented)

Tabs, the window badge and notifications accept an icon.

```lua
Window:AddTab("Combat", "swords")
Window:AddTab("Visuals", "eye")
Window:AddTab("Settings", "rbxassetid://1234567")
Valeria:CreateWindow({ Title = "My Hub", Icon = "zap" })
```

An icon is one of:
- A [Lucide](https://lucide.dev/icons) icon name, such as `"swords"`. Names are case-insensitive and may start with `lucide:`.
- An image asset: `"rbxassetid://123"`, a plain number such as `123`, or `rbxasset://` and `rbxthumb://` content.
- A name registered with `Valeria.Icons.Register`.

How Lucide icons are loaded:
- Valeria downloads the Lucide sprite-sheet index published by the Rayfield project (Apache-2.0), pinned to one commit, the first time a Lucide name is used. Nothing is downloaded when no Lucide icon is used.
- The index contains 1573 icons from a Lucide release of late 2024. A few icons renamed later are mapped to their older names: `house`, `chart-bar`, `chart-line`, `chart-pie` and `chart-column`. Icons added to Lucide after that release are not available.
- If the download fails, a single warning is shown and every tab and notification is shown without an icon. Asset icons and registered icons keep working.
- An unknown name shows one warning and the element is shown without that icon. An argument that is not a string or number raises an error.
- Icons take the theme colors: dim for unselected tabs, accent for the selected tab, white on the badge.

| Function | Description |
| --- | --- |
| `Valeria.Icons.Register(name, icon)` | Adds a named icon. `icon` is an asset (string or number) or a table `{Image = ..., RectSize = Vector2, RectOffset = Vector2}` for a sprite sheet. Registered names win over Lucide names. |
| `Valeria.Icons.SetSource(url)` | Loads the Lucide index from another address. The file must return a table with a `48px` or `256px` sheet in the same format. |
| `Valeria.Icons.Has(icon)` | Returns whether the icon can be shown. |
| `Valeria.Icons.List()` | Returns the sorted names of all available icons. |

## Config (Implemented)

```lua
Valeria:SetConfigFolder("MyHub")

local ok, err = Valeria:SaveConfig("main")
local ok, skippedOrErr = Valeria:LoadConfig("main")
local ok, err = Valeria:DeleteConfig("main")
local names = Valeria:ListConfigs()
```

| Method | Returns | Description |
| --- | --- | --- |
| `SetConfigFolder(name)` | nothing | Changes the folder used for configs. The default is `"Valeria"`. An invalid name raises an error. |
| `SaveConfig(name)` | `true` or `false, message` | Writes every toggle and option to `<folder>/<name>.json`. Creates the folder when needed. |
| `LoadConfig(name)` | `true, skipped` or `false, message` | Applies the saved values. `skipped` is the number of entries that could not be applied. |
| `DeleteConfig(name)` | `true` or `false, message` | Removes the config file. |
| `ListConfigs()` | table of names | Sorted names of the `.json` files in the folder. Empty when the executor cannot list files. |

What is saved:

| Element | Stored as |
| --- | --- |
| Toggle | `true` or `false` |
| Slider | number |
| Input | string |
| Dropdown | the selected value, or an ordered list of values when `Multi = true` |
| Keybind | key name, for example `"F"` |
| ColorPicker | hex code, for example `"#966EFF"` |

Labels and buttons hold no value and are not saved.

Behavior notes:
- Config names and folder names may contain letters, digits, spaces, `_` and `-`, up to 64 characters. They cannot start or end with a space. This blocks path tricks such as `../`.
- None of these methods raises an error when the executor lacks `writefile`, `readfile`, `isfile`, `delfile`, `makefolder` or `listfiles`. They return `false` with a message instead.
- Loading applies values through `SetValue`, so callbacks and `OnChanged` handlers run for every value that changes.
- Loading is tolerant. Entries for elements that do not exist are ignored. Entries with the wrong type or an invalid value are skipped and counted, the remaining entries are still applied, and a single `warn` reports how many were skipped.
- A file that is not valid JSON, or that was written by an unknown config version, is rejected without changing anything.

## Roadmap

| Stage | Content | Status |
| --- | --- | --- |
| 1 | API design | Done |
| 2 | Core (executor checks, theme, cleanup, tweens) | Done |
| 3 | Window (drag, minimize, hotkey, mobile) | Done |
| 4 | Tabs and groupboxes | Done |
| 5 | Label, Button, Toggle | Done |
| 6 | Slider, Dropdown, Input, Keybind, ColorPicker | Done |
| 7 | Notifications | Done |
| 8 | Config save and load | Done |
| 9 | Polish (themes, contrast, dropdown scrolling, mobile button placement) | Done |
| 10 | Hardening on real executors | Next |

## Development

```
python3 build.py            # builds dist/Valeria.lua
python3 tests/run.py        # builds, then runs tests/test.lua and tests/stage6.lua to tests/stage10.lua against a Roblox mock
python3 tests/preview.py    # renders layout previews to tests/preview/*.png and lints the GUI tree
```

Preview scenes: `desktop`, `desktop_second_tab`, `midnight`, `minimized`, `desktop_colors`, `phone_landscape`, `phone_landscape_dropdown`, `phone_landscape_notify`, `phone_portrait`, `phone_portrait_notify`, `light`, `rose_dropdown_long`.

To test on a real executor, run `tests/executor.lua` there (see README.md). It prints a pass or fail report.

The tests run on the standalone Luau runtime with a minimal Roblox mock. They verify logic only. The preview renderer is an approximation of Roblox layout with a substitute font. It catches structural mistakes, but it cannot confirm pixel-exact rendering or behavior on a real executor.
