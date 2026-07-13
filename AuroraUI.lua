--[[
    AuroraUI — custom Roblox GUI library (strict / cheat-menu style)
    Single ModuleScript, no external deps.

    v2 changes:
      - Larger, more transparent window + animated gradient border
      - Floating/pulsing geometric shapes drifting behind the content
      - Slider rebuilt: bigger drag hitbox, hover-grow knob, fixed a bug
        where dragging outside the bar never released (stuck drag)
      - Dropdown rebuilt: popup now renders on a top-level overlay layer
        so it no longer gets drawn behind/overlapping the rows under it;
        opening one dropdown closes any other open one; clicking outside
        closes it; unicode arrow (tofu glyph) replaced with a drawn
        vector chevron that flips on open/close
      - Row hover highlight, toggle bounce easing
]]

local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui    = LocalPlayer:WaitForChild("PlayerGui")

math.randomseed(tick())

local Library = {}
Library.__index = Library

--============================================================
-- THEMES
--============================================================
Library.Themes = {
    Dark = {
        Background = Color3.fromRGB(14, 14, 16),
        Divider    = Color3.fromRGB(255, 255, 255),
        Stroke     = Color3.fromRGB(60, 60, 66),
        Text       = Color3.fromRGB(230, 230, 235),
        SubText    = Color3.fromRGB(140, 140, 148),
        Accent     = Color3.fromRGB(90, 130, 255),
    },
    Crimson = {
        Background = Color3.fromRGB(16, 10, 11),
        Divider    = Color3.fromRGB(255, 255, 255),
        Stroke     = Color3.fromRGB(70, 40, 44),
        Text       = Color3.fromRGB(240, 225, 225),
        SubText    = Color3.fromRGB(160, 130, 132),
        Accent     = Color3.fromRGB(230, 60, 75),
    },
    Toxic = {
        Background = Color3.fromRGB(11, 14, 11),
        Divider    = Color3.fromRGB(255, 255, 255),
        Stroke     = Color3.fromRGB(45, 65, 45),
        Text       = Color3.fromRGB(225, 240, 225),
        SubText    = Color3.fromRGB(135, 160, 135),
        Accent     = Color3.fromRGB(120, 230, 100),
    },
    Ocean = {
        Background = Color3.fromRGB(9, 13, 16),
        Divider    = Color3.fromRGB(255, 255, 255),
        Stroke     = Color3.fromRGB(35, 60, 75),
        Text       = Color3.fromRGB(220, 240, 245),
        SubText    = Color3.fromRGB(130, 165, 180),
        Accent     = Color3.fromRGB(50, 175, 220),
    },
    Mono = {
        Background = Color3.fromRGB(12, 12, 12),
        Divider    = Color3.fromRGB(255, 255, 255),
        Stroke     = Color3.fromRGB(60, 60, 60),
        Text       = Color3.fromRGB(235, 235, 235),
        SubText    = Color3.fromRGB(140, 140, 140),
        Accent     = Color3.fromRGB(235, 235, 235),
    },
}

--============================================================
-- HELPERS
--============================================================
local function new(class, props, children)
    local inst = Instance.new(class)
    for prop, value in pairs(props or {}) do
        inst[prop] = value
    end
    for _, child in ipairs(children or {}) do
        child.Parent = inst
    end
    return inst
end

local function tween(inst, props, time, style, direction, repeatCount, reverses)
    return TweenService:Create(inst, TweenInfo.new(time or 0.15,
        style or Enum.EasingStyle.Quad,
        direction or Enum.EasingDirection.Out,
        repeatCount or 0,
        reverses or false), props)
end

local function playTween(...)
    local t = tween(...)
    t:Play()
    return t
end

local function isMobileDevice()
    return UserInputService.TouchEnabled
        and not UserInputService.KeyboardEnabled
        and not UserInputService.MouseEnabled
end

local function makeDraggable(handle, frame)
    local dragging, dragInput, dragStart, startPos

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragStart = input.Position
            startPos  = frame.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- small drawn chevron (avoids missing-glyph "tofu" box from unicode arrows)
local function createChevron(tab, parent, themeKey)
    local theme = Library.Themes[tab.Library.ThemeName]
    local holder = new("Frame", {
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local left = new("Frame", {
        Size = UDim2.fromOffset(7, 2),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, -2),
        Rotation = -45,
        BackgroundColor3 = theme[themeKey],
        BorderSizePixel = 0,
        Parent = holder,
    })
    local right = new("Frame", {
        Size = UDim2.fromOffset(7, 2),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, -2),
        Rotation = 45,
        BackgroundColor3 = theme[themeKey],
        BorderSizePixel = 0,
        Parent = holder,
    })
    tab.Library:Register(left, "BackgroundColor3", themeKey)
    tab.Library:Register(right, "BackgroundColor3", themeKey)
    return holder
end

-- floating / softly pulsing geometric shapes behind the content
local function spawnBackgroundFX(main, theme, lib)
    local fx = new("Frame", {
        Name = "BackgroundFX",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 0,
        Parent = main,
    })

    for _ = 1, 8 do
        local size = math.random(70, 170)
        local isCircle = math.random() > 0.4
        local startX = math.random(0, 100) / 100
        local startY = math.random(0, 100) / 100

        local shape = new("Frame", {
            Size = UDim2.fromOffset(size, size),
            Position = UDim2.fromScale(startX, startY),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = theme.Accent,
            BackgroundTransparency = 0.93,
            BorderSizePixel = 0,
            Rotation = math.random(0, 360),
            ZIndex = 0,
            Parent = fx,
        }, isCircle and { new("UICorner", { CornerRadius = UDim.new(1, 0) }) } or {})
        lib:Register(shape, "BackgroundColor3", "Accent")

        local targetPos = UDim2.fromScale(
            math.clamp(startX + math.random(-10, 10) / 100, -0.15, 1.15),
            math.clamp(startY + math.random(-10, 10) / 100, -0.15, 1.15)
        )

        playTween(shape, {
            Position = targetPos,
            Rotation = shape.Rotation + math.random(30, 90),
            Size = UDim2.fromOffset(size * 1.15, size * 1.15),
        }, math.random(9, 17), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
    end

    return fx
end

--============================================================
-- WINDOW
--============================================================
function Library.new(config)
    config = config or {}
    local self = setmetatable({}, Library)

    self.Title      = config.Title or "AURORA"
    self.ThemeName  = config.Theme or "Dark"
    self.ToggleKey  = config.ToggleKey or Enum.KeyCode.RightShift
    self.Registry   = {}
    self.Tabs       = {}
    self.CurrentTab = nil
    self._activeDropdownClose = nil

    local theme = Library.Themes[self.ThemeName]

    self.ScreenGui = new("ScreenGui", {
        Name = "AuroraUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = PlayerGui,
    })

    -- Main window: large, semi-transparent, sharp corners
    self.Main = new("Frame", {
        Name = "Main",
        Size = UDim2.fromOffset(820, 540),
        Position = UDim2.new(0.5, -410, 0.5, -270),
        BackgroundColor3 = theme.Background,
        BackgroundTransparency = 0.18,
        BorderSizePixel = 0,
        Parent = self.ScreenGui,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 4) }),
        new("UIStroke", { Color = theme.Accent, Thickness = 1, Transparency = 0.35 }),
    })
    self:Register(self.Main, "BackgroundColor3", "Background")

    -- animated gradient running around the border
    local strokeGradient = new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, theme.Accent),
            ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
            ColorSequenceKeypoint.new(1, theme.Accent),
        }),
        Parent = self.Main.UIStroke,
    })
    do
        local rotConn
        rotConn = RunService.Heartbeat:Connect(function(dt)
            if not self.Main.Parent then
                rotConn:Disconnect()
                return
            end
            strokeGradient.Rotation = (strokeGradient.Rotation + dt * 25) % 360
        end)
    end

    -- floating shapes + top sheen (both sit behind the actual UI content)
    spawnBackgroundFX(self.Main, theme, self)

    local sheen = new("Frame", {
        Name = "Sheen",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = self.Main,
    }, {
        new("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.9),
                NumberSequenceKeypoint.new(0.35, 1),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Rotation = 90,
        }),
    })

    -- Top bar
    self.TopBar = new("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundTransparency = 1,
        Parent = self.Main,
    })

    local accentMark = new("Frame", {
        Size = UDim2.fromOffset(4, 18),
        Position = UDim2.fromOffset(16, 14),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0,
        Parent = self.TopBar,
    })
    self:Register(accentMark, "BackgroundColor3", "Accent")

    self.TitleLabel = new("TextLabel", {
        Text = string.upper(self.Title),
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -220, 1, 0),
        Position = UDim2.fromOffset(28, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = self.TopBar,
    })
    self:Register(self.TitleLabel, "TextColor3", "Text")

    local closeBtn = new("TextButton", {
        Text = "×",
        Font = Enum.Font.GothamBold,
        TextSize = 20,
        TextColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.new(1, -38, 0, 8),
        Parent = self.TopBar,
    })
    self:Register(closeBtn, "TextColor3", "SubText")
    closeBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end)

    local topDivider = new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = theme.Divider,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        Parent = self.TopBar,
    })
    self:Register(topDivider, "BackgroundColor3", "Divider")

    makeDraggable(self.TopBar, self.Main)

    -- Tab list (left column)
    self.TabList = new("Frame", {
        Name = "TabList",
        Size = UDim2.new(0, 170, 1, -47),
        Position = UDim2.fromOffset(0, 47),
        BackgroundTransparency = 1,
        Parent = self.Main,
    }, {
        new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", { PaddingTop = UDim.new(0, 6) }),
    })

    local vDivider = new("Frame", {
        Size = UDim2.new(0, 1, 1, -47),
        Position = UDim2.fromOffset(170, 47),
        BackgroundColor3 = theme.Divider,
        BackgroundTransparency = 0.92,
        BorderSizePixel = 0,
        Parent = self.Main,
    })
    self:Register(vDivider, "BackgroundColor3", "Divider")

    self.ContentHolder = new("Frame", {
        Name = "ContentHolder",
        Size = UDim2.new(1, -190, 1, -67),
        Position = UDim2.fromOffset(180, 57),
        BackgroundTransparency = 1,
        Parent = self.Main,
    })

    -- top-level overlay used for popups (e.g. dropdown lists) so they
    -- always render above every row, regardless of scroll position
    self.Overlay = new("Frame", {
        Name = "Overlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = self.Main,
    })

    self:_setupDeviceToggle()
    self.Main.Visible = true

    return self
end

function Library:Register(inst, prop, themeKey)
    table.insert(self.Registry, { inst = inst, prop = prop, key = themeKey })
end

function Library:SetTheme(name)
    local theme = Library.Themes[name]
    if not theme then return end
    self.ThemeName = name
    for _, entry in ipairs(self.Registry) do
        if entry.inst and entry.inst.Parent then
            playTween(entry.inst, { [entry.prop] = theme[entry.key] }, 0.15)
        end
    end
end

function Library:Toggle()
    self.Main.Visible = not self.Main.Visible
end

--------------------------------------------------------------
-- Device-aware show/hide control
--------------------------------------------------------------
function Library:_setupDeviceToggle()
    if isMobileDevice() then
        local theme = Library.Themes[self.ThemeName]

        local btn = new("TextButton", {
            Name = "MobileToggle",
            Size = UDim2.fromOffset(46, 46),
            Position = UDim2.fromOffset(20, 200),
            BackgroundColor3 = theme.Background,
            BackgroundTransparency = 0.15,
            AutoButtonColor = false,
            Text = "",
            Parent = self.ScreenGui,
        }, {
            new("UICorner", { CornerRadius = UDim.new(0, 4) }),
            new("UIStroke", { Color = theme.Accent, Thickness = 1, Transparency = 0.3 }),
        })
        self:Register(btn, "BackgroundColor3", "Background")
        self:Register(btn.UIStroke, "Color", "Accent")

        new("Frame", {
            Size = UDim2.fromOffset(14, 14),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            BackgroundColor3 = theme.Accent,
            BorderSizePixel = 0,
            Parent = btn,
        })

        makeDraggable(btn, btn)

        btn.MouseButton1Click:Connect(function()
            self:Toggle()
        end)
    else
        UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.KeyCode == self.ToggleKey then
                self:Toggle()
            end
        end)
    end
end

--============================================================
-- TABS
--============================================================
local Tab = {}
Tab.__index = Tab

function Library:CreateTab(name)
    local theme = Library.Themes[self.ThemeName]

    local tabButton = new("TextButton", {
        Name = name,
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        Parent = self.TabList,
    })

    local accentBar = new("Frame", {
        Size = UDim2.new(0, 3, 0, 0),
        Position = UDim2.fromOffset(0, 8),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0,
        Parent = tabButton,
    })
    self:Register(accentBar, "BackgroundColor3", "Accent")

    local label = new("TextLabel", {
        Text = string.upper(name),
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -30, 1, 0),
        Position = UDim2.fromOffset(22, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = tabButton,
    })
    self:Register(label, "TextColor3", "SubText")

    local page = new("ScrollingFrame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageTransparency = 0.5,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = self.ContentHolder,
    }, {
        new("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", { PaddingRight = UDim.new(0, 10) }),
    })

    local tabObj = setmetatable({
        Library = self,
        Button = tabButton,
        AccentBar = accentBar,
        Label = label,
        Page = page,
    }, Tab)

    tabButton.MouseButton1Click:Connect(function()
        self:SelectTab(tabObj)
    end)

    table.insert(self.Tabs, tabObj)

    if not self.CurrentTab then
        self:SelectTab(tabObj)
    end

    return tabObj
end

function Library:SelectTab(tabObj)
    local theme = Library.Themes[self.ThemeName]
    if self._activeDropdownClose then self._activeDropdownClose() end
    for _, t in ipairs(self.Tabs) do
        local active = (t == tabObj)
        t.Page.Visible = active
        playTween(t.Label, { TextColor3 = active and theme.Text or theme.SubText }, 0.15)
        playTween(t.AccentBar, { Size = UDim2.new(0, 3, 0, active and 22 or 0) }, 0.15)
    end
    self.CurrentTab = tabObj
end

--============================================================
-- ELEMENTS — flat rows with a bottom divider line + hover glow
--============================================================
local function elementRow(tab, height)
    local theme = Library.Themes[tab.Library.ThemeName]
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        Parent = tab.Page,
    }, {
        new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
    })

    local hoverBg = new("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = row,
    })
    tab.Library:Register(hoverBg, "BackgroundColor3", "Accent")
    row.MouseEnter:Connect(function() playTween(hoverBg, { BackgroundTransparency = 0.94 }, 0.15) end)
    row.MouseLeave:Connect(function() playTween(hoverBg, { BackgroundTransparency = 1 }, 0.15) end)

    local divider = new("Frame", {
        Size = UDim2.new(1, -8, 0, 1),
        Position = UDim2.new(0, 4, 1, -1),
        BackgroundColor3 = theme.Divider,
        BackgroundTransparency = 0.92,
        BorderSizePixel = 0,
        Parent = row,
    })
    tab.Library:Register(divider, "BackgroundColor3", "Divider")
    return row
end

-- Label -------------------------------------------------------
function Tab:CreateLabel(text)
    local row = elementRow(self, 30)
    local theme = Library.Themes[self.Library.ThemeName]
    local label = new("TextLabel", {
        Text = string.upper(text),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "SubText")
    return label
end

-- Button --------------------------------------------------------
function Tab:CreateButton(opts)
    opts = opts or {}
    local row = elementRow(self, 40)
    local theme = Library.Themes[self.Library.ThemeName]

    local box = new("TextButton", {
        Text = opts.Name or "Button",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        Position = UDim2.new(0, 0, 0, 4),
        AutoButtonColor = false,
        Parent = row,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 3) }),
        new("UIStroke", { Color = theme.Stroke, Thickness = 1 }),
    })
    self.Library:Register(box, "TextColor3", "Text")
    self.Library:Register(box.UIStroke, "Color", "Stroke")

    box.MouseButton1Click:Connect(function()
        local th = Library.Themes[self.Library.ThemeName]
        playTween(box.UIStroke, { Color = th.Accent }, 0.08)
        task.delay(0.15, function()
            playTween(box.UIStroke, { Color = Library.Themes[self.Library.ThemeName].Stroke }, 0.2)
        end)
        if opts.Callback then task.spawn(opts.Callback) end
    end)

    return box
end

-- Toggle ----------------------------------------------------------
function Tab:CreateToggle(opts)
    opts = opts or {}
    local state = opts.Default or false
    local row = elementRow(self, 40)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Toggle",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -50, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local box = new("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 0.5, -9),
        BackgroundTransparency = 1,
        Parent = row,
    }, {
        new("UIStroke", { Color = state and theme.Accent or theme.Stroke, Thickness = 1 }),
    })

    local fill = new("Frame", {
        Size = state and UDim2.fromScale(0.55, 0.55) or UDim2.fromScale(0, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0,
        Parent = box,
    })

    local click = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = row,
    })

    local function render()
        local th = Library.Themes[self.Library.ThemeName]
        playTween(box.UIStroke, { Color = state and th.Accent or th.Stroke }, 0.15)
        playTween(fill, { Size = state and UDim2.fromScale(0.55, 0.55) or UDim2.fromScale(0, 0) }, 0.22, Enum.EasingStyle.Back)
    end

    click.MouseButton1Click:Connect(function()
        state = not state
        render()
        if opts.Callback then task.spawn(opts.Callback, state) end
    end)

    return { Set = function(_, v) state = v; render() end, Get = function() return state end }
end

-- Slider ------------------------------------------------------------
function Tab:CreateSlider(opts)
    opts = opts or {}
    local min, max = opts.Min or 0, opts.Max or 100
    local value = math.clamp(opts.Default or min, min, max)
    local row = elementRow(self, 50)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Slider",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -50, 0, 20),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local valueLabel = new("TextLabel", {
        Text = tostring(value),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = theme.Accent,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 50, 0, 20),
        Position = UDim2.new(1, -50, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = row,
    })
    self.Library:Register(valueLabel, "TextColor3", "Accent")

    -- oversized invisible hit region so grabbing the thin line is easy
    local hit = new("Frame", {
        Size = UDim2.new(1, 0, 0, 22),
        Position = UDim2.new(0, 0, 0, 24),
        BackgroundTransparency = 1,
        Parent = row,
    })

    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 3),
        Position = UDim2.new(0, 0, 0.5, -1),
        BackgroundColor3 = theme.Stroke,
        BorderSizePixel = 0,
        Parent = hit,
    })
    self.Library:Register(bar, "BackgroundColor3", "Stroke")

    local fill = new("Frame", {
        Size = UDim2.fromScale((value - min) / (max - min), 1),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0,
        Parent = bar,
    })
    self.Library:Register(fill, "BackgroundColor3", "Accent")

    local knob = new("Frame", {
        Size = UDim2.fromOffset(11, 11),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((value - min) / (max - min), 0, 0.5, 0),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0,
        Parent = bar,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
    self.Library:Register(knob, "BackgroundColor3", "Accent")

    local dragging = false

    local function update(inputPos)
        local rel = math.clamp((inputPos.X - hit.AbsolutePosition.X) / hit.AbsoluteSize.X, 0, 1)
        value = math.floor(min + (max - min) * rel + 0.5)
        local drawRel = (value - min) / (max - min)
        fill.Size = UDim2.fromScale(drawRel, 1)
        knob.Position = UDim2.new(drawRel, 0, 0.5, 0)
        valueLabel.Text = tostring(value)
        if opts.Callback then task.spawn(opts.Callback, value) end
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            playTween(knob, { Size = UDim2.fromOffset(14, 14) }, 0.1)
            update(input.Position)
        end
    end)

    hit.MouseEnter:Connect(function()
        if not dragging then playTween(knob, { Size = UDim2.fromOffset(13, 13) }, 0.12) end
    end)
    hit.MouseLeave:Connect(function()
        if not dragging then playTween(knob, { Size = UDim2.fromOffset(11, 11) }, 0.12) end
    end)

    -- fixed bug: previously only `bar.InputEnded` stopped the drag, so
    -- releasing the mouse after moving off the thin bar left it stuck
    -- in "dragging" mode. Listening globally always catches the release.
    UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            playTween(knob, { Size = UDim2.fromOffset(11, 11) }, 0.12)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input.Position)
        end
    end)

    return { Set = function(_, v)
        value = math.clamp(v, min, max)
        local rel = (value - min) / (max - min)
        fill.Size = UDim2.fromScale(rel, 1)
        knob.Position = UDim2.new(rel, 0, 0.5, 0)
        valueLabel.Text = tostring(value)
    end, Get = function() return value end }
end

-- Dropdown --------------------------------------------------------
function Tab:CreateDropdown(opts)
    opts = opts or {}
    local options = opts.Options or {}
    local selected = opts.Default or options[1]
    local open = false
    local blocker = nil

    local row = elementRow(self, 40)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Dropdown",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, 0, 0, 40),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local current = new("TextButton", {
        Text = "",
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, 0, 0, 40),
        Position = UDim2.new(0.5, 0, 0, 0),
        AutoButtonColor = false,
        Parent = row,
    })

    local currentLabel = new("TextLabel", {
        Text = tostring(selected),
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.Accent,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -18, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = current,
    })
    self.Library:Register(currentLabel, "TextColor3", "Accent")

    local chevron = createChevron(self, current, "Accent")
    chevron.Position = UDim2.new(1, -18, 0.5, -6)

    -- popup list lives on the top-level Overlay, NOT inside this row —
    -- this is what fixes it rendering behind/overlapping rows below it
    local list = new("Frame", {
        BackgroundColor3 = theme.Background,
        BackgroundTransparency = 0.05,
        Visible = false,
        ZIndex = 2,
        Parent = self.Library.Overlay,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 3) }),
        new("UIStroke", { Color = theme.Accent, Thickness = 1, Transparency = 0.4 }),
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
    })
    self.Library:Register(list, "BackgroundColor3", "Background")
    self.Library:Register(list.UIStroke, "Color", "Accent")

    local function closeDropdown()
        open = false
        list.Visible = false
        playTween(chevron, { Rotation = 0 }, 0.15)
        if blocker then
            blocker:Destroy()
            blocker = nil
        end
        if self.Library._activeDropdownClose == closeDropdown then
            self.Library._activeDropdownClose = nil
        end
    end

    local function openDropdown()
        if self.Library._activeDropdownClose then
            self.Library._activeDropdownClose()
        end

        local mainAbs = self.Library.Main.AbsolutePosition
        local rowAbs = row.AbsolutePosition
        list.Position = UDim2.fromOffset(rowAbs.X - mainAbs.X, rowAbs.Y - mainAbs.Y + row.AbsoluteSize.Y + 2)
        list.Size = UDim2.fromOffset(row.AbsoluteSize.X, #options * 26)
        list.Visible = true
        open = true
        playTween(chevron, { Rotation = 180 }, 0.15)

        blocker = new("TextButton", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 1,
            Parent = self.Library.Overlay,
        })
        blocker.MouseButton1Click:Connect(closeDropdown)

        self.Library._activeDropdownClose = closeDropdown
    end

    for _, opt in ipairs(options) do
        local optBtn = new("TextButton", {
            Text = "  " .. tostring(opt),
            Font = Enum.Font.Gotham,
            TextSize = 13,
            TextColor3 = theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 26),
            ZIndex = 2,
            Parent = list,
        })
        self.Library:Register(optBtn, "TextColor3", "Text")
        optBtn.MouseButton1Click:Connect(function()
            selected = opt
            currentLabel.Text = tostring(opt)
            closeDropdown()
            if opts.Callback then task.spawn(opts.Callback, opt) end
        end)
    end

    current.MouseButton1Click:Connect(function()
        if open then closeDropdown() else openDropdown() end
    end)

    return {
        Set = function(_, v) selected = v; currentLabel.Text = tostring(v) end,
        Get = function() return selected end,
    }
end

-- Textbox -----------------------------------------------------------
function Tab:CreateTextbox(opts)
    opts = opts or {}
    local row = elementRow(self, 40)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Textbox",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.4, 0, 0, 40),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local box = new("TextBox", {
        PlaceholderText = opts.PlaceholderText or "...",
        Text = opts.Default or "",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.Accent,
        PlaceholderColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.6, 0, 0, 40),
        Position = UDim2.new(0.4, 0, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        ClearTextOnFocus = false,
        Parent = row,
    })
    self.Library:Register(box, "TextColor3", "Accent")

    box.FocusLost:Connect(function(enterPressed)
        if opts.Callback then task.spawn(opts.Callback, box.Text, enterPressed) end
    end)

    return { Set = function(_, v) box.Text = v end, Get = function() return box.Text end }
end

-- Keybind -------------------------------------------------------------
function Tab:CreateKeybind(opts)
    opts = opts or {}
    local bound = opts.Default or Enum.KeyCode.F
    local listening = false
    local row = elementRow(self, 40)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Keybind",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.6, 0, 0, 40),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local keyBtn = new("TextButton", {
        Text = "[ " .. bound.Name .. " ]",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.Accent,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.4, 0, 0, 40),
        Position = UDim2.new(0.6, 0, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        AutoButtonColor = false,
        Parent = row,
    })
    self.Library:Register(keyBtn, "TextColor3", "Accent")

    keyBtn.MouseButton1Click:Connect(function()
        listening = true
        keyBtn.Text = "[ ... ]"
    end)

    UserInputService.InputBegan:Connect(function(input, gpe)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            bound = input.KeyCode
            keyBtn.Text = "[ " .. bound.Name .. " ]"
            listening = false
        elseif not gpe and input.KeyCode == bound then
            if opts.Callback then task.spawn(opts.Callback) end
        end
    end)

    return {
        Set = function(_, keyCode) bound = keyCode; keyBtn.Text = "[ " .. keyCode.Name .. " ]" end,
        Get = function() return bound end,
    }
end

-- Color picker (RGB sliders) -----------------------------------------
function Tab:CreateColorPicker(opts)
    opts = opts or {}
    local color = opts.Default or Color3.fromRGB(255, 255, 255)
    local row = elementRow(self, 100)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Color",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -30, 0, 24),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local preview = new("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 0, 3),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Parent = row,
    }, { new("UIStroke", { Color = theme.Stroke, Thickness = 1 }) })
    self.Library:Register(preview.UIStroke, "Color", "Stroke")

    local r, g, b = color.R * 255, color.G * 255, color.B * 255

    local function updateColor()
        color = Color3.fromRGB(r, g, b)
        preview.BackgroundColor3 = color
        if opts.Callback then task.spawn(opts.Callback, color) end
    end

    local names = { "R", "G", "B" }
    for i, ch in ipairs(names) do
        local barRow = new("Frame", {
            Size = UDim2.new(1, 0, 0, 18),
            Position = UDim2.new(0, 0, 0, 26 + (i - 1) * 22),
            BackgroundTransparency = 1,
            Parent = row,
        })
        new("TextLabel", {
            Text = ch, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = theme.SubText,
            BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 18), Parent = barRow,
        })
        local track = new("Frame", {
            Size = UDim2.new(1, -20, 0, 2),
            Position = UDim2.fromOffset(20, 8),
            BackgroundColor3 = theme.Stroke,
            BorderSizePixel = 0,
            Parent = barRow,
        })
        self.Library:Register(track, "BackgroundColor3", "Stroke")
        local fill = new("Frame", {
            Size = UDim2.fromScale((ch == "R" and r or ch == "G" and g or b) / 255, 1),
            BackgroundColor3 = theme.Accent,
            BorderSizePixel = 0,
            Parent = track,
        })
        self.Library:Register(fill, "BackgroundColor3", "Accent")

        local dragging = false
        local function set(inputPos)
            local rel = math.clamp((inputPos.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.fromScale(rel, 1)
            if ch == "R" then r = rel * 255 elseif ch == "G" then g = rel * 255 else b = rel * 255 end
            updateColor()
        end
        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true; set(input.Position)
            end
        end)
        -- fixed same stuck-drag bug as the slider: release must be caught globally
        UserInputService.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                set(input.Position)
            end
        end)
    end

    return { Set = function(_, c) color = c; preview.BackgroundColor3 = c end, Get = function() return color end }
end

return Library
