-- Plushe Hub: example / demo
-- loads the library from GitHub (change YOUR_USERNAME) and builds a small demo menu with every element type.
-- to test a local copy instead: local Library = loadstring(readfile("PlusheHub.lua"))()

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USERNAME/PlusheHub/main/PlusheHub.lua"))()

-- put your own roblox asset ids here (number or "rbxassetid://123"). leave "" and the tab simply has no icon
local ICONS = {
    Test = "",
    Settings = "",
}

local Window = Library:CreateWindow({
    Name = "Plushe Hub",
    Subtitle = "Frost UI • Test Build",
    Logo = nil, -- nil = your avatar. or put an asset id / file path to use a custom logo
    ToggleKey = Enum.KeyCode.RightShift,
    ConfigFolder = "PlusheHubConfigs",
    Preset = "Frost",
    Version = "v1.0",
    Status = "Active",
    Glass = true,   -- liquid glass on from the start
    Snow = true,    -- snow on from the start
    Plushies = true, -- falling plushies on from the start (PlushieAssets = {ids} to use your own)
    Welcome = true, -- welcome splash on launch
    MobileButton = nil, -- nil = auto (shown on touch devices), true / false to force it
})

-- Test tab
local TestTab = Window:CreateTab("Test", ICONS.Test)

local testSec = TestTab:CreateSection("Test Elements", 1)
testSec:CreateLabel("Test Label")
local output -- created below, callbacks above use it
testSec:CreateButton("Test Button", function()
    print("[Plushe Hub] Test Button pressed")
    if output then output:Set("Last event: Test Button pressed") end
end)
testSec:CreateToggle("TestToggle", "Test Toggle", false, function(on)
    print("[Plushe Hub] Test Toggle:", on)
    if output then output:Set("Last event: Toggle = " .. tostring(on)) end
end)
testSec:CreateSlider("TestSlider", "Test Slider", 0, 100, 50, function(val)
    if output then output:Set("Last event: Slider = " .. tostring(val)) end
end)
testSec:CreateDropdown("TestDropdown", "Test Dropdown", {"Option 1", "Option 2", "Option 3"}, "Option 1", function(opt)
    print("[Plushe Hub] Test Dropdown:", opt)
    if output then output:Set("Last event: Dropdown = " .. tostring(opt)) end
end)
testSec:CreateTextbox("TestTextbox", "Test Textbox", "Type something...", "", function(textValue, enter)
    print("[Plushe Hub] Test Textbox:", textValue, enter)
    if output then output:Set("Last event: Textbox = " .. tostring(textValue)) end
end)
testSec:CreateKeybind("TestKeybind", "Test Keybind", Enum.KeyCode.E, function(key)
    print("[Plushe Hub] Test Keybind pressed:", key and key.Name)
    if output then output:Set("Last event: Keybind " .. (key and key.Name or "?") .. " pressed") end
end)

local outSec = TestTab:CreateSection("Live Output", 2)
output = outSec:CreateLabel("Last event: -")
outSec:CreateColorPicker("TestColor", "Test Color", Color3.fromRGB(120, 200, 255), function(c)
    output:Set(string.format("Last event: Color = %d, %d, %d", c.R * 255, c.G * 255, c.B * 255))
end)

-- settings tab. kept compact on purpose: toggle chips, inline sliders and one shared color editor instead of lots of separate cards
local SetTab = Window:CreateTab("Customization & Settings", ICONS.Settings)

-- left column: effects + appearance
local fx = SetTab:CreateSection("Effects", 1, true)
local fxChips = fx:CreateChips({
    {"_SnowEnabled", "Snow", Window.Snow.Enabled, function(on) Window:ToggleSnow(on, true) end},
    {"_PlushEnabled", "Plushies", Window.Plush.Enabled, function(on) Window:TogglePlushies(on, true) end},
    {"_GlassEnabled", "Liquid Glass", Window.Glass.Enabled, function(on) Window:SetGlass(on, true) end},
    {"_PlushInteract", "Mouse Push", Window.Plush.Interact, function(on) Window:SetPlushieInteract(on, true) end},
}, 2)
local snowSlider = fx:CreateSlider("_SnowIntensity", "Snow Amount", 10, 150, Window.Snow.Intensity, function(val)
    Window:SetSnowIntensity(val, true)
end)
local snowPicker = fx:CreateColorPicker("_SnowColor", "Snow Color", Window.Snow.Color, function(c)
    Window:SetSnowColor(c, true)
end)
local plushMax = fx:CreateSlider("_PlushMax", "Plush Count", 1, Library.PlushMax, Window.Plush.Max, function(val)
    Window:SetPlushieMax(val, true)
end)
local plushSize = fx:CreateSlider("_PlushSize", "Plush Size", 24, 96, Window.Plush.Size, function(val)
    Window:SetPlushieSize(val, true)
end)
local plushGravity = fx:CreateSlider("_PlushGravity", "Plush Gravity", 200, 2000, Window.Plush.Gravity, function(val)
    Window:SetPlushieGravity(val, true)
end, 50)
local plushBounce = fx:CreateSlider("_PlushBounce", "Plush Bounce", 0, 0.9, Window.Plush.Bounce, function(val)
    Window:SetPlushieBounce(val, true)
end, 0.05)
local glassTrans = fx:CreateSlider("_GlassTransparency", "Glass Clarity", 0.05, 0.85, Window.Glass.Transparency, function(val)
    Window:SetGlassTransparency(val, true, true)
end, 0.01)
local glassBlur = fx:CreateSlider("_GlassBlur", "Glass Blur", 0, 40, Window.Glass.Blur, function(val)
    Window:SetGlassBlur(val, true)
end)

local look = SetTab:CreateSection("Appearance", 1, true)
look:CreateDropdown("_ThemePreset", "Theme", {"Frost", "Midnight Purple", "Crimson Dark", "Emerald", "Monochrome"}, "Frost", function(name)
    Window:SetPreset(name)
end)
local transSlider = look:CreateSlider("_WindowTransparency", "Transparency", 0, 0.5, 0, function(val)
    Window:SetTheme({WindowTransparency = val}, true, true)
end, 0.01)
local cornerSlider = look:CreateSlider("_Corner", "Corners", 0, 20, 12, function(val)
    Window:SetTheme({Corner = val}, true, true)
end)
-- one dropdown + one picker edit any theme color
local themeColorKeys = {Background = "Background", Sidebar = "Sidebar", Cards = "Card", Outlines = "Stroke", Elements = "Element", Accent = "Accent", Text = "Text"}
local themeEditKey = "Accent"
local themePicker
look:CreateDropdown("_ThemeEditTarget", "Edit Color", {"Background", "Sidebar", "Cards", "Outlines", "Elements", "Accent", "Text"}, "Accent", function(name)
    themeEditKey = themeColorKeys[name]
    themePicker:Set(Window.Theme[themeEditKey], false)
end)
themePicker = look:CreateColorPicker("_ThemeEditColor", "Color", Window.Theme[themeEditKey], function(c)
    Window:SetTheme({[themeEditKey] = c}, true, true)
end)

-- right column: menu + configs, watermark
local menu = SetTab:CreateSection("Menu & Configs", 2, true)
local menuKey = menu:CreateKeybind("MenuKey", "Menu Key", Enum.KeyCode.RightShift, nil)
menuKey.OnChanged = function(key) Window:SetToggleKey(key) end
local menuChips = menu:CreateChips({
    {"_MobileButton", "Mobile Button", Window.Mobile.Enabled, function(on) Window:SetMobileButton(on, true) end},
}, 1)
local cfgName = menu:CreateTextbox("_ConfigName", "Config Name", "default", "", nil)
local cfgList
cfgList = menu:CreateDropdown("_ConfigList", "Saved Configs", Window:GetConfigs(), nil, function(name)
    cfgName:Set(name, false)
end)
menu:CreateButtons({
    {"Save", function()
        local name = cfgName:Get()
        if name == "" then name = cfgList:Get() or "" end
        local ok, msg = Window:SaveConfig(name)
        Window:Notify(ok and "Config" or "Error", msg, 3)
        if ok then cfgList:Refresh(Window:GetConfigs()) end
    end},
    {"Load", function()
        local name = cfgName:Get()
        if name == "" then name = cfgList:Get() or "" end
        local ok, msg = Window:LoadConfig(name)
        Window:Notify(ok and "Config" or "Error", msg, 3)
    end},
    {"Refresh", function() cfgList:Refresh(Window:GetConfigs()) end},
    {"Unload", function()
        Window:ToggleSnow(false, true)
        Window:Destroy()
    end},
})

local wm = SetTab:CreateSection("Watermark", 2, true)
local wmDefs = {
    {"Enabled", "Enabled"}, {"ShowAvatar", "Avatar"}, {"ShowTitle", "Title"},
    {"ShowUser", "User"}, {"ShowGame", "Game"}, {"ShowTime", "Time"},
    {"ShowFPS", "FPS"}, {"ShowPing", "Ping"}, {"DisplayName", "Nickname"},
    {"Time12", "12h Clock"}, {"Pill", "Rounded"}, {"ColorStats", "Stat Colors"},
    {"CustomColors", "Custom Colors"},
}
local wmItems = {}
for _, def in ipairs(wmDefs) do
    local key = def[1]
    table.insert(wmItems, {"_WM" .. key, def[2], Window.WM[key], function(on)
        Window:SetWatermark({[key] = on}, true)
    end})
end
local wmChips = wm:CreateChips(wmItems, 3)
local wmTitle = wm:CreateTextbox("_WMTitle", "Title Text", "Plushe Hub", Window.WM.Title, function(txt)
    Window:SetWatermark({Title = txt}, true)
end)
local wmPos = wm:CreateDropdown("_WMPosition", "Position", {"Top Left", "Top Center", "Top Right", "Bottom Left", "Bottom Center", "Bottom Right"}, Window.WM.PosName, function(name)
    Window:SetWatermarkPosition(name, true)
end)
local wmSize = wm:CreateSlider("_WMTextSize", "Text Size", 10, 20, Window.WM.TextSize, function(val)
    Window:SetWatermark({TextSize = val}, true)
end)
local wmTrans = wm:CreateSlider("_WMTransparency", "Transparency", 0, 1, Window.WM.Transparency, function(val)
    Window:SetWatermark({Transparency = val}, true)
end, 0.05)
-- custom colors: one dropdown + one picker (only used when "Custom Colors" is on)
local wmColorKeys = {Background = "BgColor", Text = "TextColor", Accent = "AccentColor"}
local wmEditKey = "AccentColor"
local wmPicker
wm:CreateDropdown("_WMEditTarget", "Edit Color", {"Background", "Text", "Accent"}, "Accent", function(name)
    wmEditKey = wmColorKeys[name]
    wmPicker:Set(Window.WM[wmEditKey], false)
end)
wmPicker = wm:CreateColorPicker("_WMEditColor", "Color", Window.WM[wmEditKey], function(c)
    Window:SetWatermark({[wmEditKey] = c}, true)
end)
wm:CreateLabel("Drag the watermark with the mouse to move it.")

-- when things change from outside the widgets (preset, config load, dragging the watermark), pull the values back into them
Window:OnThemeChanged(function(theme)
    themePicker:Set(theme[themeEditKey], false)
    transSlider:Set(theme.WindowTransparency, false)
    cornerSlider:Set(theme.Corner, false)
end)
Window:OnSnowChanged(function(snow)
    fxChips._SnowEnabled:Set(snow.Enabled, false)
    snowSlider:Set(snow.Intensity, false)
    snowPicker:Set(snow.Color, false)
end)
Window:OnPlushiesChanged(function(p)
    fxChips._PlushEnabled:Set(p.Enabled, false)
    fxChips._PlushInteract:Set(p.Interact, false)
    plushMax:Set(p.Max, false)
    plushSize:Set(p.Size, false)
    plushGravity:Set(p.Gravity, false)
    plushBounce:Set(p.Bounce, false)
end)
Window:OnGlassChanged(function(glass)
    fxChips._GlassEnabled:Set(glass.Enabled, false)
    glassTrans:Set(glass.Transparency, false)
    glassBlur:Set(glass.Blur, false)
end)
Window:OnWatermarkChanged(function(state)
    for _, def in ipairs(wmDefs) do wmChips["_WM" .. def[1]]:Set(state[def[1]], false) end
    wmTitle:Set(state.Title, false)
    wmPos:Set(state.PosName, false)
    wmSize:Set(state.TextSize, false)
    wmTrans:Set(state.Transparency, false)
    wmPicker:Set(state[wmEditKey], false)
end)
Window:OnMobileChanged(function(m)
    menuChips._MobileButton:Set(m.Enabled, false)
end)
