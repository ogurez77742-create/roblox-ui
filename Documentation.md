# Plushe Hub UI Library — Documentation

Roblox UI library for executors with sUNC support (made for Real Executor).
Everything is a single file, no dependencies.

- [Booting the Library](#booting-the-library)
- [Creating a Window](#creating-a-window)
- [Window Methods](#window-methods)
- [Creating a Tab](#creating-a-tab)
- [Creating a Section](#creating-a-section)
- [Elements](#elements)
- [Flags and Configs](#flags-and-configs)
- [Themes](#themes)
- [Liquid Glass](#liquid-glass)
- [Snow](#snow)
- [Falling Plushies](#falling-plushies)
- [Watermark](#watermark)
- [Mobile Button](#mobile-button)
- [Notifications](#notifications)
- [Listening for Changes](#listening-for-changes)
- [Destroying the Interface](#destroying-the-interface)

---

## Booting the Library

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ogurez77742-create/roblox-ui/refs/heads/main/PlusheHub.lua"))()
```

`Library.Version` is the version string, `Library.Presets` is the table of built-in themes,
`Library.PlushMax` is the hard plushie limit (125) and `Library.PlushieAssets` is the default plushie image list.

What the library uses from the executor (everything is optional, missing functions just disable that feature):

| Function | Used for |
| --- | --- |
| `gethui` | hiding the GUI from the game (falls back to `CoreGui`, then `PlayerGui`) |
| `writefile`, `readfile`, `isfile`, `makefolder`, `isfolder`, `listfiles` | configs |
| `getcustomasset` | icons / logo from a local file |
| `getgenv` | re-running the script destroys the previous copy |

---

## Creating a Window

```lua
local Window = Library:CreateWindow({
    Name = "Plushe Hub",
    Subtitle = "Frost UI",
    Logo = nil,
    ToggleKey = Enum.KeyCode.RightShift,
    ConfigFolder = "PlusheHubConfigs",
    Preset = "Frost",
    Version = "v1.0",
    Status = "Active",
    Glass = true,
    Snow = true,
    Plushies = true,
    Welcome = true,
    Watermark = true,
    MobileButton = nil,
})
--[[
Name = <string> - Title shown in the sidebar and the welcome screen. Default "Plushe Hub".
Subtitle = <string> - Small gray text under the title.
Logo = <string|number> - Image for the top of the sidebar: "rbxassetid://123", a number, or a file path (getcustomasset).
                         nil = the player's avatar is shown there.
ToggleKey = <Enum.KeyCode> - Key that opens / hides the menu. Default RightShift.
ConfigFolder = <string> - Folder for config files. Default "PlusheHubConfigs".
Preset = <string> - Start theme: "Frost", "Midnight Purple", "Crimson Dark", "Emerald" or "Monochrome".
Theme = <table> - Optional color overrides applied on top of the preset, e.g. {Accent = Color3.fromRGB(255, 80, 80)}.
Version = <string> - Text of the version badge in the header.
Status = <string> - Text of the status pill in the header.
Glass = <bool> - Liquid glass mode at start. Default true.
Snow = <bool> - Falling snow at start. Default true.
Plushies = <bool> - Falling plushies at start. Default true.
PlushieAssets = <table> - Your own plushie images (ids / "rbxassetid://..." / file paths). Duplicates are removed.
Welcome = <bool> - Welcome screen on launch. Default true.
Watermark = <bool> - Show the watermark at start. Default true.
MobileButton = <bool|nil> - nil = auto (shown on touch devices), true / false = force it.
MobileIcon = <string|number> - Custom icon for the mobile button (default: player avatar).
GuiName = <string> - Name of the ScreenGui. Default "PlusheHubUI".
]]
```

The window is 800x600 and centered. On screens smaller than that it shrinks automatically to fit (it never scales above 1:1).
Drag it by the header.

---

## Window Methods

```lua
Window:SetOpen(true)              -- open / hide
Window:Toggle()                   -- flip
Window:SetToggleKey(Enum.KeyCode.Insert)
Window:SelectTab(tab)             -- switch to a tab object
Window:GetFlag("MyFlag")          -- same as Window.Flags.MyFlag
Window:Destroy()                  -- close with animation and clean everything up
Window:Destroy(true)              -- instantly
```

Useful fields: `Window.Flags` (current value of every element by flag), `Window.Elements` (element objects by flag),
`Window.Theme`, `Window.Open`.

---

## Creating a Tab

```lua
local Tab = Window:CreateTab("Main", "rbxassetid://4483345998")
--[[
Name = <string> - Tab name (also the title shown in the header when the tab is open).
Icon = <string|number|nil> - Roblox asset id ("rbxassetid://123", "123", 123) or a file path for getcustomasset.
                             Empty / nil = no icon at all. There are no default icons or emojis.
]]
```

---

## Creating a Section

Tabs have two columns; sections are the cards inside them.

```lua
local Section = Tab:CreateSection("Farming", 1)        -- left column
local Section2 = Tab:CreateSection("Extra", 2, true)   -- right column, compact
--[[
Title = <string> - Card title.
Column = <number> - 1 (left, default) or 2 (right).
Compact = <bool> - Smaller elements and spacing (sliders become one line). Good for settings pages.
]]
```

---

## Elements

Every element with a `flag` returns an object:

```lua
element:Get()              -- current value
element:Set(value, fire)   -- change the value; if fire is true the callback is called too
element.Flag               -- the flag string
```

### Label

```lua
local Label = Section:CreateLabel("Some text")
Label:Set("New text")
```

### Button

```lua
Section:CreateButton("Click me", function()
    print("clicked")
end)
--[[
Text = <string> - Button text.
Callback = <function> - Called on click.
]]
```

### Toggle

```lua
local Toggle = Section:CreateToggle("AutoFarm", "Auto Farm", false, function(value)
    print(value)
end)
--[[
Flag = <string> - Unique id, used for configs and Window.Flags.
Text = <string> - Toggle text.
Default = <bool> - Start value.
Callback = <function(bool)> - Called when the value changes.
]]
Toggle:Set(true, true)
```

### Slider

```lua
Section:CreateSlider("Speed", "Speed", 1, 100, 25, function(value)
    print(value)
end, 1)
--[[
Flag, Text
Min = <number>
Max = <number>
Default = <number>
Callback = <function(number)>
Increment = <number> - Step size (optional, default 1). Use 0.05 for decimals.
]]
```

### Dropdown

```lua
local Dropdown = Section:CreateDropdown("Mode", "Mode", {"Nearest", "Boss", "Random"}, "Nearest", function(option)
    print(option)
end)
--[[
Flag, Text
Options = <table> - List of values.
Default = <any> - Selected option (nil = nothing selected).
Callback = <function(option)>
]]
Dropdown:Refresh({"New 1", "New 2"})   -- replace the list, selection is kept
```

### Textbox

```lua
Section:CreateTextbox("Name", "Player Name", "Type here...", "", function(text, enterPressed)
    print(text, enterPressed)
end)
--[[
Flag, Text
Placeholder = <string>
Default = <string>
Callback = <function(text, enterPressed)> - Called when the box loses focus.
]]
```

### Keybind

```lua
local Keybind = Section:CreateKeybind("Boost", "Boost Key", Enum.KeyCode.E, function(key)
    print(key.Name, "pressed")
end)
Keybind.OnChanged = function(key)      -- called when the user picks another key
    print("new key", key and key.Name)
end
--[[
Flag, Text
DefaultKey = <Enum.KeyCode|string|nil>
Callback = <function(key)> - Called when the bound key is pressed in game.
While binding: Escape cancels, Backspace clears the bind.
]]
```

### ColorPicker

```lua
Section:CreateColorPicker("ESPColor", "ESP Color", Color3.fromRGB(255, 0, 0), function(color)
    print(color)
end)
--[[
Flag, Text
Default = <Color3>
Callback = <function(Color3)>
]]
```

### Chips (compact toggle grid)

A grid of small on/off chips. Each chip is a normal toggle with its own flag. Returns a table of the toggle objects by flag.

```lua
local chips = Section:CreateChips({
    {"ESPName", "Names", true, function(on) print("names", on) end},
    {"ESPBox",  "Boxes", false, function(on) print("boxes", on) end},
    {"ESPTrace", "Tracers", false},
}, 3)
chips.ESPBox:Set(true, true)
--[[
Items = <table> - {{flag, text, default, callback}, ...}
Columns = <number> - Chips per row. Default 3.
]]
```

### Buttons (button row)

```lua
Section:CreateButtons({
    {"Save", function() print("save") end},
    {"Load", function() print("load") end},
    {"Reset", function() print("reset") end},
})
--[[
List = <table> - {{text, callback}, ...}. All buttons share one row.
]]
```

---

## Flags and Configs

Every element with a flag stores its value in `Window.Flags`:

```lua
Section:CreateToggle("AutoFarm", "Auto Farm", false)
print(Window.Flags.AutoFarm)      -- false
print(Window.Elements.AutoFarm:Get())
```

Flags that start with `_` are not written to configs (use them for UI-only widgets such as the config name box).

```lua
local ok, message = Window:SaveConfig("default")
local ok, message = Window:LoadConfig("default")
local list = Window:GetConfigs()      -- {"default", "legit", ...}
```

`LoadConfig` updates every element visually **and** calls its callback.
(Keybinds only call `OnChanged`, not the press callback, so loading never fires the bound action.)

Configs are saved to `ConfigFolder/<name>.json`. A config contains:

| Block | Content |
| --- | --- |
| `flags` | every element with a normal flag |
| `theme` | all colors, window transparency, corner radius |
| `snow` | enabled, amount, color |
| `glass` | enabled, clarity, blur |
| `plush` | enabled, count, size, gravity, bounce, mouse interaction |
| `wm` | the whole watermark setup and its position |
| `mobile` | position of the mobile button (the on/off state is never saved, so a PC config can't hide the button on a phone) |

---

## Themes

```lua
Window:SetPreset("Emerald")
--[[
Presets: "Frost", "Midnight Purple", "Crimson Dark", "Emerald", "Monochrome"
]]

Window:SetTheme({
    Background = Color3.fromRGB(12, 18, 32),   -- window
    Sidebar = Color3.fromRGB(16, 24, 42),
    Card = Color3.fromRGB(20, 30, 52),         -- section cards
    Stroke = Color3.fromRGB(42, 62, 98),       -- outlines
    Element = Color3.fromRGB(29, 42, 70),      -- buttons and controls
    Text = Color3.fromRGB(235, 242, 255),
    Accent = Color3.fromRGB(120, 200, 255),
    WindowTransparency = 0.1,                  -- 0 .. 0.5
    Corner = 12,                               -- 0 .. 20
})
--[[
SetTheme(table, silent, instant)
silent = true  - don't call OnThemeChanged listeners
instant = true - no tweens (use it inside slider / color picker callbacks while dragging)
Any key can be left out.
]]
```

All colors update in real time with tweens.

---

## Liquid Glass

Semi-transparent window with a gloss, a bright edge and a blur of the game behind the menu (while the menu is open).
The blur is a `BlurEffect` in `Lighting`, so it blurs the whole 3D view, not only the area under the window.

```lua
Window:SetGlass(true)
Window:SetGlassTransparency(0.4)    -- 0.05 .. 0.85, higher = more see-through
Window:SetGlassBlur(14)             -- 0 .. 40
```

---

## Snow

Snow falls inside the window, under the interface (it never blocks clicks).

```lua
Window:ToggleSnow(true)
Window:SetSnowColor(Color3.fromRGB(255, 255, 255))
Window:SetSnowIntensity(50)         -- 5 .. 150 flakes
```

---

## Falling Plushies

Images that fall behind the interface with simple physics: gravity, bounce, collisions, squash on impact.
They don't rotate. The cursor pushes them away, a click launches the ones near it.
Turning the effect off fades them all out. At most `Library.PlushMax` (125) exist at the same time.

```lua
Window:TogglePlushies(true)
Window:SetPlushieMax(30)            -- 1 .. 125
Window:SetPlushieSize(52)           -- 24 .. 96
Window:SetPlushieGravity(900)       -- 100 .. 2000
Window:SetPlushieBounce(0.45)       -- 0 .. 0.95
Window:SetPlushieInteract(true)     -- cursor push + click launch
Window:SetPlushieAssets({106450668069584, "rbxassetid://126990597277954"})
```

Use your own images with `PlushieAssets` in `CreateWindow` or `SetPlushieAssets`. Duplicates and invalid entries are removed automatically.

> **Use the _Image_ asset id, not the _Decal_ id.** In Creator Hub every uploaded picture shows up twice (a `Decal` and an `Image`).
> `ImageLabel` needs the `Image` one. The asset also has to be approved and loadable by the account that runs the script.

---

## Watermark

A pill in the corner with the player avatar, a title, username, game name, time, FPS and ping.
FPS and ping are colored green / yellow / red by quality. You can drag it with the mouse.

```lua
Window:SetWatermark({
    Title = "My Hub",
    ShowFPS = false,
    TextSize = 14,
})
Window:ToggleWatermark(false)
Window:SetWatermarkPosition("Bottom Right")
--[[
SetWatermark(patch, silent) - any of these keys:

Enabled = <bool>            ShowAvatar = <bool>      ShowTitle = <bool>
ShowUser = <bool>           ShowGame = <bool>        ShowTime = <bool>
ShowFPS = <bool>            ShowPing = <bool>
Title = <string>            DisplayName = <bool>  - show the display name instead of the username
Time12 = <bool>  - 12-hour clock            Pill = <bool>  - fully rounded shape
ColorStats = <bool> - color FPS / ping by quality
TextSize = <number> 9 .. 24                 Transparency = <number> 0 .. 1
CustomColors = <bool> - use the three colors below instead of the theme
BgColor = <Color3>   TextColor = <Color3>   AccentColor = <Color3>

Positions: "Top Left", "Top Center", "Top Right", "Bottom Left", "Bottom Center", "Bottom Right"
(or drag it: the position becomes "Custom" and is saved in configs)
]]
```

---

## Mobile Button

On touch devices a round floating button is shown automatically. Tap = open / hide the menu, drag = move it.
It shows the player avatar (or `MobileIcon`).

```lua
-- in CreateWindow: MobileButton = nil (auto) / true / false, MobileIcon = "rbxassetid://123"
Window:SetMobileButton(true)
Window:SetMobileButtonPosition(0.94, 0.4)     -- fractions of the screen (x, y)
```

---

## Notifications

```lua
Window:Notify("Title", "Message text", 4)
--[[
Title = <string>
Text = <string>
Duration = <number> - Seconds, default 3.
]]
```

---

## Listening for Changes

Use these when something can change outside your widgets (presets, config loading, dragging the watermark)
and you need to update your own controls.

```lua
Window:OnThemeChanged(function(theme) end)
Window:OnSnowChanged(function(snow) end)        -- snow.Enabled / Color / Intensity
Window:OnGlassChanged(function(glass) end)      -- glass.Enabled / Transparency / Blur
Window:OnPlushiesChanged(function(plush) end)   -- plush.Enabled / Max / Size / Gravity / Bounce / Interact
Window:OnWatermarkChanged(function(wm) end)     -- the whole watermark table, wm.PosName, ...
Window:OnMobileChanged(function(mobile) end)    -- mobile.Enabled / Px / Py
```

Every setter has a `silent` argument: `true` means "don't call these listeners" (use it inside your own callbacks to avoid loops).
See `Example.lua` for a full settings page wired this way.

---

## Destroying the Interface

```lua
Window:Destroy()
```

This also removes the blur, the watermark, the mobile button and all connections.
Running the script again destroys the previous copy automatically.
