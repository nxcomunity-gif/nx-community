-- https://discord.gg/PEHZVFQSx
-- NX COMMUNITY | PAPAN TEKS (ganti teks papan jadi custom)
-- Cara kerja: teks papan di-set lewat RemoteEvent/RemoteFunction milik game.
-- Alat ini mencari remote yang cocok, kamu pilih yang benar, ketik teks, lalu SET.
-- "no visual" = yang dikirim lewat remote beneran terlihat pemain lain.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

----------------------------------------------------------------------
-- Warna (gaya UI Copy Map: hitam + merah)
----------------------------------------------------------------------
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
local W, H = 340, 428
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

-- Title bar
local bar = new("Frame", { Size = UDim2.new(1, -12, 0, 38), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = SIDE, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = main })
corner(bar, 10)
local logo = new("Frame", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = bar })
corner(logo, 7)
new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "NX", Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = INK, Parent = logo })
new("TextLabel", { Size = UDim2.new(1, -120, 0, 16), Position = UDim2.fromOffset(42, 5), BackgroundTransparency = 1, Text = "PAPAN TEKS", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = bar })
new("TextLabel", { Size = UDim2.new(1, -120, 0, 12), Position = UDim2.fromOffset(42, 21), BackgroundTransparency = 1, Text = "ganti teks papan custom", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = bar })
local minBtn = new("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -60, 0, 6), BackgroundColor3 = PANEL, BorderSizePixel = 0, Text = "–", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT, Parent = bar })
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

local function card(y, h, label)
    local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, y), BackgroundColor3 = CARD, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = body })
    corner(f, 10)
    stroke(f, 0.85)
    new("TextLabel", { Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(10, 7), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
    return f
end

-- Card teks
local c1 = card(0, 64, "TEKS CUSTOM")
local box = new("TextBox", {
    Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 26), BackgroundColor3 = PANEL,
    BorderSizePixel = 0, Text = "", PlaceholderText = "Tulis teks papan di sini...", PlaceholderColor3 = DIM,
    ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = c1,
})
corner(box, 7)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = box })
stroke(box, 0.75)

-- Card rekam (cara paling ampuh)
local cR = card(72, 78, "CARA AMPUH: REKAM")
new("TextLabel", {
    Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 22), BackgroundTransparency = 1,
    Text = "1) Tekan REKAM  2) Di game, pilih 1 teks papan (preset) biasa  3) Balik sini, ketik teks, SET TEKS",
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = cR,
})
local rekamBtn = new("TextButton", {
    Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 50), BackgroundColor3 = ACCENT,
    BorderSizePixel = 0, Text = "REKAM", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = INK,
    AutoButtonColor = true, Parent = cR,
})
corner(rekamBtn, 6)

-- Card remote (manual, cadangan)
local c2 = card(158, 110, "MANUAL (CADANGAN)")
local scanBtn = new("TextButton", {
    Size = UDim2.fromOffset(84, 20), Position = UDim2.new(1, -92, 0, 4), BackgroundColor3 = PANEL,
    BorderSizePixel = 0, Text = "CARI REMOTE", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = TEXT,
    AutoButtonColor = true, Parent = c2,
})
corner(scanBtn, 6)
stroke(scanBtn, 0.7)
local listFrame = new("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -34), Position = UDim2.fromOffset(8, 28), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = DIM, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = c2,
})
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = listFrame })

-- Status
local status = new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 274), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Text = "Disarankan pakai REKAM (paling ampuh). CARI REMOTE cuma cadangan.",
    Parent = body,
})

local setBtn = new("TextButton", {
    Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34), BackgroundColor3 = ACCENT,
    BorderSizePixel = 0, Text = "SET TEKS", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = INK,
    AutoButtonColor = true, Parent = body,
})
corner(setBtn, 10)

local function setStatus(t, col)
    status.Text = t
    status.TextColor3 = col or DIM
end

----------------------------------------------------------------------
-- Cari remote kandidat
----------------------------------------------------------------------
local KEYS = { "papan", "board", "sign", "teks", "text", "status", "title", "label", "nametag", "tag", "display", "bio", "quote" }
local rows = {}
local selected = nil

local function matchName(n)
    n = n:lower()
    for _, k in ipairs(KEYS) do if n:find(k, 1, true) then return true end end
    return false
end

local function clearRows()
    for _, r in ipairs(rows) do r:Destroy() end
    rows = {}
    selected = nil
end

local function selectRow(i, found)
    selected = found[i]
    for j, r in ipairs(rows) do
        local on = j == i
        r.BackgroundColor3 = on and ACCENT or PANEL
        r.TextColor3 = on and INK or TEXT
    end
end

local function scan()
    clearRows()
    local found = {}
    local seen = {}
    local services = { ReplicatedStorage, game:GetService("ReplicatedFirst"), Workspace }
    for _, svc in ipairs(services) do
        local okD, descs = pcall(function() return svc:GetDescendants() end)
        if okD then
            for _, d in ipairs(descs) do
                if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent")) and not seen[d] then
                    if matchName(d.Name) then
                        seen[d] = true
                        found[#found + 1] = d
                    end
                end
            end
        end
    end
    -- kalau tidak ada yang cocok nama, tampilkan semua remote (biar bisa coba)
    local mode = "cocok nama"
    if #found == 0 then
        mode = "semua remote"
        for _, svc in ipairs(services) do
            local okD, descs = pcall(function() return svc:GetDescendants() end)
            if okD then
                for _, d in ipairs(descs) do
                    if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent")) and not seen[d] then
                        seen[d] = true
                        found[#found + 1] = d
                    end
                end
            end
        end
    end
    for i, d in ipairs(found) do
        local okF, full = pcall(function() return d:GetFullName() end)
        local btn = new("TextButton", {
            Size = UDim2.new(1, -2, 0, 30), BackgroundColor3 = PANEL, BorderSizePixel = 0, Text = "",
            AutoButtonColor = false, LayoutOrder = i, Parent = listFrame,
        })
        corner(btn, 6)
        new("TextLabel", { Size = UDim2.new(1, -10, 0, 15), Position = UDim2.fromOffset(8, 2), BackgroundTransparency = 1, Text = clean(d.Name) .. "  (" .. d.ClassName:gsub("Remote", "") .. ")", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
        new("TextLabel", { Size = UDim2.new(1, -10, 0, 11), Position = UDim2.fromOffset(8, 17), BackgroundTransparency = 1, Text = clean(okF and full or ""), Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
        btn.MouseButton1Click:Connect(function() selectRow(i, found) end)
        rows[i] = btn
    end
    if #found == 0 then
        setStatus("Tidak ada remote ditemukan. Game ini mungkin set teks tanpa remote (lokal saja).", BAD)
    else
        setStatus(("Ketemu %d remote (%s). Pilih satu, ketik teks, SET. Salah? coba yang lain."):format(#found, mode), GOOD)
    end
end

scanBtn.MouseButton1Click:Connect(scan)

----------------------------------------------------------------------
-- Kirim teks ke remote terpilih (coba beberapa bentuk argumen)
----------------------------------------------------------------------
local function fireRemote(remote, text)
    local attempts = {
        { text },
        { "SetText", text }, { "SetBoard", text }, { "Update", text },
        { text, LocalPlayer }, { LocalPlayer, text },
    }
    local isFunc = remote:IsA("RemoteFunction")
    for _, args in ipairs(attempts) do
        local ok = pcall(function()
            if isFunc then
                remote:InvokeServer(table.unpack(args))
            else
                remote:FireServer(table.unpack(args))
            end
        end)
        if ok then return true end
    end
    return false
end

setBtn.MouseButton1Click:Connect(function()
    local text = box.Text
    if text == "" then setStatus("Ketik teksnya dulu.", BAD) return end
    setBtn.Text = "MENGIRIM..."
    task.spawn(function()
        if captured and captured.remote and captured.remote.Parent then
            local ok = replayCaptured(text)
            setBtn.Text = "SET TEKS"
            if ok then
                setStatus("Terkirim (mode rekam). Cek papan kamu. Kalau belum berubah, REKAM lagi dan pilih preset yang benar-benar mengubah teks.", GOOD)
            else
                setStatus("Gagal kirim. Coba REKAM ulang.", BAD)
            end
            return
        end
        if not selected or not selected.Parent then
            setBtn.Text = "SET TEKS"
            setStatus("Belum ada yang direkam. Tekan REKAM dulu (disarankan), atau pilih remote manual di bawah.", BAD)
            return
        end
        local ok = fireRemote(selected, text)
        setBtn.Text = "SET TEKS"
        if ok then
            setStatus(("Terkirim ke '%s' (manual). Belum berubah? pilih remote lain, atau pakai REKAM."):format(clean(selected.Name)), GOOD)
        else
            setStatus("Gagal kirim ke remote ini. Coba remote lain atau REKAM.", BAD)
        end
    end)
end)


----------------------------------------------------------------------
-- REKAM (spy) argumen remote, lalu kirim ulang dengan teks custom
----------------------------------------------------------------------
local captured = nil
local spying = false
local hookInstalled = false

local function getNamecall()
    local f = getnamecallmethod or get_namecall_method
    if type(f) == "function" then return f() end
    return nil
end

local function installHook()
    if hookInstalled then return true end
    if type(hookmetamethod) ~= "function" then return false end
    local ok = pcall(function()
        local old
        old = hookmetamethod(game, "__namecall", function(self, ...)
            if spying then
                local method = getNamecall()
                if method == "FireServer" or method == "InvokeServer" then
                    local cls = self.ClassName
                    if cls == "RemoteEvent" or cls == "RemoteFunction" or cls == "UnreliableRemoteEvent" then
                        captured = { remote = self, method = method, args = { ... } }
                        spying = false
                        task.spawn(function()
                            local okF, full = pcall(function() return self:GetFullName() end)
                            local n = 0
                            for _ in pairs(captured.args) do n = n + 1 end
                            setStatus(("TEREKAM: %s (%d argumen). Ketik teks, lalu SET TEKS."):format(clean(okF and full or self.Name), n), GOOD)
                            rekamBtn.Text = "REKAM (ulang)"
                        end)
                    end
                end
            end
            return old(self, ...)
        end)
    end)
    hookInstalled = ok
    return ok
end

rekamBtn.MouseButton1Click:Connect(function()
    if not installHook() then
        setStatus("Executor kamu tidak bisa merekam (tidak ada hookmetamethod). Pakai cara MANUAL di bawah.", BAD)
        return
    end
    captured = nil
    spying = true
    rekamBtn.Text = "MEREKAM... pilih teks di game"
    setStatus("Sekarang buka menu papan di game, pilih salah satu teks (preset) sekali. Nanti otomatis terekam.", ACCENT2)
end)

local function replayCaptured(text)
    local args = {}
    local replaced = false
    local bestLen, bestIdx = -1, nil
    for i, v in pairs(captured.args) do
        args[i] = v
        if type(v) == "string" and #v > bestLen then bestLen = #v; bestIdx = i end
    end
    if bestIdx then args[bestIdx] = text; replaced = true end
    if not replaced then args[#args + 1] = text end
    return pcall(function()
        if captured.method == "InvokeServer" then
            captured.remote:InvokeServer(table.unpack(args))
        else
            captured.remote:FireServer(table.unpack(args))
        end
    end)
end

----------------------------------------------------------------------
-- Minimize / tutup
----------------------------------------------------------------------
local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(W, 50) or UDim2.fromOffset(W, H)
end)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

scan()
