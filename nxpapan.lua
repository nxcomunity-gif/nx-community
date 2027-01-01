-- https://discord.gg/PEHZVFQSx
-- NX COMMUNITY | PAPAN TEKS (versi simpel)
-- Ketik teks, tekan SET TEKS. Selesai.
-- Perekam jalan otomatis di belakang: kalau kamu pernah pilih 1 teks preset
-- di game, script langsung tahu cara kirimnya dan mengganti teksnya.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local BG = Color3.fromRGB(8, 8, 8)
local SIDE = Color3.fromRGB(13, 13, 13)
local CARD = Color3.fromRGB(16, 14, 15)
local PANEL = Color3.fromRGB(30, 26, 28)
local ACCENT = Color3.fromRGB(220, 40, 60)
local ACCENT2 = Color3.fromRGB(255, 70, 90)
local TEXT = Color3.fromRGB(245, 245, 245)
local DIM = Color3.fromRGB(150, 140, 142)
local INK = Color3.fromRGB(255, 255, 255)
local GOOD = Color3.fromRGB(90, 210, 120)
local BAD = Color3.fromRGB(235, 70, 80)

local parentGui = game:GetService("CoreGui")
if gethui then local ok, h = pcall(gethui) if ok and typeof(h) == "Instance" then parentGui = h end end
pcall(function() local o = parentGui:FindFirstChild("NXPapan") if o then o:Destroy() end end)

local function new(cls, props)
    local o = Instance.new(cls)
    for k, v in pairs(props) do if k ~= "Parent" then o[k] = v end end
    o.Parent = props.Parent
    return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = p }) end
local function stroke(p, t) return new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = t or 0.8, Parent = p }) end
local function clean(s) return (tostring(s or ""):gsub("[%z\1-\8\11\12\14-\31\127]", "")) end

----------------------------------------------------------------------
-- UI
----------------------------------------------------------------------
local W, H = 320, 250
local gui = new("ScreenGui", { Name = "NXPapan", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parentGui })
local main = new("Frame", {
    Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
    BackgroundColor3 = BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = gui,
})
corner(main, 14)
new("UIStroke", { Color = ACCENT, Thickness = 1.2, Transparency = 0.5, Parent = main })
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(16, 9, 11), Color3.fromRGB(6, 4, 5)), Rotation = 40, Parent = main })
pcall(function()
    local vp = Workspace.CurrentCamera.ViewportSize
    local sc = math.min((vp.X - 20) / W, (vp.Y - 20) / H, 1)
    if sc < 1 then new("UIScale", { Scale = math.max(sc, 0.5), Parent = main }) end
end)

local bar = new("Frame", { Size = UDim2.new(1, -12, 0, 38), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = SIDE, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = main })
corner(bar, 10)
local logo = new("Frame", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = bar })
corner(logo, 7)
new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "NX", Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = INK, Parent = logo })
new("TextLabel", { Size = UDim2.new(1, -120, 0, 16), Position = UDim2.fromOffset(42, 5), BackgroundTransparency = 1, Text = "PAPAN TEKS", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = bar })
new("TextLabel", { Size = UDim2.new(1, -120, 0, 12), Position = UDim2.fromOffset(42, 21), BackgroundTransparency = 1, Text = "ketik teks, tekan SET", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = bar })
local minBtn = new("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -60, 0, 6), BackgroundColor3 = PANEL, BorderSizePixel = 0, Text = "-", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT, Parent = bar })
corner(minBtn, 6)
local closeBtn = new("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -31, 0, 6), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Text = "X", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = INK, Parent = bar })
corner(closeBtn, 6)
do
    local drag, sp, si
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, sp, si = true, main.Position, i.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - si
            main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end)
end

local body = new("Frame", { Size = UDim2.new(1, -12, 1, -52), Position = UDim2.fromOffset(6, 50), BackgroundTransparency = 1, Parent = main })

local box = new("TextBox", {
    Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = PANEL,
    BorderSizePixel = 0, Text = "", PlaceholderText = "Tulis teks papan di sini...", PlaceholderColor3 = DIM,
    ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = body,
})
corner(box, 9)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), Parent = box })
stroke(box, 0.7)

local setBtn = new("TextButton", {
    Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 54), BackgroundColor3 = ACCENT,
    BorderSizePixel = 0, Text = "SET TEKS", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = INK,
    AutoButtonColor = true, Parent = body,
})
corner(setBtn, 10)

local status = new("TextLabel", {
    Size = UDim2.new(1, 0, 1, -108), Position = UDim2.fromOffset(0, 108), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Text = "Ketik teks di atas lalu tekan SET TEKS.\nKalau papan belum berubah: di game pilih 1 teks preset sekali, lalu tekan SET TEKS lagi.",
    Parent = body,
})
local function setStatus(t, col) status.Text = t status.TextColor3 = col or DIM end

----------------------------------------------------------------------
-- Perekam otomatis (spy) - diam di belakang
----------------------------------------------------------------------
local SIGNKEY = { "sign", "papan", "teks", "text", "board", "status", "title", "label", "nametag", "quote", "bio" }
local function looksSign(name)
    name = name:lower()
    for _, k in ipairs(SIGNKEY) do if name:find(k, 1, true) then return true end end
    return false
end

local captured = nil
local capturedScore = -1
local function argsHaveString(args)
    for _, v in pairs(args) do if type(v) == "string" and #v > 0 then return true end end
    return false
end
local function nameScore(n)
    n = n:lower()
    if n:find("changesign") or n:find("settext") or n:find("setsign") or n:find("changetext") then return 3 end
    if n:find("sign") or n:find("text") or n:find("teks") or n:find("papan") or n:find("board") then return 2 end
    return 1
end
local function getNamecall()
    local f = getnamecallmethod or get_namecall_method
    if type(f) == "function" then return f() end
    return nil
end
pcall(function()
    if type(hookmetamethod) ~= "function" then return end
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local args = { ... }
        pcall(function()
            local m = getNamecall()
            if m == "FireServer" or m == "InvokeServer" then
                local cls = self.ClassName
                if (cls == "RemoteEvent" or cls == "RemoteFunction" or cls == "UnreliableRemoteEvent")
                    and looksSign(self.Name) and argsHaveString(args) then
                    -- hanya rekam yang membawa teks; pilih nama yang paling "set text"
                    local sc = nameScore(self.Name)
                    if sc >= capturedScore then
                        capturedScore = sc
                        captured = { remote = self, method = m, args = args }
                    end
                end
            end
        end)
        return old(self, ...)
    end)
end)

----------------------------------------------------------------------
-- Cari remote sign milik pemain (cadangan kalau belum ada rekaman)
----------------------------------------------------------------------
local function findSignRemotes()
    local out = {}
    local roots = {}
    local char = LocalPlayer.Character
    if char then roots[#roots + 1] = char end
    local mine = Workspace:FindFirstChild(LocalPlayer.Name)
    if mine then roots[#roots + 1] = mine end
    roots[#roots + 1] = ReplicatedStorage
    for _, r in ipairs(roots) do
        local okD, descs = pcall(function() return r:GetDescendants() end)
        if okD then
            for _, d in ipairs(descs) do
                if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent")) and looksSign(d.Name) then
                    out[#out + 1] = d
                end
            end
        end
    end
    return out
end

local function applyUpdate()
    -- panggil remote "update/refresh/apply" sign tanpa teks, biar perubahan diterapkan
    local char = LocalPlayer.Character
    local roots = {}
    if char then roots[#roots + 1] = char end
    local mine = Workspace:FindFirstChild(LocalPlayer.Name)
    if mine then roots[#roots + 1] = mine end
    roots[#roots + 1] = ReplicatedStorage
    for _, r in ipairs(roots) do
        local okD, descs = pcall(function() return r:GetDescendants() end)
        if okD then
            for _, d in ipairs(descs) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
                    local n = d.Name:lower()
                    if n:find("update") or n:find("refresh") or n:find("apply") then
                        if looksSign(d.Name) or n:find("sign") then
                            pcall(function()
                                if d:IsA("RemoteFunction") then d:InvokeServer() else d:FireServer() end
                            end)
                        end
                    end
                end
            end
        end
    end
end

local function descArgs(a)
    local parts = {}
    local i = 1
    while i <= 10 do
        local v = a[i]
        if v == nil and i > #a then break end
        local t = typeof(v)
        local sv = t
        if t == "string" then sv = '"' .. clean(v):sub(1, 18) .. '"'
        elseif t == "number" or t == "boolean" or t == "nil" then sv = tostring(v)
        elseif t == "Instance" then sv = v.ClassName .. "(" .. clean(v.Name) .. ")" end
        parts[#parts + 1] = "[" .. i .. "]" .. sv
        i = i + 1
    end
    return table.concat(parts, "  ")
end

-- replace = "longest" (default), "first", "all"
local function replay(text, mode)
    local args = {}
    for i, v in pairs(captured.args) do args[i] = v end
    if mode == "all" then
        for i, v in pairs(args) do if type(v) == "string" then args[i] = text end end
    elseif mode == "first" then
        local done = false
        for i = 1, 10 do if type(args[i]) == "string" and not done then args[i] = text done = true end end
        if not done then args[#args + 1] = text end
    else
        local bestLen, bestIdx = -1, nil
        for i, v in pairs(args) do if type(v) == "string" and #v > bestLen then bestLen = #v bestIdx = i end end
        if bestIdx then args[bestIdx] = text else args[#args + 1] = text end
    end
    return pcall(function()
        if captured.method == "InvokeServer" then
            captured.remote:InvokeServer(table.unpack(args))
        else
            captured.remote:FireServer(table.unpack(args))
        end
    end)
end

local function fireDirect(text)
    local list = findSignRemotes()
    if #list == 0 then return false, 0 end
    -- prioritas nama yang paling mirip "set text"
    table.sort(list, function(a, b)
        local function score(n)
            n = n:lower()
            if n:find("changesign") or n:find("settext") or n:find("setsign") then return 3 end
            if n:find("sign") or n:find("text") or n:find("teks") or n:find("papan") then return 2 end
            return 1
        end
        return score(a.Name) > score(b.Name)
    end)
    for _, r in ipairs(list) do
        pcall(function()
            if r:IsA("RemoteFunction") then r:InvokeServer(text) else r:FireServer(text) end
        end)
    end
    return true, #list
end

setBtn.MouseButton1Click:Connect(function()
    local text = box.Text
    if text == "" then setStatus("Ketik teksnya dulu.", BAD) return end
    setBtn.Text = "MENGIRIM..."
    task.spawn(function()
        if captured and captured.remote and captured.remote.Parent then
            -- coba 3 cara taruh teks (biar salah satu kena posisi yang benar)
            replay(text, "longest")
            replay(text, "first")
            replay(text, "all")
            pcall(applyUpdate)
            setBtn.Text = "SET TEKS"
            local diag = clean(captured.remote.Name) .. "  " .. descArgs(captured.args)
            if setclipboard then pcall(setclipboard, diag) end
            setStatus("Terkirim (" .. clean(captured.remote.Name) .. "). Argumen: " .. descArgs(captured.args)
                .. "\nKalau papan tetap sama, kemungkinan server hanya izinkan teks preset. (diagnosa tersalin)", ACCENT2)
            return
        end
        local ok, n = fireDirect(text)
        pcall(applyUpdate)
        setBtn.Text = "SET TEKS"
        if ok then
            setStatus(("Dikirim ke %d remote papan. Belum berubah? Di game pilih 1 teks preset sekali, lalu SET TEKS lagi (biar terekam pas)."):format(n), ACCENT2)
        else
            setStatus("Belum nemu remote papan. Di game pilih 1 teks preset sekali, lalu SET TEKS lagi.", BAD)
        end
    end)
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(W, 50) or UDim2.fromOffset(W, H)
end)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)
