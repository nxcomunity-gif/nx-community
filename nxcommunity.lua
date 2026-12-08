-- NX Community Map Copier
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterGui = game:GetService("StarterGui")
local StarterPack = game:GetService("StarterPack")
local StarterPlayer = game:GetService("StarterPlayer")
local SoundService = game:GetService("SoundService")
local Teams = game:GetService("Teams")
local MarketplaceService = game:GetService("MarketplaceService")

local RealCoreGui = game:GetService("CoreGui")
local UiParent = (type(gethui) == "function" and gethui())
    or (type(getgui) == "function" and getgui())
    or RealCoreGui

local hasMakeFolder = type(makefolder) == "function"
local hasIsFolder = type(isfolder) == "function"
local hasWriteFile = type(writefile) == "function"
local hasAppendFile = type(appendfile) == "function"
local hasDelFile = type(delfile) == "function"

local envTable = (type(getgenv) == "function" and getgenv()) or _G
local decompileFn = (type(decompile) == "function" and decompile)
    or (envTable and type(envTable.decompile) == "function" and envTable.decompile)
    or nil

local COPIER_FOLDER = "NX Community"
local canUseFolder = false
if hasMakeFolder then
    if not hasIsFolder or not isfolder(COPIER_FOLDER) then
        pcall(makefolder, COPIER_FOLDER)
    end
end
if hasWriteFile then
    local testPath = COPIER_FOLDER .. "/.nx_test"
    if pcall(writefile, testPath, "ok") then
        canUseFolder = true
        if hasDelFile then pcall(delfile, testPath) end
    end
end

if UiParent:FindFirstChild("NXMapCopierUI") then UiParent.NXMapCopierUI:Destroy() end
if UiParent:FindFirstChild("NXCustomNotif") then UiParent.NXCustomNotif:Destroy() end

-- Nama map (nama game) + PlaceId untuk nama file default
local PLACE_ID = game.PlaceId
local MAP_NAME = "Map"
do
    local okInfo, info = pcall(function()
        return MarketplaceService:GetProductInfo(PLACE_ID)
    end)
    if okInfo and type(info) == "table" and type(info.Name) == "string" and #info.Name > 0 then
        MAP_NAME = info.Name
    elseif type(game.Name) == "string" and #game.Name > 0 and game.Name ~= "Game" then
        MAP_NAME = game.Name
    end
end

-- Logo: kosongkan untuk pakai logo teks "NX".
-- Kalau sudah upload logo NX Community ke Roblox, isi: "rbxassetid://ID_LOGO"
local LOGO_ASSET = ""

local connections = {}
local isDestroyed = false

local function trackConn(conn)
    table.insert(connections, conn)
    return conn
end

local function cleanupAll()
    if isDestroyed then return end
    isDestroyed = true
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(connections)
end

-- Tema merah hitam
local C = {
    TitleBar = Color3.fromRGB(10, 10, 12),
    Bg       = Color3.fromRGB(16, 16, 19),
    Panel    = Color3.fromRGB(24, 24, 28),
    PanelHi  = Color3.fromRGB(34, 34, 40),
    Border   = Color3.fromRGB(52, 52, 58),
    Red      = Color3.fromRGB(220, 38, 38),
    RedHi    = Color3.fromRGB(239, 68, 68),
    RedDark  = Color3.fromRGB(127, 17, 17),
    Text     = Color3.fromRGB(242, 242, 244),
    SubText  = Color3.fromRGB(150, 150, 160),
    Muted    = Color3.fromRGB(95, 95, 104),
    White    = Color3.fromRGB(255, 255, 255),
    Success  = Color3.fromRGB(34, 197, 94),
    Error    = Color3.fromRGB(239, 68, 68),
}

local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local function corner(inst, px)
    local c = Instance.new("UICorner")
    c.CornerRadius = px == "pill" and UDim.new(1, 0) or UDim.new(0, px or 6)
    c.Parent = inst
    return c
end

local function stroke(inst, color, thick, transp)
    local s = Instance.new("UIStroke")
    s.Color = color or C.Border
    s.Thickness = thick or 1
    s.Transparency = transp or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function newLabel(parent, props)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Font = FONT_MED
    l.TextColor3 = C.Text
    l.TextSize = 11
    l.TextXAlignment = Enum.TextXAlignment.Left
    for k, v in pairs(props or {}) do l[k] = v end
    l.Parent = parent
    return l
end

local function tween(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

-- Logo NX (teks) atau gambar kalau LOGO_ASSET diisi
local function makeLogo(parent, size, textSize)
    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, size, 0, size)
    box.BackgroundColor3 = C.Red
    box.BorderSizePixel = 0
    corner(box, math.floor(size / 4))
    box.Parent = parent
    local g = Instance.new("UIGradient", box)
    g.Color = ColorSequence.new(C.RedHi, C.RedDark)
    g.Rotation = 135

    if LOGO_ASSET ~= "" then
        local img = Instance.new("ImageLabel", box)
        img.Size = UDim2.new(1, 0, 1, 0)
        img.BackgroundTransparency = 1
        img.Image = LOGO_ASSET
        img.ScaleType = Enum.ScaleType.Crop
        corner(img, math.floor(size / 4))
    else
        newLabel(box, {
            Size = UDim2.new(1, 0, 1, 0),
            Text = "NX",
            Font = FONT_BOLD,
            TextSize = textSize or 11,
            TextColor3 = C.White,
            TextXAlignment = Enum.TextXAlignment.Center,
        })
    end
    return box
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NXMapCopierUI"
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = UiParent

local NotifGui = Instance.new("ScreenGui")
NotifGui.Name = "NXCustomNotif"
NotifGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
NotifGui.ResetOnSpawn = false
NotifGui.Parent = UiParent

trackConn(ScreenGui.Destroying:Connect(cleanupAll))

------------------------------------------------------------------
-- Notifikasi
------------------------------------------------------------------
local NotifHolder = Instance.new("Frame", NotifGui)
NotifHolder.Size = UDim2.new(0, 260, 1, -24)
NotifHolder.Position = UDim2.new(1, -272, 0, 14)
NotifHolder.BackgroundTransparency = 1

local NotifLayout = Instance.new("UIListLayout", NotifHolder)
NotifLayout.SortOrder = Enum.SortOrder.LayoutOrder
NotifLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
NotifLayout.Padding = UDim.new(0, 8)

local notifOrder = 0
local function showNotification(title, text, mode, duration)
    if isDestroyed or not NotifHolder.Parent then return end
    duration = duration or 3.2
    notifOrder += 1

    local accent = C.Red
    if mode == "success" then accent = C.Success end

    local Wrapper = Instance.new("Frame")
    Wrapper.Size = UDim2.new(1, 0, 0, 56)
    Wrapper.BackgroundTransparency = 1
    Wrapper.LayoutOrder = notifOrder
    Wrapper.Parent = NotifHolder

    local Canvas = Instance.new("CanvasGroup", Wrapper)
    Canvas.Size = UDim2.new(1, 0, 1, 0)
    Canvas.Position = UDim2.new(0, 60, 0, 0)
    Canvas.BackgroundTransparency = 1
    Canvas.GroupTransparency = 1

    local Card = Instance.new("Frame", Canvas)
    Card.Size = UDim2.new(1, 0, 1, 0)
    Card.BackgroundColor3 = C.Bg
    Card.BorderSizePixel = 0
    corner(Card, 6)
    stroke(Card, C.Border, 1, 0)

    local Bar = Instance.new("Frame", Card)
    Bar.Size = UDim2.new(0, 3, 1, -16)
    Bar.Position = UDim2.new(0, 8, 0, 8)
    Bar.BackgroundColor3 = accent
    Bar.BorderSizePixel = 0
    corner(Bar, "pill")

    newLabel(Card, {
        Size = UDim2.new(1, -28, 0, 16),
        Position = UDim2.new(0, 20, 0, 9),
        Text = title,
        Font = FONT_BOLD,
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    newLabel(Card, {
        Size = UDim2.new(1, -28, 0, 14),
        Position = UDim2.new(0, 20, 0, 27),
        Text = text,
        TextColor3 = C.SubText,
        TextSize = 10,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local Track = Instance.new("Frame", Card)
    Track.Size = UDim2.new(1, -28, 0, 2)
    Track.Position = UDim2.new(0, 20, 1, -8)
    Track.BackgroundColor3 = C.PanelHi
    Track.BorderSizePixel = 0
    local Prog = Instance.new("Frame", Track)
    Prog.Size = UDim2.new(1, 0, 1, 0)
    Prog.BackgroundColor3 = accent
    Prog.BorderSizePixel = 0

    tween(Canvas, 0.35, { Position = UDim2.new(0, 0, 0, 0), GroupTransparency = 0 })
    tween(Prog, duration, { Size = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Linear)

    task.delay(duration, function()
        if not Wrapper.Parent then return end
        local out = tween(Canvas, 0.25, { Position = UDim2.new(0, 60, 0, 0), GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        out.Completed:Wait()
        if Wrapper.Parent then
            local col = tween(Wrapper, 0.16, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quad)
            col.Completed:Wait()
            if Wrapper.Parent then Wrapper:Destroy() end
        end
    end)
end

------------------------------------------------------------------
-- Drag
------------------------------------------------------------------
local function makeDraggable(dragArea, moveObject, onMove)
    local dragging = false
    local dragInput, dragStart, startPos
    local dragged = false

    trackConn(dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragged = false
            dragStart = input.Position
            startPos = moveObject.Position
            local endConn
            endConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if endConn then endConn:Disconnect() end
                end
            end)
        end
    end))

    trackConn(dragArea.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))

    trackConn(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            if delta.Magnitude > 6 then dragged = true end
            local newPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            moveObject.Position = newPos
            if onMove then onMove(newPos) end
        end
    end))

    return function() return dragged end
end

------------------------------------------------------------------
-- Tombol minimize (ikon NX)
------------------------------------------------------------------
local ToggleCanvas = Instance.new("CanvasGroup", ScreenGui)
ToggleCanvas.AnchorPoint = Vector2.new(0.5, 0.5)
ToggleCanvas.Size = UDim2.new(0, 52, 0, 52)
ToggleCanvas.Position = UDim2.new(0, 46, 0.5, 0)
ToggleCanvas.BackgroundTransparency = 1
ToggleCanvas.GroupTransparency = 1
ToggleCanvas.Visible = false

local ToggleScale = Instance.new("UIScale", ToggleCanvas)
ToggleScale.Scale = 0.6

local ToggleBtn = Instance.new("TextButton", ToggleCanvas)
ToggleBtn.AnchorPoint = Vector2.new(0.5, 0.5)
ToggleBtn.Size = UDim2.new(0, 46, 0, 46)
ToggleBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
ToggleBtn.BackgroundColor3 = C.TitleBar
ToggleBtn.Text = ""
ToggleBtn.AutoButtonColor = false
corner(ToggleBtn, 10)
stroke(ToggleBtn, C.Red, 1.5, 0)

local ToggleLogo = makeLogo(ToggleBtn, 32, 14)
ToggleLogo.AnchorPoint = Vector2.new(0.5, 0.5)
ToggleLogo.Position = UDim2.new(0.5, 0, 0.5, 0)

local wasToggleDragged = makeDraggable(ToggleBtn, ToggleCanvas)

------------------------------------------------------------------
-- Window utama
------------------------------------------------------------------
local WIN_W, WIN_H = 400, 296
local savedPos = UDim2.new(0.5, 0, 0.5, 0)

local MainCanvas = Instance.new("CanvasGroup", ScreenGui)
MainCanvas.AnchorPoint = Vector2.new(0.5, 0.5)
MainCanvas.Size = UDim2.new(0, WIN_W + 16, 0, WIN_H + 16)
MainCanvas.Position = savedPos
MainCanvas.BackgroundTransparency = 1
MainCanvas.GroupTransparency = 1
MainCanvas.Visible = false

local MainScale = Instance.new("UIScale", MainCanvas)
MainScale.Scale = 0.92

local Shadow = Instance.new("Frame", MainCanvas)
Shadow.AnchorPoint = Vector2.new(0.5, 0.5)
Shadow.Size = UDim2.new(0, WIN_W + 6, 0, WIN_H + 6)
Shadow.Position = UDim2.new(0.5, 0, 0.5, 4)
Shadow.BackgroundColor3 = Color3.new(0, 0, 0)
Shadow.BackgroundTransparency = 0.55
Shadow.BorderSizePixel = 0
corner(Shadow, 10)

local Window = Instance.new("Frame", MainCanvas)
Window.AnchorPoint = Vector2.new(0.5, 0.5)
Window.Size = UDim2.new(0, WIN_W, 0, WIN_H)
Window.Position = UDim2.new(0.5, 0, 0.5, 0)
Window.BackgroundColor3 = C.Bg
Window.BorderSizePixel = 0
Window.ClipsDescendants = true
corner(Window, 8)
stroke(Window, C.Border, 1, 0)

-- Title bar
local TitleBar = Instance.new("Frame", Window)
TitleBar.Size = UDim2.new(1, 0, 0, 34)
TitleBar.BackgroundColor3 = C.TitleBar
TitleBar.BorderSizePixel = 0

local TitleLine = Instance.new("Frame", TitleBar)
TitleLine.Size = UDim2.new(1, 0, 0, 2)
TitleLine.Position = UDim2.new(0, 0, 1, -2)
TitleLine.BackgroundColor3 = C.Red
TitleLine.BorderSizePixel = 0
local tlGrad = Instance.new("UIGradient", TitleLine)
tlGrad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(0.6, 0.6),
    NumberSequenceKeypoint.new(1, 1),
})

makeDraggable(TitleBar, MainCanvas, function(pos) savedPos = pos end)

local TitleLogo = makeLogo(TitleBar, 22, 10)
TitleLogo.Position = UDim2.new(0, 10, 0.5, -12)

newLabel(TitleBar, {
    Size = UDim2.new(1, -140, 1, -2),
    Position = UDim2.new(0, 40, 0, 0),
    RichText = true,
    Text = '<font color="#EF4444">NX</font> Community  <font color="#5F5F68">|  Map Copier</font>',
    Font = FONT_BOLD,
    TextSize = 13,
})

local function makeWinBtn(xOffset, hoverColor)
    local btn = Instance.new("TextButton", TitleBar)
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Size = UDim2.new(0, 30, 0, 22)
    btn.Position = UDim2.new(1, xOffset, 0.5, -1)
    btn.BackgroundColor3 = hoverColor
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    corner(btn, 5)
    btn.MouseEnter:Connect(function() tween(btn, 0.12, { BackgroundTransparency = 0 }) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.12, { BackgroundTransparency = 1 }) end)
    return btn
end

local CloseBtn = makeWinBtn(-8, C.Red)
for _, angle in ipairs({ 45, -45 }) do
    local bar = Instance.new("Frame", CloseBtn)
    bar.AnchorPoint = Vector2.new(0.5, 0.5)
    bar.Size = UDim2.new(0, 11, 0, 1.5)
    bar.Position = UDim2.new(0.5, 0, 0.5, 0)
    bar.Rotation = angle
    bar.BackgroundColor3 = C.Text
    bar.BorderSizePixel = 0
end

local MinBtn = makeWinBtn(-42, C.PanelHi)
local minBar = Instance.new("Frame", MinBtn)
minBar.AnchorPoint = Vector2.new(0.5, 0.5)
minBar.Size = UDim2.new(0, 10, 0, 1.5)
minBar.Position = UDim2.new(0.5, 0, 0.5, 0)
minBar.BackgroundColor3 = C.Text
minBar.BorderSizePixel = 0

-- Body
local Body = Instance.new("Frame", Window)
Body.Size = UDim2.new(1, -28, 1, -34)
Body.Position = UDim2.new(0, 14, 0, 34)
Body.BackgroundTransparency = 1

-- Info map
local MapCard = Instance.new("Frame", Body)
MapCard.Size = UDim2.new(1, 0, 0, 44)
MapCard.Position = UDim2.new(0, 0, 0, 12)
MapCard.BackgroundColor3 = C.Panel
MapCard.BorderSizePixel = 0
corner(MapCard, 6)
stroke(MapCard, C.Border, 1, 0)

local MapAccent = Instance.new("Frame", MapCard)
MapAccent.Size = UDim2.new(0, 3, 1, -16)
MapAccent.Position = UDim2.new(0, 8, 0, 8)
MapAccent.BackgroundColor3 = C.Red
MapAccent.BorderSizePixel = 0
corner(MapAccent, "pill")

newLabel(MapCard, {
    Size = UDim2.new(0.62, -20, 0, 12),
    Position = UDim2.new(0, 18, 0, 7),
    Text = "MAP",
    Font = FONT_BOLD,
    TextSize = 9,
    TextColor3 = C.Muted,
})
newLabel(MapCard, {
    Size = UDim2.new(0.62, -20, 0, 16),
    Position = UDim2.new(0, 18, 0, 20),
    Text = MAP_NAME,
    Font = FONT_BOLD,
    TextSize = 12,
    TextTruncate = Enum.TextTruncate.AtEnd,
})
newLabel(MapCard, {
    Size = UDim2.new(0.38, -12, 0, 12),
    Position = UDim2.new(0.62, 0, 0, 7),
    Text = "PLACE ID",
    Font = FONT_BOLD,
    TextSize = 9,
    TextColor3 = C.Muted,
    TextXAlignment = Enum.TextXAlignment.Right,
})
newLabel(MapCard, {
    Size = UDim2.new(0.38, -12, 0, 16),
    Position = UDim2.new(0.62, 0, 0, 20),
    Text = tostring(PLACE_ID),
    Font = FONT_BOLD,
    TextSize = 12,
    TextColor3 = C.RedHi,
    TextXAlignment = Enum.TextXAlignment.Right,
})

-- Opsi
newLabel(Body, {
    Size = UDim2.new(1, 0, 0, 14),
    Position = UDim2.new(0, 2, 0, 66),
    Text = "OPSI",
    Font = FONT_BOLD,
    TextSize = 9,
    TextColor3 = C.Muted,
})

local function createToggleCard(title, desc, defaultState, xScale, xOffset)
    local card = Instance.new("TextButton", Body)
    card.Size = UDim2.new(0.5, -5, 0, 50)
    card.Position = UDim2.new(xScale, xOffset, 0, 84)
    card.BackgroundColor3 = C.Panel
    card.Text = ""
    card.AutoButtonColor = false
    corner(card, 6)
    local cardStroke = stroke(card, defaultState and C.RedDark or C.Border, 1, 0)

    newLabel(card, {
        Size = UDim2.new(1, -56, 0, 16),
        Position = UDim2.new(0, 10, 0, 9),
        Text = title,
        Font = FONT_BOLD,
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    newLabel(card, {
        Size = UDim2.new(1, -56, 0, 14),
        Position = UDim2.new(0, 10, 0, 26),
        Text = desc,
        TextColor3 = C.SubText,
        TextSize = 9.5,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local track = Instance.new("Frame", card)
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Size = UDim2.new(0, 32, 0, 17)
    track.Position = UDim2.new(1, -10, 0.5, 0)
    track.BackgroundColor3 = defaultState and C.Red or C.PanelHi
    track.BorderSizePixel = 0
    corner(track, "pill")
    local trackStroke = stroke(track, defaultState and C.RedHi or C.Border, 1, 0.3)

    local thumb = Instance.new("Frame", track)
    thumb.AnchorPoint = Vector2.new(0, 0.5)
    thumb.Size = UDim2.new(0, 13, 0, 13)
    thumb.Position = defaultState and UDim2.new(0, 17, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
    thumb.BackgroundColor3 = defaultState and C.White or C.SubText
    thumb.BorderSizePixel = 0
    corner(thumb, "pill")

    local state = defaultState
    local function refresh()
        tween(track, 0.2, { BackgroundColor3 = state and C.Red or C.PanelHi })
        tween(trackStroke, 0.2, { Color = state and C.RedHi or C.Border })
        tween(cardStroke, 0.2, { Color = state and C.RedDark or C.Border })
        tween(thumb, 0.22, {
            Position = state and UDim2.new(0, 17, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
            BackgroundColor3 = state and C.White or C.SubText,
        }, Enum.EasingStyle.Back)
    end

    card.MouseEnter:Connect(function() tween(card, 0.12, { BackgroundColor3 = C.PanelHi }) end)
    card.MouseLeave:Connect(function() tween(card, 0.12, { BackgroundColor3 = C.Panel }) end)
    card.Activated:Connect(function()
        state = not state
        refresh()
    end)

    return { get = function() return state end }
end

local cbFull = createToggleCard("Save Full Game", "Semua map, UI & script", true, 0, 0)
local cbDecomp = createToggleCard("Decompile Scripts", "LocalScript & Module", false, 0.5, 5)

-- Nama file
local NameBox = Instance.new("Frame", Body)
NameBox.Size = UDim2.new(1, 0, 0, 32)
NameBox.Position = UDim2.new(0, 0, 0, 144)
NameBox.BackgroundColor3 = C.Panel
NameBox.BorderSizePixel = 0
corner(NameBox, 6)
local nameStroke = stroke(NameBox, C.Border, 1, 0)

local NameInput = Instance.new("TextBox", NameBox)
NameInput.Size = UDim2.new(1, -20, 1, 0)
NameInput.Position = UDim2.new(0, 10, 0, 0)
NameInput.BackgroundTransparency = 1
NameInput.Text = ""
NameInput.PlaceholderText = "Nama file (default: " .. MAP_NAME .. "_" .. tostring(PLACE_ID) .. ")"
NameInput.PlaceholderColor3 = C.Muted
NameInput.TextColor3 = C.Text
NameInput.Font = FONT_MED
NameInput.TextSize = 11
NameInput.TextXAlignment = Enum.TextXAlignment.Left
NameInput.TextTruncate = Enum.TextTruncate.AtEnd
NameInput.ClearTextOnFocus = false

NameInput.Focused:Connect(function() tween(nameStroke, 0.15, { Color = C.Red }) end)
NameInput.FocusLost:Connect(function() tween(nameStroke, 0.15, { Color = C.Border }) end)

-- Format + tombol mulai
local FormatBox = Instance.new("Frame", Body)
FormatBox.Size = UDim2.new(0, 150, 0, 34)
FormatBox.Position = UDim2.new(0, 0, 0, 186)
FormatBox.BackgroundColor3 = C.Panel
FormatBox.BorderSizePixel = 0
corner(FormatBox, 6)
stroke(FormatBox, C.Border, 1, 0)

local fmtPad = Instance.new("UIPadding", FormatBox)
fmtPad.PaddingLeft = UDim.new(0, 3)
fmtPad.PaddingRight = UDim.new(0, 3)
fmtPad.PaddingTop = UDim.new(0, 3)
fmtPad.PaddingBottom = UDim.new(0, 3)

local fmtLayout = Instance.new("UIListLayout", FormatBox)
fmtLayout.FillDirection = Enum.FillDirection.Horizontal
fmtLayout.SortOrder = Enum.SortOrder.LayoutOrder
fmtLayout.Padding = UDim.new(0, 3)

local currentFormat = ".rbxlx"
local formatBtns = {}
for i, fmt in ipairs({ ".rbxlx", ".rbxmx" }) do
    local sel = fmt == currentFormat
    local btn = Instance.new("TextButton", FormatBox)
    btn.Size = UDim2.new(0.5, -2, 1, 0)
    btn.LayoutOrder = i
    btn.BackgroundColor3 = C.Red
    btn.BackgroundTransparency = sel and 0 or 1
    btn.Text = fmt
    btn.Font = FONT_BOLD
    btn.TextSize = 11
    btn.TextColor3 = sel and C.White or C.SubText
    btn.AutoButtonColor = false
    corner(btn, 4)
    formatBtns[fmt] = btn

    btn.Activated:Connect(function()
        currentFormat = fmt
        for n, b in pairs(formatBtns) do
            local s = n == currentFormat
            tween(b, 0.18, { BackgroundTransparency = s and 0 or 1, TextColor3 = s and C.White or C.SubText })
        end
    end)
end

local ExecBtn = Instance.new("TextButton", Body)
ExecBtn.Size = UDim2.new(1, -160, 0, 34)
ExecBtn.Position = UDim2.new(0, 160, 0, 186)
ExecBtn.BackgroundColor3 = C.White
ExecBtn.Text = ""
ExecBtn.AutoButtonColor = false
corner(ExecBtn, 6)
local execStroke = stroke(ExecBtn, C.RedHi, 1, 0.5)

local ExecScale = Instance.new("UIScale", ExecBtn)

local ExecGrad = Instance.new("UIGradient", ExecBtn)
ExecGrad.Color = ColorSequence.new(C.Red, C.RedDark)
ExecGrad.Rotation = 90

local ExecLbl = newLabel(ExecBtn, {
    Size = UDim2.new(1, 0, 1, 0),
    Text = "Mulai Copy Map",
    Font = FONT_BOLD,
    TextSize = 12,
    TextColor3 = C.White,
    TextXAlignment = Enum.TextXAlignment.Center,
})

ExecBtn.MouseEnter:Connect(function() tween(execStroke, 0.12, { Transparency = 0 }) end)
ExecBtn.MouseLeave:Connect(function()
    tween(execStroke, 0.12, { Transparency = 0.5 })
    tween(ExecScale, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
end)
ExecBtn.MouseButton1Down:Connect(function() tween(ExecScale, 0.08, { Scale = 0.97 }, Enum.EasingStyle.Quad) end)
ExecBtn.MouseButton1Up:Connect(function() tween(ExecScale, 0.12, { Scale = 1 }, Enum.EasingStyle.Back) end)

-- Status bar (bawah window)
local StatusBar = Instance.new("Frame", Window)
StatusBar.Size = UDim2.new(1, 0, 0, 26)
StatusBar.Position = UDim2.new(0, 0, 1, -26)
StatusBar.BackgroundColor3 = C.TitleBar
StatusBar.BorderSizePixel = 0

local StatusSep = Instance.new("Frame", StatusBar)
StatusSep.Size = UDim2.new(1, 0, 0, 1)
StatusSep.BackgroundColor3 = C.Border
StatusSep.BorderSizePixel = 0

local StatusDot = Instance.new("Frame", StatusBar)
StatusDot.Size = UDim2.new(0, 6, 0, 6)
StatusDot.Position = UDim2.new(0, 12, 0.5, -3)
StatusDot.BackgroundColor3 = C.Success
StatusDot.BorderSizePixel = 0
corner(StatusDot, "pill")

local IDLE_STATUS = "Siap"

local StatusLbl = newLabel(StatusBar, {
    Size = UDim2.new(1, -140, 1, 0),
    Position = UDim2.new(0, 24, 0, 0),
    Text = IDLE_STATUS,
    TextSize = 10,
    TextColor3 = C.SubText,
    TextTruncate = Enum.TextTruncate.AtEnd,
})

newLabel(StatusBar, {
    Size = UDim2.new(0, 120, 1, 0),
    Position = UDim2.new(1, -132, 0, 0),
    Text = (canUseFolder and (COPIER_FOLDER .. "/") or "workspace/"),
    TextSize = 10,
    TextColor3 = C.Muted,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextTruncate = Enum.TextTruncate.AtEnd,
})

------------------------------------------------------------------
-- Animasi buka / minimize / tutup
------------------------------------------------------------------
local isAnimating = false

local function offsetPos(pos, dy)
    return UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + dy)
end

local function openMainUI()
    if isAnimating then return end
    isAnimating = true

    if ToggleCanvas.Visible then
        tween(ToggleScale, 0.18, { Scale = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        local tw = tween(ToggleCanvas, 0.18, { GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        tw.Completed:Wait()
        ToggleCanvas.Visible = false
    end

    MainCanvas.Position = offsetPos(savedPos, 14)
    MainCanvas.GroupTransparency = 1
    MainScale.Scale = 0.92
    MainCanvas.Visible = true

    tween(MainScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
    local tw = tween(MainCanvas, 0.3, { Position = savedPos, GroupTransparency = 0 })
    tw.Completed:Wait()
    isAnimating = false
end

local function minimizeMainUI()
    if isAnimating then return end
    isAnimating = true

    tween(MainScale, 0.22, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local tw = tween(MainCanvas, 0.22, { Position = offsetPos(savedPos, 14), GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
    tw.Completed:Wait()
    MainCanvas.Visible = false

    ToggleCanvas.GroupTransparency = 1
    ToggleScale.Scale = 0.6
    ToggleCanvas.Visible = true
    tween(ToggleScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
    local tw2 = tween(ToggleCanvas, 0.28, { GroupTransparency = 0 })
    tw2.Completed:Wait()
    isAnimating = false
end

MinBtn.Activated:Connect(minimizeMainUI)

ToggleBtn.Activated:Connect(function()
    if wasToggleDragged() then return end
    openMainUI()
end)

CloseBtn.Activated:Connect(function()
    if isAnimating then return end
    isAnimating = true
    tween(MainScale, 0.2, { Scale = 0.88 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local tw = tween(MainCanvas, 0.2, { GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
    tw.Completed:Wait()
    cleanupAll()
    ScreenGui:Destroy()
    NotifGui:Destroy()
end)

task.defer(openMainUI)

local function xmlEscape(str)
    str = tostring(str or "")
    str = str:gsub("[%z\1-\8\11\12\14-\31]", "")
    str = str:gsub("&", "&amp;")
    str = str:gsub("<", "&lt;")
    str = str:gsub(">", "&gt;")
    str = str:gsub('"', "&quot;")
    str = str:gsub("'", "&apos;")
    return str
end

local function cdataEscape(str)
    str = tostring(str or "")
    str = str:gsub("[%z\1-\8\11\12\14-\31]", "")
    return str:gsub("%]%]>","]]]]><![CDATA[>")
end

local function fmtNum(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "3.4028235e+38" end
    if n == -math.huge then return "-3.4028235e+38" end
    return tostring(n)
end

local function fmtInt(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "2147483647" end
    if n == -math.huge then return "-2147483648" end
    return string.format("%.0f", math.floor(n + 0.5))
end

local function safeGet(inst, prop)
    local ok, val = pcall(function() return inst[prop] end)
    if ok then return val end
    return nil
end

local function writeProp(buf, xmlName, propType, val, refMap)
    if val == nil then return end
    if propType == "string" then
        table.insert(buf, '<string name="' .. xmlName .. '">' .. xmlEscape(val) .. '</string>')
    elseif propType == "ProtectedString" then
        table.insert(buf, '<ProtectedString name="' .. xmlName .. '"><![CDATA[' .. cdataEscape(val) .. ']]></ProtectedString>')
    elseif propType == "bool" then
        table.insert(buf, '<bool name="' .. xmlName .. '">' .. (val and "true" or "false") .. '</bool>')
    elseif propType == "int" then
        table.insert(buf, '<int name="' .. xmlName .. '">' .. fmtInt(val) .. '</int>')
    elseif propType == "int64" then
        table.insert(buf, '<int64 name="' .. xmlName .. '">' .. fmtInt(val) .. '</int64>')
    elseif propType == "float" then
        table.insert(buf, '<float name="' .. xmlName .. '">' .. fmtNum(val) .. '</float>')
    elseif propType == "double" then
        table.insert(buf, '<double name="' .. xmlName .. '">' .. fmtNum(val) .. '</double>')
    elseif propType == "token" then
        local num = type(val) == "number" and val or (val and val.Value)
        if num then
            table.insert(buf, '<token name="' .. xmlName .. '">' .. fmtInt(num) .. '</token>')
        end
    elseif propType == "Content" then
        if val == "" then
            table.insert(buf, '<Content name="' .. xmlName .. '"><null></null></Content>')
        else
            table.insert(buf, '<Content name="' .. xmlName .. '"><url>' .. xmlEscape(val) .. '</url></Content>')
        end
    elseif propType == "Ref" then
        local rid = refMap[val]
        table.insert(buf, '<Ref name="' .. xmlName .. '">' .. (rid or "null") .. '</Ref>')
    elseif propType == "BrickColor" then
        table.insert(buf, '<int name="' .. xmlName .. '">' .. fmtInt(val.Number) .. '</int>')
    elseif propType == "Vector2" then
        table.insert(buf, '<Vector2 name="' .. xmlName .. '"><X>' .. fmtNum(val.X) .. '</X><Y>' .. fmtNum(val.Y) .. '</Y></Vector2>')
    elseif propType == "Vector3" then
        table.insert(buf, '<Vector3 name="' .. xmlName .. '"><X>' .. fmtNum(val.X) .. '</X><Y>' .. fmtNum(val.Y) .. '</Y><Z>' .. fmtNum(val.Z) .. '</Z></Vector3>')
    elseif propType == "CoordinateFrame" then
        local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = val:GetComponents()
        table.insert(buf,
            '<CoordinateFrame name="' .. xmlName .. '">'
            .. '<X>' .. fmtNum(x) .. '</X><Y>' .. fmtNum(y) .. '</Y><Z>' .. fmtNum(z) .. '</Z>'
            .. '<R00>' .. fmtNum(r00) .. '</R00><R01>' .. fmtNum(r01) .. '</R01><R02>' .. fmtNum(r02) .. '</R02>'
            .. '<R10>' .. fmtNum(r10) .. '</R10><R11>' .. fmtNum(r11) .. '</R11><R12>' .. fmtNum(r12) .. '</R12>'
            .. '<R20>' .. fmtNum(r20) .. '</R20><R21>' .. fmtNum(r21) .. '</R21><R22>' .. fmtNum(r22) .. '</R22>'
            .. '</CoordinateFrame>'
        )
    elseif propType == "Color3" then
        table.insert(buf, '<Color3 name="' .. xmlName .. '"><R>' .. fmtNum(val.R) .. '</R><G>' .. fmtNum(val.G) .. '</G><B>' .. fmtNum(val.B) .. '</B></Color3>')
    elseif propType == "Color3uint8" then
        local r = math.clamp(math.floor(val.R * 255 + 0.5), 0, 255)
        local g = math.clamp(math.floor(val.G * 255 + 0.5), 0, 255)
        local b = math.clamp(math.floor(val.B * 255 + 0.5), 0, 255)
        local packed = 4278190080 + r * 65536 + g * 256 + b
        table.insert(buf, '<Color3uint8 name="' .. xmlName .. '">' .. string.format("%.0f", packed) .. '</Color3uint8>')
    elseif propType == "UDim" then
        table.insert(buf, '<UDim name="' .. xmlName .. '"><S>' .. fmtNum(val.Scale) .. '</S><O>' .. fmtInt(val.Offset) .. '</O></UDim>')
    elseif propType == "UDim2" then
        table.insert(buf, '<UDim2 name="' .. xmlName .. '"><XS>' .. fmtNum(val.X.Scale) .. '</XS><XO>' .. fmtInt(val.X.Offset) .. '</XO><YS>' .. fmtNum(val.Y.Scale) .. '</YS><YO>' .. fmtInt(val.Y.Offset) .. '</YO></UDim2>')
    elseif propType == "Rect2D" then
        table.insert(buf, '<Rect2D name="' .. xmlName .. '"><min><X>' .. fmtNum(val.Min.X) .. '</X><Y>' .. fmtNum(val.Min.Y) .. '</Y></min><max><X>' .. fmtNum(val.Max.X) .. '</X><Y>' .. fmtNum(val.Max.Y) .. '</Y></max></Rect2D>')
    elseif propType == "NumberRange" then
        table.insert(buf, '<NumberRange name="' .. xmlName .. '">' .. fmtNum(val.Min) .. ' ' .. fmtNum(val.Max) .. ' </NumberRange>')
    elseif propType == "NumberSequence" then
        local parts = {}
        for _, kp in ipairs(val.Keypoints) do
            table.insert(parts, fmtNum(kp.Time) .. ' ' .. fmtNum(kp.Value) .. ' ' .. fmtNum(kp.Envelope))
        end
        table.insert(buf, '<NumberSequence name="' .. xmlName .. '">' .. table.concat(parts, " ") .. ' </NumberSequence>')
    elseif propType == "ColorSequence" then
        local parts = {}
        for _, kp in ipairs(val.Keypoints) do
            table.insert(parts, fmtNum(kp.Time) .. ' ' .. fmtNum(kp.Value.R) .. ' ' .. fmtNum(kp.Value.G) .. ' ' .. fmtNum(kp.Value.B) .. ' 0')
        end
        table.insert(buf, '<ColorSequence name="' .. xmlName .. '">' .. table.concat(parts, " ") .. ' </ColorSequence>')
    elseif propType == "Font" then
        local fam = safeGet(val, "Family") or "rbxasset://fonts/families/SourceSansPro.json"
        local wt = safeGet(val, "Weight")
        local st = safeGet(val, "Style")
        local wtNum = wt and wt.Value or 400
        local stName = st and st.Name or "Normal"
        table.insert(buf, '<Font name="' .. xmlName .. '"><Family><url>' .. xmlEscape(fam) .. '</url></Family><Weight>' .. fmtInt(wtNum) .. '</Weight><Style>' .. xmlEscape(stName) .. '</Style></Font>')
    end
end

local function emitList(buf, inst, specs, refMap)
    for _, spec in ipairs(specs) do
        local val = safeGet(inst, spec[1])
        if val ~= nil then
            writeProp(buf, spec[3] or spec[1], spec[2], val, refMap)
        end
    end
end

local BASEPART_PROPS = {
    { "CFrame", "CoordinateFrame" },
    { "Size", "Vector3", "size" },
    { "Color", "Color3uint8", "Color3uint8" },
    { "Material", "token" },
    { "MaterialVariant", "string" },
    { "Transparency", "float" },
    { "Reflectance", "float" },
    { "Anchored", "bool" },
    { "CanCollide", "bool" },
    { "CanTouch", "bool" },
    { "CanQuery", "bool" },
    { "CastShadow", "bool" },
    { "Locked", "bool" },
    { "Massless", "bool" },
    { "CollisionGroup", "string" },
    { "TopSurface", "token" },
    { "BottomSurface", "token" },
    { "FrontSurface", "token" },
    { "BackSurface", "token" },
    { "LeftSurface", "token" },
    { "RightSurface", "token" },
}

local GUIOBJECT_PROPS = {
    { "Active", "bool" },
    { "AnchorPoint", "Vector2" },
    { "AutomaticSize", "token" },
    { "BackgroundColor3", "Color3" },
    { "BackgroundTransparency", "float" },
    { "BorderColor3", "Color3" },
    { "BorderMode", "token" },
    { "BorderSizePixel", "int" },
    { "ClipsDescendants", "bool" },
    { "Interactable", "bool" },
    { "LayoutOrder", "int" },
    { "Position", "UDim2" },
    { "Rotation", "float" },
    { "Size", "UDim2" },
    { "SizeConstraint", "token" },
    { "Visible", "bool" },
    { "ZIndex", "int" },
}

local TEXT_PROPS = {
    { "FontFace", "Font" },
    { "LineHeight", "float" },
    { "MaxVisibleGraphemes", "int" },
    { "RichText", "bool" },
    { "Text", "string" },
    { "TextColor3", "Color3" },
    { "TextScaled", "bool" },
    { "TextSize", "float" },
    { "TextStrokeColor3", "Color3" },
    { "TextStrokeTransparency", "float" },
    { "TextTransparency", "float" },
    { "TextTruncate", "token" },
    { "TextWrapped", "bool" },
    { "TextXAlignment", "token" },
    { "TextYAlignment", "token" },
}

local IMAGE_PROPS = {
    { "Image", "Content" },
    { "ImageColor3", "Color3" },
    { "ImageRectOffset", "Vector2" },
    { "ImageRectSize", "Vector2" },
    { "ImageTransparency", "float" },
    { "ResampleMode", "token" },
    { "ScaleType", "token" },
    { "SliceCenter", "Rect2D" },
    { "SliceScale", "float" },
    { "TileSize", "UDim2" },
}

local CLASS_PROPS = {
    Part = { { "Shape", "token", "shape" } },
    TrussPart = { { "Style", "token" } },
    SpawnLocation = {
        { "AllowTeamChangeOnTouch", "bool" },
        { "Duration", "int" },
        { "Enabled", "bool" },
        { "Neutral", "bool" },
        { "TeamColor", "BrickColor" },
    },
    Seat = { { "Disabled", "bool" } },
    VehicleSeat = {
        { "Disabled", "bool" },
        { "HeadsUpDisplay", "bool" },
        { "MaxSpeed", "float" },
        { "SteerFloat", "float" },
        { "Torque", "float" },
        { "TurnSpeed", "float" },
    },
    MeshPart = {
        { "MeshId", "Content" },
        { "TextureID", "Content" },
        { "DoubleSided", "bool" },
        { "RenderFidelity", "token" },
        { "CollisionFidelity", "token" },
    },
    SpecialMesh = {
        { "MeshType", "token" },
        { "MeshId", "Content" },
        { "TextureId", "Content" },
        { "Scale", "Vector3" },
        { "Offset", "Vector3" },
        { "VertexColor", "Vector3" },
    },
    FileMesh = {
        { "MeshId", "Content" },
        { "TextureId", "Content" },
        { "Scale", "Vector3" },
        { "Offset", "Vector3" },
        { "VertexColor", "Vector3" },
    },
    BlockMesh = { { "Scale", "Vector3" }, { "Offset", "Vector3" } },
    CylinderMesh = { { "Scale", "Vector3" }, { "Offset", "Vector3" } },
    Decal = {
        { "Color3", "Color3" },
        { "Face", "token" },
        { "Texture", "Content" },
        { "Transparency", "float" },
        { "ZIndex", "int" },
    },
    Texture = {
        { "Color3", "Color3" },
        { "Face", "token" },
        { "OffsetStudsU", "float" },
        { "OffsetStudsV", "float" },
        { "StudsPerTileU", "float" },
        { "StudsPerTileV", "float" },
        { "Texture", "Content" },
        { "Transparency", "float" },
        { "ZIndex", "int" },
    },
    SurfaceAppearance = {
        { "AlphaMode", "token" },
        { "Color", "Color3" },
        { "ColorMap", "Content" },
        { "MetalnessMap", "Content" },
        { "NormalMap", "Content" },
        { "RoughnessMap", "Content" },
    },
    Model = {
        { "LevelOfDetail", "token" },
        { "PrimaryPart", "Ref" },
    },
    Tool = {
        { "CanBeDropped", "bool" },
        { "Enabled", "bool" },
        { "Grip", "CoordinateFrame" },
        { "ManualActivationOnly", "bool" },
        { "RequiresHandle", "bool" },
        { "TextureId", "Content" },
        { "ToolTip", "string" },
    },
    Humanoid = {
        { "DisplayName", "string" },
        { "Health", "float" },
        { "MaxHealth", "float" },
        { "HipHeight", "float" },
        { "JumpHeight", "float" },
        { "JumpPower", "float" },
        { "RigType", "token" },
        { "UseJumpPower", "bool" },
        { "WalkSpeed", "float" },
    },
    Shirt = { { "ShirtTemplate", "Content" }, { "Color3", "Color3" } },
    Pants = { { "PantsTemplate", "Content" }, { "Color3", "Color3" } },
    ShirtGraphic = { { "Graphic", "Content" }, { "Color3", "Color3" } },
    Lighting = {
        { "Ambient", "Color3" },
        { "Brightness", "float" },
        { "ClockTime", "float" },
        { "ColorShift_Bottom", "Color3" },
        { "ColorShift_Top", "Color3" },
        { "EnvironmentDiffuseScale", "float" },
        { "EnvironmentSpecularScale", "float" },
        { "ExposureCompensation", "float" },
        { "FogColor", "Color3" },
        { "FogEnd", "float" },
        { "FogStart", "float" },
        { "GeographicLatitude", "float" },
        { "GlobalShadows", "bool" },
        { "OutdoorAmbient", "Color3" },
        { "ShadowSoftness", "float" },
        { "Technology", "token" },
    },
    Sky = {
        { "CelestialBodiesShown", "bool" },
        { "MoonAngularSize", "float" },
        { "MoonTextureId", "Content" },
        { "SkyboxBk", "Content" },
        { "SkyboxDn", "Content" },
        { "SkyboxFt", "Content" },
        { "SkyboxLf", "Content" },
        { "SkyboxRt", "Content" },
        { "SkyboxUp", "Content" },
        { "StarCount", "int" },
        { "SunAngularSize", "float" },
        { "SunTextureId", "Content" },
    },
    Atmosphere = {
        { "Color", "Color3" },
        { "Decay", "Color3" },
        { "Density", "float" },
        { "Glare", "float" },
        { "Haze", "float" },
        { "Offset", "float" },
    },
    BloomEffect = { { "Enabled", "bool" }, { "Intensity", "float" }, { "Size", "float" }, { "Threshold", "float" } },
    BlurEffect = { { "Enabled", "bool" }, { "Size", "float" } },
    ColorCorrectionEffect = { { "Brightness", "float" }, { "Contrast", "float" }, { "Enabled", "bool" }, { "Saturation", "float" }, { "TintColor", "Color3" } },
    SunRaysEffect = { { "Enabled", "bool" }, { "Intensity", "float" }, { "Spread", "float" } },
    DepthOfFieldEffect = { { "Enabled", "bool" }, { "FarIntensity", "float" }, { "FocusDistance", "float" }, { "InFocusRadius", "float" }, { "NearIntensity", "float" } },
    PointLight = { { "Brightness", "float" }, { "Color", "Color3" }, { "Enabled", "bool" }, { "Range", "float" }, { "Shadows", "bool" } },
    SpotLight = { { "Angle", "float" }, { "Brightness", "float" }, { "Color", "Color3" }, { "Enabled", "bool" }, { "Face", "token" }, { "Range", "float" }, { "Shadows", "bool" } },
    SurfaceLight = { { "Angle", "float" }, { "Brightness", "float" }, { "Color", "Color3" }, { "Enabled", "bool" }, { "Face", "token" }, { "Range", "float" }, { "Shadows", "bool" } },
    Attachment = { { "CFrame", "CoordinateFrame" }, { "Visible", "bool" } },
    WeldConstraint = { { "Enabled", "bool" }, { "Part0", "Ref" }, { "Part1", "Ref" } },
    RigidConstraint = { { "Enabled", "bool" }, { "Attachment0", "Ref" }, { "Attachment1", "Ref" } },
    Weld = { { "C0", "CoordinateFrame" }, { "C1", "CoordinateFrame" }, { "Enabled", "bool" }, { "Part0", "Ref" }, { "Part1", "Ref" } },
    Motor6D = { { "C0", "CoordinateFrame" }, { "C1", "CoordinateFrame" }, { "Enabled", "bool" }, { "Part0", "Ref" }, { "Part1", "Ref" } },
    ParticleEmitter = {
        { "Acceleration", "Vector3" },
        { "Color", "ColorSequence" },
        { "Drag", "float" },
        { "EmissionDirection", "token" },
        { "Enabled", "bool" },
        { "Lifetime", "NumberRange" },
        { "LightEmission", "float" },
        { "LightInfluence", "float" },
        { "LockedToPart", "bool" },
        { "Orientation", "token" },
        { "Rate", "float" },
        { "RotSpeed", "NumberRange" },
        { "Rotation", "NumberRange" },
        { "Size", "NumberSequence" },
        { "Speed", "NumberRange" },
        { "SpreadAngle", "Vector2" },
        { "Texture", "Content" },
        { "TimeScale", "float" },
        { "Transparency", "NumberSequence" },
        { "ZOffset", "float" },
    },
    Beam = {
        { "Attachment0", "Ref" },
        { "Attachment1", "Ref" },
        { "Color", "ColorSequence" },
        { "CurveSize0", "float" },
        { "CurveSize1", "float" },
        { "Enabled", "bool" },
        { "FaceCamera", "bool" },
        { "LightEmission", "float" },
        { "LightInfluence", "float" },
        { "Segments", "int" },
        { "Texture", "Content" },
        { "TextureLength", "float" },
        { "TextureSpeed", "float" },
        { "Transparency", "NumberSequence" },
        { "Width0", "float" },
        { "Width1", "float" },
    },
    Trail = {
        { "Attachment0", "Ref" },
        { "Attachment1", "Ref" },
        { "Color", "ColorSequence" },
        { "Enabled", "bool" },
        { "FaceCamera", "bool" },
        { "Lifetime", "float" },
        { "LightEmission", "float" },
        { "LightInfluence", "float" },
        { "MinLength", "float" },
        { "Texture", "Content" },
        { "TextureLength", "float" },
        { "Transparency", "NumberSequence" },
        { "WidthScale", "NumberSequence" },
    },
    Fire = { { "Color", "Color3" }, { "Enabled", "bool" }, { "Heat", "float" }, { "SecondaryColor", "Color3" }, { "Size", "float" }, { "TimeScale", "float" } },
    Smoke = { { "Color", "Color3" }, { "Enabled", "bool" }, { "Opacity", "float" }, { "RiseVelocity", "float" }, { "Size", "float" }, { "TimeScale", "float" } },
    Sparkles = { { "Enabled", "bool" }, { "SparkleColor", "Color3" }, { "TimeScale", "float" } },
    Highlight = {
        { "Adornee", "Ref" },
        { "DepthMode", "token" },
        { "Enabled", "bool" },
        { "FillColor", "Color3" },
        { "FillTransparency", "float" },
        { "OutlineColor", "Color3" },
        { "OutlineTransparency", "float" },
    },
    Sound = {
        { "Looped", "bool" },
        { "PlaybackSpeed", "float" },
        { "Playing", "bool" },
        { "RollOffMaxDistance", "float" },
        { "RollOffMinDistance", "float" },
        { "RollOffMode", "token" },
        { "SoundId", "Content" },
        { "Volume", "float" },
    },
    ProximityPrompt = {
        { "ActionText", "string" },
        { "AutoLocalize", "bool" },
        { "Enabled", "bool" },
        { "HoldDuration", "float" },
        { "KeyboardKeyCode", "token" },
        { "MaxActivationDistance", "float" },
        { "ObjectText", "string" },
        { "RequiresLineOfSight", "bool" },
        { "Style", "token" },
    },
    ClickDetector = { { "CursorIcon", "Content" }, { "MaxActivationDistance", "float" } },
    ScreenGui = {
        { "ClipToDeviceSafeArea", "bool" },
        { "DisplayOrder", "int" },
        { "Enabled", "bool" },
        { "IgnoreGuiInset", "bool" },
        { "ResetOnSpawn", "bool" },
        { "ScreenInsets", "token" },
        { "ZIndexBehavior", "token" },
    },
    BillboardGui = {
        { "Active", "bool" },
        { "Adornee", "Ref" },
        { "AlwaysOnTop", "bool" },
        { "Brightness", "float" },
        { "ClipsDescendants", "bool" },
        { "Enabled", "bool" },
        { "ExtentsOffset", "Vector3" },
        { "LightInfluence", "float" },
        { "MaxDistance", "float" },
        { "ResetOnSpawn", "bool" },
        { "Size", "UDim2" },
        { "StudsOffset", "Vector3" },
        { "ZIndexBehavior", "token" },
    },
    SurfaceGui = {
        { "Active", "bool" },
        { "Adornee", "Ref" },
        { "AlwaysOnTop", "bool" },
        { "Brightness", "float" },
        { "CanvasSize", "Vector2" },
        { "ClipsDescendants", "bool" },
        { "Enabled", "bool" },
        { "Face", "token" },
        { "LightInfluence", "float" },
        { "MaxDistance", "float" },
        { "PixelsPerStud", "float" },
        { "ResetOnSpawn", "bool" },
        { "SizingMode", "token" },
        { "ZIndexBehavior", "token" },
    },
    CanvasGroup = { { "GroupColor3", "Color3" }, { "GroupTransparency", "float" } },
    ScrollingFrame = {
        { "AutomaticCanvasSize", "token" },
        { "CanvasPosition", "Vector2" },
        { "CanvasSize", "UDim2" },
        { "ElasticBehavior", "token" },
        { "ScrollBarImageColor3", "Color3" },
        { "ScrollBarImageTransparency", "float" },
        { "ScrollBarThickness", "int" },
        { "ScrollingDirection", "token" },
        { "ScrollingEnabled", "bool" },
        { "VerticalScrollBarPosition", "token" },
    },
    TextBox = {
        { "ClearTextOnFocus", "bool" },
        { "MultiLine", "bool" },
        { "PlaceholderColor3", "Color3" },
        { "PlaceholderText", "string" },
        { "TextEditable", "bool" },
    },
    UICorner = { { "CornerRadius", "UDim" } },
    UIStroke = {
        { "ApplyStrokeMode", "token" },
        { "Color", "Color3" },
        { "Enabled", "bool" },
        { "LineJoinMode", "token" },
        { "Thickness", "float" },
        { "Transparency", "float" },
    },
    UIGradient = {
        { "Color", "ColorSequence" },
        { "Enabled", "bool" },
        { "Offset", "Vector2" },
        { "Rotation", "float" },
        { "Transparency", "NumberSequence" },
    },
    UIListLayout = {
        { "FillDirection", "token" },
        { "HorizontalAlignment", "token" },
        { "HorizontalFlex", "token" },
        { "Padding", "UDim" },
        { "SortOrder", "token" },
        { "VerticalAlignment", "token" },
        { "VerticalFlex", "token" },
        { "Wraps", "bool" },
    },
    UIGridLayout = {
        { "CellPadding", "UDim2" },
        { "CellSize", "UDim2" },
        { "FillDirection", "token" },
        { "FillDirectionMaxCells", "int" },
        { "HorizontalAlignment", "token" },
        { "SortOrder", "token" },
        { "StartCorner", "token" },
        { "VerticalAlignment", "token" },
    },
    UIPadding = {
        { "PaddingBottom", "UDim" },
        { "PaddingLeft", "UDim" },
        { "PaddingRight", "UDim" },
        { "PaddingTop", "UDim" },
    },
    UIScale = { { "Scale", "float" } },
    UIAspectRatioConstraint = { { "AspectRatio", "float" }, { "AspectType", "token" }, { "DominantAxis", "token" } },
    UISizeConstraint = { { "MaxSize", "Vector2" }, { "MinSize", "Vector2" } },
    UITextSizeConstraint = { { "MaxTextSize", "int" }, { "MinTextSize", "int" } },
    Team = { { "AutoAssignable", "bool" }, { "TeamColor", "BrickColor" } },
    StringValue = { { "Value", "string" } },
    BoolValue = { { "Value", "bool" } },
    IntValue = { { "Value", "int64" } },
    NumberValue = { { "Value", "double" } },
    Color3Value = { { "Value", "Color3" } },
    Vector3Value = { { "Value", "Vector3" } },
    CFrameValue = { { "Value", "CoordinateFrame" } },
    BrickColorValue = { { "Value", "BrickColor" } },
    ObjectValue = { { "Value", "Ref" } },
    Animation = { { "AnimationId", "Content" } },
}

local function shouldSkipInstance(inst, isWorkspaceRoot)
    if not inst then return true end
    local cls = inst.ClassName
    if cls == "Terrain" or cls == "Camera" or cls == "TouchTransmitter" then
        return true
    end
    if isWorkspaceRoot and Players:GetPlayerFromCharacter(inst) ~= nil then
        return true
    end
    if inst == ScreenGui or inst == NotifGui then
        return true
    end
    return false
end

local function serializeProperties(buf, inst, refMap, wantDecompile)
    writeProp(buf, "Name", "string", safeGet(inst, "Name") or inst.ClassName, refMap)

    if inst:IsA("BasePart") then
        emitList(buf, inst, BASEPART_PROPS, refMap)
    end
    if inst:IsA("GuiObject") then
        emitList(buf, inst, GUIOBJECT_PROPS, refMap)
    end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        emitList(buf, inst, TEXT_PROPS, refMap)
    end
    if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
        emitList(buf, inst, IMAGE_PROPS, refMap)
    end
    if inst:IsA("GuiButton") then
        emitList(buf, inst, { { "AutoButtonColor", "bool" }, { "Modal", "bool" } }, refMap)
    end

    local clsProps = CLASS_PROPS[inst.ClassName]
    if clsProps then
        emitList(buf, inst, clsProps, refMap)
    end

    if inst:IsA("LuaSourceContainer") then
        if inst:IsA("BaseScript") then
            emitList(buf, inst, { { "Disabled", "bool" }, { "RunContext", "token" } }, refMap)
        end
        local src = "-- [NX Community] Source kosong / tidak didecompile"
        if wantDecompile and decompileFn and (inst:IsA("LocalScript") or inst:IsA("ModuleScript")) then
            local okDec, res = pcall(decompileFn, inst)
            if okDec and type(res) == "string" and #res > 0 then
                src = res
            else
                src = "-- [NX Community] Gagal decompile: " .. tostring(res)
            end
        elseif inst:IsA("Script") then
            src = "-- [NX Community] Server Script tidak dapat dibaca dari client"
        end
        writeProp(buf, "Source", "ProtectedString", src, refMap)
    end
end

local function exportWithNXEngine(config, onProgress)
    if not hasWriteFile then
        return false, "Executor tidak mendukung writefile()"
    end

    local refMap = {}
    local refCounter = 0
    local totalCount = 0

    local function registerTree(inst, isWs)
        if shouldSkipInstance(inst, isWs) then return end
        refCounter += 1
        refMap[inst] = "RBX" .. tostring(refCounter)
        totalCount += 1
        if totalCount % 300 == 0 then
            task.wait()
            if onProgress then
                onProgress("Memindai " .. tostring(totalCount) .. " objek...", 0)
            end
        end
        local okCh, children = pcall(function() return inst:GetChildren() end)
        if okCh and children then
            for _, child in ipairs(children) do
                registerTree(child, false)
            end
        end
    end

    local targets = {}
    local function addTarget(service, label, isWs, wrapInParentClass, wrapParentName)
        if not service then return end
        local list = {}
        local okCh, children = pcall(function() return service:GetChildren() end)
        if okCh and children then
            for _, child in ipairs(children) do
                if not shouldSkipInstance(child, isWs) then
                    table.insert(list, child)
                    registerTree(child, false)
                end
            end
        end
        table.insert(targets, {
            service = service,
            className = service.ClassName,
            name = label,
            children = list,
            wrapClass = wrapInParentClass,
            wrapName = wrapParentName,
        })
    end

    if config.saveAll then
        addTarget(workspace, "Workspace", true)
        addTarget(Lighting, "Lighting", false)
        addTarget(ReplicatedStorage, "ReplicatedStorage", false)
        addTarget(ReplicatedFirst, "ReplicatedFirst", false)
        addTarget(StarterGui, "StarterGui", false)
        addTarget(StarterPack, "StarterPack", false)
        local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
        if sps then addTarget(sps, "StarterPlayerScripts", false, "StarterPlayer", "StarterPlayer") end
        local scs = StarterPlayer:FindFirstChild("StarterCharacterScripts")
        if scs then addTarget(scs, "StarterCharacterScripts", false, "StarterPlayer", "StarterPlayer") end
        addTarget(SoundService, "SoundService", false)
        addTarget(Teams, "Teams", false)
    else
        if config.ws then addTarget(workspace, "Workspace", true) end
        if config.lighting then addTarget(Lighting, "Lighting", false) end
        if config.rs then addTarget(ReplicatedStorage, "ReplicatedStorage", false) end
        if config.sg then addTarget(StarterGui, "StarterGui", false) end
        if config.sps then
            local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
            if sps then addTarget(sps, "StarterPlayerScripts", false, "StarterPlayer", "StarterPlayer") end
        end
    end

    if totalCount == 0 then
        return false, "Tidak ada objek yang bisa disimpan"
    end

    local header = '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
        .. '<Meta name="ExplicitAutoJoints">true</Meta>\n'
        .. '<!-- NX Community | Map: ' .. xmlEscape(MAP_NAME):gsub("%-%-", "- -") .. ' | PlaceId: ' .. tostring(PLACE_ID) .. ' -->\n'
        .. '<External>null</External>\n<External>nil</External>\n'
    local buf = {}
    local streaming = hasAppendFile

    if streaming then
        local okInit, initErr = pcall(writefile, config.fullPath, header)
        if not okInit then
            return false, "Gagal membuat file: " .. tostring(initErr)
        end
    else
        table.insert(buf, header)
    end

    local function flush(force)
        if not streaming then return end
        if force or #buf >= 1400 then
            if #buf > 0 then
                appendfile(config.fullPath, table.concat(buf))
                table.clear(buf)
            end
        end
    end

    local processed = 0
    local function writeInstance(inst)
        local rid = refMap[inst]
        if not rid then return end

        table.insert(buf, '<Item class="' .. xmlEscape(inst.ClassName) .. '" referent="' .. rid .. '">\n<Properties>\n')
        serializeProperties(buf, inst, refMap, config.decompile)
        table.insert(buf, '\n</Properties>\n')

        processed += 1
        if processed % 120 == 0 then
            flush(false)
            if onProgress then
                local pct = math.clamp(math.floor((processed / totalCount) * 100), 1, 99)
                onProgress("Menulis " .. tostring(processed) .. "/" .. tostring(totalCount) .. " (" .. tostring(pct) .. "%)", pct)
            end
            task.wait()
        end

        local okCh, children = pcall(function() return inst:GetChildren() end)
        if okCh and children then
            for _, child in ipairs(children) do
                if refMap[child] then
                    writeInstance(child)
                end
            end
        end

        table.insert(buf, '</Item>\n')
    end

    if config.format == ".rbxmx" then
        refCounter += 1
        table.insert(buf, '<Item class="Folder" referent="RBX' .. tostring(refCounter) .. '">\n<Properties>\n<string name="Name">' .. xmlEscape(config.baseName) .. '</string>\n</Properties>\n')
        for _, t in ipairs(targets) do
            refCounter += 1
            table.insert(buf, '<Item class="Folder" referent="RBX' .. tostring(refCounter) .. '">\n<Properties>\n<string name="Name">' .. xmlEscape(t.name) .. '</string>\n</Properties>\n')
            for _, child in ipairs(t.children) do
                writeInstance(child)
            end
            table.insert(buf, '</Item>\n')
            flush(false)
        end
        table.insert(buf, '</Item>\n')
    else
        local starterPlayerItems = {}
        for _, t in ipairs(targets) do
            if t.wrapClass == "StarterPlayer" then
                table.insert(starterPlayerItems, t)
            else
                refCounter += 1
                table.insert(buf, '<Item class="' .. xmlEscape(t.className) .. '" referent="RBX' .. tostring(refCounter) .. '">\n<Properties>\n')
                if t.className == "Lighting" then
                    serializeProperties(buf, t.service, refMap, false)
                else
                    writeProp(buf, "Name", "string", t.name, refMap)
                end
                table.insert(buf, '\n</Properties>\n')
                for _, child in ipairs(t.children) do
                    writeInstance(child)
                end
                table.insert(buf, '</Item>\n')
                flush(false)
            end
        end

        if #starterPlayerItems > 0 then
            refCounter += 1
            table.insert(buf, '<Item class="StarterPlayer" referent="RBX' .. tostring(refCounter) .. '">\n<Properties>\n<string name="Name">StarterPlayer</string>\n</Properties>\n')
            for _, t in ipairs(starterPlayerItems) do
                refCounter += 1
                table.insert(buf, '<Item class="' .. xmlEscape(t.className) .. '" referent="RBX' .. tostring(refCounter) .. '">\n<Properties>\n<string name="Name">' .. xmlEscape(t.name) .. '</string>\n</Properties>\n')
                for _, child in ipairs(t.children) do
                    writeInstance(child)
                end
                table.insert(buf, '</Item>\n')
            end
            table.insert(buf, '</Item>\n')
        end
    end

    table.insert(buf, '</roblox>\n')

    if streaming then
        local okEnd, endErr = pcall(flush, true)
        if not okEnd then
            return false, "Gagal menulis akhir file: " .. tostring(endErr)
        end
    else
        local okWrite, writeErr = pcall(writefile, config.fullPath, table.concat(buf))
        if not okWrite then
            return false, "Gagal writefile: " .. tostring(writeErr)
        end
    end

    return true, totalCount
end


local function cleanName(raw)
    return (tostring(raw or ""):gsub("[%c%p]", "_"):gsub("%s+", "_"):gsub("_+", "_"):gsub("^_", ""):gsub("_$", ""))
end

-- Nama file default: NamaMap_PlaceId  (contoh: Mount_Atin_1234567890)
local function sanitizeFileName(raw)
    local cleaned = cleanName(raw)
    if #cleaned == 0 then
        local mapPart = cleanName(MAP_NAME):sub(1, 60)
        if #mapPart == 0 then mapPart = "Map" end
        return mapPart .. "_" .. tostring(PLACE_ID)
    end
    return cleaned
end

local isCopying = false

local function setStatus(msg, color)
    if StatusLbl and StatusLbl.Parent then
        StatusLbl.Text = msg
        StatusLbl.TextColor3 = (color == C.Error or color == C.Success) and color or C.SubText
    end
    if StatusDot and StatusDot.Parent then
        StatusDot.BackgroundColor3 = color or C.Success
    end
end

local function setExecBusy(busy, label)
    isCopying = busy
    if ExecLbl and ExecLbl.Parent then
        ExecLbl.Text = label or (busy and "Memproses..." or "Mulai Copy Map")
    end
    if ExecBtn and ExecBtn.Parent then
        ExecGrad.Enabled = not busy
        ExecBtn.BackgroundColor3 = busy and C.PanelHi or C.White
    end
end

ExecBtn.Activated:Connect(function()
    if isCopying then return end

    local saveFull = cbFull.get()
    local baseName = sanitizeFileName(NameInput.Text)
    local fullPath = canUseFolder and (COPIER_FOLDER .. "/" .. baseName .. currentFormat) or (baseName .. currentFormat)

    setExecBusy(true, "Memindai...")
    setStatus("Memindai " .. MAP_NAME .. "...", C.Red)
    showNotification("NX Community", "Mulai mengekspor " .. baseName .. currentFormat, "loading", 2.5)

    task.spawn(function()
        local t0 = os.clock()
        -- Save Full Game ON  = semua service
        -- Save Full Game OFF = map saja (Workspace + Lighting)
        local ok, result, errDetail = pcall(exportWithNXEngine, {
            saveAll = saveFull,
            ws = true,
            lighting = true,
            rs = false,
            sg = false,
            sps = false,
            decompile = cbDecomp.get(),
            format = currentFormat,
            baseName = baseName,
            fullPath = fullPath,
        }, function(msg, pct)
            setStatus(msg, C.Red)
            if pct > 0 then
                setExecBusy(true, "Menyimpan " .. tostring(pct) .. "%")
            end
        end)

        local success, info = ok, result
        if ok and result == false then
            success = false
            info = errDetail
        elseif ok and result == true then
            info = errDetail
        end

        if success and type(info) == "number" then
            local elapsed = string.format("%.1f", os.clock() - t0)
            setStatus("Selesai: " .. tostring(info) .. " objek (" .. elapsed .. " detik)", C.Success)
            showNotification("Berhasil Disimpan!", fullPath .. " (" .. tostring(info) .. " objek)", "success", 4.5)
        else
            local errMsg = tostring(info):gsub("\n", " "):sub(1, 72)
            setStatus("Gagal: " .. errMsg, C.Error)
            warn("[NX Community Error]:", info)
            showNotification("Export Gagal", errMsg, "error", 4.5)
        end

        setExecBusy(false)
        task.delay(6, function()
            if not isCopying and not isDestroyed then
                setStatus(IDLE_STATUS, C.Success)
            end
        end)
    end)
end)
