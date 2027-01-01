-- https://discord.gg/PEHZVFQSx
-- NX COMMUNITY | SCANNER BACKDOOR (untuk cek keamanan map yang kamu beli)
-- Jalan di executor. Membaca script yang terlihat dari client (LocalScript,
-- ModuleScript) + TextChatService. Server Script tidak bisa dibaca dari client.
-- INI BUKAN JAMINAN 100%. Hasil "mencurigakan" belum tentu jahat; "bersih"
-- belum tentu aman (backdoor bisa ada di server). Gunakan untuk bantu cek.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local envTable = (type(getgenv) == "function" and getgenv()) or _G
local decompileFn = (type(decompile) == "function" and decompile)
    or (envTable and type(envTable.decompile) == "function" and envTable.decompile)
    or nil

----------------------------------------------------------------------
-- Aturan deteksi. tiap entri: { pola, judul, tingkat (3=bahaya,2=sedang,1=info) }
-- pola dicocokkan huruf-kecil (case-insensitive) pada source.
----------------------------------------------------------------------
local RULES = {
    { "loadstring", "loadstring (jalankan kode dari teks)", 3 },
    { "httpget", "HttpGet (ambil kode/data dari internet)", 3 },
    { "httpgetasync", "HttpGetAsync", 3 },
    { "request%s*%(", "request() HTTP", 3 },
    { "syn%.request", "syn.request (HTTP)", 3 },
    { "http_request", "http_request (HTTP)", 3 },
    { "discord%.com/api/webhooks", "Webhook Discord (kirim data keluar)", 3 },
    { "webhook", "kata 'webhook'", 2 },
    { "getasync", "HttpService:GetAsync", 3 },
    { "postasync", "HttpService:PostAsync (kirim data keluar)", 3 },
    { "require%s*%(%s*%d", "require(angka) (muat asset dari internet)", 3 },
    { "getfenv", "getfenv (akses environment)", 2 },
    { "setfenv", "setfenv (ganti environment)", 2 },
    { "newproxy", "newproxy", 1 },
    { "hookfunction", "hookfunction", 2 },
    { "hookmetamethod", "hookmetamethod", 2 },
    { "getgenv", "getgenv", 2 },
    { "fireclickdetector", "FireClickDetector", 1 },
    { "firesignal", "firesignal", 2 },
    { "promptpurchase", "PromptPurchase (minta beli)", 2 },
    { "promptproductpurchase", "PromptProductPurchase", 2 },
    { "marketplaceservice", "MarketplaceService", 1 },
    { "\\%d%d%d\\%d%d%d", "kode ter-obfuscate (\\123\\456...)", 2 },
    { "string%.char%s*%([%d%s,]+%d", "string.char(...) rantai (obfuscate)", 2 },
    { "\\x%x%x\\x%x%x", "hex ter-obfuscate (\\xNN...)", 2 },
    { "game:shutdown", "game:Shutdown()", 3 },
    { "teleportservice", "TeleportService (pindah game)", 1 },
}

-- Service yang di-scan (termasuk TextChatService / TCS)
local SCAN_SERVICES = {
    "Workspace", "ReplicatedStorage", "ReplicatedFirst", "StarterGui",
    "StarterPack", "StarterPlayer", "Lighting", "SoundService",
    "TextChatService", "Chat", "MaterialService",
    "ServerScriptService", "ServerStorage",
}

----------------------------------------------------------------------
-- Baca source sebuah script
----------------------------------------------------------------------
local srcCache = setmetatable({}, { __mode = "k" })
local function readSource(scr)
    if srcCache[scr] ~= nil then return srcCache[scr] end
    local res = ""
    local okS, direct = pcall(function() return scr.Source end)
    if okS and type(direct) == "string" and #direct > 0 then
        res = direct
    elseif decompileFn then
        local okD, d = pcall(decompileFn, scr)
        if okD and type(d) == "string" then res = d end
    end
    srcCache[scr] = res
    return res
end

local function cleanText(s)
    s = tostring(s or "")
    return (s:gsub("[%z\1-\8\11\12\14-\31\127]", ""))
end

----------------------------------------------------------------------
-- UI (tema gelap)
----------------------------------------------------------------------
local C = {
    BG = Color3.fromRGB(20, 20, 24), HEAD = Color3.fromRGB(28, 14, 16),
    LINE = Color3.fromRGB(45, 45, 52), PANEL = Color3.fromRGB(32, 32, 38),
    TEXT = Color3.fromRGB(235, 235, 235), DIM = Color3.fromRGB(150, 150, 155),
    RED = Color3.fromRGB(235, 70, 80), YEL = Color3.fromRGB(240, 190, 70),
    GRN = Color3.fromRGB(90, 210, 120), BTN = Color3.fromRGB(180, 30, 50),
    CODE = Color3.fromRGB(14, 14, 16),
}
local LVLCOL = { [3] = C.RED, [2] = C.YEL, [1] = C.DIM }
local LVLNAME = { [3] = "BAHAYA", [2] = "SEDANG", [1] = "INFO" }

local parentGui = game:GetService("CoreGui")
if gethui then local ok, h = pcall(gethui) if ok and typeof(h) == "Instance" then parentGui = h end end
pcall(function() local o = parentGui:FindFirstChild("NXScanner") if o then o:Destroy() end end)

local function new(cls, props)
    local o = Instance.new(cls)
    for k, v in pairs(props) do if k ~= "Parent" then o[k] = v end end
    o.Parent = props.Parent
    return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 6), Parent = p }) end

local W, H = 320, 440
local gui = new("ScreenGui", { Name = "NXScanner", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parentGui })
local main = new("Frame", {
    Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
    BackgroundColor3 = C.BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = gui,
})
corner(main, 8)
new("UIStroke", { Color = C.BTN, Thickness = 1, Transparency = 0.4, Parent = main })
pcall(function()
    local vp = Workspace.CurrentCamera.ViewportSize
    local sc = math.min((vp.X - 20) / W, (vp.Y - 20) / H, 1)
    if sc < 1 then new("UIScale", { Scale = math.max(sc, 0.5), Parent = main }) end
end)

local head = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.HEAD, BorderSizePixel = 0, Parent = main })
new("TextLabel", {
    Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
    Text = "NX SCANNER BACKDOOR", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = head,
})
local minBtn = new("TextButton", { Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -56, 0, 4), BackgroundColor3 = C.PANEL, BorderSizePixel = 0, Text = "–", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.TEXT, Parent = head })
corner(minBtn, 5)
local closeBtn = new("TextButton", { Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -28, 0, 4), BackgroundColor3 = C.BTN, BorderSizePixel = 0, Text = "X", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.TEXT, Parent = head })
corner(closeBtn, 5)
do
    local drag, sp, si
    head.InputBegan:Connect(function(i)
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

local body = new("Frame", { Size = UDim2.new(1, 0, 1, -30), Position = UDim2.fromOffset(0, 30), BackgroundTransparency = 1, Parent = main })

local scanBtn = new("TextButton", {
    Size = UDim2.new(1, -12, 0, 32), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = C.BTN,
    BorderSizePixel = 0, Text = "SCAN MAP SEKARANG", Font = Enum.Font.GothamBold, TextSize = 13,
    TextColor3 = C.TEXT, AutoButtonColor = true, Parent = body,
})
corner(scanBtn, 6)

local summary = new("TextLabel", {
    Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 42), BackgroundTransparency = 1,
    Text = "Tekan SCAN untuk memeriksa map. Paling lengkap dipakai saat kamu baru masuk game.",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.DIM, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = body,
})

local listCard = new("Frame", {
    Size = UDim2.new(1, -12, 1, -124), Position = UDim2.fromOffset(6, 80), BackgroundColor3 = C.PANEL,
    BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = body,
})
corner(listCard, 6)
local list = new("ScrollingFrame", {
    Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = C.LINE, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = listCard,
})
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

local copyBtn = new("TextButton", {
    Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 1, -36), BackgroundColor3 = C.PANEL,
    BorderSizePixel = 0, Text = "COPY LAPORAN", Font = Enum.Font.GothamBold, TextSize = 12,
    TextColor3 = C.TEXT, AutoButtonColor = true, Parent = body,
})
corner(copyBtn, 6)

-- Penampil source
local viewer = new("Frame", { Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = C.BG, BorderSizePixel = 0, Visible = false, ZIndex = 10, Parent = main })
corner(viewer, 6)
new("UIStroke", { Color = C.LINE, Thickness = 1, Parent = viewer })
local vHead = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.HEAD, BorderSizePixel = 0, ZIndex = 10, Parent = viewer })
local vTitle = new("TextLabel", { Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, Text = "Script", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 10, Parent = vHead })
local vClose = new("TextButton", { Size = UDim2.fromOffset(24, 20), Position = UDim2.new(1, -28, 0, 3), BackgroundColor3 = C.BTN, BorderSizePixel = 0, Text = "X", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.TEXT, ZIndex = 10, Parent = vHead })
corner(vClose, 4)
local vScroll = new("ScrollingFrame", { Size = UDim2.new(1, -8, 1, -32), Position = UDim2.fromOffset(4, 28), BackgroundColor3 = C.CODE, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = C.PANEL, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY, ZIndex = 10, Parent = viewer })
local vText = new("TextBox", { Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 13, TextColor3 = C.TEXT, MultiLine = true, ClearTextOnFocus = false, TextEditable = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 10, Parent = vScroll })
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 12), Parent = vText })
vClose.MouseButton1Click:Connect(function() viewer.Visible = false end)

local function showSource(scr, matchLine)
    local src = readSource(scr)
    if src == "" then src = "-- Source tidak bisa dibaca (butuh executor dengan decompile, atau ini Server Script)." end
    if #src > 120000 then src = src:sub(1, 120000) .. "\n-- [dipotong]" end
    vTitle.Text = cleanText(scr.Name)
    vText.Text = cleanText(src:gsub("\t", "    "))
    viewer.Visible = true
    vScroll.CanvasPosition = Vector2.new(0, 0)
end

----------------------------------------------------------------------
-- Scan
----------------------------------------------------------------------
local rows = {}
local reportText = ""
local scanning = false

local function clearRows()
    for _, r in ipairs(rows) do r:Destroy() end
    rows = {}
end

local function addRow(f)
    local btn = new("TextButton", {
        Size = UDim2.new(1, -4, 0, 44), BackgroundColor3 = C.BG, BorderSizePixel = 0, Text = "",
        AutoButtonColor = true, LayoutOrder = #rows + 1, Parent = list,
    })
    corner(btn, 6)
    new("Frame", { Size = UDim2.fromOffset(4, 44), BackgroundColor3 = LVLCOL[f.level], BorderSizePixel = 0, Parent = btn })
    new("TextLabel", {
        Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1,
        Text = "[" .. LVLNAME[f.level] .. "] " .. f.title, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = LVLCOL[f.level], TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
    })
    new("TextLabel", {
        Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(12, 20), BackgroundTransparency = 1,
        Text = f.path, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.DIM,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = btn,
    })
    btn.MouseButton1Click:Connect(function() showSource(f.scr) end)
    rows[#rows + 1] = btn
end

local function doScan()
    if scanning then return end
    scanning = true
    scanBtn.Text = "MEMINDAI..."
    clearRows()
    task.spawn(function()
        local scripts = {}
        for _, nm in ipairs(SCAN_SERVICES) do
            local svc = game:FindFirstChildOfClass(nm)
            if not svc then local ok, s = pcall(function() return game:GetService(nm) end) if ok then svc = s end end
            if typeof(svc) == "Instance" then
                local okD, descs = pcall(function() return svc:GetDescendants() end)
                if okD then
                    for _, d in ipairs(descs) do
                        if d:IsA("LuaSourceContainer") then scripts[#scripts + 1] = d end
                    end
                end
            end
        end

        local findings = {}
        local scanned = 0
        for _, scr in ipairs(scripts) do
            scanned += 1
            local src = readSource(scr)
            if src ~= "" then
                local low = src:lower()
                for _, rule in ipairs(RULES) do
                    if low:find(rule[1]) then
                        local okP, full = pcall(function() return scr:GetFullName() end)
                        findings[#findings + 1] = {
                            level = rule[3], title = rule[2], scr = scr,
                            path = cleanText(okP and full or scr.Name),
                        }
                    end
                end
            end
            if scanned % 40 == 0 then
                summary.Text = ("Memindai... %d / %d script"):format(scanned, #scripts)
                RunService.Heartbeat:Wait()
            end
        end

        table.sort(findings, function(a, b)
            if a.level ~= b.level then return a.level > b.level end
            return a.path < b.path
        end)

        local bahaya, sedang = 0, 0
        for _, f in ipairs(findings) do
            if f.level == 3 then bahaya += 1 elseif f.level == 2 then sedang += 1 end
            addRow(f)
        end

        local report = { "NX SCANNER - LAPORAN" }
        report[#report + 1] = ("Script dibaca: %d  |  Temuan: %d (bahaya %d, sedang %d)"):format(#scripts, #findings, bahaya, sedang)
        report[#report + 1] = ""
        for _, f in ipairs(findings) do
            report[#report + 1] = ("[%s] %s  <-  %s"):format(LVLNAME[f.level], f.title, f.path)
        end
        reportText = table.concat(report, "\n")

        if #findings == 0 then
            summary.Text = ("Bersih dari pola umum. %d script dibaca. Ingat: Server Script tidak kebaca dari client, jadi ini bukan jaminan 100%%."):format(#scripts)
            summary.TextColor3 = C.GRN
        else
            summary.Text = ("%d temuan (bahaya %d, sedang %d) dari %d script. Tekan tiap baris untuk lihat isinya."):format(#findings, bahaya, sedang, #scripts)
            summary.TextColor3 = bahaya > 0 and C.RED or C.YEL
        end
        scanBtn.Text = "SCAN MAP SEKARANG"
        scanning = false
    end)
end

scanBtn.MouseButton1Click:Connect(doScan)
copyBtn.MouseButton1Click:Connect(function()
    if reportText == "" then summary.Text = "Belum ada hasil. Tekan SCAN dulu." return end
    if setclipboard and pcall(setclipboard, reportText) then
        copyBtn.Text = "TER-COPY"
        task.delay(1.5, function() copyBtn.Text = "COPY LAPORAN" end)
    end
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(W, 30) or UDim2.fromOffset(W, H)
end)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)
