--[[
    Plushe Hub UI Library v1.1.0
    Roblox UI library for Real Executor (sUNC): liquid glass, falling plushies, snow, watermark,
    themes, configs, welcome screen and a floating button for phones.
    Docs: Documentation.md   License: MIT

    local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ogurez77742-create/roblox-ui/refs/heads/main/PlusheHub.lua"))()
]]

-- services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- themes
local Presets = {
    ["Frost"] = {
        Background = Color3.fromRGB(12, 18, 32), Sidebar = Color3.fromRGB(16, 24, 42), Card = Color3.fromRGB(20, 30, 52),
        Stroke = Color3.fromRGB(42, 62, 98), Element = Color3.fromRGB(29, 42, 70), Text = Color3.fromRGB(235, 242, 255),
        Accent = Color3.fromRGB(120, 200, 255),
    },
    ["Midnight Purple"] = {
        Background = Color3.fromRGB(8, 6, 14), Sidebar = Color3.fromRGB(12, 9, 22), Card = Color3.fromRGB(18, 13, 32),
        Stroke = Color3.fromRGB(56, 38, 98), Element = Color3.fromRGB(29, 21, 52), Text = Color3.fromRGB(240, 235, 255),
        Accent = Color3.fromRGB(170, 80, 255),
    },
    ["Crimson Dark"] = {
        Background = Color3.fromRGB(20, 20, 24), Sidebar = Color3.fromRGB(26, 26, 31), Card = Color3.fromRGB(32, 32, 38),
        Stroke = Color3.fromRGB(66, 42, 46), Element = Color3.fromRGB(43, 43, 51), Text = Color3.fromRGB(242, 236, 236),
        Accent = Color3.fromRGB(222, 40, 62),
    },
    ["Emerald"] = {
        Background = Color3.fromRGB(8, 24, 22), Sidebar = Color3.fromRGB(10, 32, 28), Card = Color3.fromRGB(14, 40, 35),
        Stroke = Color3.fromRGB(30, 82, 68), Element = Color3.fromRGB(20, 56, 48), Text = Color3.fromRGB(230, 255, 245),
        Accent = Color3.fromRGB(80, 240, 170),
    },
    ["Monochrome"] = {
        Background = Color3.fromRGB(10, 10, 10), Sidebar = Color3.fromRGB(16, 16, 16), Card = Color3.fromRGB(22, 22, 22),
        Stroke = Color3.fromRGB(62, 62, 62), Element = Color3.fromRGB(35, 35, 35), Text = Color3.fromRGB(245, 245, 245),
        Accent = Color3.fromRGB(255, 255, 255),
    },
}

local COLOR_KEYS = {"Background", "Sidebar", "Card", "Stroke", "Element", "Text", "Accent"}

local Theme = {WindowTransparency = 0, Corner = 12}
for k, v in pairs(Presets["Frost"]) do Theme[k] = v end

-- watermark anchor presets (ax/ay = AnchorPoint, px/py = scale, ox/oy = pixel offset)
local WM_POSITIONS = {
    ["Top Left"]      = {ax = 0,   ay = 0, px = 0,   py = 0, ox = 16,  oy = 64},  -- a bit lower so it isn't under the roblox menu button
    ["Top Center"]    = {ax = 0.5, ay = 0, px = 0.5, py = 0, ox = 0,   oy = 20},
    ["Top Right"]     = {ax = 1,   ay = 0, px = 1,   py = 0, ox = -16, oy = 20},
    ["Bottom Left"]   = {ax = 0,   ay = 1, px = 0,   py = 1, ox = 16,  oy = -16},
    ["Bottom Center"] = {ax = 0.5, ay = 1, px = 0.5, py = 1, ox = 0,   oy = -16},
    ["Bottom Right"]  = {ax = 1,   ay = 1, px = 1,   py = 1, ox = -16, oy = -16},
}

-- watermark options that need the segments to be rebuilt when they change
local WM_REBUILD = {ShowTitle = true, ShowUser = true, ShowGame = true, ShowTime = true, ShowFPS = true, ShowPing = true, ShowAvatar = true}

-- watermark stat colors (fps / ping health)
local STAT_GOOD, STAT_WARN, STAT_BAD = "#5ee08a", "#f5c542", "#ff5c5c"

-- plushie art for the falling background. these are the Image-type assets from the uploaded list
-- (the Decal copies of the same pictures were dropped as duplicates, ImageLabel needs the Image id)
local PLUSHIE_ASSETS = {
    106450668069584, -- Solider Miku
    126990597277954, -- 9ef093466ba8939b...
    131217089696210, -- dqrewfgsdgf
    135877484508908, -- gretedfst
    140365071138639, -- lUjhdslJHF
    92523341212260,  -- RYTFD
    89440522981684,  -- new
    76576785962880,  -- new
    137787075285189, -- new
}
local PLUSH_MAX = 125     -- hard cap, never more than this many on screen
local PLUSH_ALPHA = 0.1   -- image transparency of a settled plushie
local PLUSH_PUSH = 90     -- how far the cursor pushes plushies away (px)

local Library = {}
Library.__index = Library
Library.Theme = Theme
Library.Presets = Presets
Library.Version = "1.1.0"
Library.PlushMax = PLUSH_MAX
Library.PlushieAssets = PLUSHIE_ASSETS

local WindowClass = {}
WindowClass.__index = WindowClass
local TabClass = {}
TabClass.__index = TabClass
local SectionClass = {}
SectionClass.__index = SectionClass

-- small helpers
local function tween(obj, props, t, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function create(class, props)
    local inst = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else inst[k] = v end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function fullCorner(parent)
    return create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = parent})
end

local function fixedCorner(parent, r)
    return create("UICorner", {CornerRadius = UDim.new(0, r), Parent = parent})
end

local function lighten(c, a) return c:Lerp(Color3.new(1, 1, 1), a) end
local function darken(c, a) return c:Lerp(Color3.new(0, 0, 0), a) end
local function subText(t) return t.Text:Lerp(t.Background, 0.45) end
local function dimText(t) return t.Text:Lerp(t.Background, 0.25) end
local function field(t) return darken(t.Element, 0.3) end

local function luminance(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function onAccent(t)
    if luminance(t.Accent) > 0.55 then return Color3.fromRGB(14, 18, 28) end
    return Color3.new(1, 1, 1)
end

local function hex(c)
    return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function richEscape(s)
    s = tostring(s)
    s = s:gsub("&", "&amp;")
    s = s:gsub("<", "&lt;")
    s = s:gsub(">", "&gt;")
    return s
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[PlusheHub] callback failed: " .. tostring(err)) end
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

-- mouse and touch report positions differently, this makes them the same
local function inputPos(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        local p = input.Position
        return Vector2.new(p.X, p.Y) + GuiService:GetGuiInset()
    end
    return UserInputService:GetMouseLocation()
end

local function toKeyCode(v)
    if typeof(v) == "EnumItem" then return v end
    if type(v) == "string" and v ~= "" and v ~= "None" then
        local ok, res = pcall(function() return Enum.KeyCode[v] end)
        if ok then return res end
    end
    return nil
end

-- number / "123" / "rbxassetid://123" / file path -> image string, or nil when empty or invalid
local function resolveAsset(src)
    if src == nil or src == "" then return nil end
    if type(src) == "number" then return "rbxassetid://" .. src end
    if type(src) ~= "string" then return nil end
    if src:find("^rbxassetid://") or src:find("^rbxasset://") then return src end
    if src:match("^%d+$") then return "rbxassetid://" .. src end
    local ok, res = pcall(function()
        if type(isfile) == "function" and type(getcustomasset) == "function" and isfile(src) then
            return getcustomasset(src)
        end
    end)
    if ok and res then return res end
    return nil
end

-- turns a list of ids / paths into unique image strings (duplicates and invalid entries are dropped)
local function buildAssetList(list)
    local out, seen = {}, {}
    for _, v in ipairs(list or {}) do
        local s = resolveAsset(v)
        if s and not seen[s] then
            seen[s] = true
            table.insert(out, s)
        end
    end
    return out
end

local function timeGreeting()
    local h = tonumber(os.date("%H")) or 12
    if h < 5 then return "GOOD NIGHT" end
    if h < 12 then return "GOOD MORNING" end
    if h < 18 then return "GOOD AFTERNOON" end
    return "GOOD EVENING"
end

local function getUiParent()
    local ok, ui = pcall(function() return type(gethui) == "function" and gethui() or nil end)
    if ok and ui then return ui end
    ok, ui = pcall(function() return CoreGui end)
    if ok and ui then return ui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function fsAvailable()
    return type(writefile) == "function" and type(readfile) == "function"
        and type(isfile) == "function" and type(makefolder) == "function"
end

local function sanitizeName(name)
    name = tostring(name or "")
    name = (name:gsub("[^%w _%-]", ""))
    name = name:match("^%s*(.-)%s*$")
    if name == "" then return nil end
    return name
end

local function colorToTable(c)
    return {r = math.floor(c.R * 255 + 0.5), g = math.floor(c.G * 255 + 0.5), b = math.floor(c.B * 255 + 0.5)}
end

local function tableToColor(t)
    return Color3.fromRGB(tonumber(t.r) or 255, tonumber(t.g) or 255, tonumber(t.b) or 255)
end

local function copyTable(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- everything that follows the theme is registered here, SetTheme just walks this list
function WindowClass:_bindFn(fn)
    fn(false)
    table.insert(self._binds, fn)
end

function WindowClass:_bind(inst, prop, source)
    self:_bindFn(function(animate)
        local v
        if type(source) == "function" then v = source(self.Theme) else v = self.Theme[source] end
        if animate then tween(inst, {[prop] = v}, 0.25) else inst[prop] = v end
    end)
end

-- several changes in the same frame (slider drags etc.) are merged into one pass
function WindowClass:_refresh(animate)
    if animate ~= false then self._refreshAnimate = true end
    if self._refreshQueued then return end
    self._refreshQueued = true
    task.defer(function()
        self._refreshQueued = false
        local anim = self._refreshAnimate
        self._refreshAnimate = false
        for _, fn in ipairs(self._binds) do pcall(fn, anim) end
    end)
end

function WindowClass:_corner(parent, offset)
    local c = create("UICorner", {Parent = parent})
    self:_bind(c, "CornerRadius", function(t) return UDim.new(0, math.max(2, t.Corner + (offset or 0))) end)
    return c
end

-- corner + stroke + background in a single binding (cards and elements, there are a lot of them)
function WindowClass:_skin(inst, offset, strokeTransparency, kind)
    local corner = create("UICorner", {Parent = inst})
    local stroke = create("UIStroke", {
        Thickness = 1, Transparency = strokeTransparency, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = inst,
    })
    self:_bindFn(function(animate)
        local t = self.Theme
        local bg = (kind == "card") and t.Card or t.Element
        local trans = (kind == "card") and self:_cardTrans() or self:_elemTrans()
        corner.CornerRadius = UDim.new(0, math.max(2, t.Corner + offset))
        if animate then
            tween(inst, {BackgroundColor3 = bg, BackgroundTransparency = trans}, 0.25)
            tween(stroke, {Color = t.Stroke}, 0.25)
        else
            inst.BackgroundColor3 = bg
            inst.BackgroundTransparency = trans
            stroke.Color = t.Stroke
        end
    end)
end

function WindowClass:_connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(self._conns, c)
    return c
end

-- one shared connection per input event, everything else registers a function here
function WindowClass:_onInput(kind, fn)
    table.insert(self._input[kind], fn)
end

function WindowClass:_stroke(parent, thickness, transparency, source)
    local s = create("UIStroke", {
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
    self:_bind(s, "Color", source or "Stroke")
    return s
end

function WindowClass:_label(parent, text, props, source)
    local l = create("TextLabel", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = text or "",
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.new(1, 0, 1, 0),
    })
    for k, v in pairs(props or {}) do l[k] = v end
    l.Parent = parent
    self:_bind(l, "TextColor3", source or "Text")
    return l
end

function WindowClass:_hover(btn)
    btn.MouseEnter:Connect(function()
        tween(btn, {BackgroundColor3 = lighten(self.Theme.Element, 0.07)}, 0.15)
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, {BackgroundColor3 = self.Theme.Element}, 0.15)
    end)
end

-- sliders / pickers: press starts a drag, the shared InputChanged handler feeds the position
function WindowClass:_drag(hit, onPos)
    hit.InputBegan:Connect(function(input)
        if isPress(input) then
            self._activeDrag = onPos
            onPos(inputPos(input))
        end
    end)
end

function WindowClass:_setFlag(flag, value)
    if flag ~= nil then self.Flags[flag] = value end
end

function WindowClass:_register(flag, api)
    if flag == nil then return end
    if self.Elements[flag] then warn("[PlusheHub] flag already in use: " .. tostring(flag)) end
    self.Elements[flag] = api
    api.Flag = flag
    self.Flags[flag] = api:Get()
end

-- background transparency depends on whether glass mode is on
function WindowClass:_bgTrans()
    if self.Glass.Enabled then return self.Glass.Transparency end
    return self.Theme.WindowTransparency
end

function WindowClass:_cardTrans()
    if self.Glass.Enabled then return math.min(0.92, self.Glass.Transparency + 0.15) end
    return self.Theme.WindowTransparency * 0.5
end

function WindowClass:_elemTrans()
    if self.Glass.Enabled then return 0.3 end
    return 0
end

-- player avatar, fetched once and shared by every place that shows it
function WindowClass:_getAvatar(cb)
    if self._avatar then
        cb(self._avatar)
    else
        table.insert(self._avatarWaiters, cb)
    end
end

function WindowClass:_avatarCircle(parent, size, withLetter, ring)
    local holder = create("Frame", {
        Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = parent,
    })
    fullCorner(holder)
    local grad = create("UIGradient", {Rotation = 45, Parent = holder})
    self:_bindFn(function() grad.Color = ColorSequence.new(self.Theme.Accent, lighten(self.Theme.Accent, 0.4)) end)
    local letter
    if withLetter then
        letter = create("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = string.upper(string.sub(LocalPlayer.Name, 1, 1)),
            Font = Enum.Font.GothamBold, TextSize = math.floor(size * 0.45), Parent = holder,
        })
        self:_bind(letter, "TextColor3", onAccent)
    end
    local img = create("ImageLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "", Visible = false, Parent = holder})
    fullCorner(img)
    if ring then self:_stroke(holder, 2, 0.15, "Accent") end
    self:_getAvatar(function(image)
        if img.Parent then
            img.Image = image
            img.Visible = true
            if letter then letter.Visible = false end
        end
    end)
    return holder
end

function WindowClass:_pill(parent, text, dotColor, order, textSource)
    local p = create("Frame", {
        Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, BorderSizePixel = 0,
        LayoutOrder = order, Parent = parent,
    })
    fullCorner(p)
    self:_bind(p, "BackgroundColor3", "Element")
    self:_bind(p, "BackgroundTransparency", function() return self:_elemTrans() end)
    self:_stroke(p, 1, 0.4)
    create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = p})
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = p,
    })
    if dotColor then
        local dot = create("Frame", {Size = UDim2.new(0, 8, 0, 8), BackgroundColor3 = dotColor, BorderSizePixel = 0, LayoutOrder = 1, Parent = p})
        fullCorner(dot)
    end
    local l = self:_label(p, text, {
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None,
        TextSize = 12, LayoutOrder = 2,
    }, textSource)
    return p, l
end

-- the window itself
function Library:CreateWindow(opts)
    opts = opts or {}

    if type(getgenv) == "function" then
        local prev = getgenv().__PlusheHub
        if prev and prev.Destroy then pcall(function() prev:Destroy(true) end) end
    end

    local self = setmetatable({}, WindowClass)
    self.Theme = {}
    for k, v in pairs(Theme) do self.Theme[k] = v end
    if opts.Preset and Presets[opts.Preset] then
        for k, v in pairs(Presets[opts.Preset]) do self.Theme[k] = v end
    end
    if type(opts.Theme) == "table" then
        for k, v in pairs(opts.Theme) do
            if self.Theme[k] ~= nil then self.Theme[k] = v end
        end
    end

    self.Name = opts.Name or "Plushe Hub"
    self.ConfigFolder = opts.ConfigFolder or "PlusheHubConfigs"
    self.ToggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
    self.Flags, self.Elements, self.Tabs = {}, {}, {}
    self._binds, self._conns = {}, {}
    self._input = {Began = {}, Changed = {}, Ended = {}}
    self._themeListeners, self._snowListeners, self._glassListeners, self._wmListeners = {}, {}, {}, {}
    self._avatarWaiters = {}
    self.Open, self._token, self._listening, self._toastOrder = false, 0, false, 0
    self.Snow = {Enabled = false, Color = Color3.fromRGB(255, 255, 255), Intensity = 50}
    self.Glass = {Enabled = opts.Glass ~= false, Transparency = 0.4, Blur = 14}
    self._flakes, self._snowT, self._snowAcc = {}, 0, 0
    self.Plush = {Enabled = opts.Plushies ~= false, Max = 30, Size = 52, Gravity = 900, Bounce = 0.45, Interact = true}
    self._plushies, self._plushSpawn, self._plushListeners = {}, 0, {}
    self._plushAssets = buildAssetList(opts.PlushieAssets or PLUSHIE_ASSETS)
    -- floating menu button for phones: auto = shown on touch devices, MobileButton = true / false forces it
    self.Mobile = {Enabled = false, Px = 0.94, Py = 0.4}
    if opts.MobileButton == nil then
        self.Mobile.Enabled = UserInputService.TouchEnabled
    else
        self.Mobile.Enabled = opts.MobileButton == true
    end
    self._mobileListeners = {}

    self.WM = {
        Enabled = opts.Watermark ~= false,
        Title = self.Name,
        ShowTitle = true, ShowUser = true, ShowGame = true, ShowTime = true, ShowFPS = true, ShowPing = true,
        ShowAvatar = true, ColorStats = true, Pill = true,
        DisplayName = false, Time12 = false, TextSize = 13, Transparency = 0.15,
        CustomColors = false,
        BgColor = Presets["Frost"].Card, TextColor = Presets["Frost"].Text, AccentColor = Presets["Frost"].Accent,
        PosName = "Top Left", Pos = copyTable(WM_POSITIONS["Top Left"]),
    }
    self._fps, self._ping, self._gameName = 60, 0, "Loading..."

    -- avatar thumbnail (one request for the whole script)
    task.spawn(function()
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if ok and img then
            self._avatar = img
            for _, cb in ipairs(self._avatarWaiters) do safeCall(cb, img) end
        end
        self._avatarWaiters = {}
    end)

    -- gui
    local gui = create("ScreenGui", {
        Name = opts.GuiName or "PlusheHubUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999,
    })
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(gui) end
    end)
    gui.Parent = getUiParent()
    self.Gui = gui

    -- blur used by the glass mode (blurs the game behind the menu)
    pcall(function()
        local old = Lighting:FindFirstChild("PlusheBlur")
        if old then old:Destroy() end
        local blur = Instance.new("BlurEffect")
        blur.Name = "PlusheBlur"
        blur.Size = 0
        blur.Parent = Lighting
        self._blur = blur
    end)

    -- shared input dispatchers
    self:_connect(UserInputService.InputBegan, function(input, gpe)
        for _, fn in ipairs(self._input.Began) do fn(input, gpe) end
    end)
    self:_connect(UserInputService.InputChanged, function(input)
        if self._activeDrag and isMove(input) then self._activeDrag(inputPos(input)) end
        for _, fn in ipairs(self._input.Changed) do fn(input) end
    end)
    self:_connect(UserInputService.InputEnded, function(input)
        if isPress(input) then self._activeDrag = nil end
        for _, fn in ipairs(self._input.Ended) do fn(input) end
    end)

    -- dimmer
    self.Dimmer = create("Frame", {
        Name = "Dimmer",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        Parent = gui,
    })

    -- window 800x600
    local main = create("Frame", {
        Name = "Main",
        Size = UDim2.new(0, 800, 0, 600),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Active = true,
        Visible = false,
        Parent = gui,
    })
    self:_corner(main, 0)
    self:_bind(main, "BackgroundColor3", "Background")
    self:_bind(main, "BackgroundTransparency", function() return self:_bgTrans() end)
    local mainStroke = self:_stroke(main, 1.5, 0, function(t)
        if self.Glass.Enabled then return lighten(t.Stroke, 0.55) end
        return t.Stroke
    end)
    -- bright edge on one side, fades out on the other (only in glass mode)
    self._strokeGrad = create("UIGradient", {
        Rotation = 45, Enabled = self.Glass.Enabled,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 0.15),
        }),
        Parent = mainStroke,
    })
    self.Scale = create("UIScale", {Scale = 0.94, Parent = main})
    self.Main = main

    -- small screens: shrink the whole window so it always fits (stays 1:1 on normal screens)
    self._fit = 1
    local function updateFit()
        local s = gui.AbsoluteSize
        if s.X > 0 and s.Y > 0 then
            self._fit = math.clamp(math.min(s.X / 830, s.Y / 640), 0.4, 1)
            if self.Open then self.Scale.Scale = self._fit end
        end
    end
    updateFit()
    self:_connect(gui:GetPropertyChangedSignal("AbsoluteSize"), updateFit)

    -- sidebar background is its own frame so the snow can fall on top of it
    local sbBG = create("Frame", {Name = "SidebarBG", Size = UDim2.new(0, 210, 1, 0), BorderSizePixel = 0, ZIndex = 1, Parent = main})
    self:_corner(sbBG, 0)
    self:_bind(sbBG, "BackgroundColor3", "Sidebar")
    self:_bind(sbBG, "BackgroundTransparency", function() return self:_bgTrans() end)
    local sbFill = create("Frame", {Size = UDim2.new(0, 26, 1, 0), Position = UDim2.new(1, -26, 0, 0), BorderSizePixel = 0, Parent = sbBG})
    self:_bind(sbFill, "BackgroundColor3", "Sidebar")
    self:_bind(sbFill, "BackgroundTransparency", function() return self:_bgTrans() end)
    local sbLine = create("Frame", {Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BorderSizePixel = 0, Parent = sbBG})
    self:_bind(sbLine, "BackgroundColor3", "Stroke")

    -- glass shine (diagonal gloss + soft highlight at the top), hidden unless glass mode is on
    local shine = create("Frame", {
        Name = "GlassShine", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        Active = false, ZIndex = 1, Visible = self.Glass.Enabled, Parent = main,
    })
    self:_corner(shine, 0)
    create("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.35, 0.94),
            NumberSequenceKeypoint.new(0.6, 0.985), NumberSequenceKeypoint.new(1, 0.9),
        }),
        Parent = shine,
    })
    local gloss = create("Frame", {
        Size = UDim2.new(1, 0, 0, 140), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = false, Parent = shine,
    })
    create("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(1, 1)}),
        Parent = gloss,
    })
    self.GlassShine = shine

    -- snow layer (below all the interface so it never eats clicks)
    self.SnowLayer = create("Frame", {
        Name = "SnowLayer", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ClipsDescendants = true, Active = false, ZIndex = 2, Visible = false, Parent = main,
    })

    -- falling plushies (same idea as the snow: under the interface, clipped by the window)
    self.PlushLayer = create("Frame", {
        Name = "PlushLayer", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ClipsDescendants = true, Active = false, ZIndex = 2, Visible = false, Parent = main,
    })

    -- sidebar
    local sidebar = create("Frame", {Name = "Sidebar", Size = UDim2.new(0, 210, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = main})

    -- top slot: custom logo if you pass one, otherwise the player's avatar
    local logoHolder = create("Frame", {
        Name = "Logo", Size = UDim2.new(0, 64, 0, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22),
        BackgroundTransparency = 1, BorderSizePixel = 0, Parent = sidebar,
    })
    local logoAsset = resolveAsset(opts.Logo)
    local logoOk = false
    if logoAsset then
        logoOk = pcall(function()
            local img = create("ImageLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = logoAsset, ScaleType = Enum.ScaleType.Fit, Parent = logoHolder})
            fixedCorner(img, 14)
        end)
    end
    if not logoOk then
        self:_avatarCircle(logoHolder, 64, true, true)
    end

    self:_label(sidebar, string.upper(self.Name), {
        Position = UDim2.new(0, 0, 0, 94), Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center,
        Font = Enum.Font.GothamBold, TextSize = 20,
    })
    self:_label(sidebar, opts.Subtitle or "Frost UI", {
        Position = UDim2.new(0, 0, 0, 121), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center,
        TextSize = 12,
    }, subText)

    local sbDiv = create("Frame", {Size = UDim2.new(1, -32, 0, 1), Position = UDim2.new(0, 16, 0, 150), BorderSizePixel = 0, BackgroundTransparency = 0.4, Parent = sidebar})
    self:_bind(sbDiv, "BackgroundColor3", "Stroke")

    local tabList = create("ScrollingFrame", {
        Name = "TabList", Position = UDim2.new(0, 0, 0, 160), Size = UDim2.new(1, 0, 1, -236),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sidebar,
    })
    create("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = tabList})
    create("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList})
    self.TabList = tabList

    -- user card at the bottom
    local userCard = create("Frame", {Name = "UserCard", Position = UDim2.new(0, 12, 1, -68), Size = UDim2.new(1, -24, 0, 56), BorderSizePixel = 0, Parent = sidebar})
    self:_skin(userCard, 0, 0.4, "element")
    local avatar = self:_avatarCircle(userCard, 36, true, false)
    avatar.AnchorPoint = Vector2.new(0, 0.5)
    avatar.Position = UDim2.new(0, 10, 0.5, 0)
    self:_label(userCard, LocalPlayer.Name, {
        Position = UDim2.new(0, 56, 0, 10), Size = UDim2.new(1, -64, 0, 18), Font = Enum.Font.GothamBold, TextSize = 13,
    })
    self.UserSub = self:_label(userCard, "", {
        Position = UDim2.new(0, 56, 0, 29), Size = UDim2.new(1, -64, 0, 16), TextSize = 11,
    }, subText)

    -- header
    local header = create("Frame", {Name = "Header", Position = UDim2.new(0, 210, 0, 0), Size = UDim2.new(1, -210, 0, 56), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = main})
    local hLine = create("Frame", {Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), BorderSizePixel = 0, BackgroundTransparency = 0.4, Parent = header})
    self:_bind(hLine, "BackgroundColor3", "Stroke")
    self.TitleLabel = self:_label(header, "", {
        Position = UDim2.new(0, 20, 0, 0), Size = UDim2.new(1, -380, 1, 0), Font = Enum.Font.GothamBold, TextSize = 22,
    })

    local right = create("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0, 340, 1, 0), BackgroundTransparency = 1, Parent = header})
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
        HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder, Parent = right,
    })
    self:_pill(right, opts.Status or "Active", Color3.fromRGB(80, 220, 120), 1, "Text")
    self:_pill(right, opts.Version or "v1.0", nil, 2, "Accent")
    local minBtn = create("TextButton", {
        Name = "Minimize", Size = UDim2.new(0, 28, 0, 28), LayoutOrder = 3, Text = "-", Font = Enum.Font.GothamBold,
        TextSize = 18, AutoButtonColor = false, BorderSizePixel = 0, Parent = right,
    })
    fullCorner(minBtn)
    self:_bind(minBtn, "BackgroundColor3", "Element")
    self:_bind(minBtn, "BackgroundTransparency", function() return self:_elemTrans() end)
    self:_bind(minBtn, "TextColor3", "Text")
    self:_stroke(minBtn, 1, 0.4)
    self:_hover(minBtn)
    minBtn.MouseButton1Click:Connect(function() self:SetOpen(false) end)

    -- tab pages go in here
    self.Content = create("Frame", {
        Name = "Content", Position = UDim2.new(0, 210, 0, 56), Size = UDim2.new(1, -210, 1, -56),
        BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 3, Parent = main,
    })

    -- drag by the header
    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
        end
    end)
    self:_onInput("Changed", function(input)
        if dragging and isMove(input) then
            local d = input.Position - dragStart
            tween(main, {Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)}, 0.08)
        end
    end)
    self:_onInput("Ended", function(input)
        if isPress(input) then dragging = false end
    end)

    -- open / close on key
    self:_onInput("Began", function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if self._listening or UserInputService:GetFocusedTextBox() then return end
        if self.ToggleKey and input.KeyCode == self.ToggleKey then self:Toggle() end
    end)

    -- toasts
    local toasts = create("Frame", {
        Name = "Toasts", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.new(0, 300, 0, 400), BackgroundTransparency = 1, Parent = gui,
    })
    create("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, Parent = toasts})
    self.ToastHolder = toasts

    self:_buildWatermark()
    self:_buildMobileButton(opts)
    self:SetToggleKey(self.ToggleKey)
    self:ToggleSnow(opts.Snow ~= false, true)
    self:TogglePlushies(self.Plush.Enabled, true)
    self:_onInput("Began", function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and self.Open and self.Plush.Enabled and self.Plush.Interact then
            self:_plushPoke()
        end
    end)
    task.spawn(function() pcall(function() ContentProvider:PreloadAsync(self._plushAssets) end) end)
    if type(getgenv) == "function" then getgenv().__PlusheHub = self end

    local function opened()
        self:SetOpen(true)
        self:Notify("Welcome, " .. LocalPlayer.DisplayName, "Press " .. (self.ToggleKey and self.ToggleKey.Name or "your key") .. " to open / hide the menu", 4)
    end
    if opts.Welcome ~= false then
        self:_playWelcome(opened)
    else
        opened()
    end
    return self
end

-- welcome splash shown on launch, the menu opens when it's done (and still opens if the splash errors out)
function WindowClass:_playWelcome(onDone)
    task.spawn(function()
        local ok, err = pcall(function() self:_welcomeBody() end)
        if not ok then
            warn("[PlusheHub] welcome splash failed: " .. tostring(err))
            local w = self.Gui and self.Gui:FindFirstChild("Welcome")
            if w then w:Destroy() end
        end
        if not self._destroyed then onDone() end
    end)
end

function WindowClass:_welcomeBody()
    local g = create("CanvasGroup", {
        Name = "Welcome", Size = UDim2.new(0, 400, 0, 150), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), BorderSizePixel = 0, GroupTransparency = 1, ZIndex = 20, Parent = self.Gui,
    })
    self:_corner(g, 4)
    self:_bind(g, "BackgroundColor3", "Card")
    local sc = create("UIScale", {Scale = 0.9, Parent = g})
    local ring = create("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = g})
    self:_corner(ring, 4)
    self:_stroke(ring, 2, 0.15, "Accent")

    local av = self:_avatarCircle(g, 72, true, true)
    av.Position = UDim2.new(0, 22, 0, 22)
    self:_label(g, timeGreeting() .. ",", {Position = UDim2.new(0, 112, 0, 22), Size = UDim2.new(1, -130, 0, 16), TextSize = 11, Font = Enum.Font.GothamBold}, "Accent")
    self:_label(g, LocalPlayer.DisplayName, {Position = UDim2.new(0, 112, 0, 38), Size = UDim2.new(1, -130, 0, 30), TextSize = 24, Font = Enum.Font.GothamBold})
    local status = self:_label(g, "Loading " .. self.Name .. "...", {Position = UDim2.new(0, 112, 0, 70), Size = UDim2.new(1, -130, 0, 20), TextSize = 13}, subText)
    self:_label(g, "Press " .. (self.ToggleKey and self.ToggleKey.Name or "your key") .. " to open / hide the menu", {
        Position = UDim2.new(0, 22, 0, 102), Size = UDim2.new(1, -44, 0, 16), TextSize = 11,
    }, subText)
    local track = create("Frame", {Position = UDim2.new(0, 22, 0, 126), Size = UDim2.new(1, -44, 0, 4), BorderSizePixel = 0, Parent = g})
    fullCorner(track)
    self:_bind(track, "BackgroundColor3", field)
    local fill = create("Frame", {Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, Parent = track})
    fullCorner(fill)
    self:_bind(fill, "BackgroundColor3", "Accent")

    tween(g, {GroupTransparency = 0}, 0.35)
    tween(sc, {Scale = 1}, 0.45, Enum.EasingStyle.Back)
    tween(fill, {Size = UDim2.new(1, 0, 1, 0)}, 1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
    task.wait(1.0)
    status.Text = "Almost ready..."
    task.wait(0.8)
    status.Text = "Ready!"
    task.wait(0.3)
    tween(g, {GroupTransparency = 1}, 0.3)
    tween(sc, {Scale = 0.95}, 0.3)
    task.wait(0.32)
    if g.Parent then g:Destroy() end
end

-- show / hide
function WindowClass:SetOpen(state)
    state = state and true or false
    if self.Open == state then return end
    self.Open = state
    self._token = self._token + 1
    local token = self._token
    if state then
        self.Dimmer.Visible = true
        self.Main.Visible = true
        tween(self.Dimmer, {BackgroundTransparency = 0.45}, 0.3)
        tween(self.Scale, {Scale = self._fit}, 0.35, Enum.EasingStyle.Back)
    else
        tween(self.Dimmer, {BackgroundTransparency = 1}, 0.25)
        tween(self.Scale, {Scale = self._fit * 0.94}, 0.25)
        task.delay(0.3, function()
            if self._token == token and not self.Open then
                self.Main.Visible = false
                self.Dimmer.Visible = false
            end
        end)
    end
    self:_applyBlur()
end

function WindowClass:Toggle() self:SetOpen(not self.Open) end

function WindowClass:SetToggleKey(key)
    self.ToggleKey = toKeyCode(key)
    if self.UserSub then
        self.UserSub.Text = "Plushe Hub • " .. (self.ToggleKey and self.ToggleKey.Name or "None")
    end
end

function WindowClass:GetFlag(flag) return self.Flags[flag] end

function WindowClass:Destroy(instant)
    if self._destroyed then return end
    self._destroyed = true
    for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
    self._conns = {}
    if self._snowConn then self._snowConn:Disconnect() self._snowConn = nil end
    if self._plushConn then self._plushConn:Disconnect() self._plushConn = nil end
    if type(getgenv) == "function" and getgenv().__PlusheHub == self then getgenv().__PlusheHub = nil end
    if self._blur then
        local blur = self._blur
        tween(blur, {Size = 0}, 0.25)
        task.delay(0.4, function() pcall(function() blur:Destroy() end) end)
    end
    self.WMFrame.Visible = false
    if instant then
        self.Gui:Destroy()
    else
        self:SetOpen(false)
        task.delay(0.4, function() self.Gui:Destroy() end)
    end
end

-- theme
function WindowClass:OnThemeChanged(fn) table.insert(self._themeListeners, fn) end
function WindowClass:OnSnowChanged(fn) table.insert(self._snowListeners, fn) end
function WindowClass:OnGlassChanged(fn) table.insert(self._glassListeners, fn) end
function WindowClass:OnWatermarkChanged(fn) table.insert(self._wmListeners, fn) end
function WindowClass:OnPlushiesChanged(fn) table.insert(self._plushListeners, fn) end
function WindowClass:OnMobileChanged(fn) table.insert(self._mobileListeners, fn) end

function WindowClass:_notifyTheme()
    for _, fn in ipairs(self._themeListeners) do safeCall(fn, self.Theme) end
end

function WindowClass:_notifySnow()
    for _, fn in ipairs(self._snowListeners) do safeCall(fn, self.Snow) end
end

function WindowClass:_notifyGlass()
    for _, fn in ipairs(self._glassListeners) do safeCall(fn, self.Glass) end
end

function WindowClass:_notifyWM()
    for _, fn in ipairs(self._wmListeners) do safeCall(fn, self.WM) end
end

function WindowClass:_notifyPlush()
    for _, fn in ipairs(self._plushListeners) do safeCall(fn, self.Plush) end
end

function WindowClass:_notifyMobile()
    for _, fn in ipairs(self._mobileListeners) do safeCall(fn, self.Mobile) end
end

-- instant = skip the tweens (use it for sliders / color pickers while dragging)
function WindowClass:SetTheme(new, silent, instant)
    for k, v in pairs(new or {}) do
        if k == "WindowTransparency" and type(v) == "number" then
            self.Theme.WindowTransparency = math.clamp(v, 0, 0.5)
        elseif k == "Corner" and type(v) == "number" then
            self.Theme.Corner = math.clamp(v, 0, 20)
        elseif self.Theme[k] ~= nil and typeof(v) == "Color3" and k ~= "WindowTransparency" and k ~= "Corner" then
            self.Theme[k] = v
        end
    end
    self:_refresh(not instant)
    if not silent then self:_notifyTheme() end
end

function WindowClass:SetPreset(name)
    local found
    for presetName, data in pairs(Presets) do
        if string.lower(presetName) == string.lower(tostring(name)) then found = data break end
    end
    if not found then return false end
    local colors = {}
    for _, k in ipairs(COLOR_KEYS) do colors[k] = found[k] end
    self:SetTheme(colors, false)
    return true
end

-- liquid glass
function WindowClass:_applyBlur()
    if not self._blur then return end
    local target = (self.Glass.Enabled and self.Open) and self.Glass.Blur or 0
    tween(self._blur, {Size = target}, 0.3)
end

function WindowClass:SetGlass(state, silent)
    self.Glass.Enabled = state and true or false
    self.GlassShine.Visible = self.Glass.Enabled
    self._strokeGrad.Enabled = self.Glass.Enabled
    self:_refresh(true)
    self:_applyBlur()
    if not silent then self:_notifyGlass() end
end

function WindowClass:SetGlassTransparency(n, silent, instant)
    self.Glass.Transparency = math.clamp(tonumber(n) or 0.4, 0.05, 0.85)
    self:_refresh(not instant)
    if not silent then self:_notifyGlass() end
end

function WindowClass:SetGlassBlur(n, silent)
    self.Glass.Blur = math.clamp(tonumber(n) or 14, 0, 40)
    self:_applyBlur()
    if not silent then self:_notifyGlass() end
end

-- snow
local SNOW_W, SNOW_H = 800, 600

function WindowClass:_newFlake()
    local size = math.random(2, 6)
    local x, y = math.random() * SNOW_W, math.random() * SNOW_H
    local obj = create("Frame", {
        Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(x, y), BackgroundColor3 = self.Snow.Color,
        BackgroundTransparency = 0.2 + math.random() * 0.6, BorderSizePixel = 0, Active = false, Parent = self.SnowLayer,
    })
    fullCorner(obj)
    return {
        obj = obj, size = size, x = x, y = y,
        speed = 18 + size * 9 + math.random() * 22, amp = 4 + math.random() * 14,
        freq = 0.6 + math.random() * 1.4, phase = math.random() * 6.283,
    }
end

function WindowClass:_snowFill()
    local target = self.Snow.Intensity
    while #self._flakes < target do table.insert(self._flakes, self:_newFlake()) end
    while #self._flakes > target do
        local fl = table.remove(self._flakes)
        fl.obj:Destroy()
    end
end

-- runs at ~40 updates per second at most, and not at all while the menu is hidden
function WindowClass:_snowStep(dt)
    if not self.Open then return end
    local acc = self._snowAcc + dt
    if acc < 0.025 then
        self._snowAcc = acc
        return
    end
    self._snowAcc = 0
    local t = self._snowT + acc
    self._snowT = t
    local flakes = self._flakes
    for i = 1, #flakes do
        local fl = flakes[i]
        local y = fl.y + fl.speed * acc
        if y > SNOW_H + fl.size then
            y = -fl.size
            fl.x = math.random() * SNOW_W
        end
        fl.y = y
        fl.obj.Position = UDim2.fromOffset(fl.x + math.sin(t * fl.freq + fl.phase) * fl.amp, y)
    end
end

function WindowClass:ToggleSnow(state, silent)
    state = state and true or false
    self.Snow.Enabled = state
    if state then
        self.SnowLayer.Visible = true
        self:_snowFill()
        if not self._snowConn then
            self._snowConn = RunService.Heartbeat:Connect(function(dt) self:_snowStep(dt) end)
        end
    else
        if self._snowConn then self._snowConn:Disconnect() self._snowConn = nil end
        for _, fl in ipairs(self._flakes) do fl.obj:Destroy() end
        self._flakes = {}
        self.SnowLayer.Visible = false
    end
    if not silent then self:_notifySnow() end
end

function WindowClass:SetSnowColor(color, silent)
    if typeof(color) ~= "Color3" then return end
    self.Snow.Color = color
    for _, fl in ipairs(self._flakes) do fl.obj.BackgroundColor3 = color end
    if not silent then self:_notifySnow() end
end

function WindowClass:SetSnowIntensity(n, silent)
    n = math.floor(math.clamp(tonumber(n) or 50, 5, 150))
    self.Snow.Intensity = n
    if self.Snow.Enabled then self:_snowFill() end
    if not silent then self:_notifySnow() end
end

-- falling plushies: small 2d physics (gravity, bounce, collisions, squash on impact, cursor push). no rotation, they stay upright
-- they live under the interface like the snow
function WindowClass:_newPlushie()
    local assets = self._plushAssets
    if #assets == 0 then return nil end
    local k = 0.8 + math.random() * 0.4
    local size = self.Plush.Size * k
    local r = size * 0.4
    local x = r + math.random() * (SNOW_W - 2 * r)
    local obj = create("ImageLabel", {
        Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, -size),
        BackgroundTransparency = 1, BorderSizePixel = 0, Image = assets[math.random(1, #assets)], ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Fit, Active = false, Parent = self.PlushLayer,
    })
    return {
        obj = obj, k = k, size = size, r = r, x = x, y = -size,
        vx = (math.random() - 0.5) * 140, vy = math.random() * 60,
        sq = 0, sqOn = false,
        age = 0, life = 16 + math.random() * 10, dying = false, fade = 0, settled = false,
    }
end

-- cursor position in the plush layer's own 800x600 space
function WindowClass:_plushMouse()
    local layer = self.PlushLayer
    local sc = layer.AbsoluteSize.X / SNOW_W
    if sc <= 0 then return nil end
    local m = UserInputService:GetMouseLocation()
    return (m.X - layer.AbsolutePosition.X) / sc, (m.Y - layer.AbsolutePosition.Y) / sc
end

-- click = launch the plushies around the cursor
function WindowClass:_plushPoke()
    local mx, my = self:_plushMouse()
    if not mx then return end
    for _, p in ipairs(self._plushies) do
        local dx, dy = p.x - mx, p.y - my
        if dx * dx + dy * dy < 75 * 75 then
            p.vy = -(450 + math.random() * 250)
            p.vx = p.vx + (math.random() - 0.5) * 300 + dx * 2
            p.sq = 0.7
        end
    end
end

function WindowClass:_plushStep(dt)
    if not self.Open then return end
    dt = math.min(dt, 1 / 30)
    local P, list = self.Plush, self._plushies

    -- spawn rate follows the limit (more allowed = faster refill), the total, fading ones included, never passes the cap
    self._plushSpawn = self._plushSpawn + dt
    if self._plushSpawn >= math.clamp(8 / P.Max, 0.06, 0.5) then
        self._plushSpawn = 0
        local alive = 0
        for i = 1, #list do
            if not list[i].dying then alive = alive + 1 end
        end
        if alive < P.Max and #list < PLUSH_MAX then
            local p = self:_newPlushie()
            if p then table.insert(list, p) end
        end
    end

    local mx, my
    if P.Interact then mx, my = self:_plushMouse() end

    -- movement + cursor push + walls + floor
    local g, e = P.Gravity, P.Bounce
    local drag = 1 - 0.12 * dt
    local n = #list
    for i = 1, n do
        local p = list[i]
        p.age = p.age + dt
        p.vy = p.vy + g * dt
        p.vx = p.vx * drag
        if mx then
            local dx, dy = p.x - mx, p.y - my
            local d2 = dx * dx + dy * dy
            if d2 < PLUSH_PUSH * PLUSH_PUSH and d2 > 1 then
                local d = math.sqrt(d2)
                local f = (1 - d / PLUSH_PUSH) * 1600 * dt
                p.vx = p.vx + dx / d * f
                p.vy = p.vy + dy / d * f
            end
        end
        p.vx = math.clamp(p.vx, -1400, 1400)
        p.vy = math.clamp(p.vy, -1400, 1400)
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        local r = p.r
        if p.x < r then
            p.x = r
            p.vx = -p.vx * e
        elseif p.x > SNOW_W - r then
            p.x = SNOW_W - r
            p.vx = -p.vx * e
        end
        if p.y > SNOW_H - r then
            p.y = SNOW_H - r
            if p.vy > 120 then p.sq = math.max(p.sq, math.min(1, p.vy / 900)) end
            if p.vy > 0 then p.vy = -p.vy * e end
            if math.abs(p.vy) < 40 then p.vy = 0 end
            p.vx = p.vx * (1 - 4 * dt)
        end
    end

    -- plushie vs plushie (circles, equal mass)
    for i = 1, n - 1 do
        local a = list[i]
        for j = i + 1, n do
            local b = list[j]
            local dx, dy = a.x - b.x, a.y - b.y
            local minD = a.r + b.r
            local d2 = dx * dx + dy * dy
            if d2 < minD * minD and d2 > 0.0001 then
                local d = math.sqrt(d2)
                local nx, ny = dx / d, dy / d
                local push = (minD - d) * 0.5
                a.x = a.x + nx * push
                a.y = a.y + ny * push
                b.x = b.x - nx * push
                b.y = b.y - ny * push
                local vn = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny
                if vn < -5 then
                    local imp = -(1 + e) * vn * 0.5
                    a.vx = a.vx + imp * nx
                    a.vy = a.vy + imp * ny
                    b.vx = b.vx - imp * nx
                    b.vy = b.vy - imp * ny
                    if vn < -80 then
                        local s = math.min(0.6, -vn / 900)
                        a.sq = math.max(a.sq, s)
                        b.sq = math.max(b.sq, s)
                    end
                end
            end
        end
    end

    -- lifetime, fade in / out, squash & stretch, apply to the instances
    for i = n, 1, -1 do
        local p = list[i]
        local obj = p.obj
        local keep = true
        if not p.dying and p.age >= p.life then
            p.dying = true
            p.fade = 0
        end
        if p.dying then
            p.fade = p.fade + dt
            local f = p.fade / 0.6
            if f >= 1 then
                obj:Destroy()
                table.remove(list, i)
                keep = false
            else
                obj.ImageTransparency = PLUSH_ALPHA + (1 - PLUSH_ALPHA) * f
            end
        elseif p.age < 0.35 then
            obj.ImageTransparency = 1 - (1 - PLUSH_ALPHA) * (p.age / 0.35)
        elseif not p.settled then
            p.settled = true
            obj.ImageTransparency = PLUSH_ALPHA
        end
        if keep then
            local yoff = 0
            if p.sq > 0.01 then
                p.sq = p.sq * (1 - 10 * dt)
                local w, h = p.size * (1 + 0.3 * p.sq), p.size * (1 - 0.3 * p.sq)
                obj.Size = UDim2.fromOffset(w, h)
                yoff = (p.size - h) * 0.4
                p.sqOn = true
            elseif p.sqOn then
                p.sqOn = false
                p.sq = 0
                obj.Size = UDim2.fromOffset(p.size, p.size)
            end
            obj.Position = UDim2.fromOffset(p.x, p.y + yoff)
        end
    end
end

function WindowClass:TogglePlushies(state, silent)
    state = state and true or false
    self.Plush.Enabled = state
    if state then
        self.PlushLayer.Visible = true
        if not self._plushConn then
            self._plushConn = RunService.Heartbeat:Connect(function(dt) self:_plushStep(dt) end)
        end
    else
        if self._plushConn then self._plushConn:Disconnect() self._plushConn = nil end
        -- everything fades out and is removed
        for _, p in ipairs(self._plushies) do
            local obj = p.obj
            tween(obj, {ImageTransparency = 1}, 0.3)
            task.delay(0.35, function() if obj.Parent then obj:Destroy() end end)
        end
        self._plushies = {}
        task.delay(0.4, function()
            if not self.Plush.Enabled then self.PlushLayer.Visible = false end
        end)
    end
    if not silent then self:_notifyPlush() end
end

function WindowClass:SetPlushieMax(n, silent)
    self.Plush.Max = math.floor(math.clamp(tonumber(n) or 30, 1, PLUSH_MAX))
    local alive = 0
    for _, p in ipairs(self._plushies) do
        if not p.dying then alive = alive + 1 end
    end
    -- too many? the oldest ones start fading
    for _, p in ipairs(self._plushies) do
        if alive <= self.Plush.Max then break end
        if not p.dying then
            p.dying = true
            p.fade = 0
            alive = alive - 1
        end
    end
    if not silent then self:_notifyPlush() end
end

function WindowClass:SetPlushieSize(n, silent)
    self.Plush.Size = math.clamp(tonumber(n) or 52, 24, 96)
    for _, p in ipairs(self._plushies) do
        p.size = self.Plush.Size * p.k
        p.r = p.size * 0.4
        p.obj.Size = UDim2.fromOffset(p.size, p.size)
    end
    if not silent then self:_notifyPlush() end
end

function WindowClass:SetPlushieGravity(n, silent)
    self.Plush.Gravity = math.clamp(tonumber(n) or 900, 100, 2000)
    if not silent then self:_notifyPlush() end
end

function WindowClass:SetPlushieInteract(state, silent)
    self.Plush.Interact = state and true or false
    if not silent then self:_notifyPlush() end
end

function WindowClass:SetPlushieBounce(n, silent)
    self.Plush.Bounce = math.clamp(tonumber(n) or 0.45, 0, 0.95)
    if not silent then self:_notifyPlush() end
end

-- swap the plushie pictures at runtime (list of ids / paths, duplicates are removed)
function WindowClass:SetPlushieAssets(list)
    self._plushAssets = buildAssetList(list)
    for _, p in ipairs(self._plushies) do p.obj:Destroy() end
    self._plushies = {}
    task.spawn(function() pcall(function() ContentProvider:PreloadAsync(self._plushAssets) end) end)
end

-- watermark: avatar | title | user | game | time | fps | ping, each part can be turned off
function WindowClass:_measurePing()
    local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    self._ping = ok and math.floor(ping + 0.5) or 0
end

function WindowClass:_buildWatermark()
    local f = create("Frame", {
        Name = "Watermark", Size = UDim2.new(0, 0, 0, 29), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 5, Parent = self.Gui,
    })
    self.WMCorner = create("UICorner", {Parent = f})
    self.WMStroke = create("UIStroke", {Thickness = 1.2, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f})
    self.WMStrokeGrad = create("UIGradient", {Rotation = 0, Parent = self.WMStroke})
    self.WMGrad = create("UIGradient", {Rotation = 90, Parent = f})
    create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = f})
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder, Parent = f,
    })
    self.WMFrame = f
    self._wmItems, self._wmSeg = {}, {}

    self:_measurePing()
    self:_wmBuild()
    self:SetWatermarkPosition(self.WM.PosName, true)

    -- game name (async, GetProductInfo can be slow or fail)
    task.spawn(function()
        local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
        if ok and info and info.Name then
            self._gameName = info.Name
        else
            self._gameName = game.Name ~= "" and game.Name or "Unknown"
        end
        self:_wmUpdate(true)
    end)

    -- drag the watermark with the mouse
    local dragging, grab = false, Vector2.new()
    f.InputBegan:Connect(function(input)
        if isPress(input) then
            local ap = f.AbsolutePosition
            f.AnchorPoint = Vector2.new(0, 0)
            f.Position = UDim2.fromOffset(ap.X, ap.Y)
            grab = inputPos(input) - ap
            dragging = true
        end
    end)
    self:_onInput("Changed", function(input)
        if dragging and isMove(input) then
            local p = inputPos(input) - grab
            local screen, size = self.Gui.AbsoluteSize, f.AbsoluteSize
            f.Position = UDim2.fromOffset(
                math.clamp(p.X, 0, math.max(0, screen.X - size.X)),
                math.clamp(p.Y, 0, math.max(0, screen.Y - size.Y))
            )
        end
    end)
    self:_onInput("Ended", function(input)
        if dragging and isPress(input) then
            dragging = false
            local ap, screen = f.AbsolutePosition, self.Gui.AbsoluteSize
            self.WM.PosName = "Custom"
            self.WM.Pos = {ax = 0, ay = 0, px = ap.X / math.max(1, screen.X), py = ap.Y / math.max(1, screen.Y), ox = 0, oy = 0}
            f.Position = UDim2.new(self.WM.Pos.px, 0, self.WM.Pos.py, 0)
            self:_notifyWM()
        end
    end)

    -- fps every ~0.3s, ping once per second
    local frames, acc, pingAcc = 0, 0, 0
    self:_connect(RunService.Heartbeat, function(dt)
        if not self.WM.Enabled then return end
        frames = frames + 1
        acc = acc + dt
        if acc >= 0.3 then
            self._fps = math.floor(frames / acc + 0.5)
            pingAcc = pingAcc + acc
            frames, acc = 0, 0
            if pingAcc >= 1 then
                pingAcc = 0
                self:_measurePing()
            end
            self:_wmUpdate(false)
        end
    end)

    self:_bindFn(function() self:_applyWatermark() end)
end

function WindowClass:_wmBuild()
    local wm, f = self.WM, self.WMFrame
    for _, item in ipairs(self._wmItems) do item.obj:Destroy() end
    self._wmItems, self._wmSeg = {}, {}
    local order, hasText = 0, false

    local function nextOrder()
        order = order + 1
        return order
    end

    local function seg(kind)
        if hasText then
            local d = create("Frame", {Size = UDim2.new(0, 1, 0.5, 0), BorderSizePixel = 0, LayoutOrder = nextOrder(), Parent = f})
            table.insert(self._wmItems, {obj = d, kind = "divider"})
        end
        hasText = true
        local l = create("TextLabel", {
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, BorderSizePixel = 0,
            RichText = true, Text = "", Font = Enum.Font.GothamMedium, TextSize = wm.TextSize,
            TextTruncate = Enum.TextTruncate.None, LayoutOrder = nextOrder(), Parent = f,
        })
        create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = l})
        if kind == "game" then
            l.TextTruncate = Enum.TextTruncate.AtEnd
            create("UISizeConstraint", {MaxSize = Vector2.new(190, 1000), Parent = l})
        end
        table.insert(self._wmItems, {obj = l, kind = "text"})
        self._wmSeg[kind] = l
    end

    if wm.ShowAvatar then
        local box = create("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder(), Parent = f})
        local circle = self:_avatarCircle(box, 20, false, false)
        circle.AnchorPoint = Vector2.new(0.5, 0.5)
        circle.Position = UDim2.new(0.5, 0, 0.5, 0)
        local ringStroke = create("UIStroke", {Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = circle})
        table.insert(self._wmItems, {obj = box, kind = "avatar", circle = circle, ring = ringStroke})
    end
    if wm.ShowTitle and wm.Title ~= "" then seg("title") end
    if wm.ShowUser then seg("user") end
    if wm.ShowGame then seg("game") end
    if wm.ShowTime then seg("time") end
    if wm.ShowFPS then seg("fps") end
    if wm.ShowPing then seg("ping") end

    self:_applyWatermark()
end

-- text of the segments, only assigns when something actually changed
function WindowClass:_wmUpdate(force)
    local wm, c, seg = self.WM, self._wmColors, self._wmSeg
    if not c then return end
    local function set(l, text)
        if l and (force or l.Text ~= text) then l.Text = text end
    end
    if seg.title then
        set(seg.title, string.format('<font color="%s"><b>%s</b></font>', c.accent, richEscape(wm.Title)))
    end
    if seg.user then
        set(seg.user, richEscape(wm.DisplayName and LocalPlayer.DisplayName or LocalPlayer.Name))
    end
    if seg.game then set(seg.game, richEscape(self._gameName)) end
    if seg.time then set(seg.time, os.date(wm.Time12 and "%I:%M:%S %p" or "%H:%M:%S")) end
    if seg.fps then
        local col = c.text
        if wm.ColorStats then col = self._fps >= 55 and STAT_GOOD or (self._fps >= 30 and STAT_WARN or STAT_BAD) end
        set(seg.fps, string.format('<font color="%s"><b>%d</b></font> <font color="%s">FPS</font>', col, self._fps, c.sub))
    end
    if seg.ping then
        local col = c.text
        if wm.ColorStats then col = self._ping <= 90 and STAT_GOOD or (self._ping <= 160 and STAT_WARN or STAT_BAD) end
        set(seg.ping, string.format('<font color="%s"><b>%d</b></font> <font color="%s">ms</font>', col, self._ping, c.sub))
    end
end

function WindowClass:_applyWatermark()
    local wm, t = self.WM, self.Theme
    local custom = wm.CustomColors
    local bg = custom and wm.BgColor or t.Card
    local tx = custom and wm.TextColor or t.Text
    local ac = custom and wm.AccentColor or t.Accent
    local edge = custom and lighten(bg, 0.18) or t.Stroke
    local sub = tx:Lerp(bg, 0.55)
    local f = self.WMFrame
    f.Visible = wm.Enabled and not self._destroyed
    f.BackgroundTransparency = wm.Transparency
    f.Size = UDim2.new(0, 0, 0, wm.TextSize + 16)
    self.WMGrad.Color = ColorSequence.new(lighten(bg, 0.1), bg)
    self.WMStrokeGrad.Color = ColorSequence.new(ac, edge)
    self.WMCorner.CornerRadius = wm.Pill and UDim.new(1, 0) or UDim.new(0, 8)
    self._wmColors = {accent = hex(ac), sub = hex(sub), text = hex(tx)}

    local avSize = wm.TextSize + 7
    for _, item in ipairs(self._wmItems) do
        if item.kind == "text" then
            item.obj.TextColor3 = tx
            item.obj.TextSize = wm.TextSize
        elseif item.kind == "divider" then
            item.obj.BackgroundColor3 = sub
        elseif item.kind == "avatar" then
            item.obj.Size = UDim2.fromOffset(avSize + 4, avSize)
            item.circle.Size = UDim2.fromOffset(avSize, avSize)
            item.ring.Color = ac
        end
    end
    self:_wmUpdate(true)
end

function WindowClass:SetWatermark(patch, silent)
    local rebuild = false
    for k, v in pairs(patch or {}) do
        local cur = self.WM[k]
        if cur ~= nil and k ~= "Pos" and k ~= "PosName" and typeof(cur) == typeof(v) then
            if k == "TextSize" then v = math.clamp(math.floor(v), 9, 24) end
            if k == "Transparency" then v = math.clamp(v, 0, 1) end
            if WM_REBUILD[k] and cur ~= v then rebuild = true end
            if k == "Title" and (cur == "") ~= (v == "") then rebuild = true end
            self.WM[k] = v
        end
    end
    if rebuild then self:_wmBuild() else self:_applyWatermark() end
    if not silent then self:_notifyWM() end
end

function WindowClass:ToggleWatermark(state, silent)
    self:SetWatermark({Enabled = state and true or false}, silent)
end

-- pos = preset name ("Top Left", ...) or a table with ax/ay/px/py/ox/oy
function WindowClass:SetWatermarkPosition(pos, silent)
    if type(pos) == "string" then
        local p = WM_POSITIONS[pos]
        if not p then return false end
        self.WM.PosName = pos
        self.WM.Pos = copyTable(p)
    elseif type(pos) == "table" then
        self.WM.PosName = "Custom"
        self.WM.Pos = {
            ax = tonumber(pos.ax) or 0, ay = tonumber(pos.ay) or 0, px = tonumber(pos.px) or 0,
            py = tonumber(pos.py) or 0, ox = tonumber(pos.ox) or 0, oy = tonumber(pos.oy) or 0,
        }
    else
        return false
    end
    local p = self.WM.Pos
    self.WMFrame.AnchorPoint = Vector2.new(p.ax, p.ay)
    self.WMFrame.Position = UDim2.new(p.px, p.ox, p.py, p.oy)
    if not silent then self:_notifyWM() end
    return true
end

-- floating round button for phones / tablets: tap = open / hide the menu, drag = move it
function WindowClass:_buildMobileButton(opts)
    local customIcon = resolveAsset(opts.MobileIcon)
    local circle
    if customIcon then
        circle = create("Frame", {Size = UDim2.fromOffset(54, 54), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = self.Gui})
        fullCorner(circle)
        local grad = create("UIGradient", {Rotation = 45, Parent = circle})
        self:_bindFn(function() grad.Color = ColorSequence.new(self.Theme.Accent, lighten(self.Theme.Accent, 0.4)) end)
        create("ImageLabel", {
            Size = UDim2.new(0.6, 0, 0.6, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
            BackgroundTransparency = 1, Image = customIcon, ScaleType = Enum.ScaleType.Fit, Parent = circle,
        })
        self:_stroke(circle, 2, 0.15, "Accent")
    else
        circle = self:_avatarCircle(self.Gui, 54, true, true)
    end
    circle.Name = "MobileButton"
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Position = UDim2.new(self.Mobile.Px, 0, self.Mobile.Py, 0)
    circle.ZIndex = 30
    circle.Active = true
    circle.Visible = self.Mobile.Enabled
    local scale = create("UIScale", {Parent = circle})
    self.MobileBtn = circle

    local pressed, pressInput, moved = false, nil, false
    local startPos, startCenter = Vector2.new(), Vector2.new()
    circle.InputBegan:Connect(function(input)
        if isPress(input) then
            pressed, pressInput, moved = true, input, false
            startPos = inputPos(input)
            startCenter = circle.AbsolutePosition + circle.AbsoluteSize / 2
            tween(scale, {Scale = 0.9}, 0.1)
        end
    end)
    self:_onInput("Changed", function(input)
        if not pressed or not isMove(input) then return end
        if input.UserInputType == Enum.UserInputType.Touch and input ~= pressInput then return end
        local p = inputPos(input)
        if not moved and (p - startPos).Magnitude > 8 then moved = true end
        if moved then
            local screen = self.Gui.AbsoluteSize
            local c = startCenter + (p - startPos)
            self.Mobile.Px = math.clamp(c.X / math.max(1, screen.X), 0.03, 0.97)
            self.Mobile.Py = math.clamp(c.Y / math.max(1, screen.Y), 0.05, 0.95)
            circle.Position = UDim2.new(self.Mobile.Px, 0, self.Mobile.Py, 0)
        end
    end)
    self:_onInput("Ended", function(input)
        if pressed and isPress(input) and (input.UserInputType ~= Enum.UserInputType.Touch or input == pressInput) then
            pressed = false
            tween(scale, {Scale = 1}, 0.15)
            if moved then self:_notifyMobile() else self:Toggle() end
        end
    end)
end

function WindowClass:SetMobileButton(state, silent)
    self.Mobile.Enabled = state and true or false
    if self.MobileBtn then self.MobileBtn.Visible = self.Mobile.Enabled end
    if not silent then self:_notifyMobile() end
end

function WindowClass:SetMobileButtonPosition(px, py, silent)
    self.Mobile.Px = math.clamp(tonumber(px) or self.Mobile.Px, 0.03, 0.97)
    self.Mobile.Py = math.clamp(tonumber(py) or self.Mobile.Py, 0.05, 0.95)
    if self.MobileBtn then self.MobileBtn.Position = UDim2.new(self.Mobile.Px, 0, self.Mobile.Py, 0) end
    if not silent then self:_notifyMobile() end
end

-- notifications
function WindowClass:Notify(title, text, duration)
    duration = duration or 3
    self._toastOrder = self._toastOrder + 1
    local toast = create("CanvasGroup", {
        Size = UDim2.new(1, 0, 0, 58), BorderSizePixel = 0, GroupTransparency = 1,
        LayoutOrder = self._toastOrder, Parent = self.ToastHolder,
    })
    fixedCorner(toast, 8)
    self:_bind(toast, "BackgroundColor3", "Card")
    local bar = create("Frame", {Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, Parent = toast})
    self:_bind(bar, "BackgroundColor3", "Accent")
    self:_label(toast, title or "", {Position = UDim2.new(0, 14, 0, 6), Size = UDim2.new(1, -22, 0, 18), Font = Enum.Font.GothamBold})
    self:_label(toast, text or "", {
        Position = UDim2.new(0, 14, 0, 26), Size = UDim2.new(1, -22, 0, 26), TextSize = 12, TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.None,
    }, subText)
    tween(toast, {GroupTransparency = 0}, 0.25)
    task.delay(duration, function()
        if toast.Parent then
            tween(toast, {GroupTransparency = 1}, 0.3)
            task.delay(0.35, function() if toast.Parent then toast:Destroy() end end)
        end
    end)
end

-- configs
local function serialize(api)
    local v = api:Get()
    if api.Type == "Color" then
        return colorToTable(v)
    elseif api.Type == "Keybind" then
        return v and v.Name or "None"
    end
    return v
end

local function deserialize(api, v)
    if api.Type == "Color" and type(v) == "table" then return tableToColor(v) end
    return v
end

function WindowClass:_configPath(name)
    return self.ConfigFolder .. "/" .. name .. ".json"
end

function WindowClass:_ensureFolder()
    if type(isfolder) == "function" then
        if not isfolder(self.ConfigFolder) then makefolder(self.ConfigFolder) end
    else
        pcall(makefolder, self.ConfigFolder)
    end
end

function WindowClass:SaveConfig(configName)
    local name = sanitizeName(configName)
    if not name then return false, "Invalid config name" end
    if not fsAvailable() then return false, "File functions are not available in this executor" end

    local data = {version = 5, theme = {}, snow = {}, glass = {}, plush = {}, mobile = {}, wm = {}, flags = {}}
    for _, k in ipairs(COLOR_KEYS) do data.theme[k] = colorToTable(self.Theme[k]) end
    data.theme.WindowTransparency = self.Theme.WindowTransparency
    data.theme.Corner = self.Theme.Corner
    data.snow = {enabled = self.Snow.Enabled, intensity = self.Snow.Intensity, color = colorToTable(self.Snow.Color)}
    data.glass = {enabled = self.Glass.Enabled, transparency = self.Glass.Transparency, blur = self.Glass.Blur}
    data.plush = {enabled = self.Plush.Enabled, max = self.Plush.Max, size = self.Plush.Size, gravity = self.Plush.Gravity, bounce = self.Plush.Bounce, interact = self.Plush.Interact}
    data.mobile = {px = self.Mobile.Px, py = self.Mobile.Py}
    for k, v in pairs(self.WM) do
        if typeof(v) == "Color3" then data.wm[k] = colorToTable(v)
        elseif k == "Pos" then data.wm[k] = copyTable(v)
        else data.wm[k] = v end
    end
    for flag, api in pairs(self.Elements) do
        if tostring(flag):sub(1, 1) ~= "_" then data.flags[flag] = serialize(api) end
    end

    local ok, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok then return false, "JSON error: " .. tostring(encoded) end
    local ok2, err = pcall(function()
        self:_ensureFolder()
        writefile(self:_configPath(name), encoded)
    end)
    if not ok2 then return false, "Write error: " .. tostring(err) end
    return true, "Config '" .. name .. "' saved"
end

function WindowClass:LoadConfig(configName)
    local name = sanitizeName(configName)
    if not name then return false, "Invalid config name" end
    if not fsAvailable() then return false, "File functions are not available in this executor" end
    local path = self:_configPath(name)
    local okExists, exists = pcall(isfile, path)
    if not okExists or not exists then return false, "Config '" .. name .. "' not found" end
    local okRead, raw = pcall(readfile, path)
    if not okRead then return false, "Read error: " .. tostring(raw) end
    local okDec, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not okDec or type(data) ~= "table" then return false, "Config file is corrupted" end

    if type(data.theme) == "table" then
        local th = {}
        for k, v in pairs(data.theme) do
            if type(v) == "table" then th[k] = tableToColor(v)
            elseif type(v) == "number" then th[k] = v end
        end
        self:SetTheme(th, false)
    end
    if type(data.snow) == "table" then
        if type(data.snow.color) == "table" then self:SetSnowColor(tableToColor(data.snow.color), true) end
        if type(data.snow.intensity) == "number" then self:SetSnowIntensity(data.snow.intensity, true) end
        self:ToggleSnow(data.snow.enabled == true, false)
    end
    if type(data.glass) == "table" then
        if type(data.glass.transparency) == "number" then self.Glass.Transparency = math.clamp(data.glass.transparency, 0.05, 0.85) end
        if type(data.glass.blur) == "number" then self.Glass.Blur = math.clamp(data.glass.blur, 0, 40) end
        self:SetGlass(data.glass.enabled == true, false)
    end
    if type(data.plush) == "table" then
        local d = data.plush
        if type(d.max) == "number" then self:SetPlushieMax(d.max, true) end
        if type(d.size) == "number" then self:SetPlushieSize(d.size, true) end
        if type(d.gravity) == "number" then self:SetPlushieGravity(d.gravity, true) end
        if type(d.bounce) == "number" then self:SetPlushieBounce(d.bounce, true) end
        if type(d.interact) == "boolean" then self:SetPlushieInteract(d.interact, true) end
        self:TogglePlushies(d.enabled == true, false)
    end
    if type(data.mobile) == "table" then
        self:SetMobileButtonPosition(data.mobile.px, data.mobile.py, true)
    end
    if type(data.wm) == "table" then
        local patch = {}
        for k, v in pairs(data.wm) do
            if k ~= "Pos" and k ~= "PosName" then
                if type(v) == "table" then patch[k] = tableToColor(v) else patch[k] = v end
            end
        end
        if type(data.wm.Pos) == "table" then
            self:SetWatermarkPosition(data.wm.Pos, true)
            if type(data.wm.PosName) == "string" then self.WM.PosName = data.wm.PosName end
        end
        self:SetWatermark(patch, false)
    end
    local flags = type(data.flags) == "table" and data.flags or {}
    for flag, value in pairs(flags) do
        local api = self.Elements[flag]
        if api and tostring(flag):sub(1, 1) ~= "_" then
            local ok, err = pcall(function() api:Set(deserialize(api, value), true) end)
            if not ok then warn("[PlusheHub] couldn't load " .. tostring(flag) .. ": " .. tostring(err)) end
        end
    end
    return true, "Config '" .. name .. "' loaded"
end

function WindowClass:GetConfigs()
    local list = {}
    if type(listfiles) == "function" then
        local ok, files = pcall(listfiles, self.ConfigFolder)
        if ok and type(files) == "table" then
            for _, p in ipairs(files) do
                local n = tostring(p):match("([^/\\]+)%.json$")
                if n then table.insert(list, n) end
            end
        end
    end
    table.sort(list)
    return list
end

-- tabs. icon = roblox asset id (number, "123" or "rbxassetid://123"), a file path for getcustomasset, or empty for no icon
function WindowClass:CreateTab(name, icon)
    local win = self
    local tab = setmetatable({Window = self, Name = name, _orders = {0, 0}}, TabClass)
    table.insert(self.Tabs, tab)

    local btn = create("TextButton", {
        Name = "Tab_" .. tostring(name), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        LayoutOrder = #self.Tabs, Parent = self.TabList,
    })
    self:_corner(btn, -2)
    local grad = create("UIGradient", {Rotation = 20, Parent = btn})

    local iconObj
    local labelX = 14
    local asset = resolveAsset(icon)
    if asset then
        iconObj = create("ImageLabel", {
            Size = UDim2.new(0, 20, 0, 20), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0),
            BackgroundTransparency = 1, Image = asset, Parent = btn,
        })
        labelX = 42
    end
    local label = create("TextLabel", {
        Position = UDim2.new(0, labelX, 0, 0), Size = UDim2.new(1, -labelX - 6, 1, 0), BackgroundTransparency = 1,
        Text = tostring(name), Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
    })

    -- page: scroll -> two columns
    local page = create("ScrollingFrame", {
        Name = "Page_" .. tostring(name), Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false,
        Parent = self.Content,
    })
    self:_bind(page, "ScrollBarImageColor3", "Accent")
    -- vertical padding only; the sides are done with an explicit offset because scale sizes inside a ScrollingFrame ignore UIPadding
    create("UIPadding", {PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 16), Parent = page})
    local holder = create("Frame", {
        Position = UDim2.new(0, 16, 0, 0), Size = UDim2.new(1, -34, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, BorderSizePixel = 0, Parent = page,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12),
        VerticalAlignment = Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder,
    })
    local columns = {}
    for i = 1, 2 do
        local col = create("Frame", {
            Name = "Column" .. i, Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = i, Parent = holder,
        })
        create("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col})
        columns[i] = col
    end
    tab.Page, tab.Button, tab.Columns = page, btn, columns

    local function render(animate)
        local t = win.Theme
        local active = (win.CurrentTab == tab)
        grad.Color = ColorSequence.new(t.Accent, lighten(t.Accent, 0.45))
        local fg = active and onAccent(t) or dimText(t)
        local trans = active and 0 or 1
        if animate then
            tween(btn, {BackgroundTransparency = trans}, 0.22)
            tween(label, {TextColor3 = fg}, 0.22)
            if iconObj then tween(iconObj, {ImageColor3 = fg}, 0.22) end
        else
            btn.BackgroundTransparency = trans
            label.TextColor3 = fg
            if iconObj then iconObj.ImageColor3 = fg end
        end
    end
    tab._render = render
    self:_bindFn(render)

    btn.MouseEnter:Connect(function()
        if win.CurrentTab ~= tab then tween(btn, {BackgroundTransparency = 0.88}, 0.15) end
    end)
    btn.MouseLeave:Connect(function()
        if win.CurrentTab ~= tab then tween(btn, {BackgroundTransparency = 1}, 0.15) end
    end)
    btn.MouseButton1Click:Connect(function() win:SelectTab(tab) end)

    if not self.CurrentTab then self:SelectTab(tab) end
    return tab
end

function WindowClass:SelectTab(tab)
    local old = self.CurrentTab
    if old == tab then return end
    self.CurrentTab = tab
    if old then
        old.Page.Visible = false
        old._render(true)
    end
    tab.Page.Position = UDim2.new(0, 0, 0, 18)
    tab.Page.Visible = true
    tween(tab.Page, {Position = UDim2.new(0, 0, 0, 0)}, 0.35, Enum.EasingStyle.Quint)
    tab._render(true)
    self.TitleLabel.Text = tostring(tab.Name)
    self.TitleLabel.TextTransparency = 1
    tween(self.TitleLabel, {TextTransparency = 0}, 0.3)
end

-- cards
function TabClass:CreateSection(title, column, compact)
    local win = self.Window
    column = (column == 2) and 2 or 1
    self._orders[column] = self._orders[column] + 1
    local card = create("Frame", {
        Name = "Section", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
        LayoutOrder = self._orders[column], Parent = self.Columns[column],
    })
    win:_skin(card, -2, 0.2, "card")
    local pad = compact and 10 or 12
    create("UIPadding", {PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad), PaddingLeft = UDim.new(0, pad), PaddingRight = UDim.new(0, pad), Parent = card})
    create("UIListLayout", {Padding = UDim.new(0, compact and 6 or 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card})
    win:_label(card, title or "", {Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamBold, TextSize = 14, LayoutOrder = 0})
    local div = create("Frame", {Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, BackgroundTransparency = 0.4, LayoutOrder = 1, Parent = card})
    win:_bind(div, "BackgroundColor3", "Stroke")
    return setmetatable({Window = win, Tab = self, Container = card, _order = 1, Compact = compact == true}, SectionClass)
end

function SectionClass:_newElement(height, class)
    self._order = self._order + 1
    local props = {Size = UDim2.new(1, 0, 0, height), BorderSizePixel = 0, LayoutOrder = self._order}
    if class == "TextButton" then
        props.Text = ""
        props.AutoButtonColor = false
    end
    props.Parent = self.Container
    local f = create(class or "Frame", props)
    self.Window:_skin(f, -4, 0.35, "element")
    return f
end

-- label
function SectionClass:CreateLabel(text)
    self._order = self._order + 1
    local l = self.Window:_label(self.Container, text, {
        Size = UDim2.new(1, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None, TextSize = 13, LayoutOrder = self._order,
    }, subText)
    local api = {}
    function api:Set(t) l.Text = tostring(t) end
    function api:Get() return l.Text end
    return api
end

-- button
function SectionClass:CreateButton(text, callback)
    local win = self.Window
    local f = self:_newElement(self.Compact and 30 or 36, "TextButton")
    local label = win:_label(f, text, {Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 12, 0, 0), TextXAlignment = Enum.TextXAlignment.Center})
    win:_hover(f)
    f.MouseButton1Down:Connect(function() tween(f, {BackgroundColor3 = win.Theme.Accent}, 0.1) end)
    f.MouseButton1Up:Connect(function() tween(f, {BackgroundColor3 = lighten(win.Theme.Element, 0.07)}, 0.2) end)
    f.MouseLeave:Connect(function() tween(f, {BackgroundColor3 = win.Theme.Element}, 0.15) end)
    f.MouseButton1Click:Connect(function() safeCall(callback) end)
    local api = {}
    function api:SetText(t) label.Text = t end
    return api
end

-- toggle
function SectionClass:CreateToggle(flag, text, default, callback)
    local win = self.Window
    local f = self:_newElement(self.Compact and 30 or 38, "TextButton")
    win:_label(f, text, {Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -76, 1, 0)})
    local track = create("Frame", {
        Size = UDim2.new(0, 44, 0, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        BorderSizePixel = 0, Parent = f,
    })
    fullCorner(track)
    local knob = create("Frame", {
        Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
        BorderSizePixel = 0, Parent = track,
    })
    fullCorner(knob)
    local state = default == true
    local function render(animate)
        local t = win.Theme
        local trackColor = state and t.Accent or darken(t.Element, 0.4)
        local knobColor = state and onAccent(t) or t.Text:Lerp(t.Background, 0.35)
        local pos = state and UDim2.new(0, 25, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        if animate then
            tween(track, {BackgroundColor3 = trackColor}, 0.2)
            tween(knob, {Position = pos, BackgroundColor3 = knobColor}, 0.25, Enum.EasingStyle.Quint)
        else
            track.BackgroundColor3 = trackColor
            knob.BackgroundColor3 = knobColor
            knob.Position = pos
        end
    end
    win:_bindFn(render)
    win:_hover(f)

    local api = {Type = "Toggle"}
    function api:Get() return state end
    function api:Set(v, fire)
        state = v == true
        render(true)
        win:_setFlag(flag, state)
        if fire then safeCall(callback, state) end
    end
    f.MouseButton1Click:Connect(function() api:Set(not state, true) end)
    win:_register(flag, api)
    return api
end

-- slider
function SectionClass:CreateSlider(flag, text, min, max, default, callback, increment)
    local win = self.Window
    min, max = min or 0, max or 100
    local inc = increment or 1
    local decimals = 0
    local frac = tostring(inc):match("%.(%d+)")
    if frac then decimals = #frac end

    local function round(v)
        v = math.clamp(v, min, max)
        v = math.floor((v - min) / inc + 0.5) * inc + min
        return tonumber(string.format("%.6f", math.clamp(v, min, max)))
    end
    local value = round(default or min)

    local compact = self.Compact
    local f = self:_newElement(compact and 32 or 54, "Frame")
    win:_label(f, text, compact
        and {Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0.44, -12, 1, 0), TextSize = 12}
        or {Position = UDim2.new(0, 12, 0, 7), Size = UDim2.new(1, -100, 0, 18)})
    local valueLabel = win:_label(f, "", compact and {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 44, 0, 18),
        TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, Font = Enum.Font.GothamBold,
    } or {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 7), Size = UDim2.new(0, 80, 0, 18),
        TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, Font = Enum.Font.GothamBold,
    }, "Accent")
    local track = create("Frame", compact and {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.44, 0, 0.5, 0), Size = UDim2.new(0.56, -58, 0, 6),
        BorderSizePixel = 0, Parent = f,
    } or {
        Position = UDim2.new(0, 12, 0, 36), Size = UDim2.new(1, -24, 0, 6), BorderSizePixel = 0, Parent = f,
    })
    fullCorner(track)
    win:_bind(track, "BackgroundColor3", field)
    local fill = create("Frame", {Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, Parent = track})
    fullCorner(fill)
    win:_bind(fill, "BackgroundColor3", "Accent")
    local knob = create("Frame", {
        Size = UDim2.new(0, 14, 0, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        BorderSizePixel = 0, Parent = track,
    })
    fullCorner(knob)
    win:_bind(knob, "BackgroundColor3", "Text")
    local hit = create("TextButton", compact and {
        Position = UDim2.new(0.44, -6, 0, 0), Size = UDim2.new(0.56, -46, 1, 0), BackgroundTransparency = 1, Text = "", Parent = f,
    } or {
        Position = UDim2.new(0, 0, 0, 26), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", Parent = f,
    })

    local function render(animate)
        local ratio = (max == min) and 0 or (value - min) / (max - min)
        valueLabel.Text = string.format("%." .. decimals .. "f", value)
        if animate then
            tween(fill, {Size = UDim2.new(ratio, 0, 1, 0)}, 0.12)
            tween(knob, {Position = UDim2.new(ratio, 0, 0.5, 0)}, 0.12)
        else
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        end
    end
    render(false)

    local api = {Type = "Slider"}
    function api:Get() return value end
    function api:Set(v, fire)
        v = tonumber(v)
        if v == nil then return end
        value = round(v)
        render(true)
        win:_setFlag(flag, value)
        if fire then safeCall(callback, value) end
    end

    win:_drag(hit, function(pos)
        local w = track.AbsoluteSize.X
        if w <= 0 then return end
        local rel = math.clamp((pos.X - track.AbsolutePosition.X) / w, 0, 1)
        local nv = round(min + rel * (max - min))
        if nv ~= value then api:Set(nv, true) end
    end)
    win:_register(flag, api)
    return api
end

-- dropdown
function SectionClass:CreateDropdown(flag, text, options, default, callback)
    local win = self.Window
    options = options or {}
    local HH = self.Compact and 30 or 36
    local f = self:_newElement(HH, "Frame")
    f.ClipsDescendants = true
    local header = create("TextButton", {Size = UDim2.new(1, 0, 0, HH), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = f})
    win:_label(header, text, {Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0.45, -12, 1, 0)})
    local valueLabel = win:_label(header, "", {
        Position = UDim2.new(0.45, 0, 0, 0), Size = UDim2.new(0.55, -34, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13,
    }, subText)
    local arrow = win:_label(header, "▼", {
        Position = UDim2.new(1, -28, 0, 0), Size = UDim2.new(0, 16, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Center, TextSize = 10,
    }, subText)
    local list = create("ScrollingFrame", {
        Position = UDim2.new(0, 6, 0, HH + 4), Size = UDim2.new(1, -12, 0, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 2, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), Parent = f,
    })
    win:_bind(list, "ScrollBarImageColor3", "Accent")
    create("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list})

    local api = {Type = "Dropdown"}
    local buttons, selected, isOpen = {}, default, false

    local function listHeight()
        local n = math.min(#options, 5)
        return n > 0 and (n * 26 + (n - 1) * 3) or 0
    end
    local function openHeight() return HH + 4 + listHeight() + 6 end
    local function baseColor(item, t)
        return item.value == selected and t.Accent or darken(t.Element, 0.25)
    end

    local function renderOptions(animate)
        local t = win.Theme
        for _, item in ipairs(buttons) do
            local sel = item.value == selected
            local bg = baseColor(item, t)
            local tc = sel and onAccent(t) or t.Text
            if animate then
                tween(item.btn, {BackgroundColor3 = bg, TextColor3 = tc}, 0.2)
            else
                item.btn.BackgroundColor3 = bg
                item.btn.TextColor3 = tc
            end
        end
        valueLabel.Text = selected ~= nil and tostring(selected) or "Not selected"
    end

    local function setOpen(state)
        isOpen = state
        tween(f, {Size = UDim2.new(1, 0, 0, state and openHeight() or HH)}, 0.28, Enum.EasingStyle.Quint)
        tween(arrow, {Rotation = state and 180 or 0}, 0.25)
    end

    local function build()
        for _, item in ipairs(buttons) do item.btn:Destroy() end
        buttons = {}
        for i, opt in ipairs(options) do
            local b = create("TextButton", {
                Size = UDim2.new(1, -4, 0, 26), Text = tostring(opt), Font = Enum.Font.Gotham, TextSize = 13,
                AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Parent = list,
            })
            win:_corner(b, -6)
            local item = {btn = b, value = opt}
            table.insert(buttons, item)
            b.MouseEnter:Connect(function()
                if item.value ~= selected then tween(b, {BackgroundColor3 = lighten(baseColor(item, win.Theme), 0.1)}, 0.12) end
            end)
            b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = baseColor(item, win.Theme)}, 0.12) end)
            b.MouseButton1Click:Connect(function()
                api:Set(opt, true)
                setOpen(false)
            end)
        end
        list.Size = UDim2.new(1, -12, 0, listHeight())
        renderOptions(false)
        if isOpen then tween(f, {Size = UDim2.new(1, 0, 0, openHeight())}, 0.2) end
    end

    function api:Get() return selected end
    function api:Set(v, fire)
        selected = v
        renderOptions(true)
        win:_setFlag(flag, selected)
        if fire then safeCall(callback, selected) end
    end
    function api:Refresh(newOptions)
        options = newOptions or {}
        build()
    end

    win:_bindFn(function(animate) renderOptions(animate) end)
    build()
    header.MouseButton1Click:Connect(function() setOpen(not isOpen) end)
    win:_register(flag, api)
    return api
end

-- textbox
function SectionClass:CreateTextbox(flag, text, placeholder, default, callback)
    local win = self.Window
    local f = self:_newElement(self.Compact and 30 or 38, "Frame")
    win:_label(f, text, {Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0.4, -12, 1, 0)})
    local box = create("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.6, -20, 0, 24),
        BorderSizePixel = 0, Text = default ~= nil and tostring(default) or "", PlaceholderText = placeholder or "",
        ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })
    win:_corner(box, -6)
    create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box})
    win:_bind(box, "BackgroundColor3", field)
    win:_bind(box, "TextColor3", "Text")
    win:_bind(box, "PlaceholderColor3", function(t) return t.Text:Lerp(t.Background, 0.6) end)
    local st = create("UIStroke", {Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = box})
    win:_bind(st, "Color", "Accent")

    box.Focused:Connect(function() tween(st, {Transparency = 0}, 0.15) end)
    local api = {Type = "Textbox"}
    function api:Get() return box.Text end
    function api:Set(v, fire)
        box.Text = v ~= nil and tostring(v) or ""
        win:_setFlag(flag, box.Text)
        if fire then safeCall(callback, box.Text, false) end
    end
    box.FocusLost:Connect(function(enter)
        tween(st, {Transparency = 1}, 0.15)
        win:_setFlag(flag, box.Text)
        safeCall(callback, box.Text, enter)
    end)
    win:_register(flag, api)
    return api
end

-- keybind
function SectionClass:CreateKeybind(flag, text, defaultKey, callback)
    local win = self.Window
    local f = self:_newElement(self.Compact and 30 or 38, "Frame")
    win:_label(f, text, {Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -120, 1, 0)})
    local btn = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 96, 0, 24),
        AutoButtonColor = false, BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12, Text = "", Parent = f,
    })
    win:_corner(btn, -6)
    local st = create("UIStroke", {Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = btn})
    win:_bind(st, "Color", "Accent")

    local key = toKeyCode(defaultKey)
    local listening = false
    local api = {Type = "Keybind"}

    local function render(animate)
        local t = win.Theme
        btn.Text = listening and "..." or (key and key.Name or "None")
        btn.BackgroundColor3 = field(t)
        btn.TextColor3 = listening and t.Accent or t.Text
        tween(st, {Transparency = listening and 0 or 1}, animate and 0.15 or 0)
    end
    win:_bindFn(render)

    function api:Get() return key end
    function api:Set(v, fire)
        key = toKeyCode(v)
        render(true)
        win:_setFlag(flag, key)
        if fire and type(api.OnChanged) == "function" then safeCall(api.OnChanged, key) end
    end

    local function stopListening()
        listening = false
        task.defer(function() win._listening = false end)
    end

    btn.MouseButton1Click:Connect(function()
        if listening then
            stopListening()
        else
            listening = true
            win._listening = true
        end
        render(true)
    end)

    win:_onInput("Began", function(input, gpe)
        if listening then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                stopListening()
                if input.KeyCode == Enum.KeyCode.Escape then
                    render(true) -- esc = cancel
                elseif input.KeyCode == Enum.KeyCode.Backspace then
                    api:Set(nil, true)
                else
                    api:Set(input.KeyCode, true)
                end
            end
            return
        end
        if gpe or win._listening then return end
        if key and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == key then
            safeCall(callback, key)
        end
    end)

    win:_register(flag, api)
    return api
end

-- colorpicker
function SectionClass:CreateColorPicker(flag, text, defaultColor, callback)
    local win = self.Window
    local color = typeof(defaultColor) == "Color3" and defaultColor or Color3.new(1, 1, 1)
    local h, s, v = color:ToHSV()
    local HH = self.Compact and 30 or 36
    local OPEN_H = HH + 138

    local f = self:_newElement(HH, "Frame")
    f.ClipsDescendants = true
    local header = create("TextButton", {Size = UDim2.new(1, 0, 0, HH), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = f})
    win:_label(header, text, {Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -70, 1, 0)})
    local preview = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 34, 0, 20),
        BackgroundColor3 = color, BorderSizePixel = 0, Parent = header,
    })
    fixedCorner(preview, 5)
    win:_stroke(preview, 1, 0.3, function(t) return lighten(t.Element, 0.2) end)

    -- saturation / brightness square
    local sv = create("Frame", {Position = UDim2.new(0, 10, 0, HH + 6), Size = UDim2.new(1, -20, 0, 100), BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0, Parent = f})
    fixedCorner(sv, 5)
    local white = create("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv})
    fixedCorner(white, 5)
    create("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}), Parent = white})
    local black = create("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv})
    fixedCorner(black, 5)
    create("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}), Parent = black})
    local svCursor = create("Frame", {
        Size = UDim2.new(0, 10, 0, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(s, 0, 1 - v, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv,
    })
    fullCorner(svCursor)
    create("UIStroke", {Thickness = 1.5, Color = Color3.new(0, 0, 0), Parent = svCursor})
    local svHit = create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = sv})

    -- hue bar
    local hue = create("Frame", {Position = UDim2.new(0, 10, 0, HH + 114), Size = UDim2.new(1, -20, 0, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = f})
    fixedCorner(hue, 5)
    local keys = {}
    for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))) end
    create("UIGradient", {Color = ColorSequence.new(keys), Parent = hue})
    local hueCursor = create("Frame", {
        Size = UDim2.new(0, 6, 1, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(h, 0, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = hue,
    })
    fixedCorner(hueCursor, 3)
    create("UIStroke", {Thickness = 1.5, Color = Color3.new(0, 0, 0), Parent = hueCursor})
    local hueHit = create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = hue})

    local api = {Type = "Color"}
    local function render()
        color = Color3.fromHSV(h, s, v)
        preview.BackgroundColor3 = color
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
        hueCursor.Position = UDim2.new(h, 0, 0.5, 0)
    end
    local function changed()
        render()
        win:_setFlag(flag, color)
        safeCall(callback, color)
    end

    function api:Get() return color end
    function api:Set(c, fire)
        if typeof(c) ~= "Color3" then return end
        h, s, v = c:ToHSV()
        render()
        win:_setFlag(flag, color)
        if fire then safeCall(callback, color) end
    end

    win:_drag(svHit, function(pos)
        local size, ap = sv.AbsoluteSize, sv.AbsolutePosition
        if size.X <= 0 or size.Y <= 0 then return end
        s = math.clamp((pos.X - ap.X) / size.X, 0, 1)
        v = 1 - math.clamp((pos.Y - ap.Y) / size.Y, 0, 1)
        changed()
    end)
    win:_drag(hueHit, function(pos)
        local w = hue.AbsoluteSize.X
        if w <= 0 then return end
        h = math.clamp((pos.X - hue.AbsolutePosition.X) / w, 0, 1)
        changed()
    end)

    local open = false
    header.MouseButton1Click:Connect(function()
        open = not open
        tween(f, {Size = UDim2.new(1, 0, 0, open and OPEN_H or HH)}, 0.28, Enum.EasingStyle.Quint)
    end)

    render()
    win:_register(flag, api)
    return api
end

-- grid of small on/off chips, a compact way to show a bunch of toggles. items = {{flag, text, default, callback}, ...}
-- returns a table of toggle apis keyed by flag (each one is saved / synced like a normal toggle)
function SectionClass:CreateChips(items, columns)
    local win = self.Window
    columns = columns or 3
    self._order = self._order + 1
    local holder = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0,
        LayoutOrder = self._order, Parent = self.Container,
    })
    create("UIGridLayout", {
        CellSize = UDim2.new(1 / columns, -(6 * (columns - 1)) / columns, 0, 26), CellPadding = UDim2.new(0, 6, 0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder,
    })
    local apis = {}
    for i, item in ipairs(items) do
        local flag, text, default, callback = item[1], item[2], item[3], item[4]
        local btn = create("TextButton", {
            Text = tostring(text), Font = Enum.Font.GothamMedium, TextSize = 12, AutoButtonColor = false,
            BorderSizePixel = 0, LayoutOrder = i, Parent = holder,
        })
        win:_corner(btn, -6)
        local state = default == true
        local function render(animate)
            local t = win.Theme
            local goal = {
                BackgroundColor3 = state and t.Accent or t.Element,
                TextColor3 = state and onAccent(t) or dimText(t),
                BackgroundTransparency = state and 0 or win:_elemTrans(),
            }
            if animate then
                tween(btn, goal, 0.18)
            else
                for k, v in pairs(goal) do btn[k] = v end
            end
        end
        win:_bindFn(render)
        local api = {Type = "Toggle"}
        function api:Get() return state end
        function api:Set(v, fire)
            state = v == true
            render(true)
            win:_setFlag(flag, state)
            if fire then safeCall(callback, state) end
        end
        btn.MouseButton1Click:Connect(function() api:Set(not state, true) end)
        win:_register(flag, api)
        apis[flag] = api
    end
    return apis
end

-- a row of buttons sharing one line. list = {{text, callback}, ...}
function SectionClass:CreateButtons(list)
    local win = self.Window
    local n = math.max(1, #list)
    self._order = self._order + 1
    local holder = create("Frame", {
        Size = UDim2.new(1, 0, 0, self.Compact and 30 or 34), BackgroundTransparency = 1, BorderSizePixel = 0,
        LayoutOrder = self._order, Parent = self.Container,
    })
    create("UIGridLayout", {
        CellSize = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0), CellPadding = UDim2.new(0, 6, 0, 0),
        SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder,
    })
    for i, item in ipairs(list) do
        local btn = create("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Parent = holder})
        win:_skin(btn, -4, 0.35, "element")
        win:_label(btn, item[1], {TextXAlignment = Enum.TextXAlignment.Center, TextSize = 13})
        win:_hover(btn)
        btn.MouseButton1Down:Connect(function() tween(btn, {BackgroundColor3 = win.Theme.Accent}, 0.1) end)
        btn.MouseButton1Up:Connect(function() tween(btn, {BackgroundColor3 = lighten(win.Theme.Element, 0.07)}, 0.2) end)
        btn.MouseLeave:Connect(function() tween(btn, {BackgroundColor3 = win.Theme.Element}, 0.15) end)
        btn.MouseButton1Click:Connect(function() safeCall(item[2]) end)
    end
end

return Library
