-- CONFIG & LIBS
local function getSecureURL(path)
    if string.sub(path, 1, 5) == "json/" or
       string.sub(path, 1, 8) == "scripts/" or
       string.sub(path, 1, 10) == "animation/" then
        local hs = game:GetService("HttpService")
        local uname = ""
        pcall(function() uname = game:GetService("Players").LocalPlayer.Name end)
        return "https://dimszyhub.my.id/map.php?path=" .. hs:UrlEncode(path) .. "&u=" .. hs:UrlEncode(uname)
    end
    return "https://storage.dimszyhub.my.id/" .. path
end

local JsonCache = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local placeId = game.PlaceId
local jobId = game.JobId
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid")
local humanoidRootPart = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart")

-- Forward declare (FIX: biar tidak jadi global nil)
local Window
local SimpleFloatingControls
local FloatingUI

local DimszyHUB16
do
    local ok, result = pcall(function()
        local _content = game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua")
        local _fn = loadstring(_content)
        if _fn then return _fn() end
        error("loadstring gagal")
    end)
    if ok and result then
        DimszyHUB16 = result
    else
        error("[DIMZHUB] Gagal load WindUI: " .. tostring(result))
    end
end

-- ============================================================
-- INTERCEPT: sembunyikan ScreenGui WindUI sampai key valid
-- ============================================================
local _hiddenGuis = {}
local _keyUnlocked = false

CoreGui.ChildAdded:Connect(function(child)
    if _keyUnlocked then return end
    if child:IsA("ScreenGui") then
        if child.Name == "RobloxGui" or child.Name == "CoreGui" then return end
        child.Enabled = false
        table.insert(_hiddenGuis, child)
    end
end)

local function showMainWindow()
    _keyUnlocked = true
    for _, v in ipairs(_hiddenGuis) do
        pcall(function() v.Enabled = true end)
    end
    _hiddenGuis = {}
    pcall(function() Window:Open() end)
end

DimszyHUB16:SetTheme("Dark")

-- Background logo DIMZHUB (didownload sekali, lalu pakai cache lokal)
local DIMZ_BG_URL  = "https://116-212-73-233.sslip.io/store/dimzhub/bg.jpg"
local DIMZ_BG_FILE = "DIMZHUB/bg_v1.jpg"
local DIMZ_BG = nil
pcall(function()
    if not (writefile and getcustomasset) then return end
    if isfolder and not isfolder("DIMZHUB") and makefolder then makefolder("DIMZHUB") end
    local have = isfile and isfile(DIMZ_BG_FILE)
    if not have then
        local data = game:HttpGet(DIMZ_BG_URL)
        if data and #data > 1000 then
            writefile(DIMZ_BG_FILE, data)
            have = true
        end
    end
    if have then DIMZ_BG = getcustomasset(DIMZ_BG_FILE) end
end)

Window = DimszyHUB16:CreateWindow({
    Title = "DIMZHUB",
    Author = "Script AutoWalk",
    Icon = "navigation",
    NewElements = true,
    Theme = "Dark",
    Background = DIMZ_BG,
    BackgroundImageTransparency = 0.55,
    User = {
        Enabled = true,
        Anonymous = true,
        Callback = function(WindowUI)
            if WindowUI and WindowUI:FindFirstChild("UserContainer") then
                local container = WindowUI:FindFirstChild("UserContainer")
                local nameLabel = container:FindFirstChild("Username")
                    or container:FindFirstChild("Name")
                    or container:FindFirstChildWhichIsA("TextLabel")
                if nameLabel then
                    nameLabel.Text = "@" .. player.Name
                end
            end
        end,
    },
    OpenButton = {
        Title = "DIMZHUB",
        Icon = "",
        CornerRadius = UDim.new(0, 10),
        StrokeThickness = 2.2,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 20, 20)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(240, 240, 240)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 20, 20))
        }),
        StrokeColor = Color3.fromRGB(255, 255, 255),
        StrokeTransparency = 0.2,
        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
        Shadow = true,
        ShadowTransparency = 0.4,
        ShadowColor = Color3.fromRGB(0, 0, 0),
    }
})

local keybindFile = "keybind_config.txt"

local function getCleanKeyName(keyCode)
    local keyString = tostring(keyCode)
    return (keyString:gsub("Enum%.KeyCode%.", ""))
end

local function saveKeybind(keyCode)
    pcall(writefile, keybindFile, tostring(keyCode))
end

local function loadKeybind()
    local result = Enum.KeyCode.P
    pcall(function()
        if isfile(keybindFile) then
            local savedKey = readfile(keybindFile)
            if savedKey == tostring(Enum.KeyCode.F) or savedKey:find("%.F$") then
                writefile(keybindFile, tostring(Enum.KeyCode.P))
                return
            end
            for _, key in pairs(Enum.KeyCode:GetEnumItems()) do
                if tostring(key) == savedKey then
                    result = key
                    return
                end
            end
        end
    end)
    return result
end

local initialKey = loadKeybind()
local initialKeyName = getCleanKeyName(initialKey)
if Window and typeof(Window.SetToggleKey) == "function" then
    Window:SetToggleKey(initialKey)
else
    warn("[DIMZHUB] Window nil / SetToggleKey tidak ada")
end

local function RainbowColor(speed)
    return Color3.fromHSV((tick() * speed) % 1, 1, 1)
end

local tag = nil
if Window then
    tag = Window:Tag({
        Title = "PREMIUM SCRIPT",
        Icon = "github",
        Color = Color3.fromRGB(255, 255, 255)
    })
end

-- FIX: rainbow tag tidak lagi tiap frame (0.1 detik cukup, jauh lebih ringan)
pcall(function()
    if tag then tag:SetColor(Color3.fromRGB(255, 255, 255)) end
end)

-- Auto detect HP/PC lalu sesuaikan scale
task.spawn(function()
    local UIS = game:GetService("UserInputService")
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    if Window then Window:SetUIScale(isMobile and 0.72 or 1.05) end
end)

-- AUTO DEVICE SPOOF
task.spawn(function()
    task.wait(1)
    local UIS = game:GetService("UserInputService")
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    if isMobile then
        getgenv().DeviceSpoof = {
            TouchEnabled = false,
            KeyboardEnabled = true,
            MouseEnabled = true,
            Device = "PC (Spoofed)"
        }
        DimszyHUB16:Notify({Title = "Device Spoof", Content = "Mode PC diaktifkan otomatis.", Duration = 3})
    else
        getgenv().DeviceSpoof = {
            TouchEnabled = UIS.TouchEnabled,
            KeyboardEnabled = UIS.KeyboardEnabled,
            MouseEnabled = UIS.MouseEnabled,
            Device = "PC"
        }
    end
end)

---------------------------------------------------------------------
-- KEY SYSTEM
---------------------------------------------------------------------
local LocalPlayer = Players.LocalPlayer
local RobloxUsername = LocalPlayer.Name

local FILE_CONFIG = {
    folder = "DIMZHUB",
    subfolder = "auth",
    filename = "key.json"
}

-- Key TIDAK disimpan di folder executor. Login otomatis dicek ke server
-- berdasarkan username Roblox (key memang terikat ke username).
local function getAuthFilePath()
    return FILE_CONFIG.folder .. "/" .. FILE_CONFIG.subfolder .. "/" .. FILE_CONFIG.filename
end

-- bersihkan file key lama (versi sebelumnya sempat menyimpan key di sini)
pcall(function()
    if isfile and isfile(getAuthFilePath()) then delfile(getAuthFilePath()) end
    local authFolder = FILE_CONFIG.folder .. "/" .. FILE_CONFIG.subfolder
    if isfolder and isfolder(authFolder) and delfolder then delfolder(authFolder) end
end)

local function saveToken(token) return true end
local function loadToken() return nil end
local function deleteToken() end

local API_CONFIG = {
    base_url = "https://dimszyhub.my.id/",
    validate_endpoint = "validate.php",
    autologin_endpoint = "auto_login.php",
}

-- FIX: pakai request milik executor (RequestAsync/GetAsync tidak jalan di client
-- dan bikin error + nunggu timeout), tanpa polling loop.
local function safeHttpRequest(url, method, data, headers)
    method = method or "GET"
    headers = headers or {}
    headers["ngrok-skip-browser-warning"] = "true"

    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if req then
        local ok, res = pcall(req, {
            Url = url,
            Method = method,
            Headers = headers,
            Body = (method == "POST") and data or nil
        })
        if ok and res then
            local code = res.StatusCode or 0
            if code == 200 then
                return true, res.Body
            end
            return false, "HTTP Error: " .. tostring(code) .. " - " .. tostring(res.Body or "")
        end
    end

    if method == "GET" then
        local ok3, res3 = pcall(function() return game:HttpGet(url) end)
        if ok3 and res3 then return true, res3 end
    end
    return false, "HTTP request failed"
end

local function ValidateToken(token)
    if not token or token == "" then
        return false, "Token tidak boleh kosong!"
    end

    local encodedToken = HttpService:UrlEncode(tostring(token))
    local encodedUsername = HttpService:UrlEncode(tostring(RobloxUsername))
    local url = API_CONFIG.base_url .. API_CONFIG.validate_endpoint .. "?token=" .. encodedToken .. "&roblox_username=" .. encodedUsername

    local headers = {
        ["Content-Type"] = "application/json",
        ["User-Agent"] = "Roblox/WinInet",
        ["ngrok-skip-browser-warning"] = "true"
    }

    local ok, res = safeHttpRequest(url, "GET", nil, headers)
    if not ok then
        return false, "Connection error: " .. tostring(res)
    end

    local okDecode, data = pcall(function() return HttpService:JSONDecode(res) end)
    if not okDecode then
        return false, "Invalid server response format: " .. tostring(res):sub(1, 100)
    end
    if type(data) ~= "table" then
        return false, "Invalid server response structure"
    end

    if tostring(data.status or ""):lower() == "success" then
        return true, data
    else
        return false, tostring(data.message or "Authentication failed")
    end
end

-- info masa aktif key (diisi dari server, dipakai tab MAIN SERVER)
local KeyInfo = { expire = nil, endTime = nil, createdTime = nil, role = nil, discordId = nil, devices = nil }

-- cek: apakah username Roblox ini punya key aktif (tanpa kirim/simpan key)
local function CheckActiveByUsername()
    local url = API_CONFIG.base_url .. API_CONFIG.autologin_endpoint .. "?roblox_username=" .. HttpService:UrlEncode(tostring(RobloxUsername))
    local ok, res = safeHttpRequest(url, "GET", nil, { ["User-Agent"] = "Roblox/WinInet" })
    if not ok then return false, "Connection error: " .. tostring(res) end
    local okDecode, data = pcall(function() return HttpService:JSONDecode(res) end)
    if not okDecode or type(data) ~= "table" then
        return false, "Invalid server response format"
    end
    if tostring(data.status or ""):lower() == "success" then
        local left = tonumber(data.seconds_left)
        if left then
            KeyInfo.endTime = os.time() + left
            KeyInfo.expire = data.expire_date
        end
        local ago = tonumber(data.created_ago)
        if ago then KeyInfo.createdTime = os.time() - ago end
        KeyInfo.role = data.role
        KeyInfo.discordId = data.discord_id
        KeyInfo.devices = tonumber(data.devices)
        return true, data
    end
    return false, tostring(data.message or "No active key")
end

local Tabs = {
    WalkTab = nil, SettingsTab = nil, MainTab = nil,
}

-- Konfigurasi Mounts (di-load di background SETELAH login supaya tidak bikin berat)
local FloatingMounts = {}
local CheckpointMounts = {}
local mountConfigLoaded = false
local function loadMountConfig()
    if mountConfigLoaded then return end
    local ok, MountData = pcall(function()
        local _url = getSecureURL("scripts/mount_config.lua")
        local _content = game:HttpGet(_url)
        local _fn = loadstring(_content)
        if _fn then return _fn() end
    end)
    if ok and MountData and MountData.FloatingMounts and MountData.CheckpointMounts then
        FloatingMounts = MountData.FloatingMounts
        CheckpointMounts = MountData.CheckpointMounts
        mountConfigLoaded = true
    else
        DimszyHUB16:Notify({ Title = "Mount Config", Content = "Gagal memuat konfigurasi mount.", Duration = 3 })
    end
end

---------------------------------------------------------------------
-- STATE
---------------------------------------------------------------------
local isPlaying = false
local isPaused = false
local isFlipped = false
local playbackSpeed = 1.0
local playbackConnection = nil
local heightOffset = 0
local FLIP_SMOOTHNESS = 0.15
local currentFlipRotation = CFrame.new()
local isLoopingEnabled = false
local isLoopingActive = false
local currentMountName = nil
local currentMountType = nil
local antiAfkConnection = nil
local activeUIElements = {}
local V1_JSON_EXISTS = false
local V2_JSON_EXISTS = false
local V3_JSON_EXISTS = false
local baseURL = ""
local currentFloatingPath = nil

---------------------------------------------------------------------
-- VISUAL PATH SYSTEM
---------------------------------------------------------------------
local visualPathEnabled = false
local currentVisualPathData = nil
local currentVisualPathName = ""
local pathPointerPart = nil
local pathPointerBillboard = nil
local pathPointerLabel = nil

local VISUAL_FOLDER_NAME = "DIMZHUB_VisualPath"
local visualPathFolder = workspace:FindFirstChild(VISUAL_FOLDER_NAME)
if not visualPathFolder then
    visualPathFolder = Instance.new("Folder")
    visualPathFolder.Name = VISUAL_FOLDER_NAME
    visualPathFolder.Parent = workspace
end

local function destroyPointer()
    if pathPointerPart and pathPointerPart.Parent then
        pathPointerPart:Destroy()
    end
    pathPointerPart = nil
    pathPointerBillboard = nil
    pathPointerLabel = nil
end

local visualDrawToken = 0
local visualRgbConn = nil
local visualBeams = {}

local function stopVisualRgb()
    if visualRgbConn then visualRgbConn:Disconnect() visualRgbConn = nil end
end

local function clearAllVisualNodes()
    visualDrawToken = visualDrawToken + 1
    stopVisualRgb()
    visualBeams = {}
    local existing = workspace:FindFirstChild(VISUAL_FOLDER_NAME)
    if existing then
        for _, child in ipairs(existing:GetChildren()) do
            if child.Name ~= "AetherPathPointer" then
                child:Destroy()
            end
        end
    end
end

-- Visual Path ringan & akurat:
-- seluruh JSON diubah jadi titik tiap 3 stud (mengikuti belokan persis),
-- tapi yang DIGAMBAR cuma potongan di sekitar karakter (geser terus saat jalan).
-- Jumlah beam tetap kecil (pool), jadi tidak berat walau JSON 1 mount penuh.
local VP_MIN_DIST   = 3      -- jarak antar titik (stud) -> makin kecil makin halus
local VP_AHEAD      = 140    -- titik di depan karakter (140 x 3 = ~420 stud)
local VP_BEHIND     = 15     -- titik di belakang karakter
local VP_NODE_EVERY = 6      -- bola penanda tiap N titik
local VP_WIDTH      = 0.7    -- lebar garis
local VP_NODE_SIZE  = 1.3    -- ukuran bola

local VP_COLOR_NAMES = {"RGB", "Putih", "Hitam", "Merah", "Oranye", "Kuning", "Hijau", "Cyan", "Biru", "Ungu", "Pink"}
local VP_COLORS = {
    Putih  = Color3.fromRGB(255, 255, 255),
    Hitam  = Color3.fromRGB(20, 20, 20),
    Merah  = Color3.fromRGB(255, 40, 40),
    Oranye = Color3.fromRGB(255, 140, 0),
    Kuning = Color3.fromRGB(255, 230, 0),
    Hijau  = Color3.fromRGB(0, 255, 90),
    Cyan   = Color3.fromRGB(0, 230, 255),
    Biru   = Color3.fromRGB(40, 110, 255),
    Ungu   = Color3.fromRGB(170, 60, 255),
    Pink   = Color3.fromRGB(255, 90, 200),
}
local visualPathColorMode = "RGB"

local function drawPathNodes(data, pathLabel)
    clearAllVisualNodes()
    if not data or #data < 2 then return end
    currentVisualPathData = data
    currentVisualPathName = pathLabel or "Path"
    local myToken = visualDrawToken

    -- 1) titik per jarak, mengikuti JSON apa adanya
    local pts = {}
    local lastPos = nil
    for i, f in ipairs(data) do
        if f.position then
            local pos = Vector3.new(f.position.x or 0, f.position.y or 0, f.position.z or 0)
            if not lastPos or (pos - lastPos).Magnitude >= VP_MIN_DIST or i == #data then
                pts[#pts + 1] = pos
                lastPos = pos
            end
        end
        if i % 3000 == 0 then
            task.wait()
            if visualDrawToken ~= myToken then return end
        end
    end
    if #pts < 2 then return end
    local total = #pts

    -- 2) pool beam/attachment ukuran tetap
    local holder = Instance.new("Part")
    holder.Name = "PathHolder"
    holder.Anchored = true
    holder.CanCollide = false
    holder.CanQuery = false
    holder.CanTouch = false
    holder.CastShadow = false
    holder.Transparency = 1
    holder.Size = Vector3.new(0.1, 0.1, 0.1)
    holder.CFrame = CFrame.new(0, 0, 0)
    holder.Parent = visualPathFolder

    local WIN = VP_AHEAD + VP_BEHIND + 1
    local atts, beams, nodes = {}, {}, {}
    for k = 1, WIN do
        local att = Instance.new("Attachment")
        att.Parent = holder
        atts[k] = att
        if k > 1 then
            local b = Instance.new("Beam")
            b.Attachment0 = atts[k - 1]
            b.Attachment1 = att
            b.Width0 = VP_WIDTH
            b.Width1 = VP_WIDTH
            b.FaceCamera = true
            b.LightEmission = 1
            b.LightInfluence = 0
            b.Segments = 1
            b.Transparency = NumberSequence.new(0.1)
            b.Enabled = false
            b.Parent = holder
            beams[k] = b
        end
    end
    local NODE_COUNT = math.ceil(WIN / VP_NODE_EVERY) + 1
    for n = 1, NODE_COUNT do
        local p = Instance.new("Part")
        p.Name = "PathNode"
        p.Shape = Enum.PartType.Ball
        p.Size = Vector3.new(VP_NODE_SIZE, VP_NODE_SIZE, VP_NODE_SIZE)
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Material = Enum.Material.Neon
        p.Transparency = 1
        p.Parent = visualPathFolder
        nodes[n] = p
    end

    -- 3) cari titik terdekat karakter (cari lokal biar ringan)
    local curIdx = nil
    local function findNearest(hrpPos)
        local from, to = 1, total
        if curIdx then
            from = math.max(1, curIdx - 40)
            to = math.min(total, curIdx + 120)
        end
        local best, bestD = from, math.huge
        for i = from, to do
            local dd = (pts[i] - hrpPos).Magnitude
            if dd < bestD then bestD = dd; best = i end
        end
        -- kalau jauh dari pencarian lokal (teleport/respawn), cari ulang semua
        if curIdx and bestD > 60 then
            curIdx = nil
            return findNearest(hrpPos)
        end
        return best
    end

    local shownStart = -1
    local offset = 0
    local function render(startIdx)
        local nodeUsed = 0
        for k = 1, WIN do
            local gi = startIdx + k - 1
            local att = atts[k]
            if gi <= total then
                att.Position = pts[gi]
                local c = VP_COLORS[visualPathColorMode] or Color3.fromHSV(((gi / 120) + offset) % 1, 1, 1)
                if beams[k] then
                    beams[k].Enabled = true
                    beams[k].Color = ColorSequence.new(c)
                end
                if (gi % VP_NODE_EVERY == 0 or gi == 1 or gi == total) and nodeUsed < NODE_COUNT then
                    nodeUsed = nodeUsed + 1
                    local nd = nodes[nodeUsed]
                    nd.Position = pts[gi]
                    nd.Color = c
                    nd.Transparency = 0
                end
            elseif beams[k] then
                beams[k].Enabled = false
            end
        end
        for n = nodeUsed + 1, NODE_COUNT do nodes[n].Transparency = 1 end
    end

    -- 4) update 8x per detik: geser potongan jalur + warna RGB berjalan
    local acc = 0
    visualRgbConn = RunService.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.125 then return end
        offset = (offset + acc * 0.3) % 1
        acc = 0
        local char = player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            curIdx = findNearest(hrp.Position)
        end
        local startIdx = math.max(1, (curIdx or 1) - VP_BEHIND)
        shownStart = startIdx
        render(startIdx)
    end)
end

local visualPointerConnection = nil
local function startPointerTracking()
    if visualPointerConnection then
        visualPointerConnection:Disconnect()
        visualPointerConnection = nil
    end
end

local function stopPointerTracking()
    if visualPointerConnection then
        visualPointerConnection:Disconnect()
        visualPointerConnection = nil
    end
end

local function activateVisualPath(data, label)
    if not visualPathEnabled then return end
    task.spawn(function()
        drawPathNodes(data, label)
        startPointerTracking()
    end)
end

local function deactivateVisualPath()
    stopPointerTracking()
    destroyPointer()
    clearAllVisualNodes()
    currentVisualPathData = nil
    currentVisualPathName = ""
end

---------------------------------------------------------------------
-- UTIL
---------------------------------------------------------------------
local function vecToTable(v3) return {x = v3.X, y = v3.Y, z = v3.Z} end
local function tableToVec(t)
    if not t then return Vector3.new(0,0,0) end
    return Vector3.new(t.x or 0, t.y or 0, t.z or 0)
end
local function lerp(a,b,t) return a + (b-a)*t end
local function lerpVector(a,b,t) return Vector3.new(lerp(a.X,b.X,t), lerp(a.Y,b.Y,t), lerp(a.Z,b.Z,t)) end
local function lerpAngle(a,b,t)
    local diff = (b - a)
    while diff > math.pi do diff = diff - 2*math.pi end
    while diff < -math.pi do diff = diff + 2*math.pi end
    return a + diff * t
end

local function getDirectoryPath(filePath)
    local lastSlash = string.find(filePath, "/[^/]*$")
    if lastSlash then
        return string.sub(filePath, 1, lastSlash)
    end
    return ""
end

local MOUNT_DATA_SUBFOLDER = "mount_data"

local function getInternalMountPath(mountBaseName, fileName)
    local safeMountName = mountBaseName:gsub("[^a-zA-Z0-9_]", "_")
    local mountFolder = FILE_CONFIG.folder .. "/" .. MOUNT_DATA_SUBFOLDER .. "/" .. safeMountName
    return mountFolder .. "/" .. fileName
end

local function ensureMountFolders(mountBaseName)
    local safeMountName = mountBaseName:gsub("[^a-zA-Z0-9_]", "_")
    if not isfolder(FILE_CONFIG.folder) then makefolder(FILE_CONFIG.folder) end
    local dataSubfolder = FILE_CONFIG.folder .. "/" .. MOUNT_DATA_SUBFOLDER
    if not isfolder(dataSubfolder) then makefolder(dataSubfolder) end
    local mountFolder = dataSubfolder .. "/" .. safeMountName
    if not isfolder(mountFolder) then makefolder(mountFolder) end
end

local function LoadJsonAsync_Download(actualPath, callback)
    local fileNameOnly
    local lastSlash = actualPath:find("[^/]*$")
    if lastSlash then
        fileNameOnly = actualPath:sub(lastSlash)
    else
        fileNameOnly = actualPath
    end

    local mountBaseName = currentMountName
    local internalFilePath = getInternalMountPath(mountBaseName, fileNameOnly)

    task.spawn(function()
        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Mengunduh file JSON dari server...", Duration = 1.5 })

        local url = getSecureURL(actualPath)
        local ok, res = pcall(function() return game:HttpGet(url) end)

        if not ok or not res or type(res) ~= "string" or res:len() == 0 then
            DimszyHUB16:Notify({ Title = "Error", Content = "Gagal mengunduh file JSON: Koneksi/Server.", Duration = 3 })
            callback(nil)
            return
        end

        local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)

        if ok2 and type(data) == "table" then
            JsonCache[actualPath] = data
            callback(data)

            if currentMountType == "CHECKPOINT" then
                ensureMountFolders(mountBaseName)
                local successWrite, errWrite = pcall(writefile, internalFilePath, res)
                if successWrite then
                    DimszyHUB16:Notify({ Title = "Auto Walk", Content = "JSON berhasil diunduh & disimpan lokal.", Duration = 1.5 })
                else
                    warn("[Auto Walk] GAGAL menyimpan JSON lokal: " .. tostring(errWrite) .. " | Path: " .. internalFilePath)
                    DimszyHUB16:Notify({ Title = "Error", Content = "Gagal menyimpan JSON lokal (Cek Console).", Duration = 3 })
                end
            end
        else
            DimszyHUB16:Notify({ Title = "Error", Content = "Format JSON tidak valid setelah diunduh.", Duration = 3 })
            callback(nil)
        end
    end)
end

local function LoadJsonAsync(file, callback)
    local actualPath
    if currentFloatingPath then
        actualPath = currentFloatingPath
    else
        actualPath = baseURL .. file
    end

    local fileNameOnly
    local lastSlash = actualPath:find("[^/]*$")
    if lastSlash then
        fileNameOnly = actualPath:sub(lastSlash)
    else
        fileNameOnly = actualPath
    end

    if JsonCache[actualPath] then
        callback(JsonCache[actualPath])
        return
    end

    if actualPath == "" then
        DimszyHUB16:Notify({ Title = "Error", Content = "Path file tidak valid. Pilih Mount terlebih dahulu!", Duration = 3 })
        callback(nil)
        return
    end
    local mountBaseName = currentMountName
    local internalFilePath = getInternalMountPath(mountBaseName, fileNameOnly)

    if currentMountType == "CHECKPOINT" and isfile(internalFilePath) then
        task.spawn(function()
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Memuat JSON dari penyimpanan internal...", Duration = 1 })
            local okRead, content = pcall(readfile, internalFilePath)
            if okRead and content and content:len() > 0 then
                local okDecode, data = pcall(function() return HttpService:JSONDecode(content) end)
                if okDecode and type(data) == "table" then
                    JsonCache[actualPath] = data
                    callback(data)
                    return
                end
            end
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "File lokal rusak/gagal dimuat, mencoba download ulang...", Duration = 2 })
            LoadJsonAsync_Download(actualPath, callback)
        end)
        return
    end

    LoadJsonAsync_Download(actualPath, callback)
end

local function CheckFileOnly(fullPath, callback)
    task.spawn(function()
        local url = getSecureURL(fullPath)
        local ok, res = pcall(function() return game:HttpGet(url) end)
        local fileExists = false
        if ok and res and type(res) == "string" and res:len() > 0 then
            fileExists = true
        end
        callback(fileExists)
    end)
end

---------------------------------------------------------------------
-- Footstep sound & natural movement
---------------------------------------------------------------------
local footstepSoundTemplate = Instance.new("Sound")
footstepSoundTemplate.Name = "AutoWalkFootstepTemplate"
footstepSoundTemplate.Volume = 1
footstepSoundTemplate.Looped = false

local function playFootstepSoundForMaterial(hrp, material)
    local sound = footstepSoundTemplate:Clone()
    sound.RollOffMaxDistance = 100
    sound.RollOffMinDistance = 10
    local soundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
    if material == Enum.Material.Grass then soundId = "rbxassetid://9118823107"
    elseif material == Enum.Material.Metal then soundId = "rbxassetid://260433111"
    elseif material == Enum.Material.Sand then soundId = "rbxassetid://9120089994"
    elseif material == Enum.Material.Wood then soundId = "rbxassetid://9118828605" end
    sound.SoundId = soundId
    sound.Parent = hrp
    sound:Play()
    Debris:AddItem(sound, 1.5)
end

local lastFootstepTime = 0
local footstepInterval = 0.35
local leftFoot = true

local function playFootstepIfNeeded(moveVelocity, hrp)
    if not humanoid or not character or not hrp then return end
    local horizontal = Vector3.new(moveVelocity.X, 0, moveVelocity.Z)
    local speed = horizontal.Magnitude
    local onGround = false
    pcall(function()
        local state = humanoid:GetState()
        onGround = (state == Enum.HumanoidStateType.Running or
                    state == Enum.HumanoidStateType.RunningNoPhysics or
                    state == Enum.HumanoidStateType.Landed)
    end)
    if speed > 0.5 and onGround then
        local now = tick()
        local speedMultiplier = math.clamp(speed / 16, 0.3, 2)
        local adjustedInterval = footstepInterval / (speedMultiplier * playbackSpeed)
        if now - lastFootstepTime >= adjustedInterval then
            local rayParams = RaycastParams.new()
            rayParams.FilterDescendantsInstances = {character}
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            local res = workspace:Raycast(hrp.Position, Vector3.new(0, -5, 0), rayParams)
            local mat = res and res.Material or Enum.Material.Plastic
            playFootstepSoundForMaterial(hrp, mat)
            lastFootstepTime = now
            leftFoot = not leftFoot
        end
    end
end

local function walkToPoint(position, callback)
    local player = game.Players.LocalPlayer
    local character = player.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not hrp then return end

    task.spawn(function()
        while isPlaying and (hrp.Position - position).Magnitude > 5 do
            humanoid:MoveTo(position)
            task.wait(0.1)
        end
        if isPlaying and callback then
            callback()
        end
    end)
end

local function stopPlayback(forceStopLoop)
    isPlaying = false
    isPaused = false
    if forceStopLoop then isLoopingActive = false end
    if playbackConnection then playbackConnection:Disconnect() playbackConnection = nil end
    if humanoid and humanoid.Parent == character then
        pcall(function() humanoid:Move(Vector3.new(0,0,0), false) end)
    end
    if pathPointerPart and pathPointerPart.Parent then
        pathPointerPart.Transparency = 1
        if pathPointerBillboard then pathPointerBillboard.Enabled = false end
    end
end

local function StartPlayback(frames, onComplete, startIndexOrTime)
    if not frames or #frames == 0 then
        if onComplete then pcall(onComplete) end
        return
    end

    pcall(function()
        if humanoid and frames[1].hipHeight then
            heightOffset = humanoid.HipHeight - (frames[1].hipHeight or 2)
        else
            heightOffset = 0
        end
    end)

    isPlaying = true
    isPaused = false
    local lastPlaybackTime = tick()
    local accumulatedTime = 0
    local lastJumping = false
    local lastRaycastCheck = 0
    local RAYCAST_INTERVAL = 0.1
    local transitionTime = 0
    local TRANSITION_DURATION = 0.5
    local STATE_CHANGE_COOLDOWN = 0.08
    local lastPlaybackState = nil
    local lastStateChangeTime = 0
    local lastToolName = ""
    local currentIndex = 1

    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end
    local startTransitionCFrame = character.HumanoidRootPart.CFrame

    if startIndexOrTime then
        if type(startIndexOrTime) == "number" then
            if math.floor(startIndexOrTime) == startIndexOrTime and startIndexOrTime >= 1 and startIndexOrTime <= #frames then
                currentIndex = startIndexOrTime
                accumulatedTime = frames[currentIndex].time or 0
            else
                accumulatedTime = math.max(0, startIndexOrTime)
                for i = 1, #frames - 1 do
                    if frames[i+1].time > accumulatedTime then
                        currentIndex = i
                        break
                    end
                end
            end
        end
    end

    if playbackConnection then
        playbackConnection:Disconnect()
        playbackConnection = nil
    end

    playbackConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not isPlaying then return end
        if isPaused then lastPlaybackTime = tick() return end

        local currentTime = tick()
        local dt = math.min(currentTime - lastPlaybackTime, 0.1)
        lastPlaybackTime = currentTime
        accumulatedTime = accumulatedTime + dt * (playbackSpeed or 1)

        if accumulatedTime > frames[#frames].time then
            if playbackConnection then
                playbackConnection:Disconnect()
                playbackConnection = nil
            end
            if not isLoopingEnabled then isPlaying = false end
            if onComplete then task.spawn(pcall, onComplete) end
            return
        end

        if _G.__ForceStopPlayback then return end

        while currentIndex < #frames - 1 and frames[currentIndex + 1].time < accumulatedTime do
            currentIndex = currentIndex + 1
        end

        local index1 = currentIndex
        local index2 = currentIndex + 1
        local sample1, sample2 = frames[index1], frames[index2]
        if not sample1 or not sample2 then return end

        local t1 = sample1.time or 0
        local t2 = sample2.time or 0
        local alpha = (t1 == t2) and 0 or (accumulatedTime - t1) / (t2 - t1)
        alpha = math.clamp(alpha, 0, 1)

        local pos1, pos2 = tableToVec(sample1.position), tableToVec(sample2.position)
        local targetPosition = pos1:Lerp(pos2, alpha)
        local targetRotation = lerpAngle(sample1.rotation or 0, sample2.rotation or 0, alpha)
        local targetMoveDir = lerpVector(tableToVec(sample1.moveDirection or {x=0,y=0,z=0}), tableToVec(sample2.moveDirection or {x=0,y=0,z=0}), alpha)
        local targetVelocity = lerpVector(tableToVec(sample1.velocity or {x=0,y=0,z=0}), tableToVec(sample2.velocity or {x=0,y=0,z=0}), alpha)

        local sampleState = sample1.state or "Running"
        local frameVel = targetVelocity

        local currentToolName = sample1.tool
        if currentToolName ~= lastToolName then
            lastToolName = currentToolName
            task.defer(function()
                if currentToolName and currentToolName ~= "" then
                    local backpack = player:FindFirstChild("Backpack")
                    local tool = backpack and backpack:FindFirstChild(currentToolName)
                    if tool and humanoid then
                        humanoid:EquipTool(tool)
                    end
                else
                    if humanoid then
                        humanoid:UnequipTools()
                    end
                end
            end)
        end

        if humanoid and sample1.walkSpeed then
            humanoid.WalkSpeed = sample1.walkSpeed
        end

        if sampleState == "Running" then frameVel = Vector3.new(frameVel.X, 0, frameVel.Z) end

        if frameVel.Y > 2 and sampleState ~= "Jumping" then
            sampleState = "Jumping"
        elseif frameVel.Y < -5 and sampleState ~= "Freefall" then
            sampleState = "Freefall"
        end

        local targetCFrame = CFrame.new(targetPosition.X, targetPosition.Y + heightOffset, targetPosition.Z) * CFrame.Angles(0, targetRotation, 0)
        local targetFlipRotation = isFlipped and CFrame.Angles(0, math.pi, 0) or CFrame.new()
        currentFlipRotation = currentFlipRotation:Lerp(targetFlipRotation, FLIP_SMOOTHNESS)

        local finalTargetCFrame = targetCFrame * currentFlipRotation

        if transitionTime < TRANSITION_DURATION then
            transitionTime = transitionTime + deltaTime
            local alphaT = math.clamp(transitionTime / TRANSITION_DURATION, 0, 1)
            local smoothAlpha = math.sin(alphaT * (math.pi / 2))
            rootPart.CFrame = startTransitionCFrame:Lerp(finalTargetCFrame, smoothAlpha)
        else
            local lerpFactor = math.clamp(1 - math.exp(-20 * deltaTime), 0, 0.5)
            rootPart.CFrame = rootPart.CFrame:Lerp(finalTargetCFrame, lerpFactor)
        end

        rootPart.AssemblyLinearVelocity = frameVel
        rootPart.AssemblyAngularVelocity = Vector3.zero

        if humanoid then
            humanoid:Move(targetMoveDir, false)

            local jumpingNow = sample1.jumping or sample2.jumping or false
            if jumpingNow and not lastJumping then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
            lastJumping = jumpingNow

            if sampleState ~= lastPlaybackState and (currentTime - lastStateChangeTime) >= STATE_CHANGE_COOLDOWN then
                lastStateChangeTime = currentTime
                lastPlaybackState = sampleState
                if sampleState == "Climbing" then humanoid.PlatformStand = false end
                humanoid:ChangeState(Enum.HumanoidStateType[sampleState] or Enum.HumanoidStateType.Running)
            end
        end

        if (currentTime - lastRaycastCheck) >= RAYCAST_INTERVAL then
            lastRaycastCheck = currentTime
            local rayParams = RaycastParams.new()
            rayParams.FilterDescendantsInstances = {character}
            rayParams.FilterType = Enum.RaycastFilterType.Exclude

            local rayResult = workspace:Raycast(rootPart.Position, Vector3.new(0, -3, 0), rayParams)
            if rayResult and math.abs(rootPart.AssemblyLinearVelocity.Y) < 1 and sampleState ~= "Jumping" then
                if humanoid:GetState() ~= Enum.HumanoidStateType.Running then
                    humanoid:ChangeState(Enum.HumanoidStateType.Running)
                end
            end
        end
    end)
end

local function playSingleCheckpointFile(fileName, idx, files)
    stopPlayback(true)
    isPlaying = true

    LoadJsonAsync(fileName, function(data)
        if not data or #data == 0 then
            stopPlayback(true)
            SimpleFloatingControls.Hide()
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "JSON gagal dimuat untuk checkpoint ini.", Duration = 3 })
            return
        end

        local hrp = (character and character:FindFirstChild("HumanoidRootPart"))
        if not hrp then return end

        local nearestIndex = 1
        local nearestDist = math.huge
        local hrpPos = hrp.Position
        local nearestPoint = tableToVec(data[1].position)

        for i, frame in ipairs(data) do
            if frame.position then
                local pos = tableToVec(frame.position)
                local d = (hrpPos - pos).Magnitude
                if d < nearestDist then
                    nearestDist = d
                    nearestIndex = i
                    nearestPoint = pos
                end
            end
        end

        if nearestDist > 100 then
            DimszyHUB16:Notify({
                Title = "Auto Walk",
                Content = string.format("Di luar area (%.0f studs).", nearestDist),
                Duration = 3
            })
            stopPlayback(true)
            SimpleFloatingControls.Hide()
            return
        end

        local function startPath()
            if visualPathEnabled then
                local cpLabel = (files and files[idx] and files[idx].name) or ("CP " .. idx)
                activateVisualPath(data, cpLabel)
            end
            StartPlayback(data, function()
                DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Checkpoint selesai!", Duration = 2 })

                if isLoopingEnabled then
                    local nextIdx = idx + 1
                    if nextIdx > #files then nextIdx = 1 end
                    local nextInfo = files[nextIdx]

                    if nextInfo then
                        isPlaying = true
                        playSingleCheckpointFile(nextInfo.file, nextIdx, files)
                    else
                        SimpleFloatingControls.Hide()
                    end
                else
                    SimpleFloatingControls.Hide()
                end
            end, nearestIndex)
        end

        if nearestDist > 2 then
            local hLocal = character:FindFirstChildOfClass("Humanoid")
            if hLocal then
                walkToPoint(nearestPoint, function() startPath() end)
            else
                startPath()
            end
        else
            startPath()
        end
    end)
end

---------------------------------------------------------------------
-- Floating UI (Checkpoint/Simple)
---------------------------------------------------------------------
local function CreateFloatingAutoWalkUI1()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FloatingAutoWalkUI_Simple"
    gui.ResetOnSpawn = false
    gui.Parent = CoreGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 105, 0, 50)
    frame.Position = UDim2.new(0.5, -80, 0.60, 0)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    frame.BackgroundTransparency = 0.25
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Color3.fromRGB(50, 50, 50)
    stroke.Thickness = 1

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 5)
    layout.Parent = frame

    local DEFAULT_COLOR = Color3.fromRGB(45, 45, 45)
    local ACTIVE_COLOR = Color3.fromRGB(90, 90, 90)
    local PAUSE_COLOR = Color3.fromRGB(110, 110, 110)
    local STOP_COLOR = Color3.fromRGB(90, 90, 90)

    local function makeBtn(text)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 48, 0, 40)
        btn.BackgroundColor3 = DEFAULT_COLOR
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 16
        btn.TextColor3 = Color3.fromRGB(220, 220, 220)
        btn.TextWrapped = true
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        btn.Parent = frame
        return btn
    end

    local controlBtn = makeBtn("Stop")
    local flipBtn = makeBtn("Flip")

    local function updateControlBtnVisual(isCurrentlyPlaying, isCurrentlyPaused)
        if not controlBtn.Parent then return end
        if isCurrentlyPlaying then
            if isCurrentlyPaused then
                controlBtn.Text = "Resume"
                controlBtn.BackgroundColor3 = PAUSE_COLOR
            else
                controlBtn.Text = "Stop"
                controlBtn.BackgroundColor3 = STOP_COLOR
            end
        else
            controlBtn.Text = "Stop"
            controlBtn.BackgroundColor3 = DEFAULT_COLOR
        end
        flipBtn.BackgroundColor3 = isFlipped and ACTIVE_COLOR or DEFAULT_COLOR
        flipBtn.TextColor3 = isFlipped and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180)
    end

    controlBtn.MouseButton1Click:Connect(function()
        if isPlaying and not isPaused then
            isPaused = true
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Paused.", Duration = 1 })
        elseif isPlaying and isPaused then
            isPaused = false
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Resume.", Duration = 1 })
        else
            stopPlayback(true)
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Auto walk dihentikan.", Duration = 2 })
            SimpleFloatingControls.Hide()
            if currentMountType == "CHECKPOINT" then
                for _, otherTg in ipairs(activeUIElements) do
                    if otherTg.Type == "Toggle" and string.sub(otherTg.Title, 1, 1) ~= "S" and otherTg.CurrentValue then
                        otherTg:SetValue(false)
                    end
                end
            end
        end
        updateControlBtnVisual(isPlaying, isPaused)
    end)

    -- Monitor status (0.1 -> 0.2 detik, lebih ringan)
    task.spawn(function()
        local lastPlaying, lastPaused, lastFlipped = false, false, false
        while task.wait(0.2) do
            if isPlaying ~= lastPlaying or isPaused ~= lastPaused or isFlipped ~= lastFlipped then
                updateControlBtnVisual(isPlaying, isPaused)
                lastPlaying, lastPaused, lastFlipped = isPlaying, isPaused, isFlipped
            end
        end
    end)

    flipBtn.MouseButton1Click:Connect(function()
        if isPlaying then
            isFlipped = not isFlipped
            updateControlBtnVisual(isPlaying, isPaused)
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = isFlipped and "Flip aktif." or "Flip mati.", Duration = 1 })
        else
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Auto walk belum berjalan.", Duration = 1 })
        end
    end)

    frame.Visible = false

    return {
        Show = function()
            frame.Visible = true
            updateControlBtnVisual(isPlaying, isPaused)
        end,
        Hide = function() frame.Visible = false end,
        Reset = function() frame.Visible = false; isPaused = false; isFlipped = false end
    }
end

SimpleFloatingControls = CreateFloatingAutoWalkUI1()

---------------------------------------------------------------------
-- Floating UI (Floating V1/V2/V3)
---------------------------------------------------------------------
local function CreateFloatingAutoWalkUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FloatingAutoWalkUI_Complex"
    gui.ResetOnSpawn = false
    gui.Parent = CoreGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 170, 0, 50)
    frame.Position = UDim2.new(0.5, -80, 0.60, 0)
    frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    frame.BackgroundTransparency = 0.1
    frame.Active = true
    frame.Draggable = true
    frame.Visible = false
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Color3.fromRGB(230, 230, 230)
    stroke.Thickness = 2

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 4)
    layout.Parent = frame

    local DEFAULT_COLOR = Color3.fromRGB(45, 45, 45)
    local FLIP_ACTIVE_COLOR = Color3.fromRGB(90, 90, 90)

    local function makeBtn(text)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 48, 0, 40)
        b.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        b.Text = text
        b.Font = Enum.Font.GothamBold
        b.TextSize = 16
        b.TextColor3 = Color3.fromRGB(220, 220, 220)
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        local s = Instance.new("UIStroke", b)
        s.Color = Color3.fromRGB(120, 120, 120)
        s.Thickness = 2
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        b.Parent = frame
        return b
    end

    local SELECT = makeBtn("Play")
    local STOP   = makeBtn("Stop")
    local FLIP   = makeBtn("Flip")

    local SELECT_ON_COLOR  = Color3.fromRGB(80, 80, 80)
    local SELECT_OFF_COLOR = Color3.fromRGB(40, 40, 40)
    local selectActive = false

    STOP.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
    STOP.TextColor3 = Color3.fromRGB(255, 255, 255)

    local currentActivePath = nil
    local isFlipActive = isFlipped

    local function setSelectVisual(on)
        selectActive = on
        SELECT.BackgroundColor3 = on and SELECT_ON_COLOR or SELECT_OFF_COLOR
        SELECT.TextColor3 = on and Color3.fromRGB(255,255,255) or Color3.fromRGB(180,180,180)
        SELECT.Text = "Play"
    end

    local function setActivePathButtonColor(_) end

    local function startPlay(file, isLoopRunCycle)
        stopPlayback(false)
        isPlaying = true

        LoadJsonAsync(file, function(data)
            if not data or #data == 0 then
                stopPlayback(true)
                currentActivePath = nil
                setActivePathButtonColor(nil)
                DimszyHUB16:Notify({ Title = "Auto Walk", Content = "JSON gagal dimuat! (" .. baseURL .. file .. ")", Duration = 2 })
                if not V1_JSON_EXISTS and not V2_JSON_EXISTS and not V3_JSON_EXISTS then frame.Visible = false end
                return
            end

            local char = game:GetService("Players").LocalPlayer.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") then return end
            local hrp = char.HumanoidRootPart
            local nearestIdx = 1
            local nearestDist = math.huge
            local nearestPoint = Vector3.new()

            local isStartingNewCycle = isLoopingEnabled and isLoopRunCycle

            if isStartingNewCycle then
                nearestIdx = 1
                if data[1] and data[1].position then
                    nearestPoint = tableToVec(data[1].position)
                    nearestDist = (hrp.Position - nearestPoint).Magnitude
                end
            else
                for i, point in ipairs(data) do
                    if point.position then
                        local pos = tableToVec(point.position)
                        local dist = (hrp.Position - pos).Magnitude
                        if dist < nearestDist then
                            nearestDist = dist
                            nearestIdx = i
                            nearestPoint = pos
                        end
                    end
                end
            end

            local MAX_DIST = 60
            local NEAR_DIST = 3

            if not isStartingNewCycle and nearestDist > MAX_DIST then
                stopPlayback(true)
                currentActivePath = nil
                setActivePathButtonColor(nil)
                DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Terlalu jauh (" .. math.floor(nearestDist) .. " studs)", Duration = 3 })
                return
            end

            setActivePathButtonColor(currentActivePath)

            if visualPathEnabled then
                activateVisualPath(data, currentActivePath or "Path")
            end

            if nearestIdx == #data and not isLoopingEnabled then
                nearestIdx = 1
                nearestPoint = tableToVec(data[1].position)
            end

            local function beginPath()
                _G.__ForceStopPlayback = true
                task.wait(0.1)
                _G.__ForceStopPlayback = false
                StartPlayback(data, function()
                    if isLoopingEnabled then
                        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Looping...", Duration = 1.5 })
                        task.delay(2.5, function()
                            if isLoopingEnabled then
                                startPlay(file, true)
                            else
                                currentActivePath = nil
                                setActivePathButtonColor(nil)
                                DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Loop Dibatalkan.", Duration = 2 })
                            end
                        end)
                        return
                    end

                    stopPlayback(true)
                    currentActivePath = nil
                    setActivePathButtonColor(nil)
                    DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Selesai.", Duration = 2 })
                end, nearestIdx)
            end

            if nearestDist <= NEAR_DIST or isStartingNewCycle then
                beginPath()
            else
                local hLocal = char:FindFirstChildOfClass("Humanoid")
                if hLocal then
                    walkToPoint(nearestPoint, function() beginPath() end)
                else
                    beginPath()
                end
            end
        end)
    end

    local function beginSelectedPlay(logText)
        if not currentFloatingPath or currentFloatingPath == "" then
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Pilih route dulu di tab!", Duration = 2 })
            return false
        end
        setSelectVisual(true)
        currentActivePath = "V1"

        local fileToStart = currentFloatingPath
        if fileToStart:sub(-5) ~= ".json" and fileToStart:sub(-1) == "/" then
            baseURL = fileToStart
            fileToStart = fileToStart .. "main.json"
        end

        DimszyHUB16:Notify({ Title = "Auto Walk", Content = logText, Duration = 1.5 })
        startPlay(fileToStart, false)
        return true
    end

    SELECT.MouseButton1Click:Connect(function()
        if selectActive then
            setSelectVisual(false)
            stopPlayback(true)
            currentActivePath = nil
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Dihentikan.", Duration = 1.5 })
        else
            beginSelectedPlay("Memulai...")
        end
    end)

    STOP.MouseButton1Click:Connect(function()
        setSelectVisual(false)
        stopPlayback(true)
        currentActivePath = nil
        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Auto walk dihentikan.", Duration = 2 })
    end)

    -- KEYBIND F (PC)
    do
        local UIS = game:GetService("UserInputService")
        local isPC = UIS.KeyboardEnabled and not UIS.TouchEnabled
        if isPC then
            UIS.InputBegan:Connect(function(input, gameProcessed)
                if gameProcessed then return end
                if input.KeyCode ~= Enum.KeyCode.F then return end

                if selectActive then
                    setSelectVisual(false)
                    stopPlayback(true)
                    currentActivePath = nil
                    DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Dihentikan (F).", Duration = 1.5 })
                else
                    if not currentFloatingPath or currentFloatingPath == "" then
                        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Pilih route dulu!", Duration = 2 })
                        return
                    end
                    if not frame.Visible then frame.Visible = true end
                    beginSelectedPlay("Memulai (F)...")
                end
            end)
        end
    end

    FLIP.MouseButton1Click:Connect(function()
        isFlipped = not isFlipped
        isFlipActive = isFlipped
        FLIP.BackgroundColor3 = isFlipActive and FLIP_ACTIVE_COLOR or DEFAULT_COLOR
        FLIP.TextColor3 = isFlipActive and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180)
        DimszyHUB16:Notify({Title = "Auto Walk", Content = isFlipped and "Flip aktif." or "Flip mati.", Duration = 1})
    end)

    task.spawn(function()
        local lastPlaying = false
        while task.wait(0.2) do
            if FLIP.Parent then
                FLIP.BackgroundColor3 = isFlipped and FLIP_ACTIVE_COLOR or DEFAULT_COLOR
                FLIP.TextColor3 = isFlipped and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180)
            end
            if lastPlaying and not isPlaying then
                setSelectVisual(false)
                currentActivePath = nil
            end
            lastPlaying = isPlaying
        end
    end)

    return {
        Start = function()
            frame.Visible = true
            return beginSelectedPlay("Lanjut auto walk...")
        end,
        Show_PLAY = function()
            frame.Visible = true
            setSelectVisual(isPlaying)
            FLIP.BackgroundColor3 = isFlipped and FLIP_ACTIVE_COLOR or DEFAULT_COLOR
            FLIP.TextColor3 = isFlipped and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180)
        end,
        Hide_All = function()
            frame.Visible = false
            setSelectVisual(false)
            currentActivePath = nil
            isFlipActive = isFlipped
        end,
    }
end

FloatingUI = CreateFloatingAutoWalkUI()

---------------------------------------------------------------------
-- AUTO REJOIN (kick / disconnect / server shutdown) + lanjut auto walk
---------------------------------------------------------------------
-- Isi dengan link loader script kamu (loadstring) supaya setelah rejoin
-- script jalan sendiri. Kosong = setelah rejoin harus execute manual,
-- tapi auto walk tetap otomatis lanjut begitu di-execute.
local DIMZ_LOADER_URL = ""

local autoRejoinEnabled = false
local lastRouteLabel = nil
local RESUME_FILE = "DIMZHUB/resume.json"
local rejoinBusy = false

local function writeResume()
    pcall(function()
        if isfolder and not isfolder("DIMZHUB") then makefolder("DIMZHUB") end
        writefile(RESUME_FILE, HttpService:JSONEncode({
            placeId = placeId,
            mount = currentMountName,
            route = lastRouteLabel,
            loop = isLoopingEnabled,
            playing = (isPlaying or isLoopingActive) and true or false,
            rejoin = true,
            t = os.time(),
        }))
    end)
end

local function readResume()
    local data = nil
    pcall(function()
        if isfile and isfile(RESUME_FILE) then
            data = HttpService:JSONDecode(readfile(RESUME_FILE))
            delfile(RESUME_FILE)
        end
    end)
    if type(data) ~= "table" then return nil end
    if data.placeId ~= placeId then return nil end
    if not data.t or os.time() - data.t > 15 * 60 then return nil end
    return data
end

local function doAutoRejoin(reason)
    if not autoRejoinEnabled or rejoinBusy then return end
    rejoinBusy = true
    writeResume()
    local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
    if q and DIMZ_LOADER_URL ~= "" then
        pcall(q, 'repeat task.wait() until game:IsLoaded()\nloadstring(game:HttpGet("' .. DIMZ_LOADER_URL .. '"))()')
    end
    pcall(function()
        DimszyHUB16:Notify({ Title = "🔁 Auto Rejoin", Content = "Terputus (" .. tostring(reason):sub(1, 60) .. "). Rejoin...", Duration = 5 })
    end)
    task.spawn(function()
        task.wait(3)
        local tries = 0
        while tries < 20 do
            tries = tries + 1
            pcall(function()
                if #Players:GetPlayers() <= 1 then
                    TeleportService:Teleport(placeId, player)
                else
                    TeleportService:TeleportToPlaceInstance(placeId, jobId, player)
                end
            end)
            task.wait(8)
            -- server lama mati / penuh -> masuk server mana saja
            pcall(function() TeleportService:Teleport(placeId, player) end)
            task.wait(10)
        end
        rejoinBusy = false
    end)
end

pcall(function()
    game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)
        if msg and msg ~= "" then doAutoRejoin(msg) end
    end)
end)
pcall(function()
    local overlay = CoreGui:WaitForChild("RobloxPromptGui", 10)
    overlay = overlay and overlay:WaitForChild("promptOverlay", 10)
    if overlay then
        overlay.ChildAdded:Connect(function(child)
            if child.Name == "ErrorPrompt" then doAutoRejoin("Disconnected") end
        end)
    end
end)

local function getServerLink()
    return "https://www.roblox.com/games/" .. placeId .. "/" .. jobId
end

local function rejoinServer()
    TeleportService:TeleportToPlaceInstance(placeId, jobId, player)
end

-------------------------------------------------------
-- ISI SEMUA TAB (dibuat bertahap supaya tidak freeze)
--------------------------------------------------------
local function step(fn)
    local ok, err = pcall(fn)
    if not ok then
        warn("[DIMZHUB] Tab step error: " .. tostring(err))
        pcall(function()
            DimszyHUB16:Notify({ Title = "Tab Error", Content = tostring(err):sub(1, 120), Duration = 6 })
        end)
    end
    RunService.Heartbeat:Wait()
    task.wait(0.06) -- napas buat render
    RunService.Heartbeat:Wait()
end

local function CreateAllTabContent()

-- TAB AUTO WALK (dibangun paling akhir, nunggu mount config)
local function buildWalkTab()
Tabs.WalkTab:Section({ Title = "Auto Walk Settings" })

Tabs.WalkTab:Toggle({
    Title = "Bypass AFK",
    Desc = "Mencegah kick AFK otomatis.",
    Type = "Checkbox",
    Default = false,
    Callback = function(v)
        if v then
            if not antiAfkConnection then
                antiAfkConnection = game:GetService("Players").LocalPlayer.Idled:Connect(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
                DimszyHUB16:Notify({ Title = "Anti AFK", Content = "Aktif.", Duration = 2 })
            end
        else
            if antiAfkConnection then antiAfkConnection:Disconnect() antiAfkConnection = nil DimszyHUB16:Notify({ Title = "Anti AFK", Content = "Nonaktif.", Duration = 2 }) end
        end
    end
})

local loopToggleRef
loopToggleRef = Tabs.WalkTab:Toggle({
    Title = "Auto Loop",
    Desc = "Mengulang auto walk secara otomatis.",
    Default = false,
    Callback = function(v)
        isLoopingEnabled = v
        if not v then isLoopingActive = false end
        DimszyHUB16:Notify({ Title = "Loop", Content = v and "Loop Aktif." or "Loop Mati.", Duration = 2 })
    end
})

local rejoinToggleRef
rejoinToggleRef = Tabs.WalkTab:Toggle({
    Title = "🔁 Auto Rejoin",
    Desc = "Kalau ter-kick / disconnect / server mati, otomatis masuk lagi lalu auto walk lanjut dari CP terdekat.",
    Default = false,
    Callback = function(v)
        autoRejoinEnabled = v
        DimszyHUB16:Notify({ Title = "Auto Rejoin", Content = v and "Aktif." or "Mati.", Duration = 2 })
    end
})

Tabs.WalkTab:Divider({ Title = "Visual Path" })

Tabs.WalkTab:Toggle({
    Title = "🗺 Tampilkan Visual Path",
    Desc = "Menampilkan jalur (node + beam) di dunia sesuai JSON yang sedang di-play.",
    Default = false,
    Callback = function(v)
        visualPathEnabled = v
        if v then
            if isPlaying and currentVisualPathData then
                activateVisualPath(currentVisualPathData, currentVisualPathName)
            elseif isPlaying then
                DimszyHUB16:Notify({ Title = "Visual Path", Content = "Aktif! Jalur akan muncul saat Auto Walk dimulai.", Duration = 2.5 })
            else
                DimszyHUB16:Notify({ Title = "Visual Path ON", Content = "Jalur akan tampil otomatis saat Auto Walk dimulai (V1/V2/V3 atau Checkpoint).", Duration = 3 })
            end
        else
            deactivateVisualPath()
            DimszyHUB16:Notify({ Title = "Visual Path OFF", Content = "Visualisasi jalur dihapus.", Duration = 2 })
        end
    end
})

Tabs.WalkTab:Dropdown({
    Title = "🎨 Warna Visual Path",
    Desc = "Pilih warna jalur. RGB = pelangi berjalan.",
    Values = VP_COLOR_NAMES,
    Value = "RGB",
    Callback = function(v)
        if type(v) == "table" then v = v[1] end
        visualPathColorMode = v or "RGB"
    end
})

Tabs.WalkTab:Button({
    Title = "🗑 Hapus Visual Path",
    Desc = "Hapus semua node dan beam visual path dari dunia.",
    Callback = function()
        deactivateVisualPath()
        DimszyHUB16:Notify({ Title = "Visual Path", Content = "Visual path dihapus.", Duration = 2 })
    end
})

Tabs.WalkTab:Slider({
    Title = "Speed",
    Desc = "Atur kecepatan auto walk.",
    IsTooltip = true,
    IsTextbox = true,
    Step = 0.10,
    Value = {Min=0.5,Max=1.5,Default=1},
    Callback = function(v) playbackSpeed = v end
})

Tabs.WalkTab:Divider({ Title = "Select Mount" })

local selectedRoutePath = nil
local selectedRouteBase = nil
local routeDropdownRef = nil

local function getMountPaths(v, v_file)
    local fullPath = ""
    local bURL = ""
    if v and v ~= "" then
        if v_file then
            local fileName = v_file ~= "" and v_file or "main.json"
            fullPath = v .. fileName
            bURL = v
        else
            if v:sub(-5) == ".json" then
                fullPath = v
                bURL = getDirectoryPath(v)
            elseif v:sub(-1) == "/" then
                fullPath = v .. "main.json"
                bURL = v
            else
                fullPath = v
                bURL = getDirectoryPath(v)
            end
        end
    end
    return fullPath, bURL
end

local routeValues = {"(Pilih mount dulu)"}
routeDropdownRef = Tabs.WalkTab:Dropdown({
    Title = "Pilih Route",
    Values = routeValues,
    Callback = function(selected)
        if selected == "(Pilih mount dulu)" or selected == "Tidak ada route" then
            selectedRoutePath = nil
            selectedRouteBase = nil
            return
        end

        local whichV = selected:match("^(V%d)")
        local mountConfig = FloatingMounts[currentMountName]
        if not mountConfig then return end

        if whichV == "V1" then
            selectedRoutePath, selectedRouteBase = getMountPaths(mountConfig.v1, mountConfig.v1_file)
            V1_JSON_EXISTS = true
            V2_JSON_EXISTS = false
        elseif whichV == "V2" then
            selectedRoutePath, selectedRouteBase = getMountPaths(mountConfig.v2, mountConfig.v2_file)
            V1_JSON_EXISTS = false
            V2_JSON_EXISTS = true
        elseif whichV == "V3" then
            selectedRoutePath, selectedRouteBase = getMountPaths(mountConfig.v3, mountConfig.v3_file)
            V1_JSON_EXISTS = false
            V2_JSON_EXISTS = false
            V3_JSON_EXISTS = true
        end

        currentFloatingPath = selectedRoutePath
        baseURL = selectedRouteBase or ""
        lastRouteLabel = selected

        DimszyHUB16:Notify({ Title = "Route Dipilih", Content = selected .. " siap digunakan.", Duration = 1.5 })
    end
})

function updateControlUI()
    for _, elem in ipairs(activeUIElements) do
        pcall(function()
            if elem.Type == "Toggle" and elem.CurrentValue then
                stopPlayback(true)
                elem:SetValue(false)
            end
            if elem.Remove then elem:Remove() elseif elem.Destroy then elem:Destroy() end
        end)
    end
    activeUIElements = {}

    currentFloatingPath = nil
    selectedRoutePath = nil
    selectedRouteBase = nil

    FloatingUI.Hide_All()
    SimpleFloatingControls.Hide()
    stopPlayback(true)

    if currentMountType == "FLOATING" then
        local mountConfig = FloatingMounts[currentMountName]
        if not mountConfig then return end

        local fullPathV1 = getMountPaths(mountConfig.v1, mountConfig.v1_file)
        local fullPathV2 = getMountPaths(mountConfig.v2, mountConfig.v2_file)
        local fullPathV3 = getMountPaths(mountConfig.v3, mountConfig.v3_file)

        V1_JSON_EXISTS = false
        V2_JSON_EXISTS = false
        V3_JSON_EXISTS = false

        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Mengecek route tersedia...", Duration = 1 })

        CheckFileOnly(fullPathV1, function(e1)
            V1_JSON_EXISTS = e1
            CheckFileOnly(fullPathV2, function(e2)
                V2_JSON_EXISTS = e2
                CheckFileOnly(fullPathV3, function(e3)
                    V3_JSON_EXISTS = e3

                    for _, elem in ipairs(activeUIElements) do
                        pcall(function()
                            if elem.Remove then elem:Remove() elseif elem.Destroy then elem:Destroy() end
                        end)
                    end
                    activeUIElements = {}

                    local routeList = {}
                    if e1 and fullPathV1 ~= "" then table.insert(routeList, "V1 — " .. (mountConfig.v1 or "jalur 1")) end
                    if e2 and fullPathV2 ~= "" then table.insert(routeList, "V2 — " .. (mountConfig.v2 or "jalur 2")) end
                    if e3 and fullPathV3 ~= "" then table.insert(routeList, "V3 — " .. (mountConfig.v3 or "jalur 3")) end

                    if #routeList == 0 then
                        pcall(function() routeDropdownRef:Refresh({"Tidak ada route"}) end)
                        local p = Tabs.WalkTab:Paragraph({ Title = "❌ Tidak Ada Route", Desc = "JSON tidak ditemukan di server." })
                        table.insert(activeUIElements, p)
                    else
                        pcall(function() routeDropdownRef:Refresh(routeList) end)
                        local firstRoute = routeList[1]
                        pcall(function() routeDropdownRef:Select(firstRoute) end)

                        local selectToggle
                        selectToggle = Tabs.WalkTab:Toggle({
                            Title = "Select Auto Walk",
                            Desc = "Aktifkan untuk munculkan kontrol PLAY / STOP / FLIP",
                            Default = false,
                            Callback = function(v)
                                if v then
                                    if not selectedRoutePath or selectedRoutePath == "" then
                                        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Pilih route dulu!", Duration = 2 })
                                        task.defer(function() pcall(function() selectToggle:SetValue(false) end) end)
                                        return
                                    end
                                    currentFloatingPath = selectedRoutePath
                                    baseURL = selectedRouteBase or ""
                                    FloatingUI.Show_PLAY()
                                else
                                    stopPlayback(true)
                                    FloatingUI.Hide_All()
                                end
                            end
                        })
                        table.insert(activeUIElements, selectToggle)
                    end
                end)
            end)
        end)

    elseif currentMountType == "CHECKPOINT" then
        pcall(function() routeDropdownRef:Refresh({"(Checkpoint mode)"}) end)

        local showControlsToggle = Tabs.WalkTab:Toggle({
            Title = "Show Floating Controls",
            Default = false,
            Callback = function(v)
                FloatingUI.Hide_All()
                SimpleFloatingControls.Hide()
                if v then
                    SimpleFloatingControls.Show()
                    DimszyHUB16:Notify({ Title = "Controls", Content = "Simple Floating Controls Aktif.", Duration = 2 })
                end
            end
        })
        table.insert(activeUIElements, showControlsToggle)

        local mData = CheckpointMounts[currentMountName]
        if mData and mData.files then
            for i, info in ipairs(mData.files) do
                local tg
                tg = Tabs.WalkTab:Toggle({
                    Title = info.name,
                    Default = false,
                    Callback = function(v)
                        if v and showControlsToggle.CurrentValue == false then
                            showControlsToggle:SetValue(true)
                        end
                        for _, otherTg in ipairs(activeUIElements) do
                            if otherTg.Type == "Toggle" and otherTg ~= tg and otherTg ~= showControlsToggle and otherTg.CurrentValue then
                                otherTg:SetValue(false)
                            end
                        end
                        if not v then
                            stopPlayback(true)
                            return
                        end
                        task.wait(0.05)
                        playSingleCheckpointFile(info.file, i, mData.files)
                    end
                })
                table.insert(activeUIElements, tg)
            end
        end

        local stopBtn = Tabs.WalkTab:Button({
            Title = "Stop Auto Walk",
            Callback = function()
                stopPlayback(true)
                SimpleFloatingControls.Hide()
                for _, otherTg in ipairs(activeUIElements) do
                    if otherTg.Type == "Toggle" and string.sub(otherTg.Title, 1, 1) ~= "S" and otherTg.CurrentValue then
                        otherTg:SetValue(false)
                    end
                end
                DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Auto walk dihentikan.", Duration = 2 })
            end
        })
        table.insert(activeUIElements, stopBtn)
    end
end

local dropdownItems = {}
for name, cfg in pairs(FloatingMounts) do
    local hasPath = (cfg.v1 and cfg.v1 ~= "") or (cfg.v2 and cfg.v2 ~= "")
    if hasPath then table.insert(dropdownItems, name) end
end
for name, cfg in pairs(CheckpointMounts) do
    local hasPath = (cfg.path and cfg.path ~= "") or (cfg.files and #cfg.files > 0)
    if hasPath then table.insert(dropdownItems, name) end
end
table.sort(dropdownItems)
if #dropdownItems == 0 then dropdownItems = {"Memuat mount..."} end

local mountDropdown = Tabs.WalkTab:Dropdown({
    Title = "Pilih Jenis Mount",
    Values = dropdownItems,
    SearchBarEnabled = true,
    Callback = function(selectedMount)
        if selectedMount == "Memuat mount..." then return end
        currentMountName = selectedMount

        if FloatingMounts[selectedMount] then
            currentMountType = "FLOATING"
            local mountConfig = FloatingMounts[selectedMount]

            baseURL = (mountConfig.v1 and mountConfig.v1 ~= "") and mountConfig.v1
                   or (mountConfig.v2 and mountConfig.v2 ~= "") and mountConfig.v2
                   or ""

            -- PRE-CACHE di background (bertahap)
            task.spawn(function()
                local function precache(path)
                    if not path or path == "" then return end
                    if JsonCache[path] then return end
                    local url = getSecureURL(path)
                    local ok, res = pcall(function() return game:HttpGet(url) end)
                    if ok and res and type(res) == "string" and res:len() > 10 then
                        local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
                        if ok2 and type(data) == "table" then
                            JsonCache[path] = data
                        end
                    end
                end
                for _, key in ipairs({"v1", "v2", "v3"}) do
                    local p = mountConfig[key]
                    if p and p ~= "" then
                        if p:sub(-5) ~= ".json" and p:sub(-1) == "/" then p = p .. "main.json" end
                        precache(p)
                        task.wait(0.5)
                    end
                end
            end)

        elseif CheckpointMounts[selectedMount] then
            currentMountType = "CHECKPOINT"
            baseURL = CheckpointMounts[selectedMount].path
        end

        DimszyHUB16:Notify({ Title = "Mount Dipilih", Content = "Mount " .. currentMountName .. " telah diatur.", Duration = 1.5 })

        stopPlayback(true)
        updateControlUI()
    end
})

-- isi daftar mount begitu config selesai di-download (UI tidak nunggu)
task.spawn(function()
    local t = 0
    while not mountConfigLoaded and t < 20 do task.wait(0.25); t = t + 0.25 end
    if not mountConfigLoaded then return end
    local items = {}
    for name, cfg in pairs(FloatingMounts) do
        if (cfg.v1 and cfg.v1 ~= "") or (cfg.v2 and cfg.v2 ~= "") then table.insert(items, name) end
    end
    for name, cfg in pairs(CheckpointMounts) do
        if (cfg.path and cfg.path ~= "") or (cfg.files and #cfg.files > 0) then table.insert(items, name) end
    end
    table.sort(items)
    pcall(function() mountDropdown:Refresh(items) end)

    local function selectMount(name)
        pcall(function() mountDropdown:Select(name) end) -- WindUI memanggil callback (async)
        local w = 0
        while currentMountName ~= name and w < 3 do task.wait(0.1); w = w + 0.1 end
    end

    -- A) lanjut setelah auto rejoin
    local resume = readResume()
    if resume and resume.mount and (FloatingMounts[resume.mount] or CheckpointMounts[resume.mount]) then
        autoRejoinEnabled = true
        pcall(function() rejoinToggleRef:Set(true) end)
        if resume.loop then
            isLoopingEnabled = true
            pcall(function() loopToggleRef:Set(true) end)
        end
        selectMount(resume.mount)
        if resume.playing and FloatingMounts[resume.mount] then
            local w = 0
            while (not currentFloatingPath or currentFloatingPath == "") and w < 20 do task.wait(0.5); w = w + 0.5 end
            if resume.route and lastRouteLabel ~= resume.route then
                pcall(function() routeDropdownRef:Select(resume.route) end)
                task.wait(0.3)
            end
            local char = player.Character or player.CharacterAdded:Wait()
            char:WaitForChild("HumanoidRootPart", 15)
            task.wait(3)
            if currentFloatingPath and currentFloatingPath ~= "" then
                DimszyHUB16:Notify({ Title = "🔁 Auto Rejoin", Content = "Lanjut auto walk " .. resume.mount .. " dari CP terdekat.", Duration = 4 })
                FloatingUI.Start()
            end
        end
        return
    end

    -- B) auto pilih mount sesuai game yang sedang dimainkan
    if currentMountName then return end
    local gameName = ""
    pcall(function() gameName = game:GetService("MarketplaceService"):GetProductInfo(placeId).Name or "" end)
    local function norm(x)
        x = tostring(x or ""):lower():gsub("[^%w]", "")
        x = x:gsub("mount", ""):gsub("gunung", "")
        return x
    end
    local g = norm(gameName)
    local best, bestLen = nil, 0
    for _, name in ipairs(items) do
        local cfg = FloatingMounts[name] or CheckpointMounts[name] or {}
        local hit = false
        if cfg.placeId == placeId then hit = true end
        if type(cfg.placeIds) == "table" then
            for _, id in ipairs(cfg.placeIds) do if id == placeId then hit = true end end
        end
        local n = norm(name)
        if hit then best, bestLen = name, 999 break end
        if #n >= 3 and g:find(n, 1, true) and #n > bestLen then best, bestLen = name, #n end
    end
    if best then
        selectMount(best)
        DimszyHUB16:Notify({ Title = "🎯 Auto Pilih Mount", Content = "Map terdeteksi: " .. best, Duration = 3 })
    end
end)
end

-- AUTO WALK dibangun PERTAMA (tab yang paling sering dipakai), tidak nunggu config
step(buildWalkTab)

-- MAIN TAB
step(function()
Tabs.MainTab:Section({ Title = "Server Info", TextSize = 20 })
Tabs.MainTab:Divider()

local placeName = "Unknown"
local placeNameParagraph = Tabs.MainTab:Paragraph({ Title = "Game Mode", Desc = "Loading..." })
task.spawn(function()
    local success, productInfo = pcall(function()
        return MarketplaceService:GetProductInfo(placeId)
    end)
    if success and productInfo then
        placeName = productInfo.Name
        pcall(function() placeNameParagraph:Set("Desc", placeName) end)
    end
end)

Tabs.MainTab:Button({
    Title = "Copy Server Link",
    Desc = "Copy the current server's join link",
    Icon = "link",
    Callback = function()
        pcall(function() setclipboard(getServerLink()) end)
        DimszyHUB16:Notify({ Icon = "link", Title = "Link Copied", Content = "The server invite link has been copied to your clipboard", Duration = 3 })
    end
})

Tabs.MainTab:Paragraph({ Title = "Current Players", Desc = #Players:GetPlayers() .. " / " .. Players.MaxPlayers })
Tabs.MainTab:Paragraph({ Title = "Server ID", Desc = jobId })
Tabs.MainTab:Paragraph({ Title = "Place ID", Desc = tostring(placeId) })

Tabs.MainTab:Section({ Title = "Server Tools", TextSize = 20 })
Tabs.MainTab:Divider()

Tabs.MainTab:Button({
    Title = "Rejoin",
    Desc = "Rejoin the current place",
    Icon = "refresh-cw",
    Callback = function() rejoinServer() end
})

local PlaceId = game.PlaceId
local function FetchServers()
    local Cursor = nil
    local Servers = {}
    repeat
        local URL = "https://games.roblox.com/v1/games/" .. tostring(PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
        if Cursor then URL = URL .. "&cursor=" .. Cursor end
        local ok, Response = pcall(function() return game:HttpGet(URL) end)
        if not ok or not Response then break end
        local ok2, Data = pcall(function() return HttpService:JSONDecode(Response) end)
        if ok2 and Data and Data.data then for _, server in ipairs(Data.data) do table.insert(Servers, server) end end
        if ok2 and Data then Cursor = Data.nextPageCursor else Cursor = nil end
        task.wait(0.3)
    until Cursor == nil
    return Servers
end
local function CreateServerButtons()
    local targetTab = Tabs.MainTab
    if targetTab.Clear then pcall(function() targetTab:Clear() end) end
    local Loading = targetTab:Paragraph({ Title = "🔍 Mencari Server...", Content = "Mengambil data server..." })
    local allServers = FetchServers()
    pcall(function() Loading:Set("Content", "") end)
    local ListSection = targetTab:Section({ Title = "Server Result" })
    if #allServers == 0 then ListSection:Paragraph({ Title = "❌ Tidak ada server!", Content = "API mungkin down." }) return end
    for _, server in ipairs(allServers) do
        local playing = tonumber(server.playing) or 0
        local maxPlayers = tonumber(server.maxPlayers) or 1
        local isSafe = playing <= (maxPlayers / 2)
        local emoji = isSafe and "🟢" or "🟥"
        local name = string.format("%s Server [%s/%s] - %s", emoji, playing, maxPlayers, isSafe and "Safe" or "No Safe")
        ListSection:Button({
            Title = name,
            Callback = function() game:GetService("TeleportService"):TeleportToPlaceInstance(PlaceId, server.id) end
        })
    end
end

Tabs.MainTab:Button({
    Title = "Find Server",
    Desc = "Finding a Server inside your game",
    Icon = "server",
    Callback = function() task.spawn(CreateServerButtons) end
})
end)

-- SETTINGS TAB
step(function()
Tabs.SettingsTab:Section({ Title = "Settings", TextSize = 40 })
Tabs.SettingsTab:Section({ Title = "Personalize", TextSize = 20 })
Tabs.SettingsTab:Divider()

local themes = {}
for themeName, _ in pairs(DimszyHUB16:GetThemes()) do table.insert(themes, themeName) end
table.sort(themes)

local canChangeTheme = true
local canChangeDropdown = true

local ThemeDropdown = Tabs.SettingsTab:Dropdown({
    Title = "THEME_SELECT",
    Values = themes,
    SearchBarEnabled = true,
    MenuWidth = 280,
    Value = "Dark",
    Callback = function(theme)
        if canChangeDropdown then
            canChangeTheme = false
            DimszyHUB16:SetTheme(theme)
            canChangeTheme = true
        end
    end
})

Tabs.SettingsTab:Slider({
    Title = "TRANSPARENCY",
    IsTooltip = true,
    IsTextbox = true,
    Value = { Min = 0, Max = 1, Default = 0.2, Step = 0.1 },
    Callback = function(value)
        DimszyHUB16.TransparencyValue = tonumber(value)
        Window:ToggleTransparency(tonumber(value) > 0)
    end
})

local ThemeToggle = Tabs.SettingsTab:Toggle({
    Title = "Enable Dark Mode",
    Desc = "Use dark color theme",
    Value = false,
    Callback = function(state)
        if canChangeTheme then
            local newTheme = state and "Dark" or "Light"
            DimszyHUB16:SetTheme(newTheme)
            if canChangeDropdown then ThemeDropdown:Select(newTheme) end
        end
    end
})

DimszyHUB16:OnThemeChange(function(theme)
    canChangeTheme = false
    ThemeToggle:Set(theme == "Dark")
    canChangeTheme = true
end)

Tabs.SettingsTab:Section({ Title = "UI Scale", TextSize = 20 })
Tabs.SettingsTab:Divider()

Tabs.SettingsTab:Slider({
    Title = "UI Size (HP = 0.7, PC = 1.0)",
    IsTooltip = true,
    IsTextbox = true,
    Value = { Min = 0.5, Max = 1.5, Default = 1.05, Step = 0.05 },
    Callback = function(v)
        if Window then Window:SetUIScale(tonumber(v)) end
    end
})

Tabs.SettingsTab:Section({ Title = "Keybind Settings", TextSize = 20 })
Tabs.SettingsTab:Section({ Title = "Change toggle key for GUI", TextSize = 16, TextTransparency = 0.25 })
Tabs.SettingsTab:Divider()

Tabs.SettingsTab:Keybind({
    Flag = "keybind ui toggles",
    Title = "Keybind",
    Desc = "Keybind to open ui",
    Value = initialKeyName,
    Callback = function(v)
        local keyCode = Enum.KeyCode[v]
        Window:SetToggleKey(keyCode)
        saveKeybind(keyCode)
    end
})
end)

-- SPOOF IDENTITY TAB
-- Cara baru: hook UserInputService / GuiService + ganti argumen device di remote
-- milik game sendiri, jadi deteksi device game ikut "tertipu". Ikon biasanya
-- dicek saat join, jadi pakai tombol "Spoof + Rejoin" supaya ikon berubah.
local DIMZ_SPOOF_HOOK = [==[
local g = (getgenv and getgenv()) or _G
if g.__DIMZ_SPOOF_HOOKED then return end
local ncc = newcclosure or function(f) return f end
local isMe = checkcaller or function() return false end
local getNC = getnamecallmethod

-- pakai hookmetamethod kalau ada, kalau tidak coba getrawmetatable
local hookMM = hookmetamethod
if not hookMM and getrawmetatable then
    hookMM = function(obj, name, fn)
        local mt = getrawmetatable(obj)
        local old = mt[name]
        if setreadonly then setreadonly(mt, false) elseif make_writeable then make_writeable(mt) end
        mt[name] = fn
        if setreadonly then setreadonly(mt, true) end
        return old
    end
end
if not hookMM or not getNC then return end
g.__DIMZ_SPOOF_HOOKED = true

local UIS = game:GetService("UserInputService")
local GS = game:GetService("GuiService")
local PI = nil
pcall(function() PI = Enum.PreferredInput end)

local P = {
    PC = { Touch=false, Keyboard=true, Mouse=true, Gamepad=false, Accel=false, Gyro=false, VR=false,
           Platform=Enum.Platform.Windows, Last=Enum.UserInputType.MouseMovement, Ten=false,
           Pref = PI and PI.KeyboardAndMouse, Word = { pc="PC", desktop="Desktop", computer="Computer", keyboard="Keyboard", keyboardmouse="KeyboardMouse", windows="Windows", mobile="PC", phone="PC", touch="Keyboard", android="PC", ios="PC", iphone="PC", ipad="PC", tablet="PC", console="PC", gamepad="Keyboard", controller="Keyboard", xbox="PC", playstation="PC", mac="PC", macos="PC", touchscreen="Keyboard" } },
    Android = { Touch=true, Keyboard=false, Mouse=false, Gamepad=false, Accel=true, Gyro=true, VR=false,
           Platform=Enum.Platform.Android, Last=Enum.UserInputType.Touch, Ten=false,
           Pref = PI and PI.Touch, Word = { pc="Mobile", desktop="Mobile", computer="Mobile", keyboard="Touch", keyboardmouse="Touch", windows="Android", mobile="Mobile", phone="Phone", touch="Touch", android="Android", ios="Android", iphone="Android", ipad="Phone", tablet="Phone", console="Mobile", gamepad="Touch", controller="Touch", xbox="Android", playstation="Android", mac="Android", macos="Android", touchscreen="Touchscreen" } },
    iOS = { Touch=true, Keyboard=false, Mouse=false, Gamepad=false, Accel=true, Gyro=true, VR=false,
           Platform=Enum.Platform.IOS, Last=Enum.UserInputType.Touch, Ten=false,
           Pref = PI and PI.Touch, Word = { pc="Tablet", desktop="Tablet", computer="Tablet", keyboard="Touch", keyboardmouse="Touch", windows="iOS", mobile="Tablet", phone="Tablet", touch="Touch", android="iOS", ios="iOS", iphone="iPad", ipad="iPad", tablet="Tablet", console="Tablet", gamepad="Touch", controller="Touch", xbox="iOS", playstation="iOS", mac="iOS", macos="iOS", touchscreen="Touchscreen" } },
    Gamepad = { Touch=false, Keyboard=false, Mouse=false, Gamepad=true, Accel=false, Gyro=false, VR=false,
           Platform=Enum.Platform.XBoxOne, Last=Enum.UserInputType.Gamepad1, Ten=true,
           Pref = PI and PI.Gamepad, Word = { pc="Console", desktop="Console", computer="Console", keyboard="Gamepad", keyboardmouse="Gamepad", windows="Xbox", mobile="Console", phone="Console", touch="Gamepad", android="Xbox", ios="Xbox", iphone="Console", ipad="Console", tablet="Console", console="Console", gamepad="Gamepad", controller="Controller", xbox="Xbox", playstation="PlayStation", mac="Xbox", macos="Xbox", touchscreen="Gamepad" } },
}

local function matchCase(orig, rep)
    if orig == orig:lower() then return rep:lower() end
    if orig == orig:upper() then return rep:upper() end
    return rep
end

local function fixValue(v, prof, depth)
    local t = typeof(v)
    if t == "string" then
        local r = prof.Word[v:lower()]
        if r then return matchCase(v, r), true end
    elseif t == "EnumItem" then
        if v.EnumType == Enum.Platform then return prof.Platform, true end
        if v.EnumType == Enum.UserInputType and (v == Enum.UserInputType.Touch or v == Enum.UserInputType.Keyboard
            or v == Enum.UserInputType.MouseMovement or v.Name:find("Gamepad")) then
            return prof.Last, true
        end
        if PI and v.EnumType == PI and prof.Pref then return prof.Pref, true end
    elseif t == "table" and depth < 2 then
        local copy, changed = {}, false
        for k, val in pairs(v) do
            local nv, c = fixValue(val, prof, depth + 1)
            copy[k] = nv
            if c then changed = true end
        end
        if changed then return copy, true end
    end
    return v, false
end

local idxMap = {
    TouchEnabled="Touch", KeyboardEnabled="Keyboard", MouseEnabled="Mouse", GamepadEnabled="Gamepad",
    AccelerometerEnabled="Accel", GyroscopeEnabled="Gyro", VREnabled="VR", PreferredInput="Pref",
}

local oldIndex
oldIndex = hookMM(game, "__index", ncc(function(self, key)
    local prof = P[g.DIMZ_SPOOF or ""]
    if prof and self == UIS and not isMe() then
        local f = idxMap[key]
        if f and prof[f] ~= nil then return prof[f] end
    end
    return oldIndex(self, key)
end))

local oldNamecall
oldNamecall = hookMM(game, "__namecall", ncc(function(self, ...)
    local prof = P[g.DIMZ_SPOOF or ""]
    if prof and not isMe() then
        local m = getNC()
        if self == UIS then
            if m == "GetPlatform" then return prof.Platform end
            if m == "GetLastInputType" then return prof.Last end
        elseif self == GS then
            if m == "IsTenFootInterface" then return prof.Ten end
        elseif m == "FireServer" or m == "InvokeServer" then
            local args = table.pack(...)
            local changed = false
            for i = 1, args.n do
                local nv, c = fixValue(args[i], prof, 0)
                if c then args[i] = nv; changed = true end
            end
            if changed then return oldNamecall(self, table.unpack(args, 1, args.n)) end
        end
    end
    return oldNamecall(self, ...)
end))
]==]

step(function()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local UIS = game:GetService("UserInputService")
    local genv = (getgenv and getgenv()) or _G

    local function detectRealDevice()
        if UIS.GamepadEnabled and not UIS.TouchEnabled then return "Gamepad" end
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then return "Android" end
        return "PC"
    end
    local realDevice = detectRealDevice()

    local DEVICE_STRINGS = {
        PC      = "PC",
        Android = "Mobile",
        iOS     = "Mobile",
        Gamepad = "Console",
    }

    local DEVICE_LOGO = {
        PC      = "🖥️ PC",
        Android = "🤖 Android",
        Mobile  = "🤖 Android",
        iOS     = "🍎 iOS / Tablet",
        Gamepad = "🎮 PAD",
    }

    local hookOk = false
    local function installHook()
        if hookOk then return true end
        local fn = loadstring and loadstring(DIMZ_SPOOF_HOOK)
        if fn then
            local ok = pcall(fn)
            hookOk = ok and genv.__DIMZ_SPOOF_HOOKED == true
        end
        return hookOk
    end

    -- lapor ulang ke remote yang jelas soal device (nama: device / platform)
    local function reportDevice(deviceKey)
        local word = DEVICE_STRINGS[deviceKey] or "PC"
        for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
            local n = obj.Name:lower()
            if n:find("device") or n:find("platform") then
                if obj:IsA("RemoteEvent") or obj:IsA("UnreliableRemoteEvent") then
                    pcall(function() obj:FireServer(word) end)
                elseif obj:IsA("RemoteFunction") then
                    task.spawn(function() pcall(function() obj:InvokeServer(word) end) end)
                end
            end
        end
    end

    local function applySpoof(deviceKey)
        genv.DIMZ_SPOOF = deviceKey
        local hooked = installHook()
        task.spawn(function() reportDevice(deviceKey) end)
        DimszyHUB16:Notify({
            Title = "Device Spoof",
            Content = (hooked and "✅ Spoof " or "⚠️ Executor tidak support hook, spoof terbatas: ")
                .. DEVICE_LOGO[deviceKey] .. ". Kalau ikon belum ganti, tekan Spoof + Rejoin.",
            Duration = 4
        })
    end

    local function spoofAndRejoin(deviceKey)
        genv.DIMZ_SPOOF = deviceKey
        installHook()
        local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
        if not q then
            DimszyHUB16:Notify({ Title = "Device Spoof", Content = "Executor tidak support queue_on_teleport.", Duration = 4 })
            return
        end
        pcall(q, "getgenv().DIMZ_SPOOF = " .. string.format("%q", deviceKey) .. "\n" .. DIMZ_SPOOF_HOOK)
        DimszyHUB16:Notify({ Title = "Device Spoof", Content = "Rejoin dengan spoof " .. DEVICE_LOGO[deviceKey] .. "...", Duration = 3 })
        task.wait(1)
        pcall(rejoinServer)
    end

    local function resetSpoof()
        genv.DIMZ_SPOOF = nil
        task.spawn(function() reportDevice(realDevice) end)
        DimszyHUB16:Notify({
            Title = "Device Spoof",
            Content = "Device dikembalikan ke " .. DEVICE_LOGO[realDevice] .. " (" .. realDevice .. ")",
            Duration = 3
        })
    end

    local selectedSpoof = "PC"

    local SpoofIdentityTab = Window:Tab({ Title = "SPOOF IDENTITY", Icon = "smartphone" })

    SpoofIdentityTab:Section({ Title = "📡 Device: " .. DEVICE_LOGO[realDevice] .. " " .. realDevice })
    SpoofIdentityTab:Divider()
    SpoofIdentityTab:Section({ Title = "🎯 Pilih Target Spoof" })
    SpoofIdentityTab:Divider()

    SpoofIdentityTab:Button({ Title = "🖥️ Spoof ke PC", Desc = "Spoof device sebagai PC / Desktop", Icon = "monitor", Callback = function() selectedSpoof = "PC"; applySpoof("PC") end })
    SpoofIdentityTab:Button({ Title = "🤖 Spoof ke Android", Desc = "Spoof device sebagai Android / HP", Icon = "smartphone", Callback = function() selectedSpoof = "Android"; applySpoof("Android") end })
    SpoofIdentityTab:Button({ Title = "🍎 Spoof ke iOS / Tablet", Desc = "Spoof device sebagai iPhone / iPad", Icon = "tablet", Callback = function() selectedSpoof = "iOS"; applySpoof("iOS") end })
    SpoofIdentityTab:Button({ Title = "🎮 Spoof ke Gamepad / Console", Desc = "Spoof device sebagai Controller / Console", Icon = "gamepad-2", Callback = function() selectedSpoof = "Gamepad"; applySpoof("Gamepad") end })
    SpoofIdentityTab:Divider()
    SpoofIdentityTab:Button({ Title = "🔁 Spoof + Rejoin", Desc = "Rejoin server ini dengan spoof terakhir dipilih (ikon device dicek game saat join).", Icon = "rotate-cw", Callback = function() spoofAndRejoin(selectedSpoof) end })
    SpoofIdentityTab:Button({
        Title = "🔎 Scan Sistem Device Map",
        Desc = "Cek cara map ini membaca device + fitur executor, hasil di-copy ke clipboard (kirim ke admin).",
        Icon = "search",
        Callback = function()
            local out = {}
            local function add(x) out[#out + 1] = x end
            local exe = "?"
            pcall(function() exe = table.concat({ identifyexecutor() }, " ") end)
            add("PlaceId: " .. tostring(game.PlaceId) .. " | Executor: " .. exe)
            add("hookmetamethod=" .. tostring(hookmetamethod ~= nil) .. " getrawmetatable=" .. tostring(getrawmetatable ~= nil)
                .. " getnamecallmethod=" .. tostring(getnamecallmethod ~= nil) .. " queue_on_teleport=" .. tostring((queue_on_teleport or queueonteleport) ~= nil)
                .. " getgc=" .. tostring(getgc ~= nil) .. " decompile=" .. tostring(decompile ~= nil))
            local KEYS = { "device", "platform", "mobile", "icon", "overhead", "input", "rank", "tag", "title", "nametag", "billboard" }
            local roots = { game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst"), workspace, player:FindFirstChild("PlayerScripts"), player:FindFirstChild("PlayerGui") }
            for _, root in ipairs(roots) do
                if root then
                    for _, o in ipairs(root:GetDescendants()) do
                        if o:IsA("RemoteEvent") or o:IsA("UnreliableRemoteEvent") or o:IsA("RemoteFunction") or o:IsA("BindableEvent") or o:IsA("LocalScript") or o:IsA("ModuleScript") then
                            local n = o.Name:lower()
                            for _, k in ipairs(KEYS) do
                                if n:find(k) then add(o.ClassName .. ": " .. o:GetFullName()) break end
                            end
                        end
                    end
                end
            end
            for k, v in pairs(player:GetAttributes()) do add("PlayerAttr " .. k .. " = " .. tostring(v)) end
            local char = player.Character
            if char then
                for k, v in pairs(char:GetAttributes()) do add("CharAttr " .. k .. " = " .. tostring(v)) end
                for _, o in ipairs(char:GetDescendants()) do
                    if o:IsA("BillboardGui") then add("Billboard: " .. o:GetFullName()) end
                    if o:IsA("ImageLabel") then add("Image: " .. o:GetFullName() .. " = " .. tostring(o.Image)) end
                    if o:IsA("TextLabel") and o.Text ~= "" then add("Text: " .. o:GetFullName() .. " = " .. o.Text:sub(1, 40)) end
                end
            end
            local txt = table.concat(out, "\n")
            local copied = pcall(function() (setclipboard or toclipboard)(txt) end)
            print(txt)
            DimszyHUB16:Notify({ Title = "Scan Device", Content = copied and ("✅ " .. #out .. " baris di-copy ke clipboard. Paste ke admin.") or "Lihat hasil di console (F9).", Duration = 5 })
        end
    })
    SpoofIdentityTab:Button({ Title = "🔄 Reset ke Device Asli", Desc = "Matikan semua spoof, balik ke " .. realDevice, Icon = "refresh-ccw", Callback = function() resetSpoof() end })
    SpoofIdentityTab:Divider()
end)

end -- end CreateAllTabContent

---------------------------------------------------------------------
-- UNLOCK (dipakai Verify & Auto Login) — FIX UTAMA BERAT PAS VERIF
-- Tab dibuat bertahap, ada guard biar tidak kebuat 2x
---------------------------------------------------------------------
local KeyTab
local _unlocking = false
local keyUnlocked = false  -- FIX: local, bukan _G (biar reset tiap execute)
_G.KEY_UNLOCKED = false

local TAB_DEFS = {
    {"MainTab",       {Icon = "globe",             Title = "MAIN SERVER"}},
    {"WalkTab",       {Icon = "file",              Title = "AUTO WALK"}},
    {"SettingsTab",   {Icon = "settings",          Title = "SETTINGS"}},
}

local function unlockAll(notifTitle, notifContent)
    if _unlocking or keyUnlocked then return end
    _unlocking = true
    keyUnlocked = true

    showMainWindow()
    DimszyHUB16:Notify({ Title = notifTitle or "✅ Login Berhasil", Content = notifContent or "Key valid! Memuat menu...", Duration = 3 })

    task.spawn(function()
        for _, d in ipairs(TAB_DEFS) do
            local cfg = { Icon = d[2].Icon, Title = d[2].Title, Locked = false }
            local ok, tab = pcall(function() return Window:Tab(cfg) end)
            if ok then Tabs[d[1]] = tab end
            RunService.Heartbeat:Wait()
            task.wait(0.05)
        end

        pcall(function() Window:SelectTab(2) end)
        if KeyTab then KeyTab.Locked = true end
        task.wait(0.1)

        task.spawn(loadMountConfig)  -- paralel, tidak nge-block pembuatan tab

        CreateAllTabContent()
        _unlocking = false
        DimszyHUB16:Notify({ Title = "DIMZHUB", Content = "Semua menu sudah siap!", Duration = 2 })
    end)
end

---------------------------------------------------------------------
-- KEY LOGIN TAB
---------------------------------------------------------------------
local startExpiryWatch -- forward declare (dipakai tombol Verify)
KeyTab = Window:Tab({ Title = "Login Access", Icon = "key-round" })
local typedToken = ""
local _verifyBusy = false

KeyTab:Section({ Title = "🔑 MASUKKAN KEY DISINI" })
KeyTab:Paragraph({ Title = "Masukkan Key", Desc = "Paste key kamu di bawah ini lalu klik Verify Key." })

local statusParagraph = KeyTab:Paragraph({
    Title = "🛡️ Status Login",
    Desc = "Belum ada key. Masukkan key lalu tekan Verify."
})

KeyTab:Divider()

KeyTab:Input({
    Title = "Key",
    Desc = "Masukkan key disini.",
    Placeholder = "Paste key disini...",
    Callback = function(v)
        typedToken = v:gsub("%s+", "")
    end
})

KeyTab:Button({
    Title = "Verify Key",
    Desc = "Validasi key ke backend dan simpan untuk auto-login",
    Icon = "check-circle",
    Callback = function()
        if _verifyBusy or keyUnlocked then return end
        if typedToken == "" then
            DimszyHUB16:Notify({ Title = "Key", Content = "Key tidak boleh kosong!", Duration = 3 })
            return
        end

        _verifyBusy = true
        -- FIX: cukup 1 notifikasi, tidak di-spam tiap detik
        DimszyHUB16:Notify({ Title = "Key System", Content = "⏳ Verifikasi key...", Duration = 3 })
        pcall(function() statusParagraph:SetDesc("⏳ Verifikasi key...") end)

        task.spawn(function()
            local finished = false
            task.delay(15, function()
                if not finished then
                    finished = true
                    _verifyBusy = false
                    DimszyHUB16:Notify({ Title = "❌ Timeout", Content = "Koneksi lambat, coba lagi!", Duration = 4 })
                end
            end)

            local callOk, finalOk, finalData = pcall(function()
                return ValidateToken(typedToken)
            end)

            if finished then return end -- sudah timeout
            finished = true

            if not callOk then
                _verifyBusy = false
                DimszyHUB16:Notify({ Title = "❌ Error", Content = "Gagal koneksi ke server!", Duration = 4 })
                return
            end

            if finalOk then
                saveToken(typedToken)
                startExpiryWatch(typedToken)
                pcall(function() statusParagraph:SetDesc("✅ Login berhasil.") end)
                unlockAll("✅ Login Berhasil", "Key valid! Menu dimuat bertahap...")
                _verifyBusy = false
            else
                _verifyBusy = false
                pcall(function() statusParagraph:SetDesc("❌ " .. tostring(finalData)) end)
                DimszyHUB16:Notify({ Title = "❌ Key Salah", Content = tostring(finalData), Duration = 4 })
            end
        end)
    end
})

KeyTab:Button({
    Title = "Get Key / Discord Store",
    Desc = "Copy link Discord store untuk membeli/mengambil key",
    Icon = "shopping-cart",
    Callback = function()
        if setclipboard then
            setclipboard("https://discord.gg/aetherhub")
            DimszyHUB16:Notify({ Title = "Get Key", Content = "Link Discord sudah dicopy! Buka di browser.", Duration = 3 })
        elseif toclipboard then
            toclipboard("https://discord.gg/aetherhub")
            DimszyHUB16:Notify({ Title = "Get Key", Content = "Link Discord sudah dicopy! Buka di browser.", Duration = 3 })
        else
            DimszyHUB16:Notify({ Title = "Get Key", Content = "discord.gg/aetherhub — copy manual ya!", Duration = 5 })
        end
    end
})

KeyTab:Divider()

KeyTab:Section({ Title = "💬 Bantuan" })
KeyTab:Paragraph({
    Title = "Cara Mendapatkan Key",
    Desc = "1. Klik Get Key di atas\n2. Join Discord DIMZHUB\n3. Beli/ambil key di store\n4. Paste key di kolom Access Key\n5. Klik Verify Key"
})

---------------------------------------------------------------------
-- AUTO LOGIN
---------------------------------------------------------------------
-- Key cukup dimasukkan 1x: disimpan di DIMZHUB/auth/key.json,
-- execute berikutnya langsung login sampai key expired.
local function isNetworkError(msg)
    msg = tostring(msg or "")
    return msg:find("Connection error") or msg:find("Invalid server response") or msg:find("HTTP Error") or msg:find("HTTP request failed")
end

local function lockExpired(reason)
    deleteToken()
    keyUnlocked = false
    pcall(function() stopPlayback(true) end)
    pcall(function() SimpleFloatingControls.Hide() end)
    pcall(function()
        DimszyHUB16:Notify({ Title = "⛔ Key Expired", Content = tostring(reason or "Masa aktif key habis.") .. " Silakan beli/ambil key baru lalu execute ulang.", Duration = 8 })
    end)
    task.wait(3)
    pcall(function() Window:Destroy() end)
end

local activeToken = nil
-- cek key berkala: kalau sudah expired, menu otomatis ketutup
startExpiryWatch = function(token)
    activeToken = token
    task.spawn(function()
        if not KeyInfo.endTime then pcall(CheckActiveByUsername) end
        while activeToken == token do
            task.wait(180)
            if activeToken ~= token then break end
            local okCall, ok, msg = pcall(CheckActiveByUsername)
            if okCall and not ok and not isNetworkError(msg) then
                activeToken = nil
                lockExpired(msg)
                break
            end
        end
    end)
end

task.spawn(function()
    task.wait(1)

    if typedToken ~= "" or keyUnlocked or _verifyBusy then return end

    pcall(function() statusParagraph:SetDesc("⏳ Cek key aktif untuk " .. RobloxUsername .. "...") end)
    for attempt = 1, 3 do
        if keyUnlocked or _verifyBusy then return end
        local okCall, ok, msg = pcall(CheckActiveByUsername)
        if okCall and ok then
            if not keyUnlocked and not _verifyBusy then
                local exp = type(msg) == "table" and msg.expire_date or "-"
                pcall(function() statusParagraph:SetDesc("✅ Key aktif sampai " .. tostring(exp)) end)
                unlockAll("✅ Auto Login", "Key aktif sampai " .. tostring(exp) .. ". Tidak perlu input ulang!")
                startExpiryWatch("username")
            end
            return
        end
        if okCall and not isNetworkError(msg) then
            pcall(function() statusParagraph:SetDesc("Belum ada key aktif. Masukkan key lalu tekan Verify.") end)
            return
        end
        task.wait(2)
    end
    pcall(function() statusParagraph:SetDesc("⚠️ Gagal konek server, coba Verify manual.") end)
end)

Window:SelectTab(1)

---------------------------------------------------------------------
-- AUTO WALK SAFETY (mati / respawn)
---------------------------------------------------------------------
local function setupAutoWalkSafety(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    return hum.Died:Connect(function()
        if isPlaying then
            stopPlayback(true)
            DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Dihentikan otomatis: Karakter jatuh/mati.", Duration = 3 })
            if currentMountType == "CHECKPOINT" then
                for _, otherTg in ipairs(activeUIElements) do
                    if otherTg.Type == "Toggle" and string.sub(otherTg.Title, 1, 1) ~= "S" and otherTg.CurrentValue then
                        pcall(function() otherTg:SetValue(false) end)
                    end
                end
            end
        end
    end)
end

local deathConnection = setupAutoWalkSafety(character)

player.CharacterAdded:Connect(function(newChar)
    if deathConnection and deathConnection.Connected then
        deathConnection:Disconnect()
    end
    character = newChar
    humanoid = newChar:WaitForChild("Humanoid")
    humanoidRootPart = newChar:WaitForChild("HumanoidRootPart")
    deathConnection = setupAutoWalkSafety(newChar)

    if isPlaying then
        stopPlayback(true)
        if FloatingUI then FloatingUI.Hide_All() end
        if SimpleFloatingControls then SimpleFloatingControls.Hide() end
        DimszyHUB16:Notify({ Title = "Auto Walk", Content = "Karakter respawn — Auto Walk dihentikan.", Duration = 3 })
    end
end)

Window:OnClose(function()
    print("Press " .. initialKeyName .. " To Reopen")
end)

Window:OnOpen(function()
    print("Window opened")
end)

---------------------------------------------------------------------
-- CREDIT / ABOUT
---------------------------------------------------------------------
local CreditTab = Window:Tab({ Title = "INFORMASI", Icon = "info" })

CreditTab:Section({ Title = "DIMZHUB | Account", TextSize = 20 })
CreditTab:Divider()

local accHello = CreditTab:Paragraph({
    Title = "Hello, " .. tostring(player.DisplayName) .. " 👋",
    Desc = "Welcome back again, " .. RobloxUsername,
})
local accInfo = CreditTab:Paragraph({ Title = "User Information", Desc = "Memuat data akun..." })

local BULAN = { "Januari", "Februari", "Maret", "April", "Mei", "Juni", "Juli", "Agustus", "September", "Oktober", "November", "Desember" }
local function fmtDate(ts)
    if not ts then return "-" end
    local t = os.date("*t", ts)
    return string.format("%d %s %d %02d:%02d", t.day, BULAN[t.month], t.year, t.hour, t.min)
end
local function fmtLeft(sec)
    if sec <= 0 then return "Habis" end
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    if d > 0 then return string.format("%d hari %d jam %d menit", d, h, m) end
    if h > 0 then return string.format("%d jam %d menit", h, m) end
    return string.format("%d menit", math.max(1, m))
end

local function renderAccount()
    local left = KeyInfo.endTime and (KeyInfo.endTime - os.time()) or nil
    local status = "-"
    if left then
        status = left > 0 and ((left <= 3600 and "🔴 " or (left <= 86400 and "🟡 " or "🟢 ")) .. "active") or "⛔ expired"
    end
    local lines = {
        "• User ID: " .. tostring(player.UserId),
        "• Username: " .. RobloxUsername,
        "• Role: [" .. tostring(KeyInfo.role or "-") .. "]",
        "• Discord ID: " .. tostring(KeyInfo.discordId or "-"),
        "• Expired At: " .. fmtDate(KeyInfo.endTime),
        "• Sisa Waktu: " .. (left and fmtLeft(left) or "-"),
        "• Device Terdaftar: " .. tostring(KeyInfo.devices or 0) .. " / 5",
        "• Status Account: " .. status,
        "• Created At: " .. fmtDate(KeyInfo.createdTime),
    }
    pcall(function() accInfo:SetDesc(table.concat(lines, "\n")) end)
end

CreditTab:Button({
    Title = "[★] Refresh Account",
    Icon = "refresh-cw",
    Callback = function()
        task.spawn(function()
            local okCall, ok = pcall(CheckActiveByUsername)
            renderAccount()
            DimszyHUB16:Notify({ Title = "Account", Content = (okCall and ok) and "✅ Data akun diperbarui." or "Gagal ambil data akun.", Duration = 2 })
        end)
    end
})

-- MAP TERBARU (diambil dari folder json di storage)
CreditTab:Section({ Title = "🗺️ Map Tersedia", TextSize = 20 })
local mapsParagraph = CreditTab:Paragraph({ Title = "Daftar Map Auto Walk", Desc = "Login dulu untuk melihat daftar map." })

local function prettyFile(f)
    local n = tostring(f):match("([^/]+)%.json$") or tostring(f)
    n = n:gsub("_", " ")
    return (n:gsub("(%a)([%w]*)", function(a, b) return a:upper() .. b:lower() end))
end

local function loadMapList()
    if not mountConfigLoaded then return false end
    local ok, res = safeHttpRequest(API_CONFIG.base_url .. "maps_list.php", "GET", nil, { ["User-Agent"] = "Roblox/WinInet" })
    if not ok then return false end
    local okD, data = pcall(function() return HttpService:JSONDecode(res) end)
    if not okD or type(data) ~= "table" or type(data.maps) ~= "table" then return false end

    -- file json -> nama mount di menu
    local fileToMount = {}
    for name, cfg in pairs(FloatingMounts) do
        for _, k in ipairs({ "v1", "v2", "v3" }) do
            if cfg[k] and cfg[k] ~= "" then fileToMount[cfg[k]] = name end
        end
    end

    local lines, seen = {}, {}
    for _, m in ipairs(data.maps) do
        local name = fileToMount[m.file] or prettyFile(m.file)
        if not seen[name] then
            seen[name] = true
            local age = tonumber(m.age) or 0
            local when = fmtDate(os.time() - age)
            local tag = age <= 3 * 86400 and "🆕 " or "• "
            lines[#lines + 1] = tag .. name:gsub("_", " ") .. "  —  update " .. when
        end
    end
    if #lines == 0 then lines[1] = "Belum ada map." end
    pcall(function()
        mapsParagraph:SetTitle("Daftar Map Auto Walk (" .. #lines .. ")")
        mapsParagraph:SetDesc(table.concat(lines, "\n") .. "\n\n🆕 = map baru / update 3 hari terakhir")
    end)
    return true
end

CreditTab:Button({
    Title = "🔄 Refresh Daftar Map",
    Icon = "refresh-cw",
    Callback = function()
        task.spawn(function()
            local ok = loadMapList()
            DimszyHUB16:Notify({ Title = "Map", Content = ok and "✅ Daftar map diperbarui." or "Login dulu / gagal ambil daftar map.", Duration = 2 })
        end)
    end
})

task.spawn(function()
    -- tunggu login + mount config, lalu tampilkan; refresh tiap 10 menit
    while true do
        if mountConfigLoaded then
            loadMapList()
            task.wait(600)
        else
            task.wait(2)
        end
    end
end)

task.spawn(function()
    local warned = false
    while accInfo do
        renderAccount()
        local left = KeyInfo.endTime and (KeyInfo.endTime - os.time())
        if left and left > 0 and left <= 3600 and not warned then
            warned = true
            DimszyHUB16:Notify({ Title = "⚠️ Key Hampir Habis", Content = "Sisa " .. fmtLeft(left) .. ". Perpanjang di Discord DIMZHUB!", Duration = 8 })
        end
        task.wait(30)
    end
end)


CreditTab:Paragraph({
    Title = "✨ DIMZHUB",
    Desc = [[
RESOURCES
• SYSTEMS & ASSETS BY DIMZHUB
• UI & LAYOUT BY DIMZHUB
]],
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})

CreditTab:Paragraph({
    Title = "🛠 DEVELOPMENT",
    Desc = [[
• DIMZHUB — OWNER & LEAD DEVELOPER
•
•
]],
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})

CreditTab:Paragraph({
    Title = "📜 RULES",
    Desc = [[
• PENGGUNAAN SCRIPT DI PUBLIC SERVER WAJIB DIJATUHKAN MINIMAL
• GUNAKAN SCRIPT SEPERLUNYA
• PENGGUNAAN DI PRIVATE SERVER BEBAS

• DILARANG MENJUAL ATAU MENYEBARKAN ULANG SCRIPT INI
  KECUALI OLEH OWNER RESMI DIMZHUB

• JIKA ADA BUG / ERROR:
  - LANGSUNG PM DIMZHUB

• REQUEST MAP DIPROSES JIKA:
  - JUMLAH PEMAIN MINIMAL DI ATAS 100 PEMAIN
]],
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})

CreditTab:Paragraph({
    Title = "⚠️ WARNING",
    Desc = [[
• GUNAKAN SCRIPT DENGAN SANTAI DAN BIJAK
• NIKMATI GAMEPLAY TANPA MERUGIKAN PEMAIN LAIN
• HINDARI PENGGUNAAN BERLEBIHAN
• HORMATI PEMAIN LAIN DI DALAM SERVER
• PATUHI ATURAN GAME YANG BERLAKU
]],
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})

CreditTab:Paragraph({
    Title = "©️ COPYRIGHT",
    Desc = "©️ DIMZHUB. ALL RIGHTS RESERVED.",
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})
