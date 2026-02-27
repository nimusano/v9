--// VOID PULSE ULTRA X (Legacy Functions Integrated)
--// LocalScript для Roblox Studio. Сохраняет новый UI и переносит функции из старой гуишки.

--// SERVICES
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Runtime = {AnimScale = 1}

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

--// CLEAN OLD
if PlayerGui:FindFirstChild("VoidPulseUI") then
    PlayerGui.VoidPulseUI:Destroy()
end
if Lighting:FindFirstChild("VoidPulseBlur") then
    Lighting.VoidPulseBlur:Destroy()
end

--// ROOT
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "VoidPulseUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local blur = Instance.new("BlurEffect")
blur.Name = "VoidPulseBlur"
blur.Size = 0
blur.Parent = Lighting

--// HELPERS
local function tween(target, time, data, style, dir)
    local scale = (Runtime and Runtime.AnimScale) or 1
    local tw = TweenService:Create(target, TweenInfo.new(math.max(0.03, time * scale), style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), data)
    tw:Play()
    return tw
end

local function pulse(instance, low, high, prop, speed)
    task.spawn(function()
        while instance.Parent do
            tween(instance, speed, {[prop] = high}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(speed)
            tween(instance, speed, {[prop] = low}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(speed)
        end
    end)
end

local function getViewport()
    return (camera and camera.ViewportSize) or Vector2.new(1280, 720)
end

local function clampMainToViewport(frame)
    local v = getViewport()
    local w = math.clamp(frame.Size.X.Offset, 340, math.floor(v.X * 0.95))
    local h = math.clamp(frame.Size.Y.Offset, 240, math.floor(v.Y * 0.92))
    frame.Size = UDim2.new(0, w, 0, h)

    local x = math.clamp(frame.Position.X.Offset, math.floor(-v.X * 0.5 + w * 0.5), math.floor(v.X * 0.5 - w * 0.5))
    local y = math.clamp(frame.Position.Y.Offset, math.floor(-v.Y * 0.5 + h * 0.5), math.floor(v.Y * 0.5 - h * 0.5))
    frame.Position = UDim2.new(0.5, x, 0.5, y)
end

local function clampButtonToViewport(button)
    local v = getViewport()
    local x = math.clamp(button.Position.X.Offset, 8, math.floor(v.X - button.AbsoluteSize.X - 8))
    local y = math.clamp(button.Position.Y.Offset, 8, math.floor(v.Y - button.AbsoluteSize.Y - 8))
    button.Position = UDim2.new(0, x, 0, y)
end

local function bindHoverScale(btn, base, hover)
    btn.MouseEnter:Connect(function()
        tween(btn, 0.16, {Size = hover}, Enum.EasingStyle.Back)
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, 0.2, {Size = base})
    end)
end

local function spawnDotTrail(parent, x, y, color, size)
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, size, 0, size)
    dot.Position = UDim2.new(0, x - size * 0.5, 0, y - size * 0.5)
    dot.BackgroundColor3 = color
    dot.BackgroundTransparency = 0.2
    dot.BorderSizePixel = 0
    dot.ZIndex = 20
    dot.Parent = parent
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    tween(dot, 0.45, {BackgroundTransparency = 1, Position = UDim2.new(0, dot.Position.X.Offset + math.random(-10, 10), 0, dot.Position.Y.Offset + math.random(-10, 10))})
    Debris:AddItem(dot, 0.5)
end

-- HTTP helper with executor/client fallbacks for server hop requests.
local function httpGet(url)
    local function decodeResponse(resp)
        if type(resp) == "table" then
            if resp.Success == false then
                return nil
            end
            return resp.Body or resp.body
        end
        return resp
    end

    if syn and syn.request then
        local ok, resp = pcall(function() return syn.request({Url = url, Method = "GET"}) end)
        if ok then
            return decodeResponse(resp)
        end
    end
    if http_request then
        local ok, resp = pcall(function() return http_request({Url = url, Method = "GET"}) end)
        if ok then
            return decodeResponse(resp)
        end
    end
    if request then
        local ok, resp = pcall(function() return request({Url = url, Method = "GET"}) end)
        if ok then
            return decodeResponse(resp)
        end
    end

    local ok, body = pcall(function()
        return HttpService:GetAsync(url)
    end)
    if ok then
        return body
    end
    return nil
end

--// THEME
local Theme = {
    Accent = Color3.fromRGB(82, 210, 255),
    AccentSoft = Color3.fromRGB(134, 231, 255),
    Danger = Color3.fromRGB(255, 151, 151),
    MainTop = Color3.fromRGB(18, 25, 42),
    MainBottom = Color3.fromRGB(8, 12, 20),
    Button = Color3.fromRGB(18, 45, 67),
    ButtonHover = Color3.fromRGB(24, 60, 90),
    Particle = Color3.fromRGB(87, 220, 255),
    Speed = 1,
    ReducedMotion = false,
    TransitionMode = "GlitchSlide",
}

Runtime = {
    AnimScale = 1,
    ParticleDensity = 28,
    ParticleStyle = "Ghost",
    ParticlesEnabled = true,
    OpenTrail = true,
    OpenTrailBurst = true,
    IntroEnabled = true,
    IntroPlayed = false,
    SleepMode = false,
}

--// OPEN BUTTON (draggable + trail)
local OpenBtn = Instance.new("ImageButton")
OpenBtn.Name = "OpenButton"
OpenBtn.Size = UDim2.new(0, 62, 0, 62)
OpenBtn.Position = UDim2.new(0, 16, 0, 16)
OpenBtn.Image = "rbxassetid://94191239902896"
OpenBtn.ScaleType = Enum.ScaleType.Fit
OpenBtn.BackgroundTransparency = 0.2
OpenBtn.BackgroundColor3 = Color3.fromRGB(11, 15, 25)
OpenBtn.AutoButtonColor = false
OpenBtn.ZIndex = 10
OpenBtn.Parent = ScreenGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(0, 14)

local OpenStroke = Instance.new("UIStroke", OpenBtn)
OpenStroke.Color = Theme.Accent
OpenStroke.Thickness = 1.7
OpenStroke.Transparency = 0.25
pulse(OpenStroke, 0.55, 0.12, "Transparency", 1.1)
bindHoverScale(OpenBtn, UDim2.new(0, 62, 0, 62), UDim2.new(0, 68, 0, 68))

local openPointerInput
local openPressPos
local openPressBtnPos
local openDragging = false
local openMoved = false
local openTrailTick = 0
local blockOpenClickUntil = 0

OpenBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        openPointerInput = input
        openPressPos = input.Position
        openPressBtnPos = OpenBtn.Position
        openDragging = true
        openMoved = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if openDragging and openPointerInput and input == openPointerInput then
        local delta = input.Position - openPressPos
        if delta.Magnitude > 5 then
            openMoved = true
        end
        OpenBtn.Position = UDim2.new(0, openPressBtnPos.X.Offset + delta.X, 0, openPressBtnPos.Y.Offset + delta.Y)
        clampButtonToViewport(OpenBtn)
        if Runtime.OpenTrail and (time() - openTrailTick > 0.045) then
            openTrailTick = time()
            local cx = OpenBtn.Position.X.Offset + OpenBtn.AbsoluteSize.X * 0.5
            local cy = OpenBtn.Position.Y.Offset + OpenBtn.AbsoluteSize.Y * 0.5
            spawnDotTrail(ScreenGui, cx, cy, Theme.AccentSoft, math.random(3, 7))
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if openDragging and openPointerInput and input == openPointerInput then
        openDragging = false
        openPointerInput = nil
        if openMoved then
            blockOpenClickUntil = time() + 0.12
        end
        if Runtime.OpenTrailBurst then
            local cx = OpenBtn.Position.X.Offset + OpenBtn.AbsoluteSize.X * 0.5
            local cy = OpenBtn.Position.Y.Offset + OpenBtn.AbsoluteSize.Y * 0.5
            for _ = 1, 10 do
                spawnDotTrail(ScreenGui, cx + math.random(-10, 10), cy + math.random(-10, 10), Theme.Accent, math.random(3, 7))
            end
        end
    end
end)

--// MAIN
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 680, 0, 420)
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
Main.BackgroundTransparency = 0.1
Main.Visible = false
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 22)

local MainGradient = Instance.new("UIGradient", Main)
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.MainTop),
    ColorSequenceKeypoint.new(1, Theme.MainBottom),
})
MainGradient.Rotation = 135

local Stroke = Instance.new("UIStroke", Main)
Stroke.Thickness = 2
Stroke.Color = Theme.Accent
Stroke.Transparency = 0.3
pulse(Stroke, 0.7, 0.22, "Transparency", 1.35)

local GlitchFlash = Instance.new("Frame", Main)
GlitchFlash.BackgroundColor3 = Theme.AccentSoft
GlitchFlash.BackgroundTransparency = 1
GlitchFlash.Size = UDim2.fromScale(1, 1)
GlitchFlash.ZIndex = 32
GlitchFlash.BorderSizePixel = 0
Instance.new("UICorner", GlitchFlash).CornerRadius = UDim.new(0, 22)

local function playGlitch(origin)
    GlitchFlash.Position = UDim2.new(0, 0, 0, 0)
    GlitchFlash.BackgroundTransparency = 0.9
    tween(GlitchFlash, 0.06, {BackgroundTransparency = 0.58}, Enum.EasingStyle.Linear)
    task.wait(0.04)
    GlitchFlash.Position = UDim2.new(0, math.random(-8, 8), 0, math.random(-4, 4))
    tween(GlitchFlash, 0.1, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad)
    if origin then
        tween(origin, 0.08, {Position = UDim2.new(origin.Position.X.Scale, origin.Position.X.Offset + math.random(-4, 4), origin.Position.Y.Scale, origin.Position.Y.Offset + math.random(-2, 2))}, Enum.EasingStyle.Linear)
    end
end

local function playIntroOnce()
    if not Runtime.IntroEnabled or Runtime.IntroPlayed then
        return
    end
    Runtime.IntroPlayed = true
    IntroOverlay.Visible = true
    IntroOverlay.BackgroundTransparency = 1
    IntroLogo.ImageTransparency = 1
    IntroLogo.Size = UDim2.new(0, 70, 0, 70)
    IntroText.TextTransparency = 1

    tween(IntroOverlay, 0.2, {BackgroundTransparency = 0.08}, Enum.EasingStyle.Quad)
    tween(IntroLogo, 0.24, {ImageTransparency = 0, Size = UDim2.new(0, 96, 0, 96)}, Enum.EasingStyle.Back)
    tween(IntroText, 0.28, {TextTransparency = 0}, Enum.EasingStyle.Quad)

    task.delay(0.75, function()
        tween(IntroOverlay, 0.24, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad)
        tween(IntroLogo, 0.2, {ImageTransparency = 1}, Enum.EasingStyle.Quad)
        tween(IntroText, 0.2, {TextTransparency = 1}, Enum.EasingStyle.Quad)
        task.delay(0.25, function()
            if IntroOverlay.Parent then
                IntroOverlay.Visible = false
            end
        end)
    end)
end

local Header = Instance.new("TextLabel", Main)
Header.Size = UDim2.new(1, -90, 0, 62)
Header.Position = UDim2.new(0, 20, 0, 8)
Header.BackgroundTransparency = 1
Header.Text = "БЛЯДИНА НА МОДЕРАТОРЕ"
Header.Font = Enum.Font.GothamBlack
Header.TextSize = 30
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.TextColor3 = Color3.fromRGB(214, 244, 255)
Header.TextTransparency = 1

local SubHeader = Instance.new("TextLabel", Main)
SubHeader.Size = UDim2.new(1, -90, 0, 22)
SubHeader.Position = UDim2.new(0, 20, 0, 45)
SubHeader.BackgroundTransparency = 1
SubHeader.Text = "legacy integrated • cfg-ready • ultra smooth"
SubHeader.Font = Enum.Font.Gotham
SubHeader.TextSize = 12
SubHeader.TextXAlignment = Enum.TextXAlignment.Left
SubHeader.TextColor3 = Color3.fromRGB(110, 180, 205)
SubHeader.TextTransparency = 1

-- Интро-оверлей: стартовая подпись + логотип, можно выключить в настройках.
local IntroOverlay = Instance.new("Frame", Main)
IntroOverlay.Size = UDim2.fromScale(1, 1)
IntroOverlay.BackgroundColor3 = Color3.fromRGB(4, 8, 14)
IntroOverlay.BackgroundTransparency = 1
IntroOverlay.BorderSizePixel = 0
IntroOverlay.Visible = false
IntroOverlay.ZIndex = 50

local IntroLogo = Instance.new("ImageLabel", IntroOverlay)
IntroLogo.Size = UDim2.new(0, 96, 0, 96)
IntroLogo.AnchorPoint = Vector2.new(0.5, 0.5)
IntroLogo.Position = UDim2.new(0.5, 0, 0.42, 0)
IntroLogo.BackgroundTransparency = 1
IntroLogo.Image = "rbxassetid://94191239902896"
IntroLogo.ImageTransparency = 1

local IntroText = Instance.new("TextLabel", IntroOverlay)
IntroText.Size = UDim2.new(1, -20, 0, 28)
IntroText.Position = UDim2.new(0, 10, 0.42, 58)
IntroText.BackgroundTransparency = 1
IntroText.Text = "BLYADINA MODERATION"
IntroText.Font = Enum.Font.GothamBold
IntroText.TextSize = 16
IntroText.TextColor3 = Color3.fromRGB(208, 238, 255)
IntroText.TextTransparency = 1

local Close = Instance.new("TextButton", Main)
Close.Size = UDim2.new(0, 38, 0, 38)
Close.Position = UDim2.new(1, -48, 0, 16)
Close.BackgroundTransparency = 0.25
Close.BackgroundColor3 = Color3.fromRGB(22, 32, 54)
Close.Text = "✕"
Close.Font = Enum.Font.GothamBold
Close.TextSize = 19
Close.TextColor3 = Theme.Danger
Close.AutoButtonColor = false
Instance.new("UICorner", Close).CornerRadius = UDim.new(0, 10)
bindHoverScale(Close, UDim2.new(0, 38, 0, 38), UDim2.new(0, 42, 0, 42))

local DebugLabel = Instance.new("TextLabel", Main)
DebugLabel.Size = UDim2.new(0, 255, 0, 22)
DebugLabel.Position = UDim2.new(0, 12, 1, -28)
DebugLabel.BackgroundTransparency = 0.35
DebugLabel.BackgroundColor3 = Color3.fromRGB(12, 20, 36)
DebugLabel.TextColor3 = Color3.fromRGB(161, 207, 222)
DebugLabel.TextSize = 11
DebugLabel.Font = Enum.Font.Code
DebugLabel.TextXAlignment = Enum.TextXAlignment.Left
DebugLabel.Text = ""
Instance.new("UICorner", DebugLabel).CornerRadius = UDim.new(0, 7)

--// TABS
local Tabs = Instance.new("Frame", Main)
Tabs.Size = UDim2.new(1, -26, 0, 42)
Tabs.Position = UDim2.new(0, 13, 0, 72)
Tabs.BackgroundTransparency = 1

local ActiveLine = Instance.new("Frame", Main)
ActiveLine.Size = UDim2.new(0, 0, 0, 3)
ActiveLine.Position = UDim2.new(0, 0, 0, 111)
ActiveLine.BackgroundColor3 = Theme.Accent
ActiveLine.BorderSizePixel = 0
Instance.new("UICorner", ActiveLine).CornerRadius = UDim.new(1, 0)

local ContentRoot = Instance.new("Frame", Main)
ContentRoot.Size = UDim2.new(1, -24, 1, -160)
ContentRoot.Position = UDim2.new(0, 12, 0, 118)
ContentRoot.BackgroundTransparency = 1
ContentRoot.ClipsDescendants = true

--// PARTICLES
local ParticleLayer = Instance.new("Frame", Main)
ParticleLayer.Size = UDim2.fromScale(1, 1)
ParticleLayer.BackgroundTransparency = 1
ParticleLayer.ClipsDescendants = true

local Registry = {Particles = {}, ActionButtons = {}, TabButtons = {}}

local function clearParticles()
    for _, p in ipairs(Registry.Particles) do
        if p and p.Parent then p:Destroy() end
    end
    Registry.Particles = {}
end

local function spawnParticles(count)
    if not Runtime.ParticlesEnabled then
        return
    end
    for _ = 1, count do
        local p = Instance.new("Frame")
        local size = math.random(2, 5)
        p.Size = UDim2.new(0, size, 0, size)
        p.Position = UDim2.new(math.random(), 0, math.random(), 0)
        p.BackgroundColor3 = Theme.Particle
        p.BackgroundTransparency = 0.48
        p.BorderSizePixel = 0
        p.ZIndex = 2
        p.Parent = ParticleLayer
        Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
        table.insert(Registry.Particles, p)

        task.spawn(function()
            while p.Parent do
                local speedMul = Theme.ReducedMotion and 0.6 or Theme.Speed
                local travel = (math.random(28, 54) / 10) / speedMul
                local target = UDim2.new(math.random(), 0, math.random(), 0)

                if Runtime.ParticleStyle == "Calm" then
                    travel = (math.random(42, 68) / 10) / speedMul
                    p.BackgroundTransparency = 0.62
                elseif Runtime.ParticleStyle == "Burst" then
                    travel = (math.random(18, 34) / 10) / speedMul
                    p.BackgroundTransparency = 0.35
                end

                local ghost = p:Clone()
                ghost.Parent = ParticleLayer
                ghost.BackgroundTransparency = Runtime.ParticleStyle == "Calm" and 0.82 or 0.72
                ghost.ZIndex = 1
                tween(ghost, travel * 0.55, {BackgroundTransparency = 1})
                Debris:AddItem(ghost, travel * 0.6)

                tween(p, travel, {Position = target, BackgroundTransparency = math.random(38, 78) / 100}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                task.wait(travel)
            end
        end)
    end
end

local function rebuildParticles()
    clearParticles()
    spawnParticles(Runtime.ParticleDensity)
end

local function setSleepMode(state)
    Runtime.SleepMode = state and true or false
    if Runtime.SleepMode then
        Runtime.ParticlesEnabled = false
        Runtime.OpenTrail = false
        Runtime.OpenTrailBurst = false
        Runtime.AnimScale = 0.35
        Theme.ReducedMotion = true
        blur.Size = 0
        ParticleLayer.Visible = false
        clearParticles()
    else
        Runtime.ParticlesEnabled = true
        Runtime.OpenTrail = true
        Runtime.OpenTrailBurst = true
        Runtime.AnimScale = 1
        Theme.ReducedMotion = false
        ParticleLayer.Visible = true
        rebuildParticles()
    end
end

spawnParticles(Runtime.ParticleDensity)

--// EXTENDABLE TAB API
local UI = {Tabs = {}, TabOrder = {}, Selected = nil}

local function updateActiveLine()
    local selected = UI.Selected
    if not selected then return end
    local btn = UI.Tabs[selected].Button
    local targetX = btn.AbsolutePosition.X - Main.AbsolutePosition.X
    local targetW = btn.AbsoluteSize.X
    tween(ActiveLine, 0.24, {Position = UDim2.new(0, targetX, 0, 111), Size = UDim2.new(0, targetW, 0, 3)}, Enum.EasingStyle.Quad)
    tween(ActiveLine, 0.05, {Position = UDim2.new(0, targetX + math.random(-6, 6), 0, 111)}, Enum.EasingStyle.Linear)
    task.delay(0.05, function() tween(ActiveLine, 0.1, {Position = UDim2.new(0, targetX, 0, 111)}) end)
end

local function relayoutTabs()
    local count = #UI.TabOrder
    if count == 0 then return end
    local innerWidth = Tabs.AbsoluteSize.X
    local spacing = math.clamp(math.floor(innerWidth * 0.012), 3, 8)
    local width = math.max(66, math.floor((innerWidth - spacing * (count - 1)) / count))
    local x = 0
    for _, name in ipairs(UI.TabOrder) do
        local btn = UI.Tabs[name].Button
        btn.Position = UDim2.new(0, x, 0, 0)
        btn.Size = UDim2.new(0, width, 1, 0)
        btn.TextSize = math.clamp(math.floor(width * 0.19), 10, 14)
        x += width + spacing
    end
    updateActiveLine()
end

local function showTab(name)
    if not UI.Tabs[name] then return end
    UI.Selected = name
    for tabName, data in pairs(UI.Tabs) do
        local active = tabName == name
        data.Content.Visible = active
        data.Button.TextColor3 = active and Color3.fromRGB(230, 248, 255) or Color3.fromRGB(160, 193, 209)
        if active then
            if Theme.TransitionMode == "SoftFade" then
                data.Content.Position = UDim2.new(0, 0, 0, 0)
                data.Content.BackgroundTransparency = 1
                tween(data.Content, 0.22, {BackgroundTransparency = 0.92}, Enum.EasingStyle.Sine)
            elseif Theme.TransitionMode == "Elastic" then
                data.Content.Position = UDim2.new(0, 30, 0, 0)
                data.Content.BackgroundTransparency = 0.96
                tween(data.Content, 0.28, {Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.92}, Enum.EasingStyle.Back)
            else
                data.Content.Position = UDim2.new(0, 16, 0, 0)
                data.Content.BackgroundTransparency = 1
                tween(data.Content, 0.22, {Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.92})
            end
        end
    end
    playGlitch(Main)
    updateActiveLine()
end

function UI.CreateTab(name)
    if UI.Tabs[name] then return UI.Tabs[name] end
    local button = Instance.new("TextButton", Tabs)
    button.BackgroundTransparency = 0.2
    button.BackgroundColor3 = Color3.fromRGB(20, 30, 48)
    button.AutoButtonColor = false
    button.Text = name
    button.Font = Enum.Font.GothamBold
    button.TextSize = 14
    button.TextColor3 = Color3.fromRGB(160, 193, 209)
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 9)
    table.insert(Registry.TabButtons, button)

    local content = Instance.new("ScrollingFrame", ContentRoot)
    content.Size = UDim2.fromScale(1, 1)
    content.BackgroundColor3 = Color3.fromRGB(10, 18, 30)
    content.BackgroundTransparency = 0.92
    content.BorderSizePixel = 0
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.ScrollBarThickness = 5
    content.Visible = false
    content.AutomaticCanvasSize = Enum.AutomaticSize.Y
    content.ScrollingDirection = Enum.ScrollingDirection.Y
    Instance.new("UICorner", content).CornerRadius = UDim.new(0, 12)

    local list = Instance.new("UIListLayout", content)
    list.Padding = UDim.new(0, 8)
    local pad = Instance.new("UIPadding", content)
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)

    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        content.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 20)
    end)

    button.MouseButton1Click:Connect(function() showTab(name) end)
    button.MouseEnter:Connect(function() tween(button, 0.15, {BackgroundTransparency = 0.05}) end)
    button.MouseLeave:Connect(function() tween(button, 0.2, {BackgroundTransparency = 0.2}) end)

    UI.Tabs[name] = {Button = button, Content = content, Layout = list}
    table.insert(UI.TabOrder, name)
    relayoutTabs()
    return UI.Tabs[name]
end

function UI.AddButton(tabName, title, callback)
    local tab = UI.Tabs[tabName] or UI.CreateTab(tabName)
    local btn = Instance.new("TextButton", tab.Content)
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.Button
    btn.BackgroundTransparency = 0.12
    btn.Text = title
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 14
    btn.TextColor3 = Color3.fromRGB(214, 242, 255)
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    table.insert(Registry.ActionButtons, btn)
    btn.MouseButton1Click:Connect(function()
        tween(btn, 0.08, {BackgroundTransparency = 0.35})
        task.delay(0.08, function() tween(btn, 0.16, {BackgroundTransparency = 0.12}) end)
        if callback then callback() end
    end)
    btn.MouseEnter:Connect(function() tween(btn, 0.15, {BackgroundColor3 = Theme.ButtonHover}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.18, {BackgroundColor3 = Theme.Button}) end)
    return btn
end

function UI.AddToggle(tabName, title, defaultValue, callback)
    local state = defaultValue and true or false
    local btn = UI.AddButton(tabName, title .. ": " .. (state and "ON" or "OFF"), nil)
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = title .. ": " .. (state and "ON" or "OFF")
        if callback then callback(state, btn) end
    end)
    return btn
end

--// CUSTOM PANEL (выезжает из GUI)
local Gear = Instance.new("TextButton", Main)
Gear.Size = UDim2.new(0, 30, 0, 30)
Gear.Position = UDim2.new(1, -38, 1, -38)
Gear.BackgroundTransparency = 0.2
Gear.BackgroundColor3 = Color3.fromRGB(20, 33, 53)
Gear.Text = "⚙"
Gear.Font = Enum.Font.GothamBold
Gear.TextSize = 18
Gear.TextColor3 = Color3.fromRGB(210, 236, 246)
Gear.AutoButtonColor = false
Instance.new("UICorner", Gear).CornerRadius = UDim.new(1, 0)

local GearStroke = Instance.new("UIStroke", Gear)
GearStroke.Color = Theme.Accent
GearStroke.Thickness = 1.2
GearStroke.Transparency = 0.25
pulse(GearStroke, 0.7, 0.2, "Transparency", 1.3)

local CustomPanel = Instance.new("Frame", Main)
CustomPanel.Size = UDim2.new(0, 246, 1, -132)
CustomPanel.Position = UDim2.new(1, 0, 0, 118)
CustomPanel.BackgroundColor3 = Color3.fromRGB(10, 18, 31)
CustomPanel.BackgroundTransparency = 0.06
CustomPanel.BorderSizePixel = 0
Instance.new("UICorner", CustomPanel).CornerRadius = UDim.new(0, 12)

local PanelStroke = Instance.new("UIStroke", CustomPanel)
PanelStroke.Color = Theme.Accent
PanelStroke.Thickness = 1.4
PanelStroke.Transparency = 0.35

local PanelTitle = Instance.new("TextLabel", CustomPanel)
PanelTitle.Size = UDim2.new(1, -14, 0, 22)
PanelTitle.Position = UDim2.new(0, 7, 0, 6)
PanelTitle.BackgroundTransparency = 1
PanelTitle.Text = "CUSTOMIZE"
PanelTitle.Font = Enum.Font.GothamBold
PanelTitle.TextSize = 12
PanelTitle.TextXAlignment = Enum.TextXAlignment.Left
PanelTitle.TextColor3 = Color3.fromRGB(190, 226, 239)

local CustomScroll = Instance.new("ScrollingFrame", CustomPanel)
CustomScroll.Size = UDim2.new(1, -10, 1, -34)
CustomScroll.Position = UDim2.new(0, 5, 0, 28)
CustomScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
CustomScroll.ScrollBarThickness = 4
CustomScroll.BorderSizePixel = 0
CustomScroll.BackgroundTransparency = 1
CustomScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
CustomScroll.ScrollingDirection = Enum.ScrollingDirection.Y

local CustomLayout = Instance.new("UIListLayout", CustomScroll)
CustomLayout.Padding = UDim.new(0, 6)
CustomLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    CustomScroll.CanvasSize = UDim2.new(0, 0, 0, CustomLayout.AbsoluteContentSize.Y + 10)
end)

local function makeControlLabel(text)
    local lbl = Instance.new("TextLabel", CustomScroll)
    lbl.Size = UDim2.new(1, 0, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextColor3 = Color3.fromRGB(176, 214, 230)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
end

local function makeRowButton(title, callback)
    local btn = Instance.new("TextButton", CustomScroll)
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(19, 36, 58)
    btn.BackgroundTransparency = 0.12
    btn.Text = title
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.TextColor3 = Color3.fromRGB(218, 244, 255)
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(function() if callback then callback() end end)
    btn.MouseEnter:Connect(function() tween(btn, 0.15, {BackgroundColor3 = Color3.fromRGB(25, 50, 78)}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.18, {BackgroundColor3 = Color3.fromRGB(19, 36, 58)}) end)
end

local function applyTheme(animated)
    local t = animated and 0.24 or 0
    if t > 0 then
        tween(Stroke, t, {Color = Theme.Accent})
        tween(OpenStroke, t, {Color = Theme.Accent})
        tween(GearStroke, t, {Color = Theme.Accent})
        tween(PanelStroke, t, {Color = Theme.Accent})
        tween(ActiveLine, t, {BackgroundColor3 = Theme.Accent})
    else
        Stroke.Color = Theme.Accent
        OpenStroke.Color = Theme.Accent
        GearStroke.Color = Theme.Accent
        PanelStroke.Color = Theme.Accent
        ActiveLine.BackgroundColor3 = Theme.Accent
    end
    MainGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.MainTop),
        ColorSequenceKeypoint.new(1, Theme.MainBottom),
    })
    for _, btn in ipairs(Registry.ActionButtons) do
        if btn and btn.Parent then
            btn.BackgroundColor3 = Theme.Button
        end
    end
    for _, tabBtn in ipairs(Registry.TabButtons) do
        if tabBtn and tabBtn.Parent then
            tabBtn.BackgroundColor3 = Color3.fromRGB(20, 30, 48)
        end
    end
    for _, p in ipairs(Registry.Particles) do
        if p.Parent then p.BackgroundColor3 = Theme.Particle end
    end
end

local panelOpen = false
Gear.MouseButton1Click:Connect(function()
    panelOpen = not panelOpen
    if panelOpen then
        tween(CustomPanel, 0.28, {Position = UDim2.new(1, -252, 0, 118)}, Enum.EasingStyle.Quint)
    else
        tween(CustomPanel, 0.24, {Position = UDim2.new(1, 0, 0, 118)}, Enum.EasingStyle.Quad)
    end
end)

makeControlLabel("Theme presets")
makeRowButton("Neon Ice", function()
    Theme.Accent = Color3.fromRGB(82, 210, 255)
    Theme.MainTop = Color3.fromRGB(18, 25, 42)
    Theme.MainBottom = Color3.fromRGB(8, 12, 20)
    Theme.Particle = Color3.fromRGB(87, 220, 255)
    applyTheme(true)
end)
makeRowButton("Solar Gold", function()
    Theme.Accent = Color3.fromRGB(255, 195, 92)
    Theme.MainTop = Color3.fromRGB(40, 29, 12)
    Theme.MainBottom = Color3.fromRGB(17, 12, 5)
    Theme.Particle = Color3.fromRGB(255, 204, 95)
    applyTheme(true)
end)
makeRowButton("Crimson Voltage", function()
    Theme.Accent = Color3.fromRGB(255, 89, 122)
    Theme.MainTop = Color3.fromRGB(45, 12, 22)
    Theme.MainBottom = Color3.fromRGB(16, 5, 11)
    Theme.Particle = Color3.fromRGB(255, 118, 145)
    applyTheme(true)
end)
makeRowButton("Emerald Mist", function()
    Theme.Accent = Color3.fromRGB(80, 220, 164)
    Theme.MainTop = Color3.fromRGB(11, 40, 33)
    Theme.MainBottom = Color3.fromRGB(6, 17, 15)
    Theme.Particle = Color3.fromRGB(108, 238, 189)
    applyTheme(true)
end)

makeControlLabel("Transition")
makeRowButton("Cycle transition", function()
    if Theme.TransitionMode == "GlitchSlide" then Theme.TransitionMode = "SoftFade"
    elseif Theme.TransitionMode == "SoftFade" then Theme.TransitionMode = "Elastic"
    else Theme.TransitionMode = "GlitchSlide" end
    PanelTitle.Text = "CUSTOMIZE  " .. Theme.TransitionMode
end)
makeRowButton("Cycle animation pace", function()
    if Runtime.AnimScale <= 0.7 then
        Runtime.AnimScale = 1
        PanelTitle.Text = "ANIM  NORMAL"
    elseif Runtime.AnimScale <= 1 then
        Runtime.AnimScale = 1.35
        PanelTitle.Text = "ANIM  SLOW"
    else
        Runtime.AnimScale = 0.65
        PanelTitle.Text = "ANIM  FAST"
    end
end)
makeRowButton("Cycle particles", function()
    if Runtime.ParticleStyle == "Ghost" then
        Runtime.ParticleStyle = "Calm"
    elseif Runtime.ParticleStyle == "Calm" then
        Runtime.ParticleStyle = "Burst"
    else
        Runtime.ParticleStyle = "Ghost"
    end
    PanelTitle.Text = "PARTICLES  " .. Runtime.ParticleStyle
    rebuildParticles()
end)
makeRowButton("Toggle intro", function()
    Runtime.IntroEnabled = not Runtime.IntroEnabled
    PanelTitle.Text = Runtime.IntroEnabled and "INTRO  ON" or "INTRO  OFF"
end)
makeRowButton("Toggle particles", function()
    Runtime.ParticlesEnabled = not Runtime.ParticlesEnabled
    PanelTitle.Text = Runtime.ParticlesEnabled and "PARTICLES  ON" or "PARTICLES  OFF"
    rebuildParticles()
end)

makeControlLabel("Performance")
makeRowButton("Set Cinematic", function()
    Theme.Speed = 0.85
    Theme.ReducedMotion = false
    Runtime.ParticleDensity = 38
    Runtime.AnimScale = 1
    Runtime.ParticlesEnabled = true
    rebuildParticles()
end)
makeRowButton("Set Competitive", function()
    Theme.Speed = 1.6
    Theme.ReducedMotion = true
    Runtime.ParticleDensity = 18
    Runtime.AnimScale = 0.7
    Runtime.ParticlesEnabled = true
    rebuildParticles()
end)
makeRowButton("Sleep mode", function()
    setSleepMode(not Runtime.SleepMode)
    PanelTitle.Text = Runtime.SleepMode and "SLEEP MODE" or "CUSTOMIZE"
end)

--// CFG
local CfgStore = {}
local function toRGB(c) return {c.R, c.G, c.B} end
local function fromRGB(v) return Color3.new(v[1], v[2], v[3]) end

local function captureCfg()
    return {
        Theme = {
            Accent = toRGB(Theme.Accent),
            MainTop = toRGB(Theme.MainTop),
            MainBottom = toRGB(Theme.MainBottom),
            Particle = toRGB(Theme.Particle),
            Speed = Theme.Speed,
            ReducedMotion = Theme.ReducedMotion,
            TransitionMode = Theme.TransitionMode,
        },
        Runtime = {
            ParticleDensity = Runtime.ParticleDensity,
            OpenTrail = Runtime.OpenTrail,
            OpenTrailBurst = Runtime.OpenTrailBurst,
        },
        Main = {
            W = Main.Size.X.Offset, H = Main.Size.Y.Offset,
            X = Main.Position.X.Offset, Y = Main.Position.Y.Offset,
        },
        OpenButton = {X = OpenBtn.Position.X.Offset, Y = OpenBtn.Position.Y.Offset},
    }
end

local function applyCfg(cfg)
    if not cfg then return end
    Theme.Accent = fromRGB(cfg.Theme.Accent)
    Theme.MainTop = fromRGB(cfg.Theme.MainTop)
    Theme.MainBottom = fromRGB(cfg.Theme.MainBottom)
    Theme.Particle = fromRGB(cfg.Theme.Particle)
    Theme.Speed = cfg.Theme.Speed
    Theme.ReducedMotion = cfg.Theme.ReducedMotion
    Theme.TransitionMode = cfg.Theme.TransitionMode
    Runtime.ParticleDensity = cfg.Runtime.ParticleDensity
    Runtime.OpenTrail = cfg.Runtime.OpenTrail
    Runtime.OpenTrailBurst = cfg.Runtime.OpenTrailBurst
    Main.Size = UDim2.new(0, cfg.Main.W, 0, cfg.Main.H)
    Main.Position = UDim2.new(0.5, cfg.Main.X, 0.5, cfg.Main.Y)
    OpenBtn.Position = UDim2.new(0, cfg.OpenButton.X, 0, cfg.OpenButton.Y)
    clampMainToViewport(Main)
    clampButtonToViewport(OpenBtn)
    clearParticles()
    spawnParticles(Runtime.ParticleDensity)
    applyTheme(true)
    relayoutTabs()
end

local function saveCfg(slot)
    CfgStore[slot] = captureCfg()
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, CfgStore[slot])
    if ok and encoded then ScreenGui:SetAttribute("VoidPulseCFG_" .. slot, encoded) end
end

local function loadCfg(slot)
    if CfgStore[slot] then applyCfg(CfgStore[slot]) return end
    local encoded = ScreenGui:GetAttribute("VoidPulseCFG_" .. slot)
    if type(encoded) == "string" then
        local ok, data = pcall(HttpService.JSONDecode, HttpService, encoded)
        if ok and data then
            CfgStore[slot] = data
            applyCfg(data)
        end
    end
end

makeControlLabel("CFG")
makeRowButton("Save CFG A", function() saveCfg("A") end)
makeRowButton("Load CFG A", function() loadCfg("A") end)
makeRowButton("Save CFG B", function() saveCfg("B") end)
makeRowButton("Load CFG B", function() loadCfg("B") end)

--// BASE TABS
UI.CreateTab("MAIN")
UI.CreateTab("FARM")
UI.CreateTab("FARM 2")
UI.CreateTab("AFK")

--// LEGACY: MAIN SPEED SLIDER
do
    local content = UI.Tabs["MAIN"].Content
    local speedLabel = Instance.new("TextLabel", content)
    speedLabel.Size = UDim2.new(1, 0, 0, 30)
    speedLabel.BackgroundTransparency = 1
    speedLabel.Text = "Speed: 16"
    speedLabel.TextColor3 = Color3.fromRGB(236, 245, 255)
    speedLabel.Font = Enum.Font.Gotham
    speedLabel.TextSize = 15

    local slider = Instance.new("Frame", content)
    slider.Size = UDim2.new(1, 0, 0, 12)
    slider.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    slider.BorderSizePixel = 0
    Instance.new("UICorner", slider).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", slider)
    fill.Size = UDim2.new(0.1, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local minSpeed, maxSpeed = 16, 150
    local function setSpeed(p)
        local speed = math.floor(minSpeed + (maxSpeed - minSpeed) * p)
        local ch = player.Character
        if ch and ch:FindFirstChild("Humanoid") then
            ch.Humanoid.WalkSpeed = speed
        end
        speedLabel.Text = "Speed: " .. speed
    end

    slider.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local moveConn
            moveConn = UserInputService.InputChanged:Connect(function(move)
                if move.UserInputType == Enum.UserInputType.MouseMovement or move.UserInputType == Enum.UserInputType.Touch then
                    local p = math.clamp((move.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
                    fill.Size = UDim2.new(p, 0, 1, 0)
                    setSpeed(p)
                end
            end)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End and moveConn then
                    moveConn:Disconnect()
                end
            end)
        end
    end)
end

--// LEGACY: FARM AIM SYSTEM
do
    local farmContent = UI.Tabs["FARM"].Content
    local scroll = Instance.new("ScrollingFrame", farmContent)
    scroll.Size = UDim2.new(1, 0, 0, 210)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 5
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y

    local list = Instance.new("UIListLayout", scroll)
    list.Padding = UDim.new(0, 5)
    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 8)
    end)

    local playersButtons = {}
    local selectedPlayers = {}
    local modeNearest = false
    local lookConnection
    local headOffset = Vector3.new(0, 1.5, 0)

    local function getNearestAmongSelected(hrp)
        local closest, sd = nil, math.huge
        for name, _ in pairs(selectedPlayers) do
            local plr = Players:FindFirstChild(name)
            if plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                local dist = (plr.Character.HumanoidRootPart.Position - hrp.Position).Magnitude
                if dist < sd then sd = dist closest = plr end
            end
        end
        return closest
    end

    local function getNearestOverall(hrp)
        local closest, sd = nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                local dist = (plr.Character.HumanoidRootPart.Position - hrp.Position).Magnitude
                if dist < sd then sd = dist closest = plr end
            end
        end
        return closest
    end

    local function startLooking()
        if lookConnection then return end
        lookConnection = RunService.RenderStepped:Connect(function()
            local ch = player.Character
            if not ch or not ch:FindFirstChild("HumanoidRootPart") then return end
            local hrp = ch.HumanoidRootPart
            local targetPlayer = modeNearest and getNearestOverall(hrp) or getNearestAmongSelected(hrp)
            if targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
                local targetHRP = targetPlayer.Character.HumanoidRootPart
                workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
                local camPos = hrp.Position - (workspace.CurrentCamera.CFrame.LookVector * 8) + Vector3.new(0, 3, 0)
                local targetPos = targetHRP.Position + headOffset
                workspace.CurrentCamera.CFrame = CFrame.new(camPos, targetPos)
            end
        end)
    end

    local function stopLooking()
        if lookConnection then
            lookConnection:Disconnect()
            lookConnection = nil
        end
        workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
    end

    local function createPlayerButton(plr)
        if plr == player then return end
        if playersButtons[plr.Name] and playersButtons[plr.Name].Parent then return end
        local btn = Instance.new("TextButton", scroll)
        btn.Size = UDim2.new(1, -8, 0, 30)
        btn.Text = plr.Name
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.AutoButtonColor = false
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        playersButtons[plr.Name] = btn

        btn.MouseButton1Click:Connect(function()
            if selectedPlayers[plr.Name] then
                selectedPlayers[plr.Name] = nil
                btn.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
            else
                selectedPlayers[plr.Name] = true
                btn.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
            end
            modeNearest = false
            if next(selectedPlayers) ~= nil then startLooking() end
        end)
    end

    local function rebuildPlayerList()
        for _, b in pairs(playersButtons) do
            if b and b.Parent then b:Destroy() end
        end
        playersButtons = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            createPlayerButton(plr)
        end
    end

    Players.PlayerAdded:Connect(function(plr)
        createPlayerButton(plr)
    end)
    Players.PlayerRemoving:Connect(function(plr)
        if playersButtons[plr.Name] then
            playersButtons[plr.Name]:Destroy()
            playersButtons[plr.Name] = nil
        end
        selectedPlayers[plr.Name] = nil
        task.defer(rebuildPlayerList)
    end)

    local btnArea = Instance.new("Frame", farmContent)
    btnArea.Size = UDim2.new(1, 0, 0, 46)
    btnArea.BackgroundTransparency = 1

    local nearestBtn = Instance.new("TextButton", btnArea)
    nearestBtn.Size = UDim2.new(0.31, 0, 1, 0)
    nearestBtn.Text = "NEAREST"
    nearestBtn.Font = Enum.Font.GothamBold
    nearestBtn.TextSize = 12
    nearestBtn.BackgroundColor3 = Color3.fromRGB(100, 70, 200)
    nearestBtn.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", nearestBtn).CornerRadius = UDim.new(0, 8)

    local selectAllBtn = Instance.new("TextButton", btnArea)
    selectAllBtn.Size = UDim2.new(0.4, 0, 1, 0)
    selectAllBtn.Position = UDim2.new(0.31, 6, 0, 0)
    selectAllBtn.Text = "SELECT ALL"
    selectAllBtn.Font = Enum.Font.GothamBold
    selectAllBtn.TextSize = 12
    selectAllBtn.BackgroundColor3 = Color3.fromRGB(70, 120, 70)
    selectAllBtn.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", selectAllBtn).CornerRadius = UDim.new(0, 8)

    local stopAllBtn = Instance.new("TextButton", btnArea)
    stopAllBtn.Size = UDim2.new(0.28, 0, 1, 0)
    stopAllBtn.Position = UDim2.new(0.73, 6, 0, 0)
    stopAllBtn.Text = "STOP ALL"
    stopAllBtn.Font = Enum.Font.GothamBold
    stopAllBtn.TextSize = 12
    stopAllBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    stopAllBtn.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", stopAllBtn).CornerRadius = UDim.new(0, 8)

    nearestBtn.MouseButton1Click:Connect(function()
        modeNearest = true
        startLooking()
        nearestBtn.BackgroundColor3 = Color3.fromRGB(60, 160, 60)
        task.delay(0.2, function()
            if nearestBtn and nearestBtn.Parent then
                nearestBtn.BackgroundColor3 = Color3.fromRGB(100, 70, 200)
            end
        end)
    end)

    selectAllBtn.MouseButton1Click:Connect(function()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player then
                selectedPlayers[plr.Name] = true
                if playersButtons[plr.Name] then
                    playersButtons[plr.Name].BackgroundColor3 = Color3.fromRGB(50, 150, 50)
                end
            end
        end
        modeNearest = false
        startLooking()
    end)

    stopAllBtn.MouseButton1Click:Connect(function()
        modeNearest = false
        selectedPlayers = {}
        for _, btn in pairs(playersButtons) do
            if btn and btn.Parent then
                btn.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
            end
        end
        stopLooking()
    end)

    rebuildPlayerList()
end

--// LEGACY: FARM 2 FORCE SYSTEM
do
    local farm2Content = UI.Tabs["FARM 2"].Content

    local bindables = ReplicatedStorage:FindFirstChild("Bindables")
    local powerEvent = bindables and bindables:FindFirstChild("Power")
    local mode = 0

    local function getPowerFrame()
        return PlayerGui:FindFirstChild("PowerGui", true)
    end

    local function setPower(target)
        if not powerEvent then return end
        local powerGui = getPowerFrame()
        if not powerGui then return end
        local frame = powerGui:FindFirstChild("PowerLevelFrame", true)
        if not frame then return end
        local current = 0
        for i = 1, 10 do
            local p = frame:FindFirstChild("Power" .. i)
            if p and p:FindFirstChild("ActiveGradient") and p.ActiveGradient.Enabled then
                current = i
            end
        end
        if current < target then
            for _ = current + 1, target do
                powerEvent:Fire("Increase")
                task.wait(0.05)
            end
        elseif current > target then
            for _ = current - 1, target, -1 do
                powerEvent:Fire("Decrease")
                task.wait(0.05)
            end
        end
    end

    local row = Instance.new("Frame", farm2Content)
    row.Size = UDim2.new(1, 0, 0, 42)
    row.BackgroundTransparency = 1

    local force1 = Instance.new("TextButton", row)
    force1.Size = UDim2.new(0.48, -4, 1, 0)
    force1.Text = "FORCE 1: OFF"
    force1.Font = Enum.Font.GothamBold
    force1.TextSize = 13
    force1.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    force1.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", force1).CornerRadius = UDim.new(0, 10)

    local force10 = Instance.new("TextButton", row)
    force10.Size = UDim2.new(0.48, -4, 1, 0)
    force10.Position = UDim2.new(0.52, 4, 0, 0)
    force10.Text = "FORCE 10: OFF"
    force10.Font = Enum.Font.GothamBold
    force10.TextSize = 13
    force10.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    force10.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", force10).CornerRadius = UDim.new(0, 10)

    local function updateButtons()
        if mode == 1 then
            force1.Text = "FORCE 1: ON"
            force1.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
            force10.Text = "FORCE 10: OFF"
            force10.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
        elseif mode == 10 then
            force10.Text = "FORCE 10: ON"
            force10.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
            force1.Text = "FORCE 1: OFF"
            force1.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
        else
            force1.Text = "FORCE 1: OFF"
            force10.Text = "FORCE 10: OFF"
            force1.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
            force10.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
        end
    end

    force1.MouseButton1Click:Connect(function()
        mode = (mode == 1) and 0 or 1
        updateButtons()
    end)
    force10.MouseButton1Click:Connect(function()
        mode = (mode == 10) and 0 or 10
        updateButtons()
    end)

    RunService.RenderStepped:Connect(function()
        if mode == 1 then setPower(1)
        elseif mode == 10 then setPower(10) end
    end)
end

--// LEGACY: AFK + AUTO DISCONNECT
do
    local afkContent = UI.Tabs["AFK"].Content
    local antiAFKEnabled = false
    local autoDisconnectEnabled = false
    local sleepEnabled = false

    local afkBtn = Instance.new("TextButton", afkContent)
    afkBtn.Size = UDim2.new(0, 170, 0, 36)
    afkBtn.Text = "ANTI-AFK: OFF"
    afkBtn.Font = Enum.Font.GothamBold
    afkBtn.TextSize = 13
    afkBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    afkBtn.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", afkBtn).CornerRadius = UDim.new(0, 10)

    local autoBtn = Instance.new("TextButton", afkContent)
    autoBtn.Size = UDim2.new(0, 210, 0, 36)
    autoBtn.Text = "AUTO DISCONNECT: OFF"
    autoBtn.Font = Enum.Font.GothamBold
    autoBtn.TextSize = 13
    autoBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    autoBtn.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", autoBtn).CornerRadius = UDim.new(0, 10)

    local sleepBtn = Instance.new("TextButton", afkContent)
    sleepBtn.Size = UDim2.new(0, 210, 0, 36)
    sleepBtn.Text = "SLEEP MODE: OFF"
    sleepBtn.Font = Enum.Font.GothamBold
    sleepBtn.TextSize = 13
    sleepBtn.BackgroundColor3 = Color3.fromRGB(82, 70, 44)
    sleepBtn.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", sleepBtn).CornerRadius = UDim.new(0, 10)

    afkBtn.MouseButton1Click:Connect(function()
        antiAFKEnabled = not antiAFKEnabled
        afkBtn.Text = antiAFKEnabled and "ANTI-AFK: ON" or "ANTI-AFK: OFF"
        afkBtn.BackgroundColor3 = antiAFKEnabled and Color3.fromRGB(50, 150, 50) or Color3.fromRGB(150, 50, 50)
    end)

    autoBtn.MouseButton1Click:Connect(function()
        autoDisconnectEnabled = not autoDisconnectEnabled
        autoBtn.Text = autoDisconnectEnabled and "AUTO DISCONNECT: ON" or "AUTO DISCONNECT: OFF"
        autoBtn.BackgroundColor3 = autoDisconnectEnabled and Color3.fromRGB(50, 150, 50) or Color3.fromRGB(150, 50, 50)
    end)

    sleepBtn.MouseButton1Click:Connect(function()
        sleepEnabled = not sleepEnabled
        setSleepMode(sleepEnabled)
        sleepBtn.Text = sleepEnabled and "SLEEP MODE: ON" or "SLEEP MODE: OFF"
        sleepBtn.BackgroundColor3 = sleepEnabled and Color3.fromRGB(50, 150, 50) or Color3.fromRGB(82, 70, 44)
    end)

    player.Idled:Connect(function()
        if antiAFKEnabled then
            local VirtualUser = game:GetService("VirtualUser")
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end
    end)

    Players.PlayerRemoving:Connect(function()
        if autoDisconnectEnabled and #Players:GetPlayers() <= 1 then
            player:Kick("Auto Disconnect: сервер почти пуст")
        end
    end)
end

--// MAIN: FRIEND JOIN + LOW SERVER HOP + FRIEND LIST + CFG FOLDER
do
    local mainContent = UI.Tabs["MAIN"].Content

    local navLabel = Instance.new("TextLabel", mainContent)
    navLabel.Size = UDim2.new(1, 0, 0, 24)
    navLabel.BackgroundTransparency = 1
    navLabel.Text = "SERVER NAVIGATION"
    navLabel.Font = Enum.Font.GothamBold
    navLabel.TextSize = 13
    navLabel.TextXAlignment = Enum.TextXAlignment.Left
    navLabel.TextColor3 = Color3.fromRGB(190, 228, 242)

    local nameBox = Instance.new("TextBox", mainContent)
    nameBox.Size = UDim2.new(1, 0, 0, 36)
    nameBox.BackgroundColor3 = Color3.fromRGB(16, 30, 46)
    nameBox.BackgroundTransparency = 0.08
    nameBox.Text = ""
    nameBox.PlaceholderText = "Friend nickname (join or auto-wait)"
    nameBox.ClearTextOnFocus = false
    nameBox.Font = Enum.Font.Gotham
    nameBox.TextSize = 13
    nameBox.TextColor3 = Color3.fromRGB(221, 243, 255)
    nameBox.PlaceholderColor3 = Color3.fromRGB(132, 174, 194)
    nameBox.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 8)

    local boxPad = Instance.new("UIPadding", nameBox)
    boxPad.PaddingLeft = UDim.new(0, 10)
    boxPad.PaddingRight = UDim.new(0, 10)

    local buttonRow = Instance.new("Frame", mainContent)
    buttonRow.Size = UDim2.new(1, 0, 0, 36)
    buttonRow.BackgroundTransparency = 1

    local joinFriendBtn = Instance.new("TextButton", buttonRow)
    joinFriendBtn.Size = UDim2.new(0.49, -4, 1, 0)
    joinFriendBtn.Text = "JOIN FRIEND"
    joinFriendBtn.Font = Enum.Font.GothamBold
    joinFriendBtn.TextSize = 13
    joinFriendBtn.AutoButtonColor = false
    joinFriendBtn.BackgroundColor3 = Color3.fromRGB(45, 126, 89)
    joinFriendBtn.TextColor3 = Color3.fromRGB(236, 255, 244)
    Instance.new("UICorner", joinFriendBtn).CornerRadius = UDim.new(0, 8)

    local hopBtn = Instance.new("TextButton", buttonRow)
    hopBtn.Size = UDim2.new(0.51, -4, 1, 0)
    hopBtn.Position = UDim2.new(0.49, 8, 0, 0)
    hopBtn.Text = "HOP <=1 PLAYER"
    hopBtn.Font = Enum.Font.GothamBold
    hopBtn.TextSize = 13
    hopBtn.AutoButtonColor = false
    hopBtn.BackgroundColor3 = Color3.fromRGB(72, 92, 168)
    hopBtn.TextColor3 = Color3.fromRGB(234, 241, 255)
    Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 8)

    local friendTitle = Instance.new("TextLabel", mainContent)
    friendTitle.Size = UDim2.new(1, 0, 0, 20)
    friendTitle.BackgroundTransparency = 1
    friendTitle.Text = "FRIENDS LIST (green = can join, red = unavailable, yellow = checking)"
    friendTitle.Font = Enum.Font.Gotham
    friendTitle.TextSize = 11
    friendTitle.TextXAlignment = Enum.TextXAlignment.Left
    friendTitle.TextColor3 = Color3.fromRGB(150, 196, 216)

    local friendScroll = Instance.new("ScrollingFrame", mainContent)
    friendScroll.Size = UDim2.new(1, 0, 0, 146)
    friendScroll.BackgroundColor3 = Color3.fromRGB(10, 21, 35)
    friendScroll.BackgroundTransparency = 0.1
    friendScroll.BorderSizePixel = 0
    friendScroll.ScrollBarThickness = 4
    friendScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    friendScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    friendScroll.ScrollingDirection = Enum.ScrollingDirection.Y
    Instance.new("UICorner", friendScroll).CornerRadius = UDim.new(0, 10)

    local friendLayout = Instance.new("UIListLayout", friendScroll)
    friendLayout.Padding = UDim.new(0, 6)

    local friendPad = Instance.new("UIPadding", friendScroll)
    friendPad.PaddingTop = UDim.new(0, 8)
    friendPad.PaddingBottom = UDim.new(0, 8)
    friendPad.PaddingLeft = UDim.new(0, 8)
    friendPad.PaddingRight = UDim.new(0, 8)

    friendLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        friendScroll.CanvasSize = UDim2.new(0, 0, 0, friendLayout.AbsoluteContentSize.Y + 16)
    end)

    local toolsRow = Instance.new("Frame", mainContent)
    toolsRow.Size = UDim2.new(1, 0, 0, 32)
    toolsRow.BackgroundTransparency = 1

    local refreshFriendsBtn = Instance.new("TextButton", toolsRow)
    refreshFriendsBtn.Size = UDim2.new(0.48, -4, 1, 0)
    refreshFriendsBtn.Text = "REFRESH FRIENDS"
    refreshFriendsBtn.Font = Enum.Font.GothamBold
    refreshFriendsBtn.TextSize = 12
    refreshFriendsBtn.AutoButtonColor = false
    refreshFriendsBtn.BackgroundColor3 = Color3.fromRGB(47, 88, 126)
    refreshFriendsBtn.TextColor3 = Color3.fromRGB(230, 244, 255)
    Instance.new("UICorner", refreshFriendsBtn).CornerRadius = UDim.new(0, 8)

    local clearAutoJoinBtn = Instance.new("TextButton", toolsRow)
    clearAutoJoinBtn.Size = UDim2.new(0.52, -4, 1, 0)
    clearAutoJoinBtn.Position = UDim2.new(0.48, 8, 0, 0)
    clearAutoJoinBtn.Text = "CLEAR AUTO-JOIN"
    clearAutoJoinBtn.Font = Enum.Font.GothamBold
    clearAutoJoinBtn.TextSize = 12
    clearAutoJoinBtn.AutoButtonColor = false
    clearAutoJoinBtn.BackgroundColor3 = Color3.fromRGB(115, 70, 70)
    clearAutoJoinBtn.TextColor3 = Color3.fromRGB(255, 236, 236)
    Instance.new("UICorner", clearAutoJoinBtn).CornerRadius = UDim.new(0, 8)

    local statusLabel = Instance.new("TextLabel", mainContent)
    statusLabel.Size = UDim2.new(1, 0, 0, 22)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "Status: idle"
    statusLabel.Font = Enum.Font.Code
    statusLabel.TextSize = 11
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.TextColor3 = Color3.fromRGB(152, 205, 226)

    local friendRows = {}
    local pendingAutoJoin = nil

    local function setStatus(text, color)
        statusLabel.TextTransparency = 1
        statusLabel.Text = "Status: " .. text
        statusLabel.TextColor3 = color or Color3.fromRGB(152, 205, 226)
        tween(statusLabel, 0.18, {TextTransparency = 0}, Enum.EasingStyle.Quad)
    end

    local function setPressedVisual(btn, normalColor)
        local hitColor = normalColor:Lerp(Color3.new(1, 1, 1), 0.15)
        tween(btn, 0.07, {BackgroundColor3 = hitColor}, Enum.EasingStyle.Quad)
        task.delay(0.07, function()
            if btn and btn.Parent then
                tween(btn, 0.16, {BackgroundColor3 = normalColor}, Enum.EasingStyle.Quad)
            end
        end)
    end

    local function isFriend(userId)
        local ok, pages = pcall(function()
            return Players:GetFriendsAsync(player.UserId)
        end)
        if not ok or not pages then
            return false
        end
        repeat
            for _, friendData in ipairs(pages:GetCurrentPage()) do
                if friendData.Id == userId then
                    return true
                end
            end
            if pages.IsFinished then break end
            local nextOk = pcall(function()
                pages:AdvanceToNextPageAsync()
            end)
            if not nextOk then break end
        until false
        return false
    end

    -- Returns online, joinable, placeId, jobId, reason
    local function resolveJoinability(userId)
        local okPlace, currentInstance, placeId, jobId = pcall(function()
            return TeleportService:GetPlayerPlaceInstanceAsync(userId)
        end)
        if not okPlace then
            return false, false, nil, nil, "offline_or_private"
        end
        if currentInstance then
            return true, false, placeId, jobId, "same_server"
        end
        if placeId and jobId then
            return true, true, placeId, jobId, "joinable"
        end
        return true, false, nil, nil, "online_locked"
    end

    local function teleportTo(placeId, jobId)
        local okTp = pcall(function()
            TeleportService:TeleportToPlaceInstance(placeId, jobId, player)
        end)
        return okTp
    end

    local function tryJoinUser(targetName, userId)
        local name = targetName
        local id = userId
        if type(name) == "string" then
            name = name:match("^%s*(.-)%s*$")
        end

        if not id then
            if not name or name == "" then
                return false, "empty nickname"
            end
            local okId, foundUserId = pcall(function()
                return Players:GetUserIdFromNameAsync(name)
            end)
            if not okId or not foundUserId then
                return false, "user not found"
            end
            id = foundUserId
        end

        if not name or name == "" then
            local okName, foundName = pcall(function()
                return Players:GetNameFromUserIdAsync(id)
            end)
            name = okName and foundName or tostring(id)
        end

        if not isFriend(id) then
            return false, "not in friends"
        end

        local online, joinable, placeId, jobId, reason = resolveJoinability(id)
        if not online then
            pendingAutoJoin = {UserId = id, Name = name}
            return false, "friend offline/private - auto-join armed"
        end
        if reason == "same_server" then
            pendingAutoJoin = nil
            return true, "friend already in this server"
        end
        if not joinable then
            pendingAutoJoin = {UserId = id, Name = name}
            return false, "join closed - waiting auto-join"
        end

        if teleportTo(placeId, jobId) then
            pendingAutoJoin = nil
            return true, "teleporting to " .. name
        end

        pendingAutoJoin = {UserId = id, Name = name}
        return false, "teleport failed - auto-join armed"
    end

    local function hopLowPopulation(maxPlayersWanted)
        maxPlayersWanted = maxPlayersWanted or 1
        local cursor = ""
        local foundJobId = nil
        local tries = 0
        local maxTries = 10

        while tries < maxTries and not foundJobId do
            tries += 1
            local url = string.format(
                "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true%s",
                game.PlaceId,
                (cursor ~= "" and ("&cursor=" .. cursor) or "")
            )

            local body = httpGet(url)
            if not body then
                return false, "http blocked"
            end

            local okDecode, decoded = pcall(function()
                return HttpService:JSONDecode(body)
            end)
            if not okDecode or type(decoded) ~= "table" then
                return false, "decode failed"
            end

            for _, server in ipairs(decoded.data or {}) do
                if server.id ~= game.JobId and (server.playing or 999) <= maxPlayersWanted then
                    foundJobId = server.id
                    break
                end
            end
            cursor = decoded.nextPageCursor or ""
            if cursor == "" then break end
        end

        if not foundJobId then
            return false, "low server not found"
        end

        local okTp = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, foundJobId, player)
        end)
        if okTp then return true, "teleporting" end

        local okFallback = pcall(function()
            TeleportService:Teleport(game.PlaceId, player)
        end)
        if okFallback then return true, "teleport fallback" end
        return false, "teleport failed"
    end

    local function refreshFriendStatuses()
        for _, rowData in pairs(friendRows) do
            rowData.Dot.BackgroundColor3 = Color3.fromRGB(255, 196, 89)
            rowData.State.Text = "checking"
            task.wait(0.03)
            local online, joinable, _, _, reason = resolveJoinability(rowData.UserId)
            if reason == "same_server" then
                rowData.Dot.BackgroundColor3 = Color3.fromRGB(78, 235, 124)
                rowData.State.Text = "here"
            elseif online and joinable then
                rowData.Dot.BackgroundColor3 = Color3.fromRGB(78, 235, 124)
                rowData.State.Text = "joinable"
            elseif online then
                rowData.Dot.BackgroundColor3 = Color3.fromRGB(255, 98, 98)
                rowData.State.Text = "online locked"
            else
                rowData.Dot.BackgroundColor3 = Color3.fromRGB(255, 98, 98)
                rowData.State.Text = "offline"
            end
        end
    end

    local function createFriendRow(friendData)
        local row = Instance.new("TextButton", friendScroll)
        row.Size = UDim2.new(1, 0, 0, 30)
        row.BackgroundColor3 = Color3.fromRGB(20, 35, 52)
        row.BackgroundTransparency = 0.1
        row.Text = ""
        row.AutoButtonColor = false
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

        local dot = Instance.new("Frame", row)
        dot.Size = UDim2.new(0, 10, 0, 10)
        dot.Position = UDim2.new(0, 8, 0.5, -5)
        dot.BackgroundColor3 = Color3.fromRGB(255, 196, 89)
        dot.BorderSizePixel = 0
        Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

        local name = Instance.new("TextLabel", row)
        name.Size = UDim2.new(0.63, -14, 1, 0)
        name.Position = UDim2.new(0, 24, 0, 0)
        name.BackgroundTransparency = 1
        name.Text = friendData.Username
        name.Font = Enum.Font.GothamSemibold
        name.TextSize = 12
        name.TextColor3 = Color3.fromRGB(223, 241, 255)
        name.TextXAlignment = Enum.TextXAlignment.Left

        local state = Instance.new("TextLabel", row)
        state.Size = UDim2.new(0.37, -8, 1, 0)
        state.Position = UDim2.new(0.63, 0, 0, 0)
        state.BackgroundTransparency = 1
        state.Text = "checking"
        state.Font = Enum.Font.Code
        state.TextSize = 11
        state.TextColor3 = Color3.fromRGB(164, 206, 230)
        state.TextXAlignment = Enum.TextXAlignment.Right

        row.MouseEnter:Connect(function()
            tween(row, 0.14, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad)
        end)
        row.MouseLeave:Connect(function()
            tween(row, 0.18, {BackgroundTransparency = 0.1}, Enum.EasingStyle.Quad)
        end)

        row.MouseButton1Click:Connect(function()
            setStatus("trying " .. friendData.Username .. "...", Color3.fromRGB(196, 241, 255))
            local ok, message = tryJoinUser(friendData.Username, friendData.Id)
            if ok then
                setStatus(message, Color3.fromRGB(107, 233, 164))
            else
                setStatus(message, Color3.fromRGB(255, 154, 154))
            end
        end)

        friendRows[friendData.Id] = {Row = row, Dot = dot, State = state, UserId = friendData.Id, Name = friendData.Username}
    end

    local function rebuildFriendList()
        for _, rowData in pairs(friendRows) do
            if rowData.Row and rowData.Row.Parent then
                rowData.Row:Destroy()
            end
        end
        friendRows = {}

        local ok, pages = pcall(function()
            return Players:GetFriendsAsync(player.UserId)
        end)
        if not ok or not pages then
            setStatus("failed to load friends", Color3.fromRGB(255, 154, 154))
            return
        end

        repeat
            for _, friendData in ipairs(pages:GetCurrentPage()) do
                createFriendRow(friendData)
            end
            if pages.IsFinished then break end
            local nextOk = pcall(function()
                pages:AdvanceToNextPageAsync()
            end)
            if not nextOk then break end
        until false

        refreshFriendStatuses()
    end

    joinFriendBtn.MouseButton1Click:Connect(function()
        setPressedVisual(joinFriendBtn, Color3.fromRGB(45, 126, 89))
        setStatus("checking friend server...", Color3.fromRGB(196, 241, 255))
        local ok, message = tryJoinUser(nameBox.Text, nil)
        if ok then
            setStatus(message, Color3.fromRGB(107, 233, 164))
        else
            setStatus(message, Color3.fromRGB(255, 154, 154))
        end
    end)

    hopBtn.MouseButton1Click:Connect(function()
        setPressedVisual(hopBtn, Color3.fromRGB(72, 92, 168))
        setStatus("searching low-pop server...", Color3.fromRGB(196, 241, 255))
        local ok, message = hopLowPopulation(1)
        if ok then
            setStatus(message, Color3.fromRGB(107, 233, 164))
        else
            setStatus(message, Color3.fromRGB(255, 154, 154))
        end
    end)

    refreshFriendsBtn.MouseButton1Click:Connect(function()
        setPressedVisual(refreshFriendsBtn, Color3.fromRGB(47, 88, 126))
        setStatus("refreshing friends list...", Color3.fromRGB(196, 241, 255))
        rebuildFriendList()
        setStatus("friends refreshed", Color3.fromRGB(107, 233, 164))
    end)

    clearAutoJoinBtn.MouseButton1Click:Connect(function()
        setPressedVisual(clearAutoJoinBtn, Color3.fromRGB(115, 70, 70))
        pendingAutoJoin = nil
        setStatus("auto-join cleared", Color3.fromRGB(107, 233, 164))
    end)

    task.spawn(function()
        while ScreenGui.Parent do
            task.wait(9)
            if pendingAutoJoin then
                local online, joinable, placeId, jobId, reason = resolveJoinability(pendingAutoJoin.UserId)
                if reason == "same_server" then
                    setStatus("friend already here: " .. pendingAutoJoin.Name, Color3.fromRGB(107, 233, 164))
                    pendingAutoJoin = nil
                elseif online and joinable and placeId and jobId then
                    setStatus("auto-join found: " .. pendingAutoJoin.Name, Color3.fromRGB(107, 233, 164))
                    teleportTo(placeId, jobId)
                    pendingAutoJoin = nil
                end
            end
            if Main.Visible and UI.Selected == "MAIN" then
                refreshFriendStatuses()
            end
        end
    end)

    rebuildFriendList()

    -- Система профилей функций: кнопка-папка в левом верхнем углу + выезжающая слева панель.
    local FolderBtn = Instance.new("TextButton", Main)
    FolderBtn.Size = UDim2.new(0, 34, 0, 34)
    FolderBtn.Position = UDim2.new(0, 10, 0, 14)
    FolderBtn.BackgroundColor3 = Color3.fromRGB(26, 48, 72)
    FolderBtn.BackgroundTransparency = 0.12
    FolderBtn.Text = "📁"
    FolderBtn.Font = Enum.Font.GothamBold
    FolderBtn.TextSize = 18
    FolderBtn.TextColor3 = Color3.fromRGB(217, 238, 255)
    FolderBtn.AutoButtonColor = false
    FolderBtn.ZIndex = 36
    Instance.new("UICorner", FolderBtn).CornerRadius = UDim.new(0, 9)

    local CfgPanel = Instance.new("Frame", Main)
    CfgPanel.Size = UDim2.new(0, 240, 0, 240)
    CfgPanel.Position = UDim2.new(0, -244, 0, 116)
    CfgPanel.BackgroundColor3 = Color3.fromRGB(12, 24, 39)
    CfgPanel.BackgroundTransparency = 0.08
    CfgPanel.Visible = true
    CfgPanel.ZIndex = 34
    Instance.new("UICorner", CfgPanel).CornerRadius = UDim.new(0, 12)

    local cfgTitle = Instance.new("TextLabel", CfgPanel)
    cfgTitle.Size = UDim2.new(1, -16, 0, 24)
    cfgTitle.Position = UDim2.new(0, 8, 0, 8)
    cfgTitle.BackgroundTransparency = 1
    cfgTitle.Text = "FUNCTION CFG SLOTS"
    cfgTitle.Font = Enum.Font.GothamBold
    cfgTitle.TextSize = 12
    cfgTitle.TextXAlignment = Enum.TextXAlignment.Left
    cfgTitle.TextColor3 = Color3.fromRGB(184, 222, 240)

    local cfgName = Instance.new("TextBox", CfgPanel)
    cfgName.Size = UDim2.new(1, -16, 0, 28)
    cfgName.Position = UDim2.new(0, 8, 0, 36)
    cfgName.BackgroundColor3 = Color3.fromRGB(18, 34, 52)
    cfgName.BackgroundTransparency = 0.1
    cfgName.PlaceholderText = "Config name"
    cfgName.ClearTextOnFocus = false
    cfgName.Text = ""
    cfgName.TextColor3 = Color3.fromRGB(229, 244, 255)
    cfgName.PlaceholderColor3 = Color3.fromRGB(138, 176, 198)
    cfgName.Font = Enum.Font.Gotham
    cfgName.TextSize = 12
    cfgName.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", cfgName).CornerRadius = UDim.new(0, 8)

    local cfgNamePad = Instance.new("UIPadding", cfgName)
    cfgNamePad.PaddingLeft = UDim.new(0, 8)

    local cfgSaveBtn = Instance.new("TextButton", CfgPanel)
    cfgSaveBtn.Size = UDim2.new(1, -16, 0, 28)
    cfgSaveBtn.Position = UDim2.new(0, 8, 0, 68)
    cfgSaveBtn.BackgroundColor3 = Color3.fromRGB(46, 118, 86)
    cfgSaveBtn.Text = "SAVE CURRENT"
    cfgSaveBtn.Font = Enum.Font.GothamBold
    cfgSaveBtn.TextSize = 12
    cfgSaveBtn.TextColor3 = Color3.fromRGB(231, 255, 240)
    cfgSaveBtn.AutoButtonColor = false
    Instance.new("UICorner", cfgSaveBtn).CornerRadius = UDim.new(0, 8)

    local cfgScroll = Instance.new("ScrollingFrame", CfgPanel)
    cfgScroll.Size = UDim2.new(1, -16, 1, -108)
    cfgScroll.Position = UDim2.new(0, 8, 0, 100)
    cfgScroll.BackgroundColor3 = Color3.fromRGB(9, 18, 30)
    cfgScroll.BackgroundTransparency = 0.1
    cfgScroll.BorderSizePixel = 0
    cfgScroll.ScrollBarThickness = 4
    cfgScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    cfgScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    cfgScroll.ScrollingDirection = Enum.ScrollingDirection.Y
    Instance.new("UICorner", cfgScroll).CornerRadius = UDim.new(0, 8)

    local cfgLayout = Instance.new("UIListLayout", cfgScroll)
    cfgLayout.Padding = UDim.new(0, 6)

    local cfgPad = Instance.new("UIPadding", cfgScroll)
    cfgPad.PaddingTop = UDim.new(0, 8)
    cfgPad.PaddingBottom = UDim.new(0, 8)
    cfgPad.PaddingLeft = UDim.new(0, 8)
    cfgPad.PaddingRight = UDim.new(0, 8)

    cfgLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        cfgScroll.CanvasSize = UDim2.new(0, 0, 0, cfgLayout.AbsoluteContentSize.Y + 16)
    end)

    local cfgPanelOpen = false
    local function toggleCfgPanel()
        cfgPanelOpen = not cfgPanelOpen
        if cfgPanelOpen then
            tween(CfgPanel, 0.22, {Position = UDim2.new(0, 10, 0, 116)}, Enum.EasingStyle.Quad)
        else
            tween(CfgPanel, 0.22, {Position = UDim2.new(0, -244, 0, 116)}, Enum.EasingStyle.Quad)
        end
    end

    FolderBtn.MouseButton1Click:Connect(function()
        setPressedVisual(FolderBtn, Color3.fromRGB(26, 48, 72))
        toggleCfgPanel()
    end)

    local function colorToTable(c)
        return {math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255)}
    end

    local function tableToColor(t)
        if type(t) ~= "table" then return nil end
        return Color3.fromRGB(t[1] or 255, t[2] or 255, t[3] or 255)
    end

    local function readCfgStore()
        local env = (getgenv and getgenv()) or _G
        env.VoidPulseCfgStore = env.VoidPulseCfgStore or {}
        local store = env.VoidPulseCfgStore
        if type(store) ~= "table" then
            return {}
        end
        local ok, encoded = pcall(function()
            return HttpService:JSONEncode(store)
        end)
        if ok then
            local okDecode, decoded = pcall(function()
                return HttpService:JSONDecode(encoded)
            end)
            if okDecode and type(decoded) == "table" then
                return decoded
            end
        end
        return store
    end

    local function writeCfgStore(store)
        local env = (getgenv and getgenv()) or _G
        env.VoidPulseCfgStore = store
    end

    local function snapshotConfig(name)
        return {
            Name = name,
            Theme = {
                Accent = colorToTable(Theme.Accent),
                AccentSoft = colorToTable(Theme.AccentSoft),
                Particle = colorToTable(Theme.Particle),
                Speed = Theme.Speed,
                ReducedMotion = Theme.ReducedMotion,
                TransitionMode = Theme.TransitionMode,
            },
            Runtime = {
                ParticleDensity = Runtime.ParticleDensity,
                ParticleStyle = Runtime.ParticleStyle,
                ParticlesEnabled = Runtime.ParticlesEnabled,
                OpenTrail = Runtime.OpenTrail,
                OpenTrailBurst = Runtime.OpenTrailBurst,
                IntroEnabled = Runtime.IntroEnabled,
                SleepMode = Runtime.SleepMode,
            },
            Layout = {
                MainW = Main.Size.X.Offset,
                MainH = Main.Size.Y.Offset,
                MainX = Main.Position.X.Offset,
                MainY = Main.Position.Y.Offset,
                BtnX = OpenBtn.Position.X.Offset,
                BtnY = OpenBtn.Position.Y.Offset,
            },
            AutoJoinName = pendingAutoJoin and pendingAutoJoin.Name or "",
        }
    end

    local function applyConfig(cfg)
        if not cfg then return end
        if cfg.Theme then
            local a = tableToColor(cfg.Theme.Accent)
            local as = tableToColor(cfg.Theme.AccentSoft)
            local p = tableToColor(cfg.Theme.Particle)
            if a then Theme.Accent = a end
            if as then Theme.AccentSoft = as end
            if p then Theme.Particle = p end
            Theme.Speed = cfg.Theme.Speed or Theme.Speed
            Theme.ReducedMotion = cfg.Theme.ReducedMotion and true or false
            Theme.TransitionMode = cfg.Theme.TransitionMode or Theme.TransitionMode
        end
        if cfg.Runtime then
            Runtime.ParticleDensity = cfg.Runtime.ParticleDensity or Runtime.ParticleDensity
            Runtime.ParticleStyle = cfg.Runtime.ParticleStyle or Runtime.ParticleStyle
            if cfg.Runtime.ParticlesEnabled ~= nil then
                Runtime.ParticlesEnabled = cfg.Runtime.ParticlesEnabled and true or false
            end
            Runtime.OpenTrail = cfg.Runtime.OpenTrail ~= false
            Runtime.OpenTrailBurst = cfg.Runtime.OpenTrailBurst ~= false
            if cfg.Runtime.IntroEnabled ~= nil then
                Runtime.IntroEnabled = cfg.Runtime.IntroEnabled and true or false
            end
            if cfg.Runtime.SleepMode ~= nil then
                setSleepMode(cfg.Runtime.SleepMode and true or false)
            end
        end
        if cfg.Layout then
            Main.Size = UDim2.new(0, cfg.Layout.MainW or Main.Size.X.Offset, 0, cfg.Layout.MainH or Main.Size.Y.Offset)
            Main.Position = UDim2.new(0.5, cfg.Layout.MainX or 0, 0.5, cfg.Layout.MainY or 0)
            OpenBtn.Position = UDim2.new(0, cfg.Layout.BtnX or 16, 0, cfg.Layout.BtnY or 16)
            clampMainToViewport(Main)
            clampButtonToViewport(OpenBtn)
            relayoutTabs()
        end

        rebuildParticles()
        applyTheme(false)

        if cfg.AutoJoinName and cfg.AutoJoinName ~= "" then
            local okId, targetUserId = pcall(function()
                return Players:GetUserIdFromNameAsync(cfg.AutoJoinName)
            end)
            if okId and targetUserId then
                pendingAutoJoin = {UserId = targetUserId, Name = cfg.AutoJoinName}
            end
        end
    end

    local function drawCfgRows()
        for _, child in ipairs(cfgScroll:GetChildren()) do
            if child:IsA("Frame") then
                child:Destroy()
            end
        end

        local store = readCfgStore()
        for index, cfg in ipairs(store) do
            local row = Instance.new("Frame", cfgScroll)
            row.Size = UDim2.new(1, 0, 0, 30)
            row.BackgroundColor3 = Color3.fromRGB(20, 34, 51)
            row.BackgroundTransparency = 0.08
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

            local loadBtn = Instance.new("TextButton", row)
            loadBtn.Size = UDim2.new(0.66, 0, 1, 0)
            loadBtn.BackgroundTransparency = 1
            loadBtn.Text = cfg.Name or ("CFG " .. index)
            loadBtn.TextXAlignment = Enum.TextXAlignment.Left
            loadBtn.Font = Enum.Font.Gotham
            loadBtn.TextSize = 12
            loadBtn.TextColor3 = Color3.fromRGB(220, 239, 255)

            local loadPad = Instance.new("UIPadding", loadBtn)
            loadPad.PaddingLeft = UDim.new(0, 8)

            local delBtn = Instance.new("TextButton", row)
            delBtn.Size = UDim2.new(0.34, -4, 1, -6)
            delBtn.Position = UDim2.new(0.66, 4, 0, 3)
            delBtn.BackgroundColor3 = Color3.fromRGB(126, 64, 64)
            delBtn.Text = "DELETE"
            delBtn.Font = Enum.Font.GothamBold
            delBtn.TextSize = 11
            delBtn.TextColor3 = Color3.fromRGB(255, 232, 232)
            delBtn.AutoButtonColor = false
            Instance.new("UICorner", delBtn).CornerRadius = UDim.new(0, 7)

            loadBtn.MouseButton1Click:Connect(function()
                applyConfig(cfg)
                setStatus("cfg loaded: " .. (cfg.Name or ("CFG " .. index)), Color3.fromRGB(107, 233, 164))
            end)

            delBtn.MouseButton1Click:Connect(function()
                table.remove(store, index)
                writeCfgStore(store)
                drawCfgRows()
                setStatus("cfg deleted", Color3.fromRGB(255, 184, 184))
            end)
        end
    end

    cfgSaveBtn.MouseButton1Click:Connect(function()
        setPressedVisual(cfgSaveBtn, Color3.fromRGB(46, 118, 86))
        local cfgNameValue = cfgName.Text
        if cfgNameValue == "" then
            cfgNameValue = "CFG " .. os.date("%H:%M:%S")
        end
        local store = readCfgStore()
        table.insert(store, snapshotConfig(cfgNameValue))
        writeCfgStore(store)
        drawCfgRows()
        setStatus("cfg saved: " .. cfgNameValue, Color3.fromRGB(107, 233, 164))
    end)

    drawCfgRows()
end

showTab("MAIN")

--// DRAG + RESIZE MAIN
local dragging, dragStart, startPos
Main.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        clampMainToViewport(Main)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local Resize = Instance.new("Frame", Main)
Resize.Size = UDim2.new(0, 18, 0, 18)
Resize.Position = UDim2.new(1, -22, 1, -22)
Resize.BackgroundColor3 = Theme.Accent
Resize.BackgroundTransparency = 0.2
Instance.new("UICorner", Resize).CornerRadius = UDim.new(0, 5)
bindHoverScale(Resize, UDim2.new(0, 18, 0, 18), UDim2.new(0, 22, 0, 22))

local resizing, resizeStart, startSize
Resize.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = true
        resizeStart = input.Position
        startSize = Main.Size
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - resizeStart
        local v = getViewport()
        local newX = math.clamp(startSize.X.Offset + delta.X, 340, math.floor(v.X * 0.95))
        local newY = math.clamp(startSize.Y.Offset + delta.Y, 240, math.floor(v.Y * 0.9))
        Main.Size = UDim2.new(0, newX, 0, newY)
        clampMainToViewport(Main)
        relayoutTabs()
        if panelOpen then CustomPanel.Position = UDim2.new(1, -252, 0, 118)
        else CustomPanel.Position = UDim2.new(1, 0, 0, 118) end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end)

--// DEBUG
RunService.RenderStepped:Connect(function()
    DebugLabel.Text = string.format("W:%d H:%d X:%d Y:%d Tabs:%d", Main.AbsoluteSize.X, Main.AbsoluteSize.Y, Main.Position.X.Offset, Main.Position.Y.Offset, #UI.TabOrder)
end)

Main:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayoutTabs)
if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        clampMainToViewport(Main)
        clampButtonToViewport(OpenBtn)
        relayoutTabs()
    end)
end

--// OPEN/CLOSE
local function openGui()
    if time() < blockOpenClickUntil then return end
    Main.Visible = true
    Main.Size = UDim2.new(0, 12, 0, 12)
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    Main.BackgroundTransparency = 0.16
    Header.TextTransparency = 1
    SubHeader.TextTransparency = 1
    playGlitch(Main)
    playIntroOnce()

    if Runtime.OpenTrailBurst then
        local cx = OpenBtn.Position.X.Offset + OpenBtn.AbsoluteSize.X * 0.5
        local cy = OpenBtn.Position.Y.Offset + OpenBtn.AbsoluteSize.Y * 0.5
        for _ = 1, 14 do
            spawnDotTrail(ScreenGui, cx + math.random(-12, 12), cy + math.random(-12, 12), Theme.AccentSoft, math.random(3, 8))
        end
    end

    local v = getViewport()
    local targetW = math.floor(math.clamp(v.X * 0.52, 430, 820))
    local targetH = math.floor(math.clamp(v.Y * 0.56, 300, 540))
    tween(Main, Theme.ReducedMotion and 0.22 or 0.46, {Size = UDim2.new(0, targetW, 0, targetH), BackgroundTransparency = 0.1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    tween(blur, 0.4, {Size = Runtime.SleepMode and 0 or 18}, Enum.EasingStyle.Sine)
    task.delay(0.12, function()
        tween(Header, 0.28, {TextTransparency = 0})
        tween(SubHeader, 0.34, {TextTransparency = 0})
    end)
    clampMainToViewport(Main)
    relayoutTabs()
    updateActiveLine()
end

local function closeGui()
    playGlitch(Main)
    tween(blur, 0.35, {Size = 0}, Enum.EasingStyle.Sine)
    tween(Header, 0.14, {TextTransparency = 1})
    tween(SubHeader, 0.14, {TextTransparency = 1})
    local t = tween(Main, 0.26, {Size = UDim2.new(0, 24, 0, 24), BackgroundTransparency = 0.38}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    t.Completed:Connect(function()
        Main.Visible = false
        Main.BackgroundTransparency = 0.1
    end)
end

OpenBtn.MouseButton1Click:Connect(openGui)
Close.MouseButton1Click:Connect(closeGui)
applyTheme(false)
clampButtonToViewport(OpenBtn)
