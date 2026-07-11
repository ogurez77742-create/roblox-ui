--[[
    AuroraUI — custom Roblox GUI library
    Single ModuleScript, no external deps.

    Features:
      - Draggable window with rounded corners + stroke
      - Left-side tab list (Main / Misc / Player / custom)
      - Elements: Button, Toggle, Slider, Dropdown, Textbox, Keybind, ColorPicker, Label
      - Theme system with several presets + live switching
      - Device-aware toggle:
          PC     -> RightShift shows/hides the window
          Mobile -> small draggable square button shows/hides the window
]]

local TweenService   = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players         = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local PlayerGui    = LocalPlayer:WaitForChild("PlayerGui")

local Library = {}
Library.__index = Library

--============================================================
-- THEMES
--============================================================
Library.Themes = {
    Dark = {
        Background = Color3.fromRGB(24, 24, 27),
        Secondary  = Color3.fromRGB(32, 32, 37),
        Element    = Color3.fromRGB(40, 40, 46),
        Stroke     = Color3.fromRGB(55, 55, 62),
        Text       = Color3.fromRGB(235, 235, 240),
        SubText    = Color3.fromRGB(150, 150, 158),
        Accent     = Color3.fromRGB(114, 137, 255),
    },
    Light = {
        Background = Color3.fromRGB(245, 245, 248),
        Secondary  = Color3.fromRGB(235, 235, 240),
        Element    = Color3.fromRGB(225, 225, 232),
        Stroke     = Color3.fromRGB(205, 205, 212),
        Text       = Color3.fromRGB(25, 25, 30),
        SubText    = Color3.fromRGB(90, 90, 98),
        Accent     = Color3.fromRGB(70, 110, 240),
    },
    Amethyst = {
        Background = Color3.fromRGB(26, 20, 34),
        Secondary  = Color3.fromRGB(35, 27, 46),
        Element    = Color3.fromRGB(44, 34, 58),
        Stroke     = Color3.fromRGB(70, 55, 92),
        Text       = Color3.fromRGB(238, 232, 245),
        SubText    = Color3.fromRGB(170, 155, 190),
        Accent     = Color3.fromRGB(168, 105, 235),
    },
    Ocean = {
        Background = Color3.fromRGB(14, 26, 32),
        Secondary  = Color3.fromRGB(18, 34, 42),
        Element    = Color3.fromRGB(24, 44, 54),
        Stroke     = Color3.fromRGB(35, 65, 78),
        Text       = Color3.fromRGB(225, 245, 248),
        SubText    = Color3.fromRGB(140, 175, 185),
        Accent     = Color3.fromRGB(45, 190, 200),
    },
    Crimson = {
        Background = Color3.fromRGB(28, 18, 20),
        Secondary  = Color3.fromRGB(38, 24, 27),
        Element    = Color3.fromRGB(48, 30, 33),
        Stroke     = Color3.fromRGB(80, 45, 50),
        Text       = Color3.fromRGB(245, 232, 232),
        SubText    = Color3.fromRGB(180, 150, 152),
        Accent     = Color3.fromRGB(225, 70, 85),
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

local function tween(inst, props, time, style, direction)
    TweenService:Create(inst, TweenInfo.new(time or 0.2,
        style or Enum.EasingStyle.Quad,
        direction or Enum.EasingDirection.Out), props):Play()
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

--============================================================
-- WINDOW
--============================================================
function Library.new(config)
    config = config or {}
    local self = setmetatable({}, Library)

    self.Title      = config.Title or "AuroraUI"
    self.ThemeName  = config.Theme or "Dark"
    self.ToggleKey  = config.ToggleKey or Enum.KeyCode.RightShift
    self.Registry   = {}   -- {inst, prop, themeKey}
    self.Tabs       = {}
    self.CurrentTab = nil

    local theme = Library.Themes[self.ThemeName]

    -- Root ScreenGui
    self.ScreenGui = new("ScreenGui", {
        Name = "AuroraUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = PlayerGui,
    })

    -- Main window
    self.Main = new("Frame", {
        Name = "Main",
        Size = UDim2.fromOffset(560, 360),
        Position = UDim2.new(0.5, -280, 0.5, -180),
        BackgroundColor3 = theme.Background,
        BorderSizePixel = 0,
        Parent = self.ScreenGui,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 8) }),
        new("UIStroke", { Color = theme.Stroke, Thickness = 1 }),
    })
    self:Register(self.Main, "BackgroundColor3", "Background")
    self:Register(self.Main.UIStroke, "Color", "Stroke")

    -- Top bar (drag handle)
    self.TopBar = new("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = theme.Secondary,
        BorderSizePixel = 0,
        Parent = self.Main,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 8) }),
    })
    self:Register(self.TopBar, "BackgroundColor3", "Secondary")

    -- Mask bottom corners of the top bar square (so only top corners round)
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 10),
        Position = UDim2.new(0, 0, 1, -10),
        BackgroundColor3 = theme.Secondary,
        BorderSizePixel = 0,
        Parent = self.TopBar,
    }).ZIndex = 0
    self:Register(self.TopBar:GetChildren()[2], "BackgroundColor3", "Secondary")

    self.TitleLabel = new("TextLabel", {
        Text = self.Title,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.fromOffset(15, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = self.TopBar,
    })
    self:Register(self.TitleLabel, "TextColor3", "Text")

    makeDraggable(self.TopBar, self.Main)

    -- Tab list (left column)
    self.TabList = new("Frame", {
        Name = "TabList",
        Size = UDim2.new(0, 130, 1, -50),
        Position = UDim2.fromOffset(10, 50),
        BackgroundTransparency = 1,
        Parent = self.Main,
    }, {
        new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
    })

    -- Content container (right side)
    self.ContentHolder = new("Frame", {
        Name = "ContentHolder",
        Size = UDim2.new(1, -160, 1, -50),
        Position = UDim2.fromOffset(150, 50),
        BackgroundTransparency = 1,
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
            tween(entry.inst, { [entry.prop] = theme[entry.key] }, 0.15)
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
            Size = UDim2.fromOffset(44, 44),
            Position = UDim2.fromOffset(20, 200),
            BackgroundColor3 = theme.Accent,
            AutoButtonColor = false,
            Text = "",
            Parent = self.ScreenGui,
        }, {
            new("UICorner", { CornerRadius = UDim.new(0, 10) }),
            new("UIStroke", { Color = theme.Stroke, Thickness = 1 }),
        })
        self:Register(btn, "BackgroundColor3", "Accent")

        -- little square glyph inside the button
        new("Frame", {
            Size = UDim2.fromOffset(16, 16),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            Parent = btn,
        }, {
            new("UICorner", { CornerRadius = UDim.new(0, 3) }),
        })

        makeDraggable(btn, btn)

        local moved = false
        btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                moved = false
            end
        end)
        btn.InputChanged:Connect(function()
            moved = true
        end)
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
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = theme.Secondary,
        AutoButtonColor = false,
        Text = name,
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextColor3 = theme.SubText,
        Parent = self.TabList,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 6) }),
    })
    self:Register(tabButton, "BackgroundColor3", "Secondary")

    local page = new("ScrollingFrame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = self.ContentHolder,
    }, {
        new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", {
            PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
        }),
    })

    local tabObj = setmetatable({
        Library = self,
        Button = tabButton,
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
    for _, t in ipairs(self.Tabs) do
        t.Page.Visible = (t == tabObj)
        tween(t.Button, { TextColor3 = (t == tabObj) and theme.Text or theme.SubText }, 0.15)
    end
    self.CurrentTab = tabObj
end

--============================================================
-- ELEMENTS
--============================================================
local function elementBase(tab, height)
    local theme = Library.Themes[tab.Library.ThemeName]
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = theme.Element,
        BorderSizePixel = 0,
        Parent = tab.Page,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 6) }),
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
        }),
    })
    tab.Library:Register(holder, "BackgroundColor3", "Element")
    return holder
end

-- Label -------------------------------------------------------
function Tab:CreateLabel(text)
    local holder = elementBase(self, 28)
    local theme = Library.Themes[self.Library.ThemeName]
    local label = new("TextLabel", {
        Text = text,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder,
    })
    self.Library:Register(label, "TextColor3", "SubText")
    return label
end

-- Button --------------------------------------------------------
function Tab:CreateButton(opts)
    opts = opts or {}
    local holder = elementBase(self, 34)
    local theme = Library.Themes[self.Library.ThemeName]

    local btn = new("TextButton", {
        Text = opts.Name or "Button",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        AutoButtonColor = false,
        Parent = holder,
    })
    self.Library:Register(btn, "TextColor3", "Text")

    btn.MouseButton1Click:Connect(function()
        tween(holder, { BackgroundColor3 = theme.Accent }, 0.08)
        task.delay(0.12, function()
            tween(holder, { BackgroundColor3 = Library.Themes[self.Library.ThemeName].Element }, 0.15)
        end)
        if opts.Callback then
            task.spawn(opts.Callback)
        end
    end)

    return btn
end

-- Toggle ----------------------------------------------------------
function Tab:CreateToggle(opts)
    opts = opts or {}
    local state = opts.Default or false
    local holder = elementBase(self, 34)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Toggle",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -50, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local track = new("Frame", {
        Size = UDim2.fromOffset(38, 20),
        Position = UDim2.new(1, -38, 0.5, -10),
        BackgroundColor3 = state and theme.Accent or theme.Secondary,
        Parent = holder,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = track,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

    local click = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = holder,
    })

    local function render()
        local th = Library.Themes[self.Library.ThemeName]
        tween(track, { BackgroundColor3 = state and th.Accent or th.Secondary }, 0.15)
        tween(knob, { Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8) }, 0.15)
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
    local holder = elementBase(self, 46)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Slider",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -40, 0, 20),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local valueLabel = new("TextLabel", {
        Text = tostring(value),
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 40, 0, 20),
        Position = UDim2.new(1, -40, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = holder,
    })
    self.Library:Register(valueLabel, "TextColor3", "SubText")

    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.new(0, 0, 0, 30),
        BackgroundColor3 = theme.Secondary,
        Parent = holder,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
    self.Library:Register(bar, "BackgroundColor3", "Secondary")

    local fill = new("Frame", {
        Size = UDim2.fromScale((value - min) / (max - min), 1),
        BackgroundColor3 = theme.Accent,
        Parent = bar,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

    local dragging = false
    local function update(inputPos)
        local rel = math.clamp((inputPos.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        value = math.floor(min + (max - min) * rel)
        fill.Size = UDim2.fromScale(rel, 1)
        valueLabel.Text = tostring(value)
        if opts.Callback then task.spawn(opts.Callback, value) end
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(input.Position)
        end
    end)
    bar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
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
        valueLabel.Text = tostring(value)
    end, Get = function() return value end }
end

-- Dropdown --------------------------------------------------------
function Tab:CreateDropdown(opts)
    opts = opts or {}
    local options = opts.Options or {}
    local selected = opts.Default or options[1]
    local open = false

    local holder = elementBase(self, 34)
    local theme = Library.Themes[self.Library.ThemeName]
    holder.ClipsDescendants = false

    local label = new("TextLabel", {
        Text = opts.Name or "Dropdown",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, 0, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local current = new("TextButton", {
        Text = tostring(selected),
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, 0, 1, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        AutoButtonColor = false,
        Parent = holder,
    })
    self.Library:Register(current, "TextColor3", "SubText")

    local list = new("Frame", {
        Size = UDim2.new(1, 0, 0, #options * 26),
        Position = UDim2.new(0, 0, 1, 4),
        BackgroundColor3 = theme.Secondary,
        Visible = false,
        ZIndex = 5,
        Parent = holder,
    }, {
        new("UICorner", { CornerRadius = UDim.new(0, 6) }),
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
    })
    self.Library:Register(list, "BackgroundColor3", "Secondary")

    for _, opt in ipairs(options) do
        local optBtn = new("TextButton", {
            Text = tostring(opt),
            Font = Enum.Font.Gotham,
            TextSize = 13,
            TextColor3 = theme.Text,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 26),
            ZIndex = 5,
            Parent = list,
        })
        self.Library:Register(optBtn, "TextColor3", "Text")
        optBtn.MouseButton1Click:Connect(function()
            selected = opt
            current.Text = tostring(opt)
            list.Visible = false
            open = false
            if opts.Callback then task.spawn(opts.Callback, opt) end
        end)
    end

    current.MouseButton1Click:Connect(function()
        open = not open
        list.Visible = open
    end)

    return { Set = function(_, v) selected = v; current.Text = tostring(v) end, Get = function() return selected end }
end

-- Textbox -----------------------------------------------------------
function Tab:CreateTextbox(opts)
    opts = opts or {}
    local holder = elementBase(self, 34)
    local theme = Library.Themes[self.Library.ThemeName]

    local box = new("TextBox", {
        PlaceholderText = opts.PlaceholderText or opts.Name or "Enter text...",
        Text = opts.Default or "",
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.Text,
        PlaceholderColor3 = theme.SubText,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ClearTextOnFocus = false,
        Parent = holder,
    })
    self.Library:Register(box, "TextColor3", "Text")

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
    local holder = elementBase(self, 34)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Keybind",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.6, 0, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local keyBtn = new("TextButton", {
        Text = bound.Name,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = theme.Accent,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.4, 0, 1, 0),
        Position = UDim2.new(0.6, 0, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        AutoButtonColor = false,
        Parent = holder,
    })
    self.Library:Register(keyBtn, "TextColor3", "Accent")

    keyBtn.MouseButton1Click:Connect(function()
        listening = true
        keyBtn.Text = "..."
    end)

    UserInputService.InputBegan:Connect(function(input, gpe)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            bound = input.KeyCode
            keyBtn.Text = bound.Name
            listening = false
        elseif not gpe and input.KeyCode == bound then
            if opts.Callback then task.spawn(opts.Callback) end
        end
    end)

    return { Set = function(_, keyCode) bound = keyCode; keyBtn.Text = keyCode.Name end, Get = function() return bound end }
end

-- Color picker (RGB sliders) -----------------------------------------
function Tab:CreateColorPicker(opts)
    opts = opts or {}
    local color = opts.Default or Color3.fromRGB(255, 255, 255)
    local holder = elementBase(self, 90)
    local theme = Library.Themes[self.Library.ThemeName]

    local label = new("TextLabel", {
        Text = opts.Name or "Color",
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = theme.Text,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -34, 0, 20),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder,
    })
    self.Library:Register(label, "TextColor3", "Text")

    local preview = new("Frame", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(1, -20, 0, 0),
        BackgroundColor3 = color,
        Parent = holder,
    }, { new("UICorner", { CornerRadius = UDim.new(0, 4) }) })

    local r, g, b = color.R * 255, color.G * 255, color.B * 255
    local channels = {}

    local function updateColor()
        color = Color3.fromRGB(r, g, b)
        preview.BackgroundColor3 = color
        if opts.Callback then task.spawn(opts.Callback, color) end
    end

    local names = { "R", "G", "B" }
    for i, ch in ipairs(names) do
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 16),
            Position = UDim2.new(0, 0, 0, 20 + (i - 1) * 18),
            BackgroundTransparency = 1,
            Parent = holder,
        })
        new("TextLabel", {
            Text = ch, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = theme.SubText,
            BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 16), Parent = row,
        })
        local track = new("Frame", {
            Size = UDim2.new(1, -20, 0, 4),
            Position = UDim2.fromOffset(20, 6),
            BackgroundColor3 = theme.Secondary,
            Parent = row,
        }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        local fill = new("Frame", {
            Size = UDim2.fromScale((ch == "R" and r or ch == "G" and g or b) / 255, 1),
            BackgroundColor3 = theme.Accent,
            Parent = track,
        }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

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
        track.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                set(input.Position)
            end
        end)
        channels[ch] = track
    end

    return { Set = function(_, c) color = c; preview.BackgroundColor3 = c end, Get = function() return color end }
end

return Library
