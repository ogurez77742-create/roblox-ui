# Plushe Hub

A good-looking UI library for Roblox executors (made for **Real Executor**, needs sUNC only for configs and file icons).
One file, no dependencies.

<!-- add a screenshot here: ![Preview](docs/preview.png) -->

## Features

- **Liquid glass** window with gloss, bright edge and background blur
- **Falling plushies** with physics (bounce, collisions, squash, mouse push) and your own images, up to 125 at once
- Falling snow, live **themes** (5 presets + every color, transparency, corner radius)
- **Welcome screen**, player avatar in the sidebar, animated tab switching
- **Watermark**: avatar, username, game, time, FPS, ping. Fully customizable and draggable
- **Floating mobile button** (auto on touch devices), the window fits small screens by itself
- Elements: Label, Button, Toggle, Slider, Dropdown, Textbox, Keybind, ColorPicker + compact Chips and Button rows
- **Config system** (JSON): elements, theme, effects and watermark in one file
- Tab icons are your own Roblox asset ids (none by default)
- Tuned for performance: one shared input handler, merged theme refreshes, throttled effects

## Quick Start

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ogurez77742-create/roblox-ui/refs/heads/main/PlusheHub.lua"))()

local Window = Library:CreateWindow({
    Name = "My Hub",
    ToggleKey = Enum.KeyCode.RightShift,
})

local Tab = Window:CreateTab("Main")          -- second argument: icon asset id (optional)
local Section = Tab:CreateSection("Hello", 1)

Section:CreateButton("Click me", function()
    Window:Notify("My Hub", "It works!", 3)
end)

Section:CreateToggle("AutoFarm", "Auto Farm", false, function(on)
    print("Auto Farm:", on)
end)
```

A full demo with every element and a complete settings page is in [`Example.lua`](Example.lua).
The whole API is described in [`Documentation.md`](Documentation.md).

## Files

| File | What it is |
| --- | --- |
| `PlusheHub.lua` | the library (returns `Library`) |
| `Example.lua` | demo menu, loads the library from GitHub |
| `Documentation.md` | full API documentation |
| `CHANGELOG.md` | version history |

## Using your own plushie images

```lua
local Window = Library:CreateWindow({
    PlushieAssets = {106450668069584, 126990597277954},
})
```

Use the **Image** asset id from Creator Hub, not the Decal one (every upload appears twice). Duplicates are filtered out for you.

## Troubleshooting

- **Plushies are invisible / blank** - you used a Decal id, or the asset isn't approved / accessible to the account running the script.
- **Config buttons say "File functions are not available"** - your executor has no `writefile` / `readfile`; everything else still works.
- **No menu button on my phone** - it shows on touch devices automatically; force it with `MobileButton = true`.
- **Blur looks too strong** - lower `Glass Blur` in the settings or call `Window:SetGlassBlur(0)`.

## License

MIT, see [`LICENSE`](LICENSE).
