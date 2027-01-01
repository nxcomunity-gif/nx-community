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
        error("[NX COMMUNITY] Gagal load WindUI: " .. tostring(result))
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

-- Background logo NX COMMUNITY (didownload sekali, lalu pakai cache lokal)
local DIMZ_BG_URL  = "https://116-212-73-233.sslip.io/store/dimzhub/bg.jpg"
local DIMZ_BG_FILE = "NX COMMUNITY/bg_v1.jpg"
local DIMZ_BG = nil
pcall(function()
    if not (writefile and getcustomasset) then return end
    if isfolder and not isfolder("NX COMMUNITY") and makefolder then makefolder("NX COMMUNITY") end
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
    Title = "NX COMMUNITY",
    Author = "Script AutoWalk",
    Icon = "navigation",
    NewElements = true,
    Theme = "Dark",
    Background = "rbxassetid://96116968066327",
    BackgroundImageTransparency = 0.88,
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
        Title = "NX COMMUNITY",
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
    warn("[NX COMMUNITY] Window nil / SetToggleKey tidak ada")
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
    folder = "NX COMMUNITY",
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

local VISUAL_FOLDER_NAME = "NX COMMUNITY_VisualPath"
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
local RESUME_FILE = "NX COMMUNITY/resume.json"
local rejoinBusy = false

local function writeResume()
    pcall(function()
        if isfolder and not isfolder("NX COMMUNITY") then makefolder("NX COMMUNITY") end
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
        warn("[NX COMMUNITY] Tab step error: " .. tostring(err))
        pcall(function()
            DimszyHUB16:Notify({ Title = "Tab Error", Content = tostring(err):sub(1, 120), Duration = 6 })
        end)
    end
    RunService.Heartbeat:Wait()
    task.wait(0.06) -- napas buat render
    RunService.Heartbeat:Wait()
end

---------------------------------------------------------------------
-- NX COPY MAP + IMPORTER CORE (logic asli NX Copy Map, UI = WindUI)
---------------------------------------------------------------------
-- Importer (self-contained)
local Importer
local _impOk
_impOk, Importer = pcall(function()
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService       = game:GetService("HttpService")
local AssetService      = game:GetService("AssetService")
local InsertService     = game:GetService("InsertService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local CoreGui           = game:GetService("CoreGui")
local LocalPlayer       = Players.LocalPlayer
local PlayerGui         = LocalPlayer:WaitForChild("PlayerGui")
local importProgressCB  = nil

_G.BiiLxNL_RAW_SOURCES = _G.BiiLxNL_RAW_SOURCES or {}
_G.BiiLxNL_RAW_SOURCE_BY_REF = _G.BiiLxNL_RAW_SOURCE_BY_REF or {}
if type(string.unpack) ~= "function" then
    warn("[BIILXNL RBXL] string.unpack tidak tersedia. Binary RBXL tidak dapat dibaca di executor ini.")
end
local BINARY_BIT32_OK = type(bit32) == "table"
if not BINARY_BIT32_OK then
    warn("[BIILXNL RBXL] bit32 tidak tersedia. UI tetap dibuka, tetapi import binary tidak bisa berjalan.")
end
local _rrotate = BINARY_BIT32_OK and bit32.rrotate or nil
if type(_rrotate) ~= "function" then
    _rrotate = function(x, n)
        x = x % 4294967296
        n = n % 32
        if n == 0 then return x end
        local p = 2 ^ n
        return (math.floor(x / p) + (x % p) * (2 ^ (32 - n))) % 4294967296
    end
end
local function Buffer(str, allowOverflows)
    local Stream = { Offset = 0, Source = str, Length = string.len(str), AllowOverflows = (allowOverflows == nil and true) or allowOverflows }
    function Stream:read(len, shift)
        len = len or 1; shift = (shift == nil and true) or shift
        local dat = string.sub(self.Source, self.Offset + 1, self.Offset + len)
        if shift then self:seek(len) end
        return dat
    end
    function Stream:seek(len) self.Offset = math.clamp(self.Offset + len, 0, self.Length) end
    function Stream:readNumber(fmt, shift)
        fmt = fmt or "I1"
        if type(string.unpack) ~= "function" then
            error("string.unpack tidak tersedia di environment ini")
        end
        local size
        if type(string.packsize) == "function" then
            size = string.packsize(fmt)
        else
            local f = tostring(fmt):gsub("^[<>!=@]", "")
            local sizes = {I1=1,i1=1,I2=2,i2=2,I4=4,i4=4,I8=8,i8=8,f=4,d=8}
            size = sizes[f]
            if not size then error("Unsupported pack format: "..tostring(fmt)) end
        end
        local chunk = self:read(size, shift)
        if #chunk ~= size then
            error(("Unexpected EOF while reading %s (%d/%d bytes)"):format(tostring(fmt), #chunk, size))
        end
        return string.unpack(fmt, chunk)
    end
    function Stream:append(s) self.Source = self.Source .. s; self.Length = #self.Source end
    function Stream:toEnd() self.Offset = self.Length end
    return Stream
end
local function transformInt(x) return (x % 2 == 0) and (x / 2) or (-(x + 1) / 2) end
local function rbxF32(x) x = _rrotate(x, 1); return string.unpack(">f", string.pack(">I4", x)) end
local basicTypes = {}
function basicTypes.String(buffer) return buffer:read(buffer:readNumber("<I4")) end
function basicTypes.Int32(buffer) return transformInt(buffer:readNumber(">I4")) end
function basicTypes.Int64(buffer) return transformInt(buffer:readNumber(">I8")) end
function basicTypes.Float32(buffer) return rbxF32(buffer:readNumber(">I4")) end
function basicTypes.Float64(buffer) return buffer:readNumber("<d") end
function basicTypes.InterleaveArrayWithSize(buffer, count, sizeof)
    if count < 0 then return Buffer("", false) end
    local stream = buffer:read(count * sizeof); local out = table.create(count)
    for i = 1, count do
        local chunk = table.create(sizeof)
        for s = 0, sizeof - 1 do
            local bitPos = i + (count * s); chunk[s+1] = string.sub(stream, bitPos, bitPos)
        end
        out[i] = table.concat(chunk)
    end
    return Buffer(table.concat(out), false)
end
function basicTypes.unsignedIntArray(buffer, count)
    if count < 1 then return {} end
    local o = table.create(count); local strings = basicTypes.InterleaveArrayWithSize(buffer, count, 4)
    for i = 1, count do o[i] = strings:readNumber("<I4") end
    return o
end
function basicTypes.Int32Array(buffer, count)
    if count < 1 then return {} end
    local o = table.create(count); local strings = basicTypes.InterleaveArrayWithSize(buffer, count, 4)
    for i = 1, count do o[i] = basicTypes.Int32(strings) end
    return o
end
function basicTypes.Int64Array(buffer, count)
    if count < 1 then return {} end
    local o = table.create(count); local strings = basicTypes.InterleaveArrayWithSize(buffer, count, 8)
    for i = 1, count do o[i] = basicTypes.Int64(strings) end
    return o
end
function basicTypes.RbxF32Array(buffer, count)
    if count < 1 then return {} end
    local o = table.create(count); local strings = basicTypes.InterleaveArrayWithSize(buffer, count, 4)
    for i = 1, count do o[i] = basicTypes.Float32(strings) end
    return o
end
function basicTypes.RefArray(buffer, count)
    if count < 1 then return {} end
    local o = table.create(count); local refs = basicTypes.Int32Array(buffer, count); local last = 0
    for i = 1, count do local ref = last + refs[i]; o[i] = ref; last = ref end
    return o
end
local function lz4(lz4data)
    local input = Buffer(lz4data, false)
    local compressedLen = input:readNumber("<I4")
    local decompressedLen = input:readNumber("<I4")
    local reserved = input:readNumber("<I4")
    if reserved ~= 0 then error("not lz4") end
    if compressedLen == 0 then
        return input:read(decompressedLen)
    end
    local raw = input:read(compressedLen)
    local pos = 1
    local out = table.create(decompressedLen)
    local outLen = 0
    local function readByte()
        if pos > #raw then error("LZ4 unexpected end") end
        local b = string.byte(raw, pos)
        pos += 1
        return b
    end
    local function extLen(base)
        local len = base
        if base == 15 then
            while true do
                local b = readByte()
                len += b
                if b ~= 255 then break end
            end
        end
        return len
    end
    while outLen < decompressedLen do
        local token = readByte()
        local literalLen = extLen(bit32.rshift(token, 4))
        for _ = 1, literalLen do
            outLen += 1
            out[outLen] = string.char(readByte())
        end
        if outLen >= decompressedLen then break end
        local offset = readByte() + bit32.lshift(readByte(), 8)
        if offset <= 0 or offset > outLen then
            error("LZ4 invalid match offset")
        end
        local matchLen = extLen(bit32.band(token, 15)) + 4
        local srcIndex = outLen - offset + 1
        for _ = 1, matchLen do
            outLen += 1
            out[outLen] = out[srcIndex]
            srcIndex += 1
            if outLen >= decompressedLen then break end
        end
    end
    local result = table.concat(out, "", 1, outLen)
    if #result ~= decompressedLen then
        error(("LZ4 length mismatch %d/%d"):format(#result, decompressedLen))
    end
    return result
end
local function b64encode(str)
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local out = {}
    for i = 1, #str, 3 do
        local b0, b1, b2 = string.byte(str, i, i+2)
        local b = bit32.lshift(b0, 16) + bit32.lshift(b1 or 0, 8) + (b2 or 0)
        table.insert(out, chars:sub(bit32.extract(b, 18, 6)+1, bit32.extract(b, 18, 6)+1))
        table.insert(out, chars:sub(bit32.extract(b, 12, 6)+1, bit32.extract(b, 12, 6)+1))
        table.insert(out, b1 and chars:sub(bit32.extract(b, 6, 6)+1, bit32.extract(b, 6, 6)+1) or "=")
        table.insert(out, b2 and chars:sub(bit32.band(b, 63)+1, bit32.band(b, 63)+1) or "=")
    end
    return table.concat(out)
end
local function _bytesToString(v)
    if type(v) == "string" then return v end
    local ok, out = pcall(function()
        if type(buffer) == "table" and type(buffer.tostring) == "function" then
            return buffer.tostring(v)
        end
        return nil
    end)
    if ok and type(out) == "string" then return out end
    local ok2, out2 = pcall(function()
        if type(buffer) == "table" and type(buffer.len) == "function" and type(buffer.readu8) == "function" then
            local n = buffer.len(v)
            local parts = table.create(math.ceil(n / 4096))
            local k = 0
            for i = 0, n - 1, 4096 do
                local e = math.min(n - 1, i + 4095)
                local chars = table.create(e - i + 1)
                for j = i, e do chars[j - i + 1] = string.char(buffer.readu8(v, j)) end
                k += 1
                parts[k] = table.concat(chars)
            end
            return table.concat(parts)
        end
        return nil
    end)
    if ok2 and type(out2) == "string" then return out2 end
    return nil
end
local function _zstdViaEncodingService(data)
    local ok, result = pcall(function()
        local EncodingService = game:GetService("EncodingService")
        local CompressionAlgorithm = Enum.CompressionAlgorithm
        if type(buffer) ~= "table" or type(buffer.fromstring) ~= "function" then error("buffer API unavailable") end
        if not CompressionAlgorithm or not CompressionAlgorithm.Zstd then error("Zstd enum unavailable") end
        local compressed = buffer.fromstring(data)
        local decoded = EncodingService:DecompressBuffer(compressed, CompressionAlgorithm.Zstd)
        local text = _bytesToString(decoded)
        if not text then error("failed to convert decompressed buffer") end
        return text
    end)
    return ok and result or nil
end
local function _zstdViaJSON(data)
    local zbase64 = b64encode(data)
    local ok, result = pcall(function()
        local x = HttpService:JSONDecode('{"m":null,"t":"buffer","zbase64":"' .. zbase64 .. '"}')
        local text = _bytesToString(x)
        if not text then error("JSONDecode returned a buffer but this runtime has no buffer->string bridge") end
        return text
    end)
    return ok and result or nil
end
local function zstd(stream)
    local out = _zstdViaEncodingService(stream)
    if out then return out end
    out = _zstdViaJSON(stream)
    if out then return out end
    error("ZSTD decompressor tidak tersedia/compatible di environment ini")
end
local function _readVector3(buffer, count)
    local xs = basicTypes.RbxF32Array(buffer, count)
    local ys = basicTypes.RbxF32Array(buffer, count)
    local zs = basicTypes.RbxF32Array(buffer, count)
    local out = table.create(count)
    for i = 1, count do out[i] = Vector3.new(xs[i], ys[i], zs[i]) end
    return out
end
local function _readColor3(buffer, count)
    local rs = basicTypes.RbxF32Array(buffer, count)
    local gs = basicTypes.RbxF32Array(buffer, count)
    local bs = basicTypes.RbxF32Array(buffer, count)
    local out = table.create(count)
    for i = 1, count do out[i] = Color3.new(rs[i], gs[i], bs[i]) end
    return out
end
local function _readVector2(buffer, count)
    local xs = basicTypes.RbxF32Array(buffer, count)
    local ys = basicTypes.RbxF32Array(buffer, count)
    local out = table.create(count)
    for i = 1, count do out[i] = Vector2.new(xs[i], ys[i]) end
    return out
end
local RBXL_ROTATION_MATRICES = {
    [0x02] = { 1, 0, 0,  0, 1, 0,  0, 0, 1},
    [0x03] = { 1, 0, 0,  0, 0,-1,  0, 1, 0},
    [0x05] = { 1, 0, 0,  0,-1, 0,  0, 0,-1},
    [0x06] = { 1, 0, 0,  0, 0, 1,  0,-1, 0},
    [0x07] = { 0, 1, 0,  1, 0, 0,  0, 0,-1},
    [0x09] = { 0, 0, 1,  1, 0, 0,  0, 1, 0},
    [0x0A] = { 0,-1, 0,  1, 0, 0,  0, 0, 1},
    [0x0C] = { 0, 0,-1,  1, 0, 0,  0,-1, 0},
    [0x0D] = { 0, 1, 0,  0, 0, 1,  1, 0, 0},
    [0x0E] = { 0, 0,-1,  0, 1, 0,  1, 0, 0},
    [0x10] = { 0,-1, 0,  0, 0,-1,  1, 0, 0},
    [0x11] = { 0, 0, 1,  0,-1, 0,  1, 0, 0},
    [0x14] = {-1, 0, 0,  0, 1, 0,  0, 0,-1},
    [0x15] = {-1, 0, 0,  0, 0, 1,  0, 1, 0},
    [0x17] = {-1, 0, 0,  0,-1, 0,  0, 0, 1},
    [0x18] = {-1, 0, 0,  0, 0,-1,  0,-1, 0},
    [0x19] = { 0, 1, 0, -1, 0, 0,  0, 0, 1},
    [0x1B] = { 0, 0,-1, -1, 0, 0,  0, 1, 0},
    [0x1C] = { 0,-1, 0, -1, 0, 0,  0, 0,-1},
    [0x1E] = { 0, 0, 1, -1, 0, 0,  0,-1, 0},
    [0x1F] = { 0, 1, 0,  0, 0,-1, -1, 0, 0},
    [0x20] = { 0, 0, 1,  0, 1, 0, -1, 0, 0},
    [0x22] = { 0,-1, 0,  0, 0, 1, -1, 0, 0},
    [0x23] = { 0, 0,-1,  0,-1, 0, -1, 0, 0},
}
local function _cframeFromRotationId(id, p)
    local m = RBXL_ROTATION_MATRICES[id]
    if not m then
        return nil
    end
    return CFrame.new(
        p.X, p.Y, p.Z,
        m[1],m[2],m[3],
        m[4],m[5],m[6],
        m[7],m[8],m[9]
    )
end
local function _readCFrames(buffer, count)
    local ids = table.create(count)
    local rotations = table.create(count)
    for i = 1, count do
        local id = string.byte(buffer:read())
        if id == nil then error("CFrame rotation ID terpotong") end
        ids[i] = id
        if id == 0 then
            local m = table.create(9)
            for j = 1, 9 do
                m[j] = buffer:readNumber("<f")
            end
            rotations[i] = m
        elseif not RBXL_ROTATION_MATRICES[id] then
            error(("CFrame rotation ID tidak dikenal: 0x%02X"):format(id))
        end
    end
    local positions = _readVector3(buffer, count)
    local out = table.create(count)
    for i = 1, count do
        local p = positions[i]
        if ids[i] == 0 then
            local m = rotations[i]
            out[i] = CFrame.new(
                p.X,p.Y,p.Z,
                m[1],m[2],m[3],
                m[4],m[5],m[6],
                m[7],m[8],m[9]
            )
        else
            out[i] = _cframeFromRotationId(ids[i], p)
        end
    end
    return out
end
local function _quatToCFrame(qx, qy, qz, qw, p)
    local xx, yy, zz = qx*qx, qy*qy, qz*qz
    local xy, xz, yz = qx*qy, qx*qz, qy*qz
    local wx, wy, wz = qw*qx, qw*qy, qw*qz
    return CFrame.new(
        p.X, p.Y, p.Z,
        1 - 2*(yy + zz), 2*(xy - wz),     2*(xz + wy),
        2*(xy + wz),     1 - 2*(xx + zz), 2*(yz - wx),
        2*(xz - wy),     2*(yz + wx),     1 - 2*(xx + yy)
    )
end
local function _readCFrameQuats(buffer, count)
    local ids = table.create(count)
    local quats = table.create(count)
    for i = 1, count do
        local id = string.byte(buffer:read())
        if id == nil then error("CFrameQuat ID terpotong") end
        ids[i] = id
        if id == 0 then
            quats[i] = {
                buffer:readNumber("<f"),
                buffer:readNumber("<f"),
                buffer:readNumber("<f"),
                buffer:readNumber("<f"),
            }
        elseif not RBXL_ROTATION_MATRICES[id] then
            error(("CFrameQuat rotation ID tidak dikenal: 0x%02X"):format(id))
        end
    end
    local positions = _readVector3(buffer, count)
    local out = table.create(count)
    for i = 1, count do
        local p = positions[i]
        if ids[i] == 0 then
            local q = quats[i]
            out[i] = _quatToCFrame(q[1], q[2], q[3], q[4], p)
        else
            out[i] = _cframeFromRotationId(ids[i], p)
        end
    end
    return out
end
local function _facesFromMask(mask)
    local ids = {}
    if bit32.band(mask, 0x01) ~= 0 then table.insert(ids, Enum.NormalId.Right) end
    if bit32.band(mask, 0x02) ~= 0 then table.insert(ids, Enum.NormalId.Top) end
    if bit32.band(mask, 0x04) ~= 0 then table.insert(ids, Enum.NormalId.Back) end
    if bit32.band(mask, 0x08) ~= 0 then table.insert(ids, Enum.NormalId.Left) end
    if bit32.band(mask, 0x10) ~= 0 then table.insert(ids, Enum.NormalId.Bottom) end
    if bit32.band(mask, 0x20) ~= 0 then table.insert(ids, Enum.NormalId.Front) end
    local ok, value = pcall(function() return Faces.new(table.unpack(ids)) end)
    return ok and value or mask
end
local function _axesFromMask(mask)
    local ids = {}
    if bit32.band(mask, 0x01) ~= 0 then table.insert(ids, Enum.Axis.X) end
    if bit32.band(mask, 0x02) ~= 0 then table.insert(ids, Enum.Axis.Y) end
    if bit32.band(mask, 0x04) ~= 0 then table.insert(ids, Enum.Axis.Z) end
    local ok, value = pcall(function() return Axes.new(table.unpack(ids)) end)
    return ok and value or mask
end
local function _enumItemByValue(enumType, value)
    if not enumType then return nil end
    for _, item in ipairs(enumType:GetEnumItems()) do
        if item.Value == value then return item end
    end
    return nil
end
local function _decodePropertyArray(buffer, typeID, count, sharedStrings)
    if typeID == 0x01 then
        local a = table.create(count)
        for i=1,count do a[i]=basicTypes.String(buffer) end
        return a
    elseif typeID == 0x02 then
        local a=table.create(count)
        for i=1,count do a[i]=string.byte(buffer:read())~=0 end
        return a
    elseif typeID == 0x03 then
        return basicTypes.Int32Array(buffer,count)
    elseif typeID == 0x04 then
        return basicTypes.RbxF32Array(buffer,count)
    elseif typeID == 0x05 then
        local a=table.create(count)
        for i=1,count do a[i]=basicTypes.Float64(buffer) end
        return a
    elseif typeID == 0x06 then
        local scales = basicTypes.RbxF32Array(buffer, count)
        local offsets = basicTypes.Int32Array(buffer, count)
        local a = table.create(count)
        for i=1,count do a[i] = UDim.new(scales[i], offsets[i]) end
        return a
    elseif typeID == 0x07 then
        local sx = basicTypes.RbxF32Array(buffer, count)
        local sy = basicTypes.RbxF32Array(buffer, count)
        local ox = basicTypes.Int32Array(buffer, count)
        local oy = basicTypes.Int32Array(buffer, count)
        local a = table.create(count)
        for i=1,count do a[i] = UDim2.new(sx[i], ox[i], sy[i], oy[i]) end
        return a
    elseif typeID == 0x08 then
        local a = table.create(count)
        for i=1,count do
            local origin = Vector3.new(
                buffer:readNumber("<f"), buffer:readNumber("<f"), buffer:readNumber("<f")
            )
            local direction = Vector3.new(
                buffer:readNumber("<f"), buffer:readNumber("<f"), buffer:readNumber("<f")
            )
            a[i] = Ray.new(origin, direction)
        end
        return a
    elseif typeID == 0x09 then
        local a=table.create(count)
        for i=1,count do a[i]=_facesFromMask(string.byte(buffer:read()) or 0) end
        return a
    elseif typeID == 0x0A then
        local a=table.create(count)
        for i=1,count do a[i]=_axesFromMask(string.byte(buffer:read()) or 0) end
        return a
    elseif typeID == 0x0B then
        local raw = basicTypes.unsignedIntArray(buffer,count)
        local a = table.create(count)
        for i=1,count do
            local ok, bc = pcall(BrickColor.new, raw[i])
            a[i] = ok and bc or raw[i]
        end
        return a
    elseif typeID == 0x0C then
        return _readColor3(buffer,count)
    elseif typeID == 0x0D then
        return _readVector2(buffer,count)
    elseif typeID == 0x0E then
        return _readVector3(buffer,count)
    elseif typeID == 0x0F then
        local a=table.create(count)
        for i=1,count do
            a[i]=Vector2int16.new(buffer:readNumber("<i2"),buffer:readNumber("<i2"))
        end
        return a
    elseif typeID == 0x10 then
        return _readCFrames(buffer,count)
    elseif typeID == 0x11 then
        return _readCFrameQuats(buffer,count)
    elseif typeID == 0x12 then
        return basicTypes.unsignedIntArray(buffer,count)
    elseif typeID == 0x13 then
        return basicTypes.RefArray(buffer,count)
    elseif typeID == 0x14 then
        local a=table.create(count)
        for i=1,count do
            a[i]=Vector3int16.new(
                buffer:readNumber("<i2"),buffer:readNumber("<i2"),buffer:readNumber("<i2")
            )
        end
        return a
    elseif typeID == 0x15 then
        local a=table.create(count)
        for i=1,count do
            local n=buffer:readNumber("<I4")
            local points=table.create(n)
            for j=1,n do
                points[j]=NumberSequenceKeypoint.new(
                    buffer:readNumber("<f"), buffer:readNumber("<f"), buffer:readNumber("<f")
                )
            end
            local ok, seq=pcall(NumberSequence.new, points)
            a[i]=ok and seq or nil
        end
        return a
    elseif typeID == 0x16 then
        local a=table.create(count)
        for i=1,count do
            local n=buffer:readNumber("<I4")
            local points=table.create(n)
            for j=1,n do
                local t=buffer:readNumber("<f")
                local c=Color3.new(
                    buffer:readNumber("<f"), buffer:readNumber("<f"), buffer:readNumber("<f")
                )
                buffer:readNumber("<f")
                points[j]=ColorSequenceKeypoint.new(t,c)
            end
            local ok, seq=pcall(ColorSequence.new, points)
            a[i]=ok and seq or nil
        end
        return a
    elseif typeID == 0x17 then
        local a=table.create(count)
        for i=1,count do a[i]=NumberRange.new(buffer:readNumber("<f"),buffer:readNumber("<f")) end
        return a
    elseif typeID == 0x18 then
        local xmin=basicTypes.RbxF32Array(buffer,count)
        local ymin=basicTypes.RbxF32Array(buffer,count)
        local xmax=basicTypes.RbxF32Array(buffer,count)
        local ymax=basicTypes.RbxF32Array(buffer,count)
        local a=table.create(count)
        for i=1,count do a[i]=Rect.new(xmin[i],ymin[i],xmax[i],ymax[i]) end
        return a
    elseif typeID == 0x19 then
        local a=table.create(count)
        for i=1,count do
            local discriminator=string.byte(buffer:read()) or 0
            if discriminator == 0x01 or discriminator == 0x03 then
                local density=buffer:readNumber("<f")
                local friction=buffer:readNumber("<f")
                local elasticity=buffer:readNumber("<f")
                local frictionWeight=buffer:readNumber("<f")
                local elasticityWeight=buffer:readNumber("<f")
                if discriminator == 0x03 then
                    buffer:readNumber("<f")
                end
                local ok, pp=pcall(
                    PhysicalProperties.new,
                    density, friction, elasticity, frictionWeight, elasticityWeight
                )
                a[i]=ok and pp or nil
            else
                a[i]=nil
            end
        end
        return a
    elseif typeID == 0x1A then
        local rs=table.create(count)
        local gs=table.create(count)
        local bs=table.create(count)
        for i=1,count do rs[i]=string.byte(buffer:read()) end
        for i=1,count do gs[i]=string.byte(buffer:read()) end
        for i=1,count do bs[i]=string.byte(buffer:read()) end
        local a=table.create(count)
        for i=1,count do a[i]=Color3.fromRGB(rs[i],gs[i],bs[i]) end
        return a
    elseif typeID == 0x1B then
        return basicTypes.Int64Array(buffer,count)
    elseif typeID == 0x1C then
        local idx=basicTypes.unsignedIntArray(buffer,count)
        local a=table.create(count)
        for i=1,count do
            a[i]=sharedStrings and sharedStrings[idx[i] + 1] or nil
        end
        return a
    elseif typeID == 0x1E then
        local innerType=string.byte(buffer:read())
        if innerType ~= 0x10 then
            error("Optional type tidak didukung: "..tostring(innerType))
        end
        local values=_readCFrames(buffer,count)
        local presenceType=string.byte(buffer:read())
        if presenceType ~= 0x02 then
            error("Optional presence type invalid: "..tostring(presenceType))
        end
        local a=table.create(count)
        for i=1,count do
            local present=(string.byte(buffer:read()) or 0) ~= 0
            if present then a[i]=values[i] end
        end
        return a
    elseif typeID == 0x1F then
        local values=basicTypes.InterleaveArrayWithSize(buffer,count,16)
        local a=table.create(count)
        for i=1,count do a[i]=values:read(16) end
        return a
    elseif typeID == 0x20 then
        local a=table.create(count)
        for i=1,count do
            local family=basicTypes.String(buffer)
            local weightValue=buffer:readNumber("<I2")
            local styleValue=string.byte(buffer:read()) or 0
            local cached=basicTypes.String(buffer)
            local weight=_enumItemByValue(Enum.FontWeight, weightValue) or Enum.FontWeight.Regular
            local style=_enumItemByValue(Enum.FontStyle, styleValue) or Enum.FontStyle.Normal
            local ok, font=pcall(Font.new, family, weight, style)
            a[i]=ok and font or {Family=family,Weight=weightValue,Style=styleValue,CachedFaceId=cached}
        end
        return a
    elseif typeID == 0x21 then
        return basicTypes.Int64Array(buffer,count)
    elseif typeID == 0x22 then
        local kinds=basicTypes.Int32Array(buffer,count)
        local uriCount=buffer:readNumber("<I4")
        local uris=table.create(uriCount)
        for i=1,uriCount do uris[i]=basicTypes.String(buffer) end
        local objectCount=buffer:readNumber("<I4")
        local objectRefs=basicTypes.RefArray(buffer,objectCount)
        local externalCount=buffer:readNumber("<I4")
        if externalCount > 0 then buffer:read(externalCount * 4) end
        local a=table.create(count)
        local ui, oi=1,1
        for i=1,count do
            if kinds[i] == 1 then
                a[i]=uris[ui]
                ui += 1
            elseif kinds[i] == 2 then
                a[i]={__ContentObjectRef=objectRefs[oi]}
                oi += 1
            else
                a[i]=""
            end
        end
        return a
    end
    return nil
end
local function parseRBXLBinary(data)
    local r = Buffer(data, false)
    if r:read(14) ~= "<roblox!" .. string.char(137,255,13,10,26,10) then return nil, "RBXL header tidak valid" end
    local version=r:readNumber("<I2")
    if version~=0 then return nil,"RBXL version tidak didukung: "..tostring(version) end
    local classCount=r:readNumber("<I4")
    local instCount=r:readNumber("<I4")
    r:read(8)
    if classCount > 100000 or instCount > 5000000 then
        return nil, "RBXL header count tidak masuk akal"
    end
    local chunks={META={},SSTR={},INST={},PROP={},PRNT={},SIGN={},["END\0"]={}}
    while r.Offset < r.Length do
        if r.Length - r.Offset < 16 then
            return nil, "RBXL chunk header terpotong"
        end
        local sig=r:read(4)
        local compressed=r:readNumber("<I4")
        local decompressed=r:readNumber("<I4")
        r:read(4)
        if sig=="END\0" then
            local payload=r:read(decompressed)
            chunks[sig][#chunks[sig]+1]={Data=payload}
            break
        end
        local payload
        if compressed==0 then
            payload=r:read(decompressed)
            if #payload ~= decompressed then
                return nil, "RBXL chunk "..sig.." terpotong"
            end
        else
            local raw=r:read(compressed)
            if #raw ~= compressed then
                return nil, "RBXL compressed chunk "..sig.." terpotong"
            end
            local magic=string.sub(raw,1,4)
            if magic==string.char(40,181,47,253) then
                payload=zstd(raw)
            else
                if type(string.pack) ~= "function" then
                    return nil, "string.pack tidak tersedia untuk LZ4"
                end
                payload=lz4(string.pack("<I4I4I4", compressed, decompressed, 0) .. raw)
            end
            if #payload ~= decompressed then
                return nil, "RBXL chunk "..sig.." length mismatch: "..#payload.." / "..decompressed
            end
        end
        if chunks[sig] then
            chunks[sig][#chunks[sig]+1]={Data=payload}
        else
            return nil,"RBXL chunk tidak dikenal: "..tostring(sig)
        end
    end
    local shared={}
    for _,ch in ipairs(chunks.SSTR) do
        local b=Buffer(ch.Data,false)
        local ver=b:readNumber("<I4")
        if ver ~= 0 then return nil, "SSTR version tidak didukung: "..tostring(ver) end
        local n=b:readNumber("<I4")
        for i=1,n do
            b:read(16)
            shared[i]=basicTypes.String(b)
        end
    end
    local classes={}; local nodes={}; local serviceRefs={}
    for _,ch in ipairs(chunks.INST) do
        local b=Buffer(ch.Data,false); local cid=b:readNumber("<I4"); local cname=basicTypes.String(b); local format=string.byte(b:read()); local n=b:readNumber("<I4"); local refs=basicTypes.RefArray(b,n)
        classes[cid]={Name=cname,Count=n,Refs=refs,IsService=(format==1)}
        local marks={}; if format==1 then for i=1,n do marks[i]=string.byte(b:read())~=0 end end
        for i,ref in ipairs(refs) do nodes[ref]={Ref=ref,ClassId=cid,ClassName=cname,IsService=(format==1),Properties={},PropertyTypes={},Children={},Service=marks[i] or false} end
        if format==1 then for i,ref in ipairs(refs) do serviceRefs[ref]=true end end
    end
    for _,ch in ipairs(chunks.PROP) do
        local b=Buffer(ch.Data,false); local cid=b:readNumber("<I4"); local cls=classes[cid]; if not cls then return nil,"PROP class id tidak ditemukan: "..cid end
        local pname=basicTypes.String(b); local typeID=string.byte(b:read())
        local vals=_decodePropertyArray(b,typeID,cls.Count,shared)
        if vals then
            for i,ref in ipairs(cls.Refs) do
                if nodes[ref] then
                    nodes[ref].Properties[pname]=vals[i]
                    nodes[ref].PropertyTypes[pname]=typeID
                end
            end
        else
            warn(("[BIILXNL RBXL] property skipped: %s (type 0x%02X)"):format(pname, typeID or 0))
        end
    end
    local childToParent={}
    for _,ch in ipairs(chunks.PRNT) do local b=Buffer(ch.Data,false); local ver=string.byte(b:read()); if ver~=0 then return nil,"PRNT version tidak didukung" end; local n=b:readNumber("<I4"); local children=basicTypes.RefArray(b,n); local parents=basicTypes.RefArray(b,n); for i=1,n do childToParent[children[i]]=parents[i] end end
    local roots={}
    for ref,node in pairs(nodes) do
        local p=childToParent[ref]
        if p and p~=-1 and nodes[p] then table.insert(nodes[p].Children,node) else table.insert(roots,node) end
    end
    return {Header={ClassCount=classCount,InstanceCount=instCount},Nodes=nodes,Roots=roots,Services=serviceRefs,SharedStrings=shared}, nil
end
local function getStudioLiteServerFuncs()
    local slFolder = ReplicatedStorage:FindFirstChild("StudioLiteFolder")
    return slFolder and slFolder:FindFirstChild("ServerFunctions")
end
local function triggerServerLoad(idStr)
    local serverFuncs = getStudioLiteServerFuncs()
    if not serverFuncs or not idStr or idStr == "" then return end
    local id = tostring(idStr):match("%d+")
    if id then pcall(function() serverFuncs:InvokeServer("LoadMeshToRuntimeMeshes", tonumber(id)) end) end
end
local FAST_IMPORT = true
local ASSET_WORKERS = 6
local ASSET_QUEUE = {}
local ASSET_SEEN = {}
local function queueServerLoad(value)
    if value == nil or value == "" then return end
    local id
    if type(value) == "number" then
        id = math.floor(value)
    else
        id = tonumber(tostring(value):match("%d+"))
    end
    if not id or id <= 0 or ASSET_SEEN[id] then return end
    ASSET_SEEN[id] = true
    ASSET_QUEUE[#ASSET_QUEUE + 1] = id
end
local function flushServerLoadsAsync()
    if #ASSET_QUEUE == 0 then return end
    local jobs = ASSET_QUEUE
    ASSET_QUEUE = {}
    ASSET_SEEN = {}
    local cursor = 0
    for _ = 1, math.min(ASSET_WORKERS, #jobs) do
        task.spawn(function()
            while true do
                cursor += 1
                local index = cursor
                local id = jobs[index]
                if not id then break end
                triggerServerLoad(id)
                task.wait()
            end
        end)
    end
end
local SL_CACHE = {}
local function injectStudioLiteUI(scr, sourceMap)
    if not scr:IsA("LuaSourceContainer") then return end
    local path = scr.ClassName .. ":" .. scr.Name
    local realSource = _G.BiiLxNL_RAW_SOURCES[scr] or (sourceMap and sourceMap[path])
    if not realSource then pcall(function() realSource = scr.Source end) end
    if realSource and #realSource > 0 then local _nullpat = string.char(0); realSource = realSource:gsub(_nullpat .. "*$", "") else realSource = "" end
    _G.BiiLxNL_RAW_SOURCES[scr] = realSource
    local UI_TEXT = realSource
    if #UI_TEXT > 150000 then UI_TEXT = UI_TEXT:sub(1, 150000) end
    local existingTB = scr:FindFirstChild("SL_CodeTextBox")
    if existingTB then
        existingTB.Text = UI_TEXT
        if scr.ClassName == "ModuleScript" then
            local ro = scr:FindFirstChild("SL_1ReadOnly")
            if ro then ro.ContentText = UI_TEXT; ro.Text = UI_TEXT end
        end
        return
    end
    local serverFuncs = getStudioLiteServerFuncs()
    if not serverFuncs then return end
    local map = { Script = "InsertScriptScript", LocalScript = "InsertLocalScriptLocalScript", ModuleScript = "InsertModuleScriptModuleScript" }
    local assetName = map[scr.ClassName]
    if not assetName then return end
    if not SL_CACHE[assetName] then
        pcall(function()
            serverFuncs:InvokeServer("LoadAssetToPlayerGui", assetName)
            local guiF = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild(assetName, 3)
            if guiF then
                SL_CACHE[assetName] = {}
                for _, c in ipairs(guiF:GetChildren()) do table.insert(SL_CACHE[assetName], c:Clone()) end
                serverFuncs:InvokeServer("ClearAssetFromPlayerGui", assetName)
            end
        end)
    end
    if not SL_CACHE[assetName] then return end
    pcall(function()
        for _, c in ipairs(SL_CACHE[assetName]) do c:Clone().Parent = scr end
        local tb = scr:FindFirstChild("SL_CodeTextBox")
        if tb then
            tb.Text = UI_TEXT
            if scr.ClassName == "ModuleScript" then
                local ro = scr:FindFirstChild("SL_1ReadOnly")
                if ro then ro.ContentText = UI_TEXT; ro.Text = UI_TEXT end
            end
        end
    end)
end
local function injectAllScripts(root, sourceMap)
    if not root then return 0 end
    local list = {}
    if root:IsA("LuaSourceContainer") then table.insert(list, root) end
    for _, d in ipairs(root:GetDescendants()) do if d:IsA("LuaSourceContainer") then table.insert(list, d) end end
    local count = 0
    for _, s in ipairs(list) do pcall(injectStudioLiteUI, s, sourceMap); count = count + 1; task.wait(0.02) end
    return count
end
local function ApplyStudioLiteProperties(obj)
    if not obj then return end
    pcall(function()
        if obj:IsA("BasePart") then
            local originalAnchor = obj.Anchored
            local originalCollide = obj.CanCollide
            obj.Anchored = true
            if obj:GetAttribute("SL_Anchored") == nil then obj:SetAttribute("SL_Anchored", originalAnchor) end
            if obj:GetAttribute("SL_CanCollide") == nil then obj:SetAttribute("SL_CanCollide", originalCollide) end
        end
    end)
    for _, child in ipairs(obj:GetChildren()) do ApplyStudioLiteProperties(child) end
end
local function LoadAssetsToSLServer(obj)
    local function scan(node)
        pcall(function()
            if node:IsA("MeshPart") then triggerServerLoad(node.MeshId); triggerServerLoad(node.TextureID)
            elseif node:IsA("Decal") or node:IsA("Texture") then triggerServerLoad(node.Texture)
            elseif node:IsA("SpecialMesh") then triggerServerLoad(node.MeshId); triggerServerLoad(node.TextureId)
            elseif node:IsA("Clothing") or node:IsA("ShirtGraphic") then triggerServerLoad(node.ClassName == "ShirtGraphic" and node.Graphic or node[node.ClassName.."Template"])
            elseif node:IsA("UnionOperation") or node:IsA("PartOperation") then triggerServerLoad(node.AssetId) end
        end)
        for _, child in ipairs(node:GetChildren()) do scan(child) end
    end
    scan(obj)
end
local SVC_MAP = {
    Workspace = workspace,
    ReplicatedStorage = ReplicatedStorage,
    ReplicatedFirst = game:GetService("ReplicatedFirst"),
    StarterGui = game:GetService("StarterGui"),
    StarterPack = game:GetService("StarterPack"),
    StarterPlayer = game:GetService("StarterPlayer"),
    Lighting = game:GetService("Lighting"),
    SoundService = game:GetService("SoundService"),
    ServerScriptService = _G.sss or ReplicatedStorage,
    ServerStorage = _G.ss or ReplicatedStorage,
    Teams = ReplicatedStorage,
    Chat = ReplicatedStorage
}
local function setEnumFromValue(obj, propName, rawValue)
    local okCurrent, current = pcall(function() return obj[propName] end)
    if not okCurrent or typeof(current) ~= "EnumItem" then return false end
    local okType, enumType = pcall(function() return current.EnumType end)
    if not okType or not enumType then return false end
    for _, item in ipairs(enumType:GetEnumItems()) do
        if item.Value == rawValue then
            return pcall(function() obj[propName] = item end)
        end
    end
    return false
end
local READONLY_GEOMETRY_PROPS = {
    MeshId = true,
    MeshID = true,
    MeshContent = true,
    MeshSize = true,
    InitialSize = true,
    PhysicsData = true,
    PhysicalConfigData = true,
    EditableMeshString = true,
    AssetId = true,
    ChildData = true,
    ChildData2 = true,
    MeshData = true,
    MeshData2 = true,
}
local SERIALIZED_PROPERTY_ALIAS = {
    size = "Size",
    shape = "Shape",
    Color3uint8 = "Color",
    MaterialVariantSerialized = "MaterialVariant",
}
local function runtimePropertyName(propName)
    return SERIALIZED_PROPERTY_ALIAS[propName] or propName
end
local function applyDecodedProperty(obj, propName, value, typeID)
    if value == nil then return true end
    if propName == "Source" or propName == "ContentText" then
        if obj:IsA("LuaSourceContainer") and type(value) == "string" then
            local clean = value:gsub(string.char(0) .. "*$", "")
            _G.BiiLxNL_RAW_SOURCES[obj] = clean
            local refKey = obj:GetAttribute("BIILXNL_Ref")
            if refKey ~= nil then
                _G.BiiLxNL_RAW_SOURCE_BY_REF[tostring(refKey)] = clean
            end
        end
        return true
    end
    if typeID == 0x13 then return true end
    if typeID == 0x1F or typeID == 0x21 then return true end
    if typeID == 0x22 and type(value) == "table" then return true end
    if READONLY_GEOMETRY_PROPS[propName] then
        return true
    end
    local runtimeName = runtimePropertyName(propName)
    if runtimeName == "MaterialVariant" and value == "" then
        return true
    end
    if typeID == 0x12 and type(value) == "number" then
        if setEnumFromValue(obj, runtimeName, value) then
            return true
        end
    end
    return pcall(function()
        obj[runtimeName] = value
    end)
end
local function assetIdFromValue(v)
    if v == nil then return nil end
    if type(v) == "number" then
        if v > 0 then return math.floor(v) end
        return nil
    end
    if type(v) == "string" then
        local id = v:match("rbxassetid://(%d+)")
            or v:match("[?&]id=(%d+)")
            or v:match("(%d+)")
        return id and tonumber(id) or nil
    end
    local okUri, uri = pcall(function()
        if typeof(v) == "Content" and v.Uri then return v.Uri end
        return tostring(v)
    end)
    if okUri and uri then
        local id = tostring(uri):match("(%d+)")
        return id and tonumber(id) or nil
    end
    return nil
end
local function contentFromAssetIdCompat(id)
    if not id then return nil end
    local okContent, content = pcall(function()
        if Content and type(Content.fromAssetId) == "function" then
            return Content.fromAssetId(id)
        end
        if Content and type(Content.fromUri) == "function" then
            return Content.fromUri("rbxassetid://" .. tostring(id))
        end
        return nil
    end)
    if okContent and content then
        return content
    end
    return "rbxassetid://" .. tostring(id)
end
local function detachFirstGeometry(root, wantedClass)
    if not root then return nil end
    local candidate
    if root:IsA("BasePart") then
        if not wantedClass or root.ClassName == wantedClass then
            candidate = root
        end
    end
    if not candidate then
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("BasePart") then
                if not wantedClass or d.ClassName == wantedClass then
                    candidate = d
                    break
                end
            end
        end
    end
    if not candidate and root:IsA("BasePart") then
        candidate = root
    end
    if not candidate then
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("BasePart") then
                candidate = d
                break
            end
        end
    end
    if not candidate then return nil end
    candidate.Parent = nil
    if root ~= candidate then
        pcall(function() root:Destroy() end)
    end
    return candidate
end
local function tryGameGetObjectsGeometry(id, wantedClass)
    if not id then return nil end
    local ok, objects = pcall(function()
        return game:GetObjects("rbxassetid://" .. tostring(id))
    end)
    if not ok or type(objects) ~= "table" then return nil end
    for _, root in ipairs(objects) do
        local geo = detachFirstGeometry(root, wantedClass)
        if geo then
            for _, other in ipairs(objects) do
                if other ~= geo and other.Parent == nil then
                    pcall(function() other:Destroy() end)
                end
            end
            return geo
        end
    end
    for _, root in ipairs(objects) do
        pcall(function() root:Destroy() end)
    end
    return nil
end
local function tryAssetServiceMesh(id)
    if not id then return nil, "no mesh id" end
    local content = contentFromAssetIdCompat(id)
    local errors = {}
    local ok1, mesh1 = pcall(function()
        return AssetService:CreateMeshPartAsync(content, {})
    end)
    if ok1 and mesh1 and mesh1:IsA("MeshPart") then
        return mesh1, "AssetService"
    end
    if not ok1 then table.insert(errors, tostring(mesh1)) end
    local ok2, mesh2 = pcall(function()
        return AssetService:CreateMeshPartAsync("rbxassetid://" .. tostring(id), {})
    end)
    if ok2 and mesh2 and mesh2:IsA("MeshPart") then
        return mesh2, "AssetServiceLegacy"
    end
    if not ok2 then table.insert(errors, tostring(mesh2)) end
    local getObj = tryGameGetObjectsGeometry(id, "MeshPart")
    if getObj and getObj:IsA("BasePart") then
        return getObj, "GetObjects"
    end
    return nil, table.concat(errors, " | ")
end
local function serializedSize(p)
    if not p then return nil end
    local s = p.size or p.Size
    if typeof(s) == "Vector3" then
        return Vector3.new(
            math.max(math.abs(s.X), 0.001),
            math.max(math.abs(s.Y), 0.001),
            math.max(math.abs(s.Z), 0.001)
        )
    end
    return nil
end
local function serializedColor(p)
    if not p then return nil end
    local c = p.Color3uint8 or p.Color
    if typeof(c) == "Color3" then return c end
    return nil
end
local function applyBaseVisualState(obj, p)
    if not obj or not obj:IsA("BasePart") or not p then return end
    local s = serializedSize(p)
    if s then pcall(function() obj.Size = s end) end
    if typeof(p.CFrame) == "CFrame" then
        pcall(function() obj.CFrame = p.CFrame end)
    end
    local c = serializedColor(p)
    if c then pcall(function() obj.Color = c end) end
    if p.Transparency ~= nil then
        pcall(function() obj.Transparency = p.Transparency end)
    end
    if p.Reflectance ~= nil then
        pcall(function() obj.Reflectance = p.Reflectance end)
    end
    if p.Material ~= nil and type(p.Material) == "number" then
        pcall(function()
            setEnumFromValue(obj, "Material", p.Material)
        end)
    end
    if type(p.Anchored) == "boolean" then
        pcall(function()
            obj.Anchored = p.Anchored
        end)
    end
end
local function configureSpecialMeshScale(mesh, p)
    if not mesh or not p then return end
    local wantedSize = serializedSize(p)
    local originalSize = p.InitialSize or p.MeshSize
    if wantedSize
        and typeof(originalSize) == "Vector3"
        and math.abs(originalSize.X) > 1e-6
        and math.abs(originalSize.Y) > 1e-6
        and math.abs(originalSize.Z) > 1e-6 then
        mesh.Scale = Vector3.new(
            wantedSize.X / originalSize.X,
            wantedSize.Y / originalSize.Y,
            wantedSize.Z / originalSize.Z
        )
    else
        mesh.Scale = Vector3.new(1, 1, 1)
    end
end
local function makeSpecialMeshFallback(node, meshId)
    local p = node.Properties or {}
    local part = Instance.new("Part")
    part.Name = tostring(p.Name or "MeshPart")
    part.CanCollide = false
    applyBaseVisualState(part, p)
    local mesh = Instance.new("SpecialMesh")
    mesh.Name = "__BIILXNL_MeshVisual"
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = "rbxassetid://" .. tostring(meshId)
    local texId = assetIdFromValue(p.TextureID or p.TextureId or p.TextureContent)
    if texId then
        pcall(function()
            mesh.TextureId = "rbxassetid://" .. tostring(texId)
        end)
    end
    configureSpecialMeshScale(mesh, p)
    mesh.Parent = part
    return part
end
local function isMeshPartOnlyChildClass(className)
    return className == "SurfaceAppearance"
        or className == "WrapLayer"
        or className == "WrapTarget"
end
local function nodeNeedsNativeMeshPart(node)
    for _, child in ipairs(node.Children or {}) do
        if child.ClassName == "WrapLayer"
            or child.ClassName == "WrapTarget" then
            return true
        end
    end
    return false
end
local function tryCreateMeshPartNode(node)
    local p = node.Properties or {}
    local meshId = assetIdFromValue(p.MeshId or p.MeshID or p.MeshContent)
    if not meshId then
        return nil, "unresolved", "MeshId missing"
    end
    queueServerLoad(meshId)
    queueServerLoad(p.TextureID or p.TextureId or p.TextureContent)
    local needsNative = nodeNeedsNativeMeshPart(node)
    if FAST_IMPORT and not needsNative then
        local fallback = makeSpecialMeshFallback(node, meshId)
        return fallback, "fallback", "TurboSpecialMesh"
    end
    local native, method = tryAssetServiceMesh(meshId)
    if native then
        return native, "native", needsNative and "NativeForBaseWrap" or method
    end
    local fallback = makeSpecialMeshFallback(node, meshId)
    return fallback, "fallback", needsNative and "BaseWrapFallback" or "SpecialMesh"
end
local function makeCSGVisualFallback(node, assetId)
    local p = node.Properties or {}
    local part = Instance.new("Part")
    part.Name = tostring(p.Name or node.ClassName)
    part.CanCollide = false
    applyBaseVisualState(part, p)
    if assetId then
        local mesh = Instance.new("SpecialMesh")
        mesh.Name = "__BIILXNL_CSGVisual"
        mesh.MeshType = Enum.MeshType.FileMesh
        mesh.MeshId = "rbxassetid://" .. tostring(assetId)
        configureSpecialMeshScale(mesh, p)
        mesh.Parent = part
    end
    return part
end
local function tryLoadPartOperationNode(node)
    local p = node.Properties or {}
    local assetId = assetIdFromValue(p.AssetId)
    if assetId then
        queueServerLoad(assetId)
        if FAST_IMPORT then
            return makeCSGVisualFallback(node, assetId), "visual"
        end
        local obj = tryGameGetObjectsGeometry(assetId, node.ClassName)
        if obj then
            applyBaseVisualState(obj, p)
            return obj, "asset"
        end
        local meshPart = tryAssetServiceMesh(assetId)
        if meshPart and meshPart:IsA("BasePart") then
            applyBaseVisualState(meshPart, p)
            return meshPart, "mesh"
        end
        return makeCSGVisualFallback(node, assetId), "visual"
    end
    return makeCSGVisualFallback(node, nil), "proxy"
end
local function preloadNodeAssets(node)
    if not node or not node.Properties then return end
    local p = node.Properties
    if node.ClassName == "MeshPart" then
        queueServerLoad(p.MeshId or p.MeshContent)
        queueServerLoad(p.TextureID or p.TextureId or p.TextureContent)
    elseif node.ClassName == "SpecialMesh" then
        queueServerLoad(p.MeshId)
        queueServerLoad(p.TextureId or p.TextureID)
    elseif node.ClassName == "Decal" or node.ClassName == "Texture" then
        queueServerLoad(p.Texture)
    elseif node.ClassName == "Shirt" then
        queueServerLoad(p.ShirtTemplate)
    elseif node.ClassName == "Pants" then
        queueServerLoad(p.PantsTemplate)
    elseif node.ClassName == "ShirtGraphic" then
        queueServerLoad(p.Graphic)
    elseif node.ClassName == "UnionOperation"
        or node.ClassName == "PartOperation"
        or node.ClassName == "IntersectOperation" then
        queueServerLoad(p.AssetId)
    end
end
local function setScriptEnabledState(obj, enabled)
    if not obj or not obj:IsA("LuaSourceContainer") then
        return false
    end
    enabled = enabled ~= false
    local wrote = false
    local okEnabled = pcall(function()
        obj.Enabled = enabled
    end)
    if okEnabled then wrote = true end
    local okDisabled = pcall(function()
        obj.Disabled = not enabled
    end)
    if okDisabled then wrote = true end
    return wrote
end
local function getOriginalScriptEnabled(obj, node)
    local p = node and node.Properties or {}
    if p.Enabled ~= nil then
        return p.Enabled == true
    end
    if p.Disabled ~= nil then
        return p.Disabled ~= true
    end
    local okEnabled, enabled = pcall(function()
        return obj.Enabled
    end)
    if okEnabled and type(enabled) == "boolean" then
        return enabled
    end
    local okDisabled, disabled = pcall(function()
        return obj.Disabled
    end)
    if okDisabled and type(disabled) == "boolean" then
        return not disabled
    end
    return true
end
local function importedScriptShouldRun(obj)
    if not obj or not obj:IsA("LuaSourceContainer") then
        return false
    end
    local originalEnabled = obj:GetAttribute("BIILXNL_OriginalEnabled")
    if originalEnabled ~= nil then
        return originalEnabled == true
    end
    local legacyDisabled = obj:GetAttribute("BIILXNL_OriginalDisabled")
    if legacyDisabled ~= nil then
        return legacyDisabled == false
    end
    return true
end
local function importRootName(fileName)
    local base = tostring(fileName or "RBXL")
    base = base:gsub("%.[Rr][Bb][Xx][Ll][Xx]?$", "")
    base = base:gsub("[%c/\\:*?\"<>|]", "_")
    base = base:gsub("^%s+", ""):gsub("%s+$", "")
    if base == "" then base = "RBXL" end
    return base .. " IMPORTED BY NX COMMUNITY"
end
local function reportImportProgress(value, message)
    local cb = importProgressCB
    if type(cb) == "function" then
        pcall(cb, value, message)
    end
end
local function buildRBXL(parsed, sourceFileName)
    local made = {}
    local skipped = 0
    local failedProperties = 0
    local progressTotal = math.max(
        tonumber(parsed.Header and parsed.Header.InstanceCount) or 1,
        1
    )
    local progressMade = 0
    reportImportProgress(0.20, "BUILDING INSTANCES")
    local meshNative = 0
    local meshFallback = 0
    local meshUnresolved = 0
    local csgAsset = 0
    local csgProxy = 0
    local rootName = importRootName(sourceFileName)
    local oldRoot = workspace:FindFirstChild(rootName)
    if oldRoot then pcall(function() oldRoot:Destroy() end) end
    local importRoot = Instance.new("Folder")
    importRoot.Name = rootName
    importRoot:SetAttribute("BIILXNL_RBXL_IMPORT", true)
    importRoot:SetAttribute("BIILXNL_SourceFile", tostring(sourceFileName or ""))
    importRoot:SetAttribute("BIILXNL_InMemoryStaging", true)
    importRoot.Parent = nil
    local containers = {}
    local function newServiceFolder(key, displayName)
        local folder = Instance.new("Folder")
        folder.Name = displayName
        folder:SetAttribute("BIILXNL_ServiceKey", key)
        folder.Parent = importRoot
        containers[key] = folder
        return folder
    end
    newServiceFolder("WS",  "workspace(ws)")
    newServiceFolder("RS",  "replicate storage(rs)")
    newServiceFolder("RF",  "replicate first(rf)")
    newServiceFolder("L",   "lighting(l)")
    newServiceFolder("P",   "players(p)")
    newServiceFolder("SG",  "starter gui(sg)")
    newServiceFolder("STP", "starter pack(stp)")
    newServiceFolder("SP",  "starter player(sp)")
    newServiceFolder("SPS", "starter player script(sps)")
    newServiceFolder("SCS", "starter character script(scs)")
    newServiceFolder("SSS", "serverscriptservice(sss)")
    newServiceFolder("SS",  "server storage(ss)")
    newServiceFolder("TEAM", "teams(team)")
    newServiceFolder("SND",  "sound service(sound)")
    newServiceFolder("MAT",   "material service(mat)")
    newServiceFolder("TCS",   "text chat service(tcs)")
    newServiceFolder("CHAT",  "chat(chat)")
    newServiceFolder("LOC",   "localization service(loc)")
    newServiceFolder("TEST",  "test service(test)")
    newServiceFolder("HTTP",  "http service(http)")
    newServiceFolder("INS",   "insert service(ins)")
    newServiceFolder("TWEEN", "tween service(tween)")
    local serviceKeyByName = {
        Workspace = "WS",
        ReplicatedStorage = "RS",
        ReplicatedFirst = "RF",
        Lighting = "L",
        Players = "P",
        StarterGui = "SG",
        StarterPack = "STP",
        StarterPlayer = "SP",
        StarterPlayerScripts = "SPS",
        StarterCharacterScripts = "SCS",
        ServerScriptService = "SSS",
        ServerStorage = "SS",
        Teams = "TEAM",
        SoundService = "SND",
        MaterialService = "MAT",
        TextChatService = "TCS",
        Chat = "CHAT",
        LocalizationService = "LOC",
        TestService = "TEST",
        HttpService = "HTTP",
        InsertService = "INS",
        TweenService = "TWEEN",
    }
    local function routeForNode(node, inheritedKey)
        local className = tostring(node.ClassName or "")
        local nodeName = tostring((node.Properties and node.Properties.Name) or "")
        local direct = serviceKeyByName[className] or serviceKeyByName[nodeName]
        if direct then return direct end
        if inheritedKey == "SP" then
            if className == "StarterPlayerScripts" or nodeName == "StarterPlayerScripts" then
                return "SPS"
            elseif className == "StarterCharacterScripts" or nodeName == "StarterCharacterScripts" then
                return "SCS"
            end
        end
        return inheritedKey or "WS"
    end
    local function rememberStudioLiteState(obj, node)
        if not obj:IsA("BasePart") then return end
        local p = node.Properties or {}
        local originalAnchored
        if type(p.Anchored) == "boolean" then
            originalAnchored = p.Anchored
        else
            pcall(function()
                originalAnchored = obj.Anchored
            end)
        end
        if originalAnchored == nil then
            originalAnchored = false
        end
        local originalCanCollide
        if type(p.CanCollide) == "boolean" then
            originalCanCollide = p.CanCollide
        else
            pcall(function()
                originalCanCollide = obj.CanCollide
            end)
        end
        if originalCanCollide == nil then
            originalCanCollide = true
        end
        pcall(function()
            obj:SetAttribute("SL_Anchored", originalAnchored)
            obj:SetAttribute("BIILXNL_FileAnchored", originalAnchored)
            obj:SetAttribute("SL_CanCollide", originalCanCollide)
            obj.Anchored = true
        end)
    end
    local function disableImportedScript(obj, node)
        if not obj:IsA("LuaSourceContainer") then return end
        local originalEnabled = getOriginalScriptEnabled(obj, node)
        pcall(function()
            obj:SetAttribute("BIILXNL_OriginalEnabled", originalEnabled)
            obj:SetAttribute("BIILXNL_OriginalDisabled", not originalEnabled)
            obj:SetAttribute("BIILXNL_StagedDisabled", true)
        end)
        setScriptEnabledState(obj, false)
    end
    local function normalizePartGeometry(obj, node)
        if not obj:IsA("BasePart") then return end
        local p = node.Properties or {}
        applyBaseVisualState(obj, p)
        local special = obj:FindFirstChild("__BIILXNL_MeshVisual")
            or obj:FindFirstChild("__BIILXNL_CSGVisual")
        if special and special:IsA("SpecialMesh") then
            configureSpecialMeshScale(special, p)
        end
    end
    local function instantiateNode(node)
        if node.ClassName == "MeshPart" then
            local obj, mode = tryCreateMeshPartNode(node)
            if obj then
                if mode == "native" then
                    meshNative += 1
                elseif mode == "fallback" then
                    meshFallback += 1
                else
                    meshUnresolved += 1
                end
                return obj
            end
            meshUnresolved += 1
            return nil
        end
        if node.ClassName == "UnionOperation" or node.ClassName == "PartOperation" or node.ClassName == "IntersectOperation" then
            local obj, mode = tryLoadPartOperationNode(node)
            if obj then
                if mode == "asset" or mode == "mesh" or mode == "visual" then
                    csgAsset += 1
                else
                    csgProxy += 1
                end
                return obj
            end
            csgProxy += 1
            return nil
        end
        local ok, obj = pcall(Instance.new, node.ClassName)
        if ok then return obj end
        return nil
    end
    local buildBurstCount = 0
    local function createNode(node, parent, inheritedKey)
        local routeKey = routeForNode(node, inheritedKey)
        if isMeshPartOnlyChildClass(node.ClassName)
            and (not parent or not parent:IsA("MeshPart")) then
            skipped += 1
            return nil
        end
        local nodeName = tostring((node.Properties and node.Properties.Name) or "")
        local isServiceLike = node.IsService or node.Service
            or serviceKeyByName[node.ClassName]
            or serviceKeyByName[nodeName]
        if isServiceLike then
            local target = containers[routeKey] or containers.WS
            for _, child in ipairs(node.Children) do
                local childKey = routeForNode(child, routeKey)
                createNode(child, target, childKey)
            end
            return nil
        end
        preloadNodeAssets(node)
        local obj = instantiateNode(node)
        if not obj then
            skipped += 1
            for _, child in ipairs(node.Children) do
                createNode(child, parent or containers[routeKey] or containers.WS, routeKey)
            end
            return nil
        end
        made[node.Ref] = obj
        pcall(function()
            obj:SetAttribute("BIILXNL_ImportedObject", true)
            obj:SetAttribute("BIILXNL_Ref", tostring(node.Ref))
        end)
        if node.Properties.Name ~= nil then
            local okName = pcall(function()
                obj.Name = tostring(node.Properties.Name)
            end)
            if not okName then failedProperties += 1 end
        end
        for propName, value in pairs(node.Properties) do
            if propName ~= "Name" then
                local okProp = applyDecodedProperty(
                    obj,
                    propName,
                    value,
                    node.PropertyTypes and node.PropertyTypes[propName]
                )
                if not okProp then failedProperties += 1 end
            end
        end
        rememberStudioLiteState(obj, node)
        disableImportedScript(obj, node)
        normalizePartGeometry(obj, node)
        obj.Parent = parent or containers[routeKey] or containers.WS
        buildBurstCount += 1
        progressMade += 1
        if progressMade == 1 or progressMade % 120 == 0 then
            local ratio = math.min(progressMade / progressTotal, 1)
            reportImportProgress(
                0.20 + ratio * 0.55,
                ("GENERATING %d / %d"):format(progressMade, progressTotal)
            )
        end
        if buildBurstCount >= 600 then
            buildBurstCount = 0
            task.wait()
        end
        for _, child in ipairs(node.Children) do
            local meshPartOnly = isMeshPartOnlyChildClass(child.ClassName)
            if not (meshPartOnly and not obj:IsA("MeshPart")) then
                createNode(child, obj, routeKey)
            else
                skipped += 1
            end
        end
        return obj
    end
    for _, root in ipairs(parsed.Roots) do
        local key = routeForNode(root, "WS")
        local rootNameProp = tostring((root.Properties and root.Properties.Name) or "")
        if root.IsService or root.Service
            or serviceKeyByName[root.ClassName]
            or serviceKeyByName[rootNameProp] then
            createNode(root, containers[key], key)
        else
            createNode(root, containers.WS, "WS")
        end
    end
    for ref, node in pairs(parsed.Nodes) do
        local obj = made[ref]
        if obj and node.PropertyTypes then
            for propName, typeID in pairs(node.PropertyTypes) do
                if typeID == 0x13 then
                    local targetRef = node.Properties[propName]
                    local targetObj = made[targetRef]
                    if targetObj then
                        local okRef = pcall(function()
                            obj[propName] = targetObj
                        end)
                        if not okRef then failedProperties += 1 end
                    end
                elseif typeID == 0x22 then
                    local contentValue = node.Properties[propName]
                    if type(contentValue) == "table" and contentValue.__ContentObjectRef then
                        local targetObj = made[contentValue.__ContentObjectRef]
                        if targetObj then
                            local okRef = pcall(function()
                                obj[propName] = targetObj
                            end)
                            if not okRef then failedProperties += 1 end
                        end
                    end
                end
            end
        end
    end
    for ref, node in pairs(parsed.Nodes) do
        local obj = made[ref]
        if obj and obj:IsA("BasePart") then
            normalizePartGeometry(obj, node)
            pcall(function() obj.Anchored = true end)
        end
    end
    task.spawn(function()
        local scriptBatch = 0
        for _, obj in pairs(made) do
            if obj and obj.Parent and obj:IsA("LuaSourceContainer") then
                pcall(function()
                    injectStudioLiteUI(obj, {})
                end)
                scriptBatch += 1
                if scriptBatch >= 40 then
                    scriptBatch = 0
                    task.wait()
                end
            end
        end
    end)
    flushServerLoadsAsync()
    local madeCount = 0
    for _ in pairs(made) do madeCount += 1 end
    reportImportProgress(0.78, ("BUILD COMPLETE • %d INSTANCES"):format(madeCount))
    return madeCount, skipped, failedProperties,
        meshNative, meshFallback, meshUnresolved, csgAsset, csgProxy, importRoot
end
local function safeReadFile(path)
    if type(readfile) ~= "function" then
        return nil, "readfile tidak tersedia"
    end
    local ok, data = pcall(readfile, path)
    if not ok then return nil, tostring(data) end
    if type(data) ~= "string" or #data == 0 then
        return nil, "file kosong / tidak terbaca"
    end
    -- Diagnosa: apakah readfile membaca seluruh file?
    local expected
    if type(getfilesize) == "function" then
        local okS, v = pcall(getfilesize, path)
        if okS and tonumber(v) then expected = tonumber(v) end
    end
    if not expected and type(filesize) == "function" then
        local okS, v = pcall(filesize, path)
        if okS and tonumber(v) then expected = tonumber(v) end
    end
    if expected and #data < expected then
        return nil, ("readfile hanya membaca %d dari %d byte (dibatasi executor)"):format(#data, expected)
    end
    -- Diagnosa: file XML harus ditutup </roblox>
    if (data:find("<roblox ", 1, true) or data:find("<roblox>", 1, true))
        and not data:sub(-512):find("</roblox>", 1, true) then
        return nil, ("File XML tidak lengkap (tidak ada </roblox> di akhir, %d byte). "
            .. "File terpotong saat disimpan - copy ulang mapnya."):format(#data)
    end
    return data
end
local function xmlDecodeText(value)
    value = tostring(value or "")
    local cdata = value:match("^%s*<!%[CDATA%[(.*)%]%]>%s*$")
    if cdata ~= nil then
        return cdata
    end
    value = value:gsub("&#x([%x]+);", function(hex)
        local n = tonumber(hex, 16)
        if not n then return "" end
        if n <= 255 then return string.char(n) end
        if utf8 and utf8.char then
            local ok, ch = pcall(utf8.char, n)
            if ok then return ch end
        end
        return ""
    end)
    value = value:gsub("&#(%d+);", function(dec)
        local n = tonumber(dec)
        if not n then return "" end
        if n <= 255 then return string.char(n) end
        if utf8 and utf8.char then
            local ok, ch = pcall(utf8.char, n)
            if ok then return ch end
        end
        return ""
    end)
    value = value:gsub("&quot;", '"')
    value = value:gsub("&apos;", "'")
    value = value:gsub("&lt;", "<")
    value = value:gsub("&gt;", ">")
    value = value:gsub("&amp;", "&")
    return value
end
local function xmlNumber(inner, tag)
    local value = inner:match("<" .. tag .. ">%s*(.-)%s*</" .. tag .. ">")
    return tonumber(value)
end
local function xmlPropertyValue(tag, inner)
    if tag == "string" or tag == "ProtectedString" then
        return xmlDecodeText(inner)
    elseif tag == "BinaryString" or tag == "SharedString" then
        return xmlDecodeText(inner)
    elseif tag == "bool" then
        local v = tostring(inner):match("^%s*(.-)%s*$")
        return v == "true" or v == "1"
    elseif tag == "int" or tag == "int64"
        or tag == "float" or tag == "double" then
        return tonumber(tostring(inner):match("^%s*(.-)%s*$"))
    elseif tag == "token" then
        return tonumber(tostring(inner):match("^%s*(.-)%s*$")), 0x12
    elseif tag == "Ref" then
        local target = xmlDecodeText(inner):match("^%s*(.-)%s*$")
        if target == "" or target == "null" then
            return nil, 0x13
        end
        return {__XMLRef = target}, 0x13
    elseif tag == "Vector3" then
        local x = xmlNumber(inner, "X") or 0
        local y = xmlNumber(inner, "Y") or 0
        local z = xmlNumber(inner, "Z") or 0
        return Vector3.new(x, y, z)
    elseif tag == "Vector2" then
        local x = xmlNumber(inner, "X") or 0
        local y = xmlNumber(inner, "Y") or 0
        return Vector2.new(x, y)
    elseif tag == "Color3" then
        local r = xmlNumber(inner, "R") or 0
        local g = xmlNumber(inner, "G") or 0
        local b = xmlNumber(inner, "B") or 0
        return Color3.new(r, g, b)
    elseif tag == "Color3uint8" then
        local packed = tonumber(tostring(inner):match("^%s*(%d+)%s*$"))
        if not packed then return nil end
        local r = math.floor(packed / 65536) % 256
        local g = math.floor(packed / 256) % 256
        local b = packed % 256
        return Color3.fromRGB(r, g, b)
    elseif tag == "CoordinateFrame" or tag == "CFrame" then
        local x = xmlNumber(inner, "X") or 0
        local y = xmlNumber(inner, "Y") or 0
        local z = xmlNumber(inner, "Z") or 0
        local r00 = xmlNumber(inner, "R00") or 1
        local r01 = xmlNumber(inner, "R01") or 0
        local r02 = xmlNumber(inner, "R02") or 0
        local r10 = xmlNumber(inner, "R10") or 0
        local r11 = xmlNumber(inner, "R11") or 1
        local r12 = xmlNumber(inner, "R12") or 0
        local r20 = xmlNumber(inner, "R20") or 0
        local r21 = xmlNumber(inner, "R21") or 0
        local r22 = xmlNumber(inner, "R22") or 1
        return CFrame.new(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
    elseif tag == "OptionalCoordinateFrame" then
        if inner:find("<CFrame>", 1, true) then
            local body = inner:match("<CFrame>(.-)</CFrame>") or inner
            return xmlPropertyValue("CFrame", body)
        end
        return nil
    elseif tag == "UDim" then
        local s = xmlNumber(inner, "S") or 0
        local o = xmlNumber(inner, "O") or 0
        return UDim.new(s, o)
    elseif tag == "UDim2" then
        local xs = xmlNumber(inner, "XS") or 0
        local xo = xmlNumber(inner, "XO") or 0
        local ys = xmlNumber(inner, "YS") or 0
        local yo = xmlNumber(inner, "YO") or 0
        return UDim2.new(xs, xo, ys, yo)
    elseif tag == "BrickColor" then
        local n = tonumber(tostring(inner):match("^%s*(%d+)%s*$"))
        if n then
            local ok, value = pcall(BrickColor.new, n)
            if ok then return value end
        end
        return nil
    elseif tag == "Content" then
        local url = inner:match("<url>(.-)</url>")
        if url then return xmlDecodeText(url) end
        if inner:find("<null", 1, true) then return "" end
        return xmlDecodeText(inner:gsub("<[^>]+>", ""))
    elseif tag == "NumberRange" then
        local min = xmlNumber(inner, "Min")
        local max = xmlNumber(inner, "Max")
        if min ~= nil and max ~= nil then
            return NumberRange.new(min, max)
        end
    elseif tag == "Rect2D" then
        local minBlock = inner:match("<min>(.-)</min>")
        local maxBlock = inner:match("<max>(.-)</max>")
        if minBlock and maxBlock then
            local minX = xmlNumber(minBlock, "X") or 0
            local minY = xmlNumber(minBlock, "Y") or 0
            local maxX = xmlNumber(maxBlock, "X") or 0
            local maxY = xmlNumber(maxBlock, "Y") or 0
            return Rect.new(minX, minY, maxX, maxY)
        end
    elseif tag == "NumberSequence" then
        local numbers = {}
        for n in xmlDecodeText(inner):gmatch("[-+]?[%d%.]+[eE]?[-+]?%d*") do
            local value = tonumber(n)
            if value then numbers[#numbers + 1] = value end
        end
        if #numbers >= 3 then
            local keypoints = {}
            for i = 1, #numbers - 2, 3 do
                local ok, kp = pcall(NumberSequenceKeypoint.new,
                    numbers[i], numbers[i + 1], numbers[i + 2])
                if ok then keypoints[#keypoints + 1] = kp end
            end
            if #keypoints >= 2 then
                local ok, seq = pcall(NumberSequence.new, keypoints)
                if ok then return seq end
            end
        end
    elseif tag == "Font" then
        local family = inner:match("<Family>%s*<url>(.-)</url>%s*</Family>")
        local weight = tonumber(inner:match("<Weight>%s*(%d+)%s*</Weight>")) or 400
        local style = inner:match("<Style>%s*(.-)%s*</Style>") or "Normal"
        if family and Font then
            family = xmlDecodeText(family)
            local enumWeight = Enum.FontWeight.Regular
            pcall(function() enumWeight = Enum.FontWeight:FromValue(weight) end)
            local enumStyle = Enum.FontStyle.Normal
            if style == "Italic" then enumStyle = Enum.FontStyle.Italic end
            local ok, font = pcall(Font.new, family, enumWeight, enumStyle)
            if ok then return font end
        end
    end
    return nil
end
local function parseRobloxXML(data)
    if type(data) ~= "string" then
        return nil, "XML data bukan string"
    end
    data = data:gsub("^\239\187\191", "")
    if not data:find("<roblox", 1, true) then
        return nil, "Roblox XML root <roblox> tidak ditemukan"
    end
    local nodes = {}
    local roots = {}
    local referentToRef = {}
    local nextRef = 1
    local function parseProperties(body, node)
        local pos = 1
        while true do
            local openStart, openEnd, tag, attrs = body:find("<([%w]+)(.-)>", pos)
            if not openStart then break end
            local propName = attrs:match('name="([^"]+)"')
            if not propName then
                pos = openEnd + 1
            else
                local closeTag = "</" .. tag .. ">"
                local closeStart, closeEnd = body:find(closeTag, openEnd + 1, true)
                if not closeStart then break end
                local inner = body:sub(openEnd + 1, closeStart - 1)
                local value, typeID = xmlPropertyValue(tag, inner)
                if value ~= nil then
                    node.Properties[propName] = value
                end
                if typeID ~= nil then
                    node.PropertyTypes[propName] = typeID
                end
                pos = closeEnd + 1
            end
        end
    end
    -- Parser iteratif (tanpa rekursi) yang mengerti CDATA, jadi isi script
    -- yang mengandung "</Properties>" / "<Item" tidak merusak struktur.
    local function findPropertiesEnd(from)
        local scan = from
        while true do
            local cdata = data:find("<![CDATA[", scan, true)
            local close, closeEnd = data:find("</Properties>", scan, true)
            if not close then return nil end
            if cdata and cdata < close then
                local ce = data:find("]]>", cdata + 9, true)
                if not ce then return nil end
                scan = ce + 3
            else
                return close, closeEnd
            end
        end
    end

    local stack = {}
    local len = #data
    local pos = 1
    while pos <= len do
        local lt = data:find("<", pos, true)
        if not lt then break end
        local c2 = data:sub(lt + 1, lt + 1)
        if c2 == "/" then
            if data:sub(lt, lt + 6) == "</Item>" then
                stack[#stack] = nil
                pos = lt + 7
            else
                local gt = data:find(">", lt, true)
                pos = (gt or len) + 1
            end
        elseif data:sub(lt, lt + 8) == "<![CDATA[" then
            local ce = data:find("]]>", lt + 9, true)
            pos = ce and (ce + 3) or (len + 1)
        elseif data:sub(lt, lt + 3) == "<!--" then
            local ce = data:find("-->", lt + 4, true)
            pos = ce and (ce + 3) or (len + 1)
        elseif data:sub(lt, lt + 4) == "<Item" and data:sub(lt + 5, lt + 5):match("[%s>/]") then
            local gt = data:find(">", lt, true)
            if not gt then
                return nil, "XML PARSE ERROR: Item open tag tidak selesai (file terpotong, " .. len .. " byte)"
            end
            local openTag = data:sub(lt, gt)
            local className = openTag:match('class="([^"]+)"')
            if not className then
                return nil, "XML PARSE ERROR: Item tanpa class"
            end
            local referent = openTag:match('referent="([^"]+)"')
            local ref = nextRef
            nextRef += 1
            local node = {
                Ref = ref,
                ClassName = xmlDecodeText(className),
                Properties = {},
                PropertyTypes = {},
                Children = {},
                Service = false,
                IsService = false,
                XMLReferent = referent,
            }
            nodes[ref] = node
            if referent and referent ~= "" then
                referentToRef[referent] = ref
            end
            local parent = stack[#stack]
            if parent then
                parent.Children[#parent.Children + 1] = node
            else
                roots[#roots + 1] = node
            end
            if openTag:sub(-2, -2) ~= "/" then
                stack[#stack + 1] = node
            end
            pos = gt + 1
        elseif data:sub(lt, lt + 11) == "<Properties>" then
            local node = stack[#stack]
            local cs, ce = findPropertiesEnd(lt + 12)
            if not cs then
                return nil, "XML PARSE ERROR: <Properties> tidak ditutup (file terpotong, " .. len .. " byte)"
            end
            if node then
                parseProperties(data:sub(lt + 12, cs - 1), node)
            end
            pos = ce + 1
        else
            local gt = data:find(">", lt, true)
            pos = (gt or len) + 1
        end
    end
    if #stack > 0 then
        local last = stack[#stack]
        local tail = (data:sub(-80):gsub("[%c]", " "))
        return nil, ("XML PARSE ERROR: %d Item belum ditutup (terakhir: %s \"%s\") | %d byte | ujung file: ...%s"):format(
            #stack, tostring(last.ClassName), tostring(last.Properties and last.Properties.Name or "?"), len, tail)
    end
    if #roots == 0 then
        return nil, "Roblox XML tidak memiliki Item"
    end
    for _, node in pairs(nodes) do
        for propName, typeID in pairs(node.PropertyTypes) do
            if typeID == 0x13 then
                local value = node.Properties[propName]
                if type(value) == "table" and value.__XMLRef then
                    node.Properties[propName] = referentToRef[value.__XMLRef] or -1
                end
            end
        end
    end
    local serviceNames = {
        Workspace=true, Players=true, Lighting=true, ReplicatedFirst=true,
        ReplicatedStorage=true, StarterGui=true, StarterPack=true,
        StarterPlayer=true, Teams=true, ServerScriptService=true,
        ServerStorage=true, SoundService=true, MaterialService=true,
        TextChatService=true, Chat=true, LocalizationService=true,
        TestService=true, HttpService=true, InsertService=true, TweenService=true,
    }
    for _, root in ipairs(roots) do
        local rootName = tostring(root.Properties.Name or "")
        if serviceNames[root.ClassName] or serviceNames[rootName] then
            root.Service = true
            root.IsService = true
        end
    end
    return {
        Header = {
            ClassCount = 0,
            InstanceCount = nextRef - 1,
            Format = "XML",
        },
        Nodes = nodes,
        Roots = roots,
        Services = {},
        SharedStrings = {},
    }, nil
end
local function detectRobloxSerialization(data)
    if type(data) ~= "string" or #data == 0 then
        return nil
    end
    if data:sub(1, 14) == "<roblox!" .. string.char(137,255,13,10,26,10) then
        return "BINARY"
    end
    local sample = data:sub(1, 4096):gsub("^\239\187\191", "")
    if sample:find("<roblox", 1, true) then
        return "XML"
    end
    return nil
end
local function importRBXL(fileInfo)
    reportImportProgress(0.02, "READING PLACE FILE")
    local data, readErr = safeReadFile(fileInfo.path)
    reportImportProgress(0.08, "PLACE FILE LOADED")
    if not data then
        return false, "READ ERROR: " .. tostring(readErr)
    end
    local serialization = detectRobloxSerialization(data)
    if not serialization then
        return false, "File bukan RBXL/RBXLX Roblox yang valid"
    end
    local parsed, parseErr
    if serialization == "BINARY" then
        if type(string.unpack) ~= "function" then
            return false, "COMPAT ERROR: string.unpack tidak tersedia"
        end
        if type(bit32) ~= "table" then
            return false, "COMPAT ERROR: bit32 tidak tersedia"
        end
        reportImportProgress(0.12, "PARSING RBXL BINARY")
        local okParse, result, err = pcall(parseRBXLBinary, data)
        if not okParse then
            return false, "PARSER CRASH: " .. tostring(result)
        end
        parsed, parseErr = result, err
    else
        reportImportProgress(0.12, "PARSING RBXLX XML")
        local okParse, result, err = pcall(parseRobloxXML, data)
        if not okParse then
            return false, "XML PARSER CRASH: " .. tostring(result)
        end
        parsed, parseErr = result, err
    end
    if not parsed then
        return false, "PARSE ERROR: " .. tostring(parseErr or "unknown")
    end
    reportImportProgress(
        0.18,
        ("PARSED %s • %d INSTANCES"):format(
            serialization,
            tonumber(parsed.Header and parsed.Header.InstanceCount) or 0
        )
    )
    local okBuild, madeCount, skipped, failedProperties,
        meshNative, meshFallback, meshUnresolved, csgAsset, csgProxy, importRoot = pcall(
            buildRBXL,
            parsed,
            fileInfo.name
        )
    if not okBuild then
        return false, "BUILD ERROR: " .. tostring(madeCount)
    end
    local rootLabel = importRoot and importRoot.Name or importRootName(fileInfo.name)
    return true, ("%s OK %d | %s | mesh N:%d F:%d U:%d | CSG A:%d P:%d | prop:%d"):format(
        serialization,
        madeCount or 0,
        rootLabel,
        meshNative or 0,
        meshFallback or 0,
        meshUnresolved or 0,
        csgAsset or 0,
        csgProxy or 0,
        failedProperties or 0
    ), importRoot
end
local function collectRBXMSources(parsed)
    local queues = {}
    local function add(node)
        local p = node.Properties or {}
        local source = p.Source or p.ContentText
        if type(source) == "string" and source ~= "" then
            source = source:gsub(string.char(0) .. "*$", "")
            local key =
                tostring(node.ClassName or "")
                .. "\0"
                .. tostring(p.Name or "")
            queues[key] = queues[key] or {}
            queues[key][#queues[key] + 1] = source
        end
        for _, child in ipairs(node.Children or {}) do
            add(child)
        end
    end
    for _, root in ipairs(parsed.Roots or {}) do
        add(root)
    end
    return queues
end
local function takeRBXMSource(sourceQueues, obj)
    local key = obj.ClassName .. "\0" .. obj.Name
    local queue = sourceQueues[key]
    if not queue or #queue == 0 then
        return nil
    end
    local source = queue[1]
    table.remove(queue, 1)
    return source
end
local function tryWriteRBXMSource(scr, source)
    if not scr or not scr:IsA("LuaSourceContainer")
        or type(source) ~= "string"
        or source == "" then
        return false
    end
    _G.BiiLxNL_RAW_SOURCES[scr] = source
    local refKey = scr:GetAttribute("BIILXNL_Ref")
    if refKey ~= nil then
        _G.BiiLxNL_RAW_SOURCE_BY_REF[tostring(refKey)] = source
    end
    if type(setscriptable) == "function" then
        pcall(setscriptable, scr, "Source", true)
    end
    return pcall(function()
        scr.Source = source
    end)
end
local function queueAssetsFromRBXM(root)
    local all = {root}
    for _, d in ipairs(root:GetDescendants()) do
        all[#all + 1] = d
    end
    for _, obj in ipairs(all) do
        pcall(function()
            if obj:IsA("MeshPart") then
                queueServerLoad(obj.MeshId)
                queueServerLoad(obj.TextureID)
            elseif obj:IsA("SpecialMesh") then
                queueServerLoad(obj.MeshId)
                queueServerLoad(obj.TextureId)
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                queueServerLoad(obj.Texture)
            elseif obj:IsA("Shirt") then
                queueServerLoad(obj.ShirtTemplate)
            elseif obj:IsA("Pants") then
                queueServerLoad(obj.PantsTemplate)
            elseif obj:IsA("ShirtGraphic") then
                queueServerLoad(obj.Graphic)
            elseif obj:IsA("UnionOperation")
                or obj:IsA("PartOperation")
                or obj:IsA("IntersectOperation") then
                queueServerLoad(obj.AssetId)
            end
        end)
    end
end
local function buildRBXModelParsed(parsed, sourceFileName)
    local made = {}
    local importedRoots = {}
    local skipped = 0
    local failedProperties = 0
    local function instantiateModelNode(node)
        if node.ClassName == "MeshPart" then
            local obj = tryCreateMeshPartNode(node)
            if obj then return obj end
        elseif node.ClassName == "UnionOperation"
            or node.ClassName == "PartOperation"
            or node.ClassName == "IntersectOperation" then
            local obj = tryLoadPartOperationNode(node)
            if obj then return obj end
        end
        local ok, obj = pcall(Instance.new, node.ClassName)
        if ok then return obj end
        return nil
    end
    local function createNode(node, parent)
        preloadNodeAssets(node)
        local obj = instantiateModelNode(node)
        if not obj then
            skipped += 1
            for _, child in ipairs(node.Children or {}) do
                createNode(child, parent)
            end
            return nil
        end
        made[node.Ref] = obj
        pcall(function()
            obj:SetAttribute("BIILXNL_ImportedObject", true)
            obj:SetAttribute("BIILXNL_Ref", tostring(node.Ref))
            obj:SetAttribute("BIILXNL_RBXMSource", tostring(sourceFileName or ""))
        end)
        if node.Properties and node.Properties.Name ~= nil then
            pcall(function()
                obj.Name = tostring(node.Properties.Name)
            end)
        end
        for propName, value in pairs(node.Properties or {}) do
            if propName ~= "Name" then
                local okProp = applyDecodedProperty(
                    obj,
                    propName,
                    value,
                    node.PropertyTypes and node.PropertyTypes[propName]
                )
                if not okProp then failedProperties += 1 end
            end
        end
        if obj:IsA("BasePart") then
            local original = obj.Anchored
            if node.Properties and type(node.Properties.Anchored) == "boolean" then
                original = node.Properties.Anchored
            end
            pcall(function()
                obj:SetAttribute("BIILXNL_FileAnchored", original)
                obj:SetAttribute("BIILXNL_AutoAnchored", true)
                obj.Anchored = true
            end)
        end
        obj.Parent = parent
        for _, child in ipairs(node.Children or {}) do
            if not (isMeshPartOnlyChildClass(child.ClassName) and not obj:IsA("MeshPart")) then
                createNode(child, obj)
            else
                skipped += 1
            end
        end
        return obj
    end
    for _, root in ipairs(parsed.Roots or {}) do
        local obj = createNode(root, nil)
        if obj then
            obj.Parent = workspace
            importedRoots[#importedRoots + 1] = obj
        end
    end
    for ref, node in pairs(parsed.Nodes or {}) do
        local obj = made[ref]
        if obj and node.PropertyTypes then
            for propName, typeID in pairs(node.PropertyTypes) do
                if typeID == 0x13 then
                    local target = made[node.Properties[propName]]
                    if target then
                        pcall(function() obj[propName] = target end)
                    end
                end
            end
        end
    end
    for ref, obj in pairs(made) do
        local node = parsed.Nodes and parsed.Nodes[ref]
        if obj:IsA("LuaSourceContainer") and node then
            local source = node.Properties and (node.Properties.Source or node.Properties.ContentText)
            if type(source) == "string" and source ~= "" then
                pcall(function() tryWriteRBXMSource(obj, source) end)
            end
            pcall(function() injectStudioLiteUI(obj, {}) end)
        end
        if obj:IsA("BasePart") then
            pcall(function()
                obj.Anchored = true
                obj:SetAttribute("BIILXNL_AutoAnchored", true)
            end)
        end
    end
    for _, root in ipairs(importedRoots) do
        pcall(function() queueAssetsFromRBXM(root) end)
    end
    flushServerLoadsAsync()
    local count = 0
    for _ in pairs(made) do count += 1 end
    return importedRoots, count, skipped, failedProperties
end
local function importRBXM(fileInfo)
    reportImportProgress(0.02, "READING RBXM")
    local data, readErr = safeReadFile(fileInfo.path)
    if not data then
        return false, "READ ERROR: " .. tostring(readErr)
    end
    reportImportProgress(0.10, "MODEL FILE LOADED")
    local serialization = detectRobloxSerialization(data)
    if not serialization then
        return false, "File bukan RBXM/RBXMX Roblox yang valid"
    end
    if serialization == "XML" then
        reportImportProgress(0.16, "PARSING RBXMX XML")
        local okParsed, parsed, parseErr = pcall(parseRobloxXML, data)
        if not okParsed then
            return false, "XML PARSER CRASH: " .. tostring(parsed)
        end
        if not parsed then
            return false, "RBXMX PARSE ERROR: " .. tostring(parseErr or "unknown")
        end
        reportImportProgress(0.34, "BUILDING RBXMX MODEL")
        local okBuild, roots, count, skipped, failedProperties = pcall(
            buildRBXModelParsed,
            parsed,
            fileInfo.name
        )
        if not okBuild then
            return false, "RBXMX BUILD ERROR: " .. tostring(roots)
        end
        reportImportProgress(1.00, "RBXMX GENERATION COMPLETE")
        return true,
            ("RBXMX XML OK • %d object(s) • skipped:%d • prop:%d"):format(
                count or 0,
                skipped or 0,
                failedProperties or 0
            ),
            roots and roots[1] or nil
    end
    local sourceQueues = {}
    if serialization == "BINARY" then
        reportImportProgress(0.15, "PARSING RBXM SOURCES")
        local okParsed, parsed = pcall(parseRBXLBinary, data)
        if okParsed and parsed then
            sourceQueues = collectRBXMSources(parsed)
        end
    end
    reportImportProgress(0.24, "REGISTERING RBXM ASSET")
    local objects
    local loadMethod = "unknown"
    if type(getcustomasset) == "function" then
        local okAsset, customAsset = pcall(getcustomasset, fileInfo.path)
        if okAsset and customAsset then
            local okObjects, result = pcall(function()
                return game:GetObjects(customAsset)
            end)
            if okObjects and type(result) == "table" and #result > 0 then
                objects = result
                loadMethod = "getcustomasset"
            end
        end
    end
    if not objects then
        local okObjects, result = pcall(function()
            return game:GetObjects("rbxasset://" .. tostring(fileInfo.path))
        end)
        if okObjects and type(result) == "table" and #result > 0 then
            objects = result
            loadMethod = "rbxasset"
        end
    end
    if not objects then
        return false,
            "RBXM LOAD ERROR: getcustomasset/game:GetObjects tidak dapat memuat model"
    end
    reportImportProgress(0.40, ("RBXM OPENED • %d ROOT"):format(#objects))
    local importedRoots = {}
    local totalObjects = 0
    local sourceFound = 0
    local sourceWritten = 0
    local editorRestored = 0
    local scriptCount = 0
    for rootIndex, root in ipairs(objects) do
        if typeof(root) == "Instance" then
            root:SetAttribute("BIILXNL_ImportedObject", true)
            root:SetAttribute("BIILXNL_RBXMSource", fileInfo.name)
            root.Parent = workspace
            importedRoots[#importedRoots + 1] = root
            if root:IsA("BasePart") then
                local savedAnchored = root.Anchored
                root:SetAttribute("BIILXNL_FileAnchored", savedAnchored)
                root:SetAttribute("BIILXNL_AutoAnchored", true)
                root.Anchored = true
            end
            local descendants = root:GetDescendants()
            for _, part in ipairs(descendants) do
                if part:IsA("BasePart") then
                    local savedAnchored = part.Anchored
                    part:SetAttribute("BIILXNL_FileAnchored", savedAnchored)
                    part:SetAttribute("BIILXNL_AutoAnchored", true)
                    part.Anchored = true
                end
            end
            totalObjects += #descendants + 1
            local all = {root}
            for _, obj in ipairs(descendants) do
                all[#all + 1] = obj
            end
            for i, obj in ipairs(all) do
                obj:SetAttribute("BIILXNL_ImportedObject", true)
                if obj:IsA("LuaSourceContainer") then
                    scriptCount += 1
                    local source = takeRBXMSource(sourceQueues, obj)
                    if source then
                        sourceFound += 1
                        _G.BiiLxNL_RAW_SOURCES[obj] = source
                        local wrote = tryWriteRBXMSource(obj, source)
                        if wrote then
                            sourceWritten += 1
                        end
                        local okEditor = pcall(function()
                            injectStudioLiteUI(obj, {})
                        end)
                        if okEditor then
                            editorRestored += 1
                        end
                    end
                end
                if i % 180 == 0 then
                    task.wait()
                end
            end
            queueAssetsFromRBXM(root)
        end
        local ratio = rootIndex / math.max(#objects, 1)
        reportImportProgress(
            0.40 + ratio * 0.45,
            ("IMPORTING RBXM ROOT %d / %d"):format(rootIndex, #objects)
        )
    end
    flushServerLoadsAsync()
    reportImportProgress(0.94, "FINALIZING RBXM")
    for _, root in ipairs(importedRoots) do
        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("LuaSourceContainer") then
                local enabled
                local okEnabled = pcall(function()
                    enabled = obj.Enabled
                end)
                if okEnabled and type(enabled) == "boolean" then
                    pcall(function()
                        obj.Enabled = enabled
                    end)
                end
            end
        end
    end
    for _, root in ipairs(importedRoots) do
        if root:IsA("BasePart") then
            pcall(function()
                root.Anchored = true
                root:SetAttribute("BIILXNL_AutoAnchored", true)
            end)
        end
        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("BasePart") then
                pcall(function()
                    obj.Anchored = true
                    obj:SetAttribute("BIILXNL_AutoAnchored", true)
                end)
            end
        end
    end
    reportImportProgress(1.00, "RBXM GENERATION COMPLETE")
    return true,
        ("RBXM OK • %d objects • %d scripts • source:%d/%d • editor:%d • %s"):format(
            totalObjects,
            scriptCount,
            sourceWritten,
            sourceFound,
            editorRestored,
            loadMethod
        ),
        importedRoots
end
local BIILXNL_MODULE_CACHE = setmetatable({}, {__mode = "k"})
local BIILXNL_MODULE_LOADING = setmetatable({}, {__mode = "k"})
local function rawSourceFor(scr)
    if not scr or not scr:IsA("LuaSourceContainer") then
        return nil
    end
    local direct = _G.BiiLxNL_RAW_SOURCES[scr]
    if type(direct) == "string" and direct ~= "" then
        return direct
    end
    local refKey = scr:GetAttribute("BIILXNL_Ref")
    if refKey ~= nil then
        local byRef = _G.BiiLxNL_RAW_SOURCE_BY_REF[tostring(refKey)]
        if type(byRef) == "string" and byRef ~= "" then
            return byRef
        end
    end
    return nil
end
local function canReadExecutableSource(scr)
    local ok, source = pcall(function()
        return scr.Source
    end)
    return ok and type(source) == "string" and #source > 0, source
end
local runtimeRequire
local function compileRuntimeSource(scr, source)
    if type(loadstring) ~= "function" then
        return nil, "loadstring tidak tersedia"
    end
    local wrapped =
        "return function(script, require, ...)\n"
        .. source
        .. "\nend"
    local okCompile, loaderOrErr = pcall(
        loadstring,
        wrapped,
        "=BIILXNL_RBXL/" .. tostring(scr:GetFullName())
    )
    if not okCompile or type(loaderOrErr) ~= "function" then
        return nil, tostring(loaderOrErr)
    end
    local okFactory, runnerOrErr = pcall(loaderOrErr)
    if not okFactory or type(runnerOrErr) ~= "function" then
        return nil, tostring(runnerOrErr)
    end
    return runnerOrErr
end
runtimeRequire = function(target)
    if typeof(target) == "Instance" and target:IsA("ModuleScript") then
        if BIILXNL_MODULE_CACHE[target] ~= nil then
            return BIILXNL_MODULE_CACHE[target]
        end
        if BIILXNL_MODULE_LOADING[target] then
            error("BIILXNL runtime require circular dependency: " .. target:GetFullName())
        end
        local source = rawSourceFor(target)
        if source then
            BIILXNL_MODULE_LOADING[target] = true
            local runner, compileErr = compileRuntimeSource(target, source)
            if not runner then
                BIILXNL_MODULE_LOADING[target] = nil
                error("Module compile failed: " .. tostring(compileErr))
            end
            local results = table.pack(
                pcall(runner, target, runtimeRequire)
            )
            BIILXNL_MODULE_LOADING[target] = nil
            if not results[1] then
                error(results[2])
            end
            local result = results[2]
            BIILXNL_MODULE_CACHE[target] = result
            return result
        end
    end
    return require(target)
end
local function runLocalScriptBridge(scr)
    if not scr or not scr:IsA("LocalScript") then
        return false, "not_local_script"
    end
    if not importedScriptShouldRun(scr) then
        return false, "originally_disabled"
    end
    if scr:GetAttribute("BIILXNL_RuntimeStarted") then
        return true, "already_started"
    end
    local source = rawSourceFor(scr)
    if not source then
        return false, "source_missing"
    end
    local runner, compileErr = compileRuntimeSource(scr, source)
    if not runner then
        return false, "compile: " .. tostring(compileErr)
    end
    scr:SetAttribute("BIILXNL_RuntimeStarted", true)
    task.spawn(function()
        local ok, runtimeErr = pcall(
            runner,
            scr,
            runtimeRequire
        )
        if not ok then
            warn(
                "[BIILXNL LIVE SCRIPT ERROR] "
                .. scr:GetFullName()
                .. " :: "
                .. tostring(runtimeErr)
            )
            scr:SetAttribute("BIILXNL_RuntimeError", tostring(runtimeErr))
        end
    end)
    return true, "runtime_bridge"
end
local function prepareLocalScriptsForClone(root)
    if not root then return end
    if root:IsA("LocalScript") then
        setScriptEnabledState(root, false)
    end
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("LocalScript") then
            setScriptEnabledState(obj, false)
        end
    end
end
local function activateLocalScriptsInLiveRoot(root)
    local stats = {
        native = 0,
        bridge = 0,
        failed = 0,
        skipped = 0,
    }
    if not root then
        return stats
    end
    local list = {}
    if root:IsA("LocalScript") then
        list[#list + 1] = root
    end
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("LocalScript") then
            list[#list + 1] = obj
        end
    end
    for _, scr in ipairs(list) do
        if not importedScriptShouldRun(scr) then
            stats.skipped += 1
            setScriptEnabledState(scr, false)
        else
            local hasRealSource = canReadExecutableSource(scr)
            if hasRealSource then
                local ok = setScriptEnabledState(scr, true)
                if ok then
                    stats.native += 1
                else
                    stats.failed += 1
                end
            else
                setScriptEnabledState(scr, false)
                local ok = runLocalScriptBridge(scr)
                if ok then
                    stats.bridge += 1
                else
                    stats.failed += 1
                end
            end
        end
    end
    return stats
end
local function mergeLiveStats(dst, src)
    dst.native += src.native or 0
    dst.bridge += src.bridge or 0
    dst.failed += src.failed or 0
    dst.skipped += src.skipped or 0
end
local function findStudioLiteRemote(name)
    local sl = ReplicatedStorage:FindFirstChild("StudioLiteFolder")
    if not sl then return nil end
    return sl:FindFirstChild(name, true)
end
local function tryWriteRealScriptSource(scr)
    if not scr or not scr:IsA("LuaSourceContainer") then
        return false, "not_script"
    end
    local source = _G.BiiLxNL_RAW_SOURCES[scr]
    if type(source) ~= "string" or source == "" then
        return false, "source_missing"
    end
    source = source:gsub(string.char(0) .. "*$", "")
    local directOK = false
    if type(setscriptable) == "function" then
        pcall(setscriptable, scr, "Source", true)
    end
    directOK = pcall(function()
        scr.Source = source
    end)
    if directOK then
        return true, "direct"
    end
    local saveRemote = findStudioLiteRemote("SaveScriptSourceServerFunction")
    if saveRemote and saveRemote:IsA("RemoteFunction") then
        local ok = pcall(function()
            saveRemote:InvokeServer(scr.ClassName .. scr.Name, source)
        end)
        if ok then
            return true, "studio_lite_remote"
        end
    elseif saveRemote and saveRemote:IsA("RemoteEvent") then
        local ok = pcall(function()
            saveRemote:FireServer(scr.ClassName .. scr.Name, source)
        end)
        if ok then
            return true, "studio_lite_remote"
        end
    end
    return false, "runtime_source_locked"
end
local function restoreImportedRuntimeState(root)
    local stats = {
        scripts = 0,
        scriptSourceOK = 0,
        scriptSourceFailed = 0,
        parts = 0,
    }
    local all = {root}
    for _, d in ipairs(root:GetDescendants()) do
        all[#all + 1] = d
    end
    for _, obj in ipairs(all) do
        if obj:IsA("LuaSourceContainer") then
            stats.scripts += 1
            local ok = tryWriteRealScriptSource(obj)
            if ok then
                stats.scriptSourceOK += 1
            else
                stats.scriptSourceFailed += 1
            end
        end
    end
    for _, obj in ipairs(all) do
        if obj:IsA("BasePart") then
            stats.parts += 1
            local originalAnchored = obj:GetAttribute("SL_Anchored")
            local originalCanCollide = obj:GetAttribute("SL_CanCollide")
            if originalCanCollide ~= nil then
                pcall(function()
                    obj.CanCollide = originalCanCollide
                end)
            end
            pcall(function()
                obj.Anchored = true
                obj:SetAttribute("BIILXNL_AutoAnchored", true)
            end)
        end
    end
    return stats
end
local function moveChildren(source, destination, onMoved)
    if not source or not destination then return 0 end
    local moved = 0
    local children = source:GetChildren()
    for _, child in ipairs(children) do
        local ok = pcall(function()
            child.Parent = destination
        end)
        if ok then
            moved += 1
            if onMoved then
                pcall(onMoved, child, destination)
            end
        end
    end
    return moved
end
local function activateImportRoot(importRoot)
    if not importRoot then
        return false, "Import root tidak ditemukan"
    end
    reportImportProgress(0.80, "PREPARING SERVICES")
    local forcedServiceCount = 0
    local reusedServiceCount = 0
    local createdServiceCount = 0
    local proxyServiceCount = 0
    local missingRealServices = 0
    local serviceModes = {}
    local function getTopLevelChildrenNamed(serviceName)
        local matches = {}
        local ok, children = pcall(function()
            return game:GetChildren()
        end)
        if not ok or type(children) ~= "table" then
            return matches
        end
        for _, child in ipairs(children) do
            local childName = ""
            pcall(function()
                childName = child.Name
            end)
            if childName == serviceName then
                matches[#matches + 1] = child
            end
        end
        return matches
    end
    local function isBiiLxNLGeneratedService(obj)
        if not obj then return false end
        local generated = false
        pcall(function()
            generated =
                obj:GetAttribute("BIILXNL_ForcedRealService") == true
                or obj:GetAttribute("BIILXNL_ForcedVisibleService") == true
                or obj:GetAttribute("BIILXNL_CreatedService") == true
        end)
        return generated
    end
    local function mergeChildrenInto(source, destination)
        if not source or not destination or source == destination then
            return 0
        end
        local moved = 0
        local children = {}
        pcall(function()
            children = source:GetChildren()
        end)
        for _, child in ipairs(children) do
            local okMove = pcall(function()
                child.Parent = destination
            end)
            if okMove then
                moved += 1
            end
        end
        return moved
    end
    local function findExistingService(serviceName)
        local matches = getTopLevelChildrenNamed(serviceName)
        if #matches == 0 then
            return nil
        end
        local chosen = nil
        for _, obj in ipairs(matches) do
            if not isBiiLxNLGeneratedService(obj) then
                chosen = obj
                break
            end
        end
        chosen = chosen or matches[1]
        for _, obj in ipairs(matches) do
            if obj ~= chosen and isBiiLxNLGeneratedService(obj) then
                mergeChildrenInto(obj, chosen)
                pcall(function()
                    obj:Destroy()
                end)
            end
        end
        return chosen
    end
    local function forceGetService(serviceName)
        local existing = findExistingService(serviceName)
        if existing then
            reusedServiceCount += 1
            serviceModes[serviceName] = "REUSED_STUDIO_LITE"
            return existing
        end
        local created
        local okCreate, createErr = pcall(function()
            created = Instance.new(serviceName)
            created.Name = serviceName
            created:SetAttribute("BIILXNL_ForcedRealService", true)
            created:SetAttribute("BIILXNL_ServiceRole", serviceName)
            created.Parent = game
        end)
        if okCreate and created then
            createdServiceCount += 1
            serviceModes[serviceName] = "CREATED_MISSING"
            return created
        end
        local okGet, service = pcall(function()
            return game:GetService(serviceName)
        end)
        if okGet and service then
            forcedServiceCount += 1
            serviceModes[serviceName] = "GETSERVICE_MISSING"
            pcall(function()
                service:SetAttribute("BIILXNL_ServiceRole", serviceName)
            end)
            return service
        end
        missingRealServices += 1
        serviceModes[serviceName] = "FAILED"
        warn(
            "[BIILXNL] SERVICE FAILED: "
            .. serviceName
            .. " tidak tersedia di Studio Lite runtime ini. "
            .. tostring(createErr)
        )
        return nil
    end
    local function tryForceVisibleService(serviceName, realService)
        if not realService or findExistingService(serviceName) then
            return nil
        end
        local roots = {game}
        for _, candidate in ipairs({_G.sss, _G.ss}) do
            if candidate and candidate.Parent then
                local duplicate = false
                for _, root in ipairs(roots) do
                    if root == candidate.Parent then
                        duplicate = true
                        break
                    end
                end
                if not duplicate then
                    roots[#roots + 1] = candidate.Parent
                end
            end
        end
        pcall(function()
            realService.Archivable = true
        end)
        for _, root in ipairs(roots) do
            local clone
            local okClone = pcall(function()
                clone = realService:Clone()
            end)
            if okClone and clone then
                local className = ""
                pcall(function() className = clone.ClassName end)
                if className == serviceName then
                    local okParent = pcall(function()
                        clone.Name = serviceName
                        clone:SetAttribute("BIILXNL_ExplorerVisibleService", true)
                        clone.Parent = root
                    end)
                    if okParent then
                        serviceModes[serviceName] = "VISIBLE_REAL_CLONE"
                        return clone
                    end
                end
                pcall(function() clone:Destroy() end)
            end
        end
        return nil
    end
    local WorkspaceService       = forceGetService("Workspace")
    local PlayersSvc             = forceGetService("Players")
    local LightingSvc            = forceGetService("Lighting")
    local ReplicatedFirstSvc     = forceGetService("ReplicatedFirst")
    local ReplicatedStorageSvc   = forceGetService("ReplicatedStorage")
    local StarterGuiSvc          = forceGetService("StarterGui")
    local StarterPackSvc         = forceGetService("StarterPack")
    local StarterPlayerSvc       = forceGetService("StarterPlayer")
    local TeamsSvc               = forceGetService("Teams")
    local ServerScriptServiceSvc = forceGetService("ServerScriptService")
    local ServerStorageSvc       = forceGetService("ServerStorage")
    local SoundServiceSvc        = forceGetService("SoundService")
    local MaterialServiceSvc     = forceGetService("MaterialService")
    local TextChatServiceSvc     = forceGetService("TextChatService")
    local ChatSvc                = forceGetService("Chat")
    local LocalizationServiceSvc = forceGetService("LocalizationService")
    local TestServiceSvc         = forceGetService("TestService")
    local HttpServiceSvc         = forceGetService("HttpService")
    local InsertServiceSvc       = forceGetService("InsertService")
    local TweenServiceSvc        = forceGetService("TweenService")
    local visibleServiceClones = {
        SoundService = tryForceVisibleService("SoundService", SoundServiceSvc),
        MaterialService = tryForceVisibleService("MaterialService", MaterialServiceSvc),
        TextChatService = tryForceVisibleService("TextChatService", TextChatServiceSvc),
        Chat = tryForceVisibleService("Chat", ChatSvc),
        LocalizationService = tryForceVisibleService("LocalizationService", LocalizationServiceSvc),
        TestService = tryForceVisibleService("TestService", TestServiceSvc),
        HttpService = tryForceVisibleService("HttpService", HttpServiceSvc),
        InsertService = tryForceVisibleService("InsertService", InsertServiceSvc),
        TweenService = tryForceVisibleService("TweenService", TweenServiceSvc),
    }
    reportImportProgress(0.84, "SERVICES READY")
    local function ensureStarterContainer(parent, className, name)
        if not parent then return nil end
        local existing = parent:FindFirstChild(name)
        if existing then
            return existing
        end
        local created
        local ok = pcall(function()
            created = Instance.new(className)
            created.Name = name
            created.Parent = parent
        end)
        if ok and created then
            return created
        end
        local fallback = Instance.new("Folder")
        fallback.Name = name
        fallback:SetAttribute("BIILXNL_StarterContainerFallback", true)
        fallback.Parent = parent
        return fallback
    end
    local starterPlayerScripts = ensureStarterContainer(
        StarterPlayerSvc,
        "StarterPlayerScripts",
        "StarterPlayerScripts"
    )
    local starterCharacterScripts = ensureStarterContainer(
        StarterPlayerSvc,
        "StarterCharacterScripts",
        "StarterCharacterScripts"
    )
    local destinationByKey = {
        WS   = WorkspaceService,
        RS   = ReplicatedStorageSvc,
        RF   = ReplicatedFirstSvc,
        L    = LightingSvc,
        P    = PlayersSvc,
        SG   = StarterGuiSvc,
        STP  = StarterPackSvc,
        SP   = StarterPlayerSvc,
        SPS  = starterPlayerScripts,
        SCS  = starterCharacterScripts,
        SSS  = ServerScriptServiceSvc,
        SS   = ServerStorageSvc,
        TEAM = TeamsSvc,
        SND  = SoundServiceSvc,
        MAT   = MaterialServiceSvc,
        TCS   = TextChatServiceSvc,
        CHAT  = ChatSvc,
        LOC   = LocalizationServiceSvc,
        TEST  = TestServiceSvc,
        HTTP  = HttpServiceSvc,
        INS   = InsertServiceSvc,
        TWEEN = TweenServiceSvc,
    }
    local StarterPlayer = StarterPlayerSvc
    local Teams = TeamsSvc
    local SoundService = SoundServiceSvc
    local MaterialService = MaterialServiceSvc
    local TextChatService = TextChatServiceSvc
    local Chat = ChatSvc
    local LocalizationService = LocalizationServiceSvc
    local TestService = TestServiceSvc
    local HttpService = HttpServiceSvc
    local InsertServiceForced = InsertServiceSvc
    local TweenServiceForced = TweenServiceSvc
    local runtimeStats = restoreImportedRuntimeState(importRoot)
    reportImportProgress(0.87, "RESTORING SCRIPT SOURCES")
    local moved = 0
    local failedServices = 0
    local stagedCounts = {}
    local stagedScriptCounts = {}
    for _, serviceFolder in ipairs(importRoot:GetChildren()) do
        if serviceFolder:IsA("Folder") then
            local key = serviceFolder:GetAttribute("BIILXNL_ServiceKey")
            if key then
                stagedCounts[key] = #serviceFolder:GetChildren()
                local scriptCount = 0
                for _, d in ipairs(serviceFolder:GetDescendants()) do
                    if d:IsA("LuaSourceContainer") then
                        scriptCount += 1
                    end
                end
                stagedScriptCounts[key] = scriptCount
            end
        end
    end
    for _, serviceFolder in ipairs(importRoot:GetChildren()) do
        if serviceFolder:IsA("Folder") then
            local key = serviceFolder:GetAttribute("BIILXNL_ServiceKey")
            local destination = destinationByKey[key]
            if destination then
                moved += moveChildren(serviceFolder, destination)
            elseif #serviceFolder:GetChildren() > 0 then
                failedServices += 1
            end
        end
    end
    reportImportProgress(0.91, ("DEPLOYED • %d OBJECTS"):format(moved))
    local activatedScripts = 0
    local function restoreOneImportedScript(obj)
        if not obj:IsA("LuaSourceContainer")
            or not obj:GetAttribute("BIILXNL_StagedDisabled") then
            return
        end
        local shouldRun = importedScriptShouldRun(obj)
        setScriptEnabledState(obj, shouldRun)
        pcall(function()
            obj:SetAttribute("BIILXNL_StagedDisabled", nil)
        end)
        if shouldRun then
            activatedScripts += 1
        end
    end
    for _, obj in ipairs(importRoot:GetDescendants()) do
        restoreOneImportedScript(obj)
    end
    for _, service in pairs(destinationByKey) do
        if service then
            for _, obj in ipairs(service:GetDescendants()) do
                restoreOneImportedScript(obj)
            end
        end
    end
    local liveStats = {
        native = 0,
        bridge = 0,
        failed = 0,
        skipped = 0,
    }
    local function cloneImportedChildren(sourceContainer, destinationContainer)
        if not sourceContainer or not destinationContainer then return end
        for _, child in ipairs(sourceContainer:GetChildren()) do
            if child:GetAttribute("BIILXNL_ImportedObject") == true then
                local existing = destinationContainer:FindFirstChild(child.Name)
                if existing and existing:GetAttribute("BIILXNL_LiveClone") == true then
                    pcall(function()
                        existing:Destroy()
                    end)
                end
                local clone
                local okClone = pcall(function()
                    clone = child:Clone()
                end)
                if okClone and clone then
                    clone:SetAttribute("BIILXNL_LiveClone", true)
                    prepareLocalScriptsForClone(clone)
                    clone.Parent = destinationContainer
                    local s = activateLocalScriptsInLiveRoot(clone)
                    mergeLiveStats(liveStats, s)
                end
            end
        end
    end
    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        cloneImportedChildren(StarterGui, playerGui)
    end
    local playerScripts = LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts")
    if playerScripts and starterPlayerScripts then
        cloneImportedChildren(starterPlayerScripts, playerScripts)
    end
    local character = LocalPlayer and LocalPlayer.Character
    if character and starterCharacterScripts then
        cloneImportedChildren(starterCharacterScripts, character)
    end
    local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        cloneImportedChildren(StarterPack, backpack)
    end
    if ReplicatedFirstSvc then
        for _, obj in ipairs(ReplicatedFirstSvc:GetDescendants()) do
        if obj:IsA("LocalScript")
            and obj:GetAttribute("BIILXNL_ImportedObject") == true then
            local hasRealSource = canReadExecutableSource(obj)
            if hasRealSource then
                setScriptEnabledState(obj, true)
                liveStats.native += 1
            else
                setScriptEnabledState(obj, false)
                local ok = runLocalScriptBridge(obj)
                if ok then
                    liveStats.bridge += 1
                else
                    liveStats.failed += 1
                end
            end
        end
        end
    end
    reportImportProgress(0.95, "FINALIZING SCRIPT EDITORS")
    local deployedScriptCount = 0
    local editorInjectedCount = 0
    local sourceVisibleCount = 0
    local sssImportedScripts = 0
    local ssImportedScripts = 0
    local function restoreEditorForService(service, serviceKey)
        if not service then return end
        for _, obj in ipairs(service:GetDescendants()) do
            if obj:IsA("LuaSourceContainer")
                and obj:GetAttribute("BIILXNL_ImportedObject") == true then
                deployedScriptCount += 1
                if serviceKey == "SSS" then
                    sssImportedScripts += 1
                elseif serviceKey == "SS" then
                    ssImportedScripts += 1
                end
                local refKey = obj:GetAttribute("BIILXNL_Ref")
                local source = _G.BiiLxNL_RAW_SOURCES[obj]
                if (type(source) ~= "string" or source == "")
                    and refKey ~= nil then
                    source = _G.BiiLxNL_RAW_SOURCE_BY_REF[tostring(refKey)]
                    if type(source) == "string" and source ~= "" then
                        _G.BiiLxNL_RAW_SOURCES[obj] = source
                    end
                end
                if type(source) == "string" and source ~= "" then
                    sourceVisibleCount += 1
                    pcall(function()
                        tryWriteRealScriptSource(obj)
                    end)
                    local okEditor = pcall(function()
                        injectStudioLiteUI(obj, {})
                    end)
                    if okEditor then
                        editorInjectedCount += 1
                    end
                end
            end
        end
    end
    restoreEditorForService(ServerScriptServiceSvc, "SSS")
    restoreEditorForService(ServerStorageSvc, "SS")
    restoreEditorForService(ReplicatedStorageSvc, "RS")
    restoreEditorForService(ReplicatedFirstSvc, "RF")
    restoreEditorForService(StarterGuiSvc, "SG")
    restoreEditorForService(StarterPlayerSvc, "SP")
    restoreEditorForService(StarterPackSvc, "STP")
    if (stagedScriptCounts.SSS or 0) > 0 and sssImportedScripts == 0 then
        warn(
            "[BIILXNL] WARNING: RBXL memiliki "
            .. tostring(stagedScriptCounts.SSS)
            .. " script untuk ServerScriptService, tetapi tidak terlihat "
            .. "di service final."
        )
    end
    if (stagedScriptCounts.SS or 0) > 0 and ssImportedScripts == 0 then
        warn(
            "[BIILXNL] WARNING: RBXL memiliki "
            .. tostring(stagedScriptCounts.SS)
            .. " script untuk ServerStorage, tetapi tidak terlihat "
            .. "di service final."
        )
    end
    for _, service in pairs(destinationByKey) do
        if service then
            for _, obj in ipairs(service:GetDescendants()) do
                if obj:IsA("LuaSourceContainer")
                    and obj:GetAttribute("BIILXNL_ImportedObject") == true then
                    setScriptEnabledState(
                        obj,
                        importedScriptShouldRun(obj)
                    )
                end
            end
        end
    end
    for _, service in pairs(destinationByKey) do
        if service then
            for _, obj in ipairs(service:GetDescendants()) do
                if obj:IsA("BasePart")
                    and obj:GetAttribute("BIILXNL_ImportedObject") == true then
                    pcall(function()
                        obj.Anchored = true
                        obj:SetAttribute("BIILXNL_AutoAnchored", true)
                    end)
                end
            end
        end
    end
    importRoot:SetAttribute("BIILXNL_Activated", true)
    local remainingStagedObjects = 0
    for _, serviceFolder in ipairs(importRoot:GetChildren()) do
        if serviceFolder:IsA("Folder") then
            remainingStagedObjects += #serviceFolder:GetChildren()
        end
    end
    if remainingStagedObjects == 0 then
        pcall(function()
            importRoot:Destroy()
        end)
    end
    reportImportProgress(1.00, "RBXL GENERATION COMPLETE")
    return true, ("ACTIVE • moved:%d • scripts:%d active:%d • source:%d/%d • SSS:%d SS:%d • editor:%d/%d • service reused:%d real-created:%d getservice:%d real-failed:%d"):format(
        moved,
        runtimeStats.scripts,
        activatedScripts,
        runtimeStats.scriptSourceOK,
        runtimeStats.scripts,
        sssImportedScripts,
        ssImportedScripts,
        editorInjectedCount,
        sourceVisibleCount,
        reusedServiceCount,
        createdServiceCount,
        forcedServiceCount,
        missingRealServices
    )
end
local function safeListFiles(path)
    if type(listfiles) ~= "function" then return nil end
    local ok, result = pcall(listfiles, path)
    return ok and result or nil
end
local function getFileName(path)
    return path:match("([^/\\]+)$") or path
end
local function formatFileSize(bytes)
    bytes = tonumber(bytes)
    if not bytes or bytes < 0 then return "—" end
    if bytes < 1024 then
        return ("%d B"):format(math.floor(bytes))
    end
    if bytes < 1024 * 1024 then
        local kb = bytes / 1024
        local value = math.floor(kb * 10 + 0.5) / 10
        return ("%g KB"):format(value)
    end
    if bytes < 1024 * 1024 * 1024 then
        local mb = bytes / (1024 * 1024)
        local value = math.floor(mb * 100 + 0.5) / 100
        return ("%g MB"):format(value)
    end
    local gb = bytes / (1024 * 1024 * 1024)
    local value = math.floor(gb * 100 + 0.5) / 100
    return ("%g GB"):format(value)
end
local function getFileSizeBytes(path)
    for _, api in ipairs({getfilesize, filesize}) do
        if type(api) == "function" then
            local ok, value = pcall(api, path)
            if ok and tonumber(value) then
                return tonumber(value)
            end
        end
    end
    if type(readfile) == "function" then
        local ok, data = pcall(readfile, path)
        if ok and type(data) == "string" then
            return #data
        end
    end
    return nil
end
local function looksFolder(path)
    return not getFileName(path):match("%.[%a%d]+$")
end
local SCAN_PATHS = {
    "workspace",
    "Delta/workspace",
    "delta/workspace",
    "Android/Delta/workspace",
    "/sdcard/Delta/workspace",
    "/sdcard/Android/Delta/workspace",
    "../workspace",
    ".",
    ""
}
local function normalizeFsPath(path)
    local p = tostring(path or ""):gsub("\\", "/"):lower()
    p = p:gsub("/+", "/")
    p = p:gsub("^%./", "")
    p = p:gsub("^%.%./", "")
    p = p:gsub("/$", "")
    return p
end
local function canonicalWorkspacePath(path)
    local p = normalizeFsPath(path)
    local lastWorkspace
    local searchFrom = 1
    while true do
        local s, e = p:find("workspace/", searchFrom, true)
        if not s then break end
        lastWorkspace = e + 1
        searchFrom = e + 1
    end
    if lastWorkspace then
        return p:sub(lastWorkspace)
    end
    if p == "workspace" then
        return ""
    end
    return p
end
local function scanDeep(folder, depth, results, seenFolders, seenFiles)
    if depth > 4 then return end
    local folderKey = canonicalWorkspacePath(folder)
    if folderKey == "" then
        folderKey = "__workspace_root__"
    end
    if seenFolders[folderKey] then return end
    seenFolders[folderKey] = true
    local list = safeListFiles(folder)
    if not list then return end
    for _, path in ipairs(list) do
        local name = getFileName(path)
        local lower = name:lower()
        local ftype
        if lower:match("%.rbxl$") or lower:match("%.rbxlx$") then
            ftype = "RBXL"
        elseif lower:match("%.rbxm$") or lower:match("%.rbxmx$") then
            ftype = "RBXM"
        end
        if ftype then
            local fileKey = canonicalWorkspacePath(path)
            if fileKey == "" then
                fileKey = lower
            end
            if not seenFiles[fileKey] then
                seenFiles[fileKey] = true
                table.insert(results, {
                    name = name,
                    path = path,
                    size = formatFileSize(getFileSizeBytes(path)),
                    folder = folder,
                    ftype = ftype,
                    canonicalKey = fileKey
                })
            end
        elseif looksFolder(path) then
            scanDeep(path, depth + 1, results, seenFolders, seenFiles)
        end
    end
end
local function scanAllSupported()
    local results = {}
    local seenFolders = {}
    local seenFiles = {}
    for _, path in ipairs(SCAN_PATHS) do
        if safeListFiles(path) then
            scanDeep(path, 0, results, seenFolders, seenFiles)
        end
    end
    table.sort(results, function(a, b)
        local an = a.name:lower()
        local bn = b.name:lower()
        if an == bn then
            return tostring(a.canonicalKey or a.path) < tostring(b.canonicalKey or b.path)
        end
        return an < bn
    end)
    return results
end


return {
    importRBXL = importRBXL,
    importRBXM = importRBXM,
    activateImportRoot = activateImportRoot,
    scanAllSupported = scanAllSupported,
    setProgressCB = function(f) importProgressCB = f end,
}
end)
if not _impOk then warn("[NX] Importer gagal load: "..tostring(Importer)); Importer = nil end
local NXImport = Importer

-- Copy core (UI lama diganti shim, dipanggil dari tab WindUI)
local NXCopy
local _copyOk
_copyOk, NXCopy = pcall(function()
    local Workspace = game:GetService("Workspace")
    local Lighting = game:GetService("Lighting")
    local MaterialService = game:GetService("MaterialService")
    local StarterGui = game:GetService("StarterGui")
    local StarterPack = game:GetService("StarterPack")
    local StarterPlayer = game:GetService("StarterPlayer")
    local SoundService = game:GetService("SoundService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local ReplicatedFirst = game:GetService("ReplicatedFirst")
    local Teams = game:GetService("Teams")
    local MarketplaceService = game:GetService("MarketplaceService")
    local RunService = game:GetService("RunService")
    local HttpService = game:GetService("HttpService")
    local LocalPlayer = game:GetService("Players").LocalPlayer
    local FOLDER = "NX Community Copy Map"
    local decompileFn = (type(decompile) == "function" and decompile)
        or (type(getgenv) == "function" and type(getgenv().decompile) == "function" and getgenv().decompile) or nil
    local Stub; Stub = setmetatable({}, {
        __index = function() return Stub end,
        __newindex = function() end,
        __call = function() return Stub end,
    })
    local ACCENT, PANEL, TEXT, INK, GOOD, BAD, DIM = Stub, Stub, Stub, Stub, Stub, Stub, Stub
    local startBtn, resetBtn, decRow, btnRbxm, btnRbxl, barFill, gui, closeBtn = Stub, Stub, Stub, Stub, Stub, Stub, Stub, Stub
    local pct, running, alive = 0, false, true
    local selectedFormat = ".rbxl"
    local decompileEnabled = false
    local copyStatusCB = nil
    local function setPct(v) pct = math.clamp(tonumber(v) or 0, 0, 100) end
    local function setStatus(t, warna) if copyStatusCB then pcall(copyStatusCB, tostring(t)) end end
    local SCRIPT_HEADER = "-- NX Community Copy Map\n\n"
    local SERVER_SRC_NOTE = "-- [NX Community Copy Map] Server Script: nama & posisi tersalin.\n"
        .. "-- Isi source tidak bisa diambil dari client (Roblox tidak mengirim kode server ke pemain).\n"

local function cleanAsciiText(s)
    s = tostring(s or "")
    s = s:gsub("[%z\1-\8\11\12\14-\31\127]", "")
    local out, n = {}, 0
    local i, len = 1, #s
    while i <= len do
        local b = string.byte(s, i)
        if b < 128 then
            n += 1
            out[n] = string.char(b)
            i += 1
        else
            local size = 0
            if b >= 194 and b <= 223 then size = 2
            elseif b >= 224 and b <= 239 then size = 3
            elseif b >= 240 and b <= 244 then size = 4 end
            local valid = false
            if size > 0 and i + size - 1 <= len then
                valid = true
                for k = 1, size - 1 do
                    local bk = string.byte(s, i + k)
                    if bk < 128 or bk > 191 then
                        valid = false
                        break
                    end
                end
                if valid then
                    local b2 = string.byte(s, i + 1)
                    if b == 224 and b2 < 160 then valid = false          -- overlong
                    elseif b == 237 and b2 >= 160 then valid = false     -- surrogate (tidak valid di XML)
                    elseif b == 240 and b2 < 144 then valid = false      -- overlong
                    elseif b == 244 and b2 >= 144 then valid = false     -- di atas U+10FFFF
                    elseif b == 239 and b2 == 191 then
                        local b3 = string.byte(s, i + 2)
                        if b3 >= 190 then valid = false end              -- U+FFFE / U+FFFF
                    end
                end
            end
            if valid then
                n += 1
                out[n] = s:sub(i, i + size - 1)
                i += size
            else
                n += 1
                out[n] = "?"
                i += 1
            end
        end
    end
    return table.concat(out)
end

local function stripLuaExpert(s)
    s = tostring(s or "")
    s = s:gsub("%-%-%s*https?://lua%.expert[^\r\n]*\r?\n?", "")
    s = s:gsub("https?://lua%.expert", "")
    return s
end

local function esc(s)
    s = cleanAsciiText(s)
    s = s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")
    return s
end

local function safeScriptSource(s)
    s = tostring(s or "")
    if #s > 250000 then
        s = s:sub(1, 250000) .. "\n-- [Dipotong karena terlalu panjang]"
    end
    s = cleanAsciiText(s)
    s = s:gsub("%]%]>", "]]]]><![CDATA[>")
    return s
end

local function fnum(v)
    if type(v) ~= "number" or v ~= v then return "0" end
    if v == math.huge then return "3.4028235e+38" end
    if v == -math.huge then return "-3.4028235e+38" end
    return string.format("%.9g", v)
end

local WRITE = {}
WRITE.string = function(n, v)
    return ('<string name="%s">%s</string>'):format(n, esc(v))
end
WRITE.ProtectedString = function(n, v)
    return ('<ProtectedString name="%s"><![CDATA[%s]]></ProtectedString>'):format(n, safeScriptSource(v))
end
WRITE.bool = function(n, v)
    return ('<bool name="%s">%s</bool>'):format(n, v and "true" or "false")
end
WRITE.int = function(n, v)
    if type(v) ~= "number" or v ~= v then v = 0 end
    return ('<int name="%s">%.0f</int>'):format(n, math.floor(v + 0.5))
end
WRITE.int64 = function(n, v)
    if type(v) ~= "number" or v ~= v then v = 0 end
    return ('<int64 name="%s">%.0f</int64>'):format(n, math.floor(v + 0.5))
end
WRITE.double = function(n, v)
    return ('<double name="%s">%s</double>'):format(n, fnum(v))
end
WRITE.float = function(n, v)
    return ('<float name="%s">%s</float>'):format(n, fnum(v))
end
WRITE.token = function(n, v)
    if type(v) == "number" then
        return ('<token name="%s">%.0f</token>'):format(n, math.floor(v + 0.5))
    end
    if typeof(v) == "EnumItem" then
        return ('<token name="%s">%.0f</token>'):format(n, v.Value)
    end
    return nil
end
WRITE.BrickColor = function(n, v)
    if typeof(v) == "BrickColor" then
        return ('<int name="%s">%.0f</int>'):format(n, v.Number)
    end
    return nil
end
WRITE.Color3 = function(n, v)
    if typeof(v) ~= "Color3" then return nil end
    return ('<Color3 name="%s"><R>%s</R><G>%s</G><B>%s</B></Color3>'):format(n, fnum(v.R), fnum(v.G), fnum(v.B))
end
WRITE.Color3uint8 = function(n, v)
    if typeof(v) ~= "Color3" then return nil end
    local r = math.clamp(math.floor(v.R * 255 + 0.5), 0, 255)
    local g = math.clamp(math.floor(v.G * 255 + 0.5), 0, 255)
    local b = math.clamp(math.floor(v.B * 255 + 0.5), 0, 255)
    return ('<Color3uint8 name="%s">%.0f</Color3uint8>'):format(n, 4278190080 + r * 65536 + g * 256 + b)
end
WRITE.Vector2 = function(n, v)
    if typeof(v) ~= "Vector2" then return nil end
    return ('<Vector2 name="%s"><X>%s</X><Y>%s</Y></Vector2>'):format(n, fnum(v.X), fnum(v.Y))
end
WRITE.Vector3 = function(n, v)
    if typeof(v) ~= "Vector3" then return nil end
    return ('<Vector3 name="%s"><X>%s</X><Y>%s</Y><Z>%s</Z></Vector3>'):format(n, fnum(v.X), fnum(v.Y), fnum(v.Z))
end
WRITE.UDim = function(n, v)
    if typeof(v) ~= "UDim" then return nil end
    return ('<UDim name="%s"><S>%s</S><O>%.0f</O></UDim>'):format(n, fnum(v.Scale), v.Offset)
end
WRITE.UDim2 = function(n, v)
    if typeof(v) ~= "UDim2" then return nil end
    return ('<UDim2 name="%s"><XS>%s</XS><XO>%.0f</XO><YS>%s</YS><YO>%.0f</YO></UDim2>')
        :format(n, fnum(v.X.Scale), v.X.Offset, fnum(v.Y.Scale), v.Y.Offset)
end
WRITE.CFrame = function(n, v)
    if typeof(v) ~= "CFrame" then return nil end
    local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = v:GetComponents()
    return ('<CoordinateFrame name="%s"><X>%s</X><Y>%s</Y><Z>%s</Z><R00>%s</R00><R01>%s</R01><R02>%s</R02><R10>%s</R10><R11>%s</R11><R12>%s</R12><R20>%s</R20><R21>%s</R21><R22>%s</R22></CoordinateFrame>')
        :format(n, fnum(x), fnum(y), fnum(z), fnum(r00), fnum(r01), fnum(r02), fnum(r10), fnum(r11), fnum(r12), fnum(r20), fnum(r21), fnum(r22))
end
WRITE.Content = function(n, v)
    if typeof(v) == "Content" then v = v.Uri or "" elseif type(v) ~= "string" then v = tostring(v or "") end
    if v == "" then return ('<Content name="%s"><null></null></Content>'):format(n) end
    return ('<Content name="%s"><url>%s</url></Content>'):format(n, esc(v))
end

local B64CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function b64enc(data)
    local out, n = {}, 0
    for i = 1, #data, 3 do
        local a, b, c = string.byte(data, i, i + 2)
        local v = a * 65536 + (b or 0) * 256 + (c or 0)
        local i1 = math.floor(v / 262144) % 64
        local i2 = math.floor(v / 4096) % 64
        local i3 = math.floor(v / 64) % 64
        local i4 = v % 64
        n += 1
        out[n] = B64CHARS:sub(i1 + 1, i1 + 1) .. B64CHARS:sub(i2 + 1, i2 + 1)
            .. (b and B64CHARS:sub(i3 + 1, i3 + 1) or "=")
            .. (c and B64CHARS:sub(i4 + 1, i4 + 1) or "=")
    end
    return table.concat(out)
end
WRITE.Binary = function(n, v)
    if type(v) ~= "string" or #v == 0 then return nil end
    return ('<BinaryString name="%s">%s</BinaryString>'):format(n, b64enc(v))
end

local BASE = {
    { "Anchored", "bool" }, { "CanCollide", "bool" }, { "CanTouch", "bool" }, { "CanQuery", "bool" },
    { "CastShadow", "bool" }, { "Massless", "bool" }, { "Locked", "bool" },
    { "Transparency", "float" }, { "Reflectance", "float" },
    { "Material", "token" }, { "MaterialVariant", "string" },
    { "Color", "Color3uint8", "Color3uint8" }, { "Size", "Vector3", "size" }, { "CFrame", "CFrame" },
    { "TopSurface", "token" }, { "BottomSurface", "token" }, { "LeftSurface", "token" },
    { "RightSurface", "token" }, { "FrontSurface", "token" }, { "BackSurface", "token" },
}
local UNION = {
    { "AssetId", "Content", "AssetId", "hidden" },
    { "ChildData", "Binary", "ChildData", "hidden" },
    { "MeshData", "Binary", "MeshData", "hidden" },
    { "PhysicsData", "Binary", "PhysicsData", "hidden" },
    { "InitialSize", "Vector3", "InitialSize", "hidden" },
    { "UsePartColor", "bool" }, { "RenderFidelity", "token" }, { "CollisionFidelity", "token" },
}
local PARTCLASS = {
    Part = { { "Shape", "token", "shape" } },
    WedgePart = {}, CornerWedgePart = {}, TrussPart = {},
    MeshPart = {
        { "MeshId", "Content" }, { "TextureID", "Content" },
        { "CollisionFidelity", "token" }, { "RenderFidelity", "token" },
    },
    SpawnLocation = {
        { "Duration", "int" }, { "Neutral", "bool" }, { "Enabled", "bool" }, { "AllowTeamChangeOnTouch", "bool" },
    },
    Seat = { { "Disabled", "bool" } },
}
local LIGHT = { { "Brightness", "float" }, { "Color", "Color3" }, { "Range", "float" }, { "Enabled", "bool" }, { "Shadows", "bool" } }
local UI_BASE = {
    { "Size", "UDim2" }, { "Position", "UDim2" }, { "AnchorPoint", "Vector2" },
    { "AutomaticSize", "token" }, { "SizeConstraint", "token" }, { "LayoutOrder", "int" },
    { "BackgroundColor3", "Color3" }, { "BackgroundTransparency", "float" },
    { "Visible", "bool" }, { "ZIndex", "int" }, { "ClipsDescendants", "bool" },
}
local function plus(a, b)
    local t = {}
    for _, v in ipairs(a) do t[#t + 1] = v end
    for _, v in ipairs(b) do t[#t + 1] = v end
    return t
end
local UI_TEXT = plus(UI_BASE, {
    { "Text", "string" }, { "TextColor3", "Color3" }, { "TextSize", "float" },
    { "TextScaled", "bool" }, { "TextWrapped", "bool" },
    { "TextXAlignment", "token" }, { "TextYAlignment", "token" },
})
local UI_IMG = plus(UI_BASE, {
    { "Image", "Content" }, { "ImageColor3", "Color3" },
    { "ScaleType", "token" }, { "ResampleMode", "token" },
})

local SPEC = {
    Model = {}, Folder = {}, Configuration = {}, Tool = {},
    StarterPlayerScripts = {}, StarterCharacterScripts = {},
    LocalScript = { { "Disabled", "bool" } },
    Script = { { "Disabled", "bool" } },
    ModuleScript = {},
    RemoteEvent = {}, RemoteFunction = {}, BindableEvent = {}, BindableFunction = {},
    StringValue = { { "Value", "string" } },
    BoolValue = { { "Value", "bool" } },
    IntValue = { { "Value", "int64" } },
    NumberValue = { { "Value", "double" } },
    Color3Value = { { "Value", "Color3" } },
    Vector3Value = { { "Value", "Vector3" } },
    CFrameValue = { { "Value", "CFrame" } },
    BrickColorValue = { { "Value", "BrickColor" } },
    Team = { { "AutoAssignable", "bool" }, { "TeamColor", "BrickColor" } },
    Decal = { { "Texture", "Content" }, { "Face", "token" }, { "Transparency", "float" }, { "Color3", "Color3" }, { "ZIndex", "int" } },
    Texture = {
        { "Texture", "Content" }, { "Face", "token" }, { "Transparency", "float" }, { "Color3", "Color3" },
        { "StudsPerTileU", "float" }, { "StudsPerTileV", "float" },
        { "OffsetStudsU", "float" }, { "OffsetStudsV", "float" }, { "ZIndex", "int" },
    },
    SpecialMesh = {
        { "MeshType", "token" }, { "MeshId", "Content" }, { "TextureId", "Content" },
        { "Scale", "Vector3" }, { "Offset", "Vector3" },
    },
    BlockMesh = { { "Scale", "Vector3" }, { "Offset", "Vector3" } },
    CylinderMesh = { { "Scale", "Vector3" }, { "Offset", "Vector3" } },
    Attachment = { { "CFrame", "CFrame" }, { "Visible", "bool" } },
    PointLight = LIGHT,
    SpotLight = plus(LIGHT, { { "Angle", "float" }, { "Face", "token" } }),
    SurfaceLight = plus(LIGHT, { { "Angle", "float" }, { "Face", "token" } }),
    Sound = {
        { "SoundId", "Content" }, { "Volume", "float" }, { "Looped", "bool" }, { "PlaybackSpeed", "float" },
        { "RollOffMinDistance", "float" }, { "RollOffMaxDistance", "float" }, { "RollOffMode", "token" },
    },
    SoundGroup = { { "Volume", "float" } },
    Sky = {
        { "SkyboxBk", "Content" }, { "SkyboxDn", "Content" }, { "SkyboxFt", "Content" },
        { "SkyboxLf", "Content" }, { "SkyboxRt", "Content" }, { "SkyboxUp", "Content" },
        { "SunTextureId", "Content" }, { "MoonTextureId", "Content" },
        { "CelestialBodiesShown", "bool" }, { "StarCount", "int" },
    },
    Atmosphere = {
        { "Density", "float" }, { "Offset", "float" }, { "Color", "Color3" },
        { "Decay", "Color3" }, { "Glare", "float" }, { "Haze", "float" },
    },
    BloomEffect = { { "Enabled", "bool" }, { "Intensity", "float" }, { "Size", "float" }, { "Threshold", "float" } },
    ColorCorrectionEffect = {
        { "Enabled", "bool" }, { "Brightness", "float" }, { "Contrast", "float" },
        { "Saturation", "float" }, { "TintColor", "Color3" },
    },
    SunRaysEffect = { { "Enabled", "bool" }, { "Intensity", "float" }, { "Spread", "float" } },
    BlurEffect = { { "Enabled", "bool" }, { "Size", "float" } },
    DepthOfFieldEffect = {
        { "Enabled", "bool" }, { "FarIntensity", "float" }, { "FocusDistance", "float" },
        { "InFocusRadius", "float" }, { "NearIntensity", "float" },
    },
    SurfaceAppearance = {
        { "ColorMap", "Content" }, { "NormalMap", "Content" }, { "MetalnessMap", "Content" },
        { "RoughnessMap", "Content" }, { "AlphaMode", "token" },
    },
    MaterialVariant = {
        { "BaseMaterial", "token" }, { "ColorMap", "Content" }, { "MetalnessMap", "Content" },
        { "NormalMap", "Content" }, { "RoughnessMap", "Content" }, { "StudsPerTile", "float" },
    },
    ScreenGui = { { "Enabled", "bool" }, { "ResetOnSpawn", "bool" }, { "DisplayOrder", "int" }, { "IgnoreGuiInset", "bool" } },
    BillboardGui = { { "Enabled", "bool" }, { "Size", "UDim2" }, { "StudsOffset", "Vector3" }, { "AlwaysOnTop", "bool" } },
    SurfaceGui = { { "Enabled", "bool" }, { "Face", "token" }, { "AlwaysOnTop", "bool" } },
    CanvasGroup = plus(UI_BASE, { { "GroupTransparency", "float" } }),
    Frame = UI_BASE,
    ScrollingFrame = plus(UI_BASE, { { "CanvasSize", "UDim2" }, { "ScrollBarThickness", "int" } }),
    TextLabel = UI_TEXT,
    TextButton = UI_TEXT,
    TextBox = plus(UI_TEXT, { { "PlaceholderText", "string" } }),
    ImageLabel = UI_IMG,
    ImageButton = UI_IMG,
    UICorner = { { "CornerRadius", "UDim" } },
    UIStroke = { { "Thickness", "float" }, { "Transparency", "float" }, { "Color", "Color3" }, { "ApplyStrokeMode", "token" } },
    UIGradient = { { "Rotation", "float" } },
    UIPadding = { { "PaddingLeft", "UDim" }, { "PaddingRight", "UDim" }, { "PaddingTop", "UDim" }, { "PaddingBottom", "UDim" } },
    UIListLayout = { { "FillDirection", "token" }, { "HorizontalAlignment", "token" }, { "VerticalAlignment", "token" }, { "Padding", "UDim" }, { "SortOrder", "token" } },
    UIGridLayout = { { "CellPadding", "UDim2" }, { "CellSize", "UDim2" }, { "HorizontalAlignment", "token" }, { "VerticalAlignment", "token" }, { "SortOrder", "token" } },
    UIAspectRatioConstraint = { { "AspectRatio", "float" }, { "AspectType", "token" }, { "DominantAxis", "token" } },
}

local LIGHTING_PROPS = {
    { "Ambient", "Color3" }, { "OutdoorAmbient", "Color3" }, { "Brightness", "float" }, { "ClockTime", "float" },
    { "ColorShift_Bottom", "Color3" }, { "ColorShift_Top", "Color3" }, { "FogColor", "Color3" },
    { "FogEnd", "float" }, { "FogStart", "float" }, { "GlobalShadows", "bool" },
    { "ExposureCompensation", "float" }, { "EnvironmentDiffuseScale", "float" },
    { "EnvironmentSpecularScale", "float" }, { "GeographicLatitude", "float" },
}

local STARTERPLAYER_PROPS = {
    { "CharacterWalkSpeed", "float" },
    { "CharacterJumpPower", "float" },
    { "CharacterJumpHeight", "float" },
    { "CharacterUseJumpPower", "bool" },
    { "DevCameraOcclusionMode", "token" },
    { "CameraMinZoomDistance", "float" },
    { "CameraMaxZoomDistance", "float" },
    { "AutoJumpEnabled", "bool" },
}

local function getHidden(inst, name)
    if gethiddenproperty then
        local ok, v = pcall(gethiddenproperty, inst, name)
        if ok then return v end
    end
    local ok, v = pcall(function() return inst[name] end)
    if ok then return v end
    return nil
end

local function unionBisaDisalin(inst)
    local a = getHidden(inst, "ChildData")
    local b = getHidden(inst, "AssetId")
    return (type(a) == "string" and #a > 0) or (type(b) == "string" and b ~= "")
end

local function isBlockedServerClass(c)
    return c == "ServerScriptService" or c == "ServerStorage"
end

local SERVER_SRC_NOTE = "-- [NX Copy Map] Server Script: nama & posisi tersalin.\n"
    .. "-- Isi source tidak bisa diambil dari client (Roblox tidak mengirim kode server ke pemain).\n"

-- Service server di client biasanya kosong, tapi tetap diambil kalau ada isinya.
local function getServerSvc(name)
    local ok, svc = pcall(function() return game:GetService(name) end)
    if ok and typeof(svc) == "Instance" then return svc end
    local ok2, svc2 = pcall(function() return game:FindFirstChildOfClass(name) end)
    if ok2 and typeof(svc2) == "Instance" then return svc2 end
    return nil
end

local function classFor(inst)
    local c = inst.ClassName
    if isBlockedServerClass(c) then return nil end
    if c == "Terrain" or c == "NegateOperation" or c == "Camera" then return nil end
    if c == "UnionOperation" and unionBisaDisalin(inst) then return c, "union" end
    if PARTCLASS[c] then return c, "part" end
    if inst:IsA("BasePart") then return "Part", "part" end
    if SPEC[c] then return c, "spec" end
    return nil
end

local function serializeProps(inst, spec, out)
    for _, p in ipairs(spec) do
        local propName, typ, outName = p[1], p[2], p[3] or p[1]
        local v
        if p[4] == "hidden" then
            v = getHidden(inst, propName)
        else
            local ok, val = pcall(function() return inst[propName] end)
            if ok then v = val end
        end
        if v ~= nil then
            local ok2, xml = pcall(WRITE[typ], outName, v)
            if ok2 and xml then out[#out + 1] = xml end
        end
    end
end

local decompileCount = 0
local function serializeScriptSource(inst, out)
    local isServer = inst.ClassName == "Script"
    if inst.ClassName ~= "LocalScript" and inst.ClassName ~= "ModuleScript" and not isServer then return end
    local body = isServer and SERVER_SRC_NOTE or "-- [NX Copy Map V7.9] Script client tersimpan"
    if decompileEnabled and decompileFn then
        decompileCount += 1
        setStatus(("Decompile script #%d (%s)..."):format(decompileCount, cleanAsciiText(inst.Name)), DIM)
        local okDec, res = pcall(decompileFn, inst)
        if okDec and type(res) == "string" and #res > 0 then
            body = (isServer and SERVER_SRC_NOTE or "") .. stripLuaExpert(res)
        elseif isServer then
            body = SERVER_SRC_NOTE
        else
            body = "-- [NX Copy Map V7.9] Decompile dilewati: " .. cleanAsciiText(tostring(res))
        end
        if decompileCount % 5 == 0 then
            RunService.Heartbeat:Wait()
        end
    end
    local src = SCRIPT_HEADER .. body
    local okXml, xml = pcall(WRITE.ProtectedString, "Source", src)
    if okXml and xml then
        out[#out + 1] = xml
    else
        out[#out + 1] = WRITE.ProtectedString("Source", SCRIPT_HEADER .. "-- [NX Copy Map V7.9] Source tidak valid")
    end
end

local function serializeMeshInitial(inst, out)
    local v = getHidden(inst, "InitialSize")
    if typeof(v) ~= "Vector3" or v.Magnitude == 0 then
        local ok, m = pcall(function() return inst.MeshSize end)
        v = ok and m or nil
    end
    if typeof(v) == "Vector3" and v.Magnitude > 0 then
        out[#out + 1] = WRITE.Vector3("InitialSize", v)
    end
end

----------------------------------------------------------------------
-- TERRAIN (hanya .RBXL; butuh executor yang bisa gethiddenproperty)
----------------------------------------------------------------------
local TERRAIN_PROPS = {
    { "WaterColor", "Color3" }, { "WaterReflectance", "float" },
    { "WaterTransparency", "float" }, { "WaterWaveSize", "float" },
    { "WaterWaveSpeed", "float" }, { "Decoration", "bool" },
}

local function b64encYield(data)
    local out, n = {}, 0
    for i = 1, #data, 3 do
        local a, b, c = string.byte(data, i, i + 2)
        local v = a * 65536 + (b or 0) * 256 + (c or 0)
        local i1 = math.floor(v / 262144) % 64
        local i2 = math.floor(v / 4096) % 64
        local i3 = math.floor(v / 64) % 64
        local i4 = v % 64
        n += 1
        out[n] = B64CHARS:sub(i1 + 1, i1 + 1) .. B64CHARS:sub(i2 + 1, i2 + 1)
            .. (b and B64CHARS:sub(i3 + 1, i3 + 1) or "=")
            .. (c and B64CHARS:sub(i4 + 1, i4 + 1) or "=")
        if n % 20000 == 0 then RunService.Heartbeat:Wait() end
    end
    return table.concat(out)
end

-- return: xml properti Terrain (string) atau nil, alasan
local function buildTerrainXml()
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    if not terrain then return nil, "Terrain tidak ada" end
    local grids = {}
    for _, nm in ipairs({ "SmoothGrid", "PhysicsGrid", "MaterialColors" }) do
        local v = getHidden(terrain, nm)
        if type(v) == "string" and #v > 0 then grids[nm] = v end
    end
    if not grids.SmoothGrid then
        return nil, "executor tidak bisa membaca data Terrain (gethiddenproperty)"
    end
    local buf = { WRITE.string("Name", "Terrain") }
    serializeProps(terrain, TERRAIN_PROPS, buf)
    for _, nm in ipairs({ "SmoothGrid", "PhysicsGrid", "MaterialColors" }) do
        if grids[nm] then
            buf[#buf + 1] = '<BinaryString name="' .. nm .. '">' .. b64encYield(grids[nm]) .. '</BinaryString>'
        end
    end
    return table.concat(buf)
end

----------------------------------------------------------------------
-- SISTEM ANTI-STREAMING CACHE
----------------------------------------------------------------------
local cacheRoot = { name = "Workspace", cls = "Workspace", propsXml = "", children = {} }
local cachedObjCount = 0
local seenRefs = setmetatable({}, { __mode = "k" })

local function isPlayerCharacter(inst)
    local cur = inst
    while cur and cur ~= Workspace do
        if Players:GetPlayerFromCharacter(cur) then return true end
        cur = cur.Parent
    end
    return false
end

local function makeNodeKey(inst)
    local dbg = ""
    pcall(function() dbg = tostring(inst:GetDebugId()) end)
    if inst:IsA("BasePart") then
        local cf = inst.CFrame
        return string.format("%s|%s|%.2f_%.2f_%.2f|%s", inst.ClassName, inst.Name, cf.X, cf.Y, cf.Z, dbg)
    end
    return inst.ClassName .. "|" .. inst.Name .. "|" .. dbg
end

local function buildPropsXml(inst, cls, kind)
    local buf = { WRITE.string("Name", inst.Name) }
    if kind == "part" then
        serializeProps(inst, BASE, buf)
        serializeProps(inst, PARTCLASS[cls] or {}, buf)
        if cls == "MeshPart" then serializeMeshInitial(inst, buf) end
    elseif kind == "union" then
        serializeProps(inst, BASE, buf)
        serializeProps(inst, UNION, buf)
    else
        serializeProps(inst, SPEC[cls], buf)
        if cls == "Script" then
            buf[#buf + 1] = WRITE.ProtectedString("Source", SCRIPT_HEADER .. SERVER_SRC_NOTE)
        end
    end
    return table.concat(buf)
end

local function cacheInstance(inst)
    if not alive or running then return end
    if seenRefs[inst] then return end
    if not inst:IsDescendantOf(Workspace) then return end
    if isPlayerCharacter(inst) then return end

    local cls, kind = classFor(inst)
    if not cls then return end

    local chain = {}
    local cur = inst
    while cur and cur ~= Workspace do
        table.insert(chain, 1, cur)
        cur = cur.Parent
    end
    if cur ~= Workspace then return end

    local parentNode = cacheRoot
    for i = 1, #chain do
        local obj = chain[i]
        local oCls, oKind = classFor(obj)
        if not oCls then return end

        local key = makeNodeKey(obj)
        local node = parentNode.children[key]
        if not node then
            node = {
                name = obj.Name,
                cls = oCls,
                propsXml = buildPropsXml(obj, oCls, oKind),
                children = {},
            }
            parentNode.children[key] = node
            if not seenRefs[obj] then
                seenRefs[obj] = true
                cachedObjCount += 1
            end
        else
            seenRefs[obj] = true
        end
        parentNode = node
    end
end

local function scanInitialCache()
    task.spawn(function()
        local list = Workspace:GetDescendants()
        for i = 1, #list do
            if not alive then break end
            cacheInstance(list[i])
            if i % 400 == 0 then RunService.Heartbeat:Wait() end
        end
        if alive and not running then
            setStatus(("Cache siap: %d objek terekam. Jalan/terbang ke puncak lalu tekan MULAI COPY."):format(cachedObjCount), GOOD)
        end
    end)
end

scanInitialCache()

local renderBusy = false
local descConn = Workspace.DescendantAdded:Connect(function(inst)
    task.defer(cacheInstance, inst)
end)

resetBtn.MouseButton1Click:Connect(function()
    if running then return end
    cacheRoot = { name = "Workspace", cls = "Workspace", propsXml = "", children = {} }
    cachedObjCount = 0
    seenRefs = setmetatable({}, { __mode = "k" })
    setPct(0)
    barFill.BackgroundColor3 = ACCENT
    setStatus("Cache di-reset. Merekam ulang dari posisi sekarang...", DIM)
    scanInitialCache()
end)

task.spawn(function()
    while alive do
        task.wait(1.5)
        if alive and not running and not renderBusy and cachedObjCount > 0 then
            setStatus(("Terekam: %d objek (BC -> puncak). Tekan MULAI COPY saat sudah sampai."):format(cachedObjCount), DIM)
        end
    end
end)

----------------------------------------------------------------------
-- KERANGKA SERVER: Script otomatis di ServerScriptService, dibuat dari
-- RemoteEvent/RemoteFunction yang ada (kode server asli tidak bisa diambil).
----------------------------------------------------------------------
local KERANGKA_NAME = "NX_KerangkaServer"
local function buildKerangkaSrc()
    local remoteCls = { RemoteEvent = true, UnreliableRemoteEvent = true, RemoteFunction = true }
    local found, seen = {}, {}
    for _, svc in ipairs({ Workspace, ReplicatedStorage, ReplicatedFirst, StarterGui, StarterPack, StarterPlayer, Lighting, SoundService }) do
        local okD, list = pcall(function() return svc:GetDescendants() end)
        if okD then
            for _, d in ipairs(list) do
                if remoteCls[d.ClassName] and not seen[d] and not isPlayerCharacter(d) then
                    seen[d] = true
                    local chain, cur = {}, d
                    while cur and cur.Parent and cur.Parent ~= game do
                        table.insert(chain, 1, cur.Name)
                        cur = cur.Parent
                    end
                    if cur and cur.Parent == game then
                        local expr = ('game:GetService(%q)'):format(cur.ClassName)
                        for _, nm in ipairs(chain) do expr = expr .. (':WaitForChild(%q)'):format(nm) end
                        found[#found + 1] = { inst = d, expr = expr, label = cur.ClassName .. "." .. table.concat(chain, ".") }
                    end
                end
            end
        end
    end
    table.sort(found, function(a, b) return a.label < b.label end)
    local L = {
        "-- NX Community | KERANGKA SERVER",
        "-- Dibuat otomatis dari " .. #found .. " RemoteEvent/RemoteFunction.",
        "-- INI BUKAN KODE ASLI GAME (kode server asli tidak bisa diambil dari client).",
        "-- Isi bagian TODO sesuai kebutuhanmu.",
        "",
        'local Players = game:GetService("Players")',
        'local ReplicatedStorage = game:GetService("ReplicatedStorage")',
        "",
    }
    for i, f in ipairs(found) do
        local nm = cleanAsciiText(f.inst.Name):gsub("[\r\n]", " ")
        L[#L + 1] = ("-- [%d] %s  (%s)"):format(i, cleanAsciiText(f.label):gsub("[\r\n]", " "), f.inst.ClassName)
        L[#L + 1] = "do"
        L[#L + 1] = "\tlocal remote = " .. f.expr
        if f.inst.ClassName == "RemoteFunction" then
            L[#L + 1] = "\tremote.OnServerInvoke = function(player, ...)"
            L[#L + 1] = ("\t\t-- TODO: logika server untuk %s"):format(nm)
            L[#L + 1] = ("\t\tprint(\"[NX] Invoke\", player.Name, %q, ...)"):format(nm)
            L[#L + 1] = "\t\treturn nil"
            L[#L + 1] = "\tend"
        else
            L[#L + 1] = "\tremote.OnServerEvent:Connect(function(player, ...)"
            L[#L + 1] = ("\t\t-- TODO: logika server untuk %s"):format(nm)
            L[#L + 1] = ("\t\tprint(\"[NX] Event\", player.Name, %q, ...)"):format(nm)
            L[#L + 1] = "\tend)"
        end
        L[#L + 1] = "end"
        L[#L + 1] = ""
    end
    return SCRIPT_HEADER .. table.concat(L, "\n")
end

closeBtn.MouseButton1Click:Connect(function()
    alive = false
    running = false
    renderBusy = false
    if descConn then descConn:Disconnect() end
    gui:Destroy()
end)

----------------------------------------------------------------------
-- Proses Export ke .rbxm atau .rbxl
----------------------------------------------------------------------
local function mulaiCopy()
    if running then return end
    running = true
    decompileCount = 0
    startBtn.Active = false
    resetBtn.Active = false
    decRow.Active = false
    btnRbxm.Active = false
    btnRbxl.Active = false
    startBtn.BackgroundColor3 = PANEL
    startBtn.TextColor3 = TEXT
    startBtn.Text = "SEDANG MENYALIN..."
    barFill.BackgroundColor3 = ACCENT
    setPct(0)

    if not writefile then
        barFill.BackgroundColor3 = BAD
        setStatus("Executor tidak punya writefile, tidak bisa menyimpan file.", BAD)
        startBtn.Text = "COBA LAGI"
        startBtn.Active = true
        resetBtn.Active = true
        decRow.Active = true
        btnRbxm.Active = true
        btnRbxl.Active = true
        startBtn.BackgroundColor3 = ACCENT
        startBtn.TextColor3 = INK
        running = false
        return
    end

    for _, inst in ipairs(Workspace:GetDescendants()) do
        cacheInstance(inst)
    end

    local lastCamCF = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame or CFrame.new(0, 20, 20)
    local lastFocusCF = Workspace.CurrentCamera and Workspace.CurrentCamera.Focus or CFrame.new(0, 10, 0)
    local char = LocalPlayer and LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        lastFocusCF = hrp.CFrame
        lastCamCF = CFrame.new(hrp.Position + Vector3.new(0, 14, 22), hrp.Position)
    end

    local namaGame = "Game"
    pcall(function()
        namaGame = MarketplaceService:GetProductInfo(game.PlaceId).Name
    end)
    namaGame = cleanAsciiText(namaGame):gsub("[^%w_%- ]", ""):gsub("%s+", "_"):sub(1, 30)
    if namaGame == "" then namaGame = "Game" end

    local ext = selectedFormat
    local namaFile = ("%s_%d_%s%s"):format(namaGame, game.PlaceId, os.date("%H%M%S"), ext)
    local pathFile = FOLDER .. "/" .. namaFile

    task.spawn(function()
        local pending, refN = {}, 0
        local processed, total = 0, math.max(
            cachedObjCount
            + #Lighting:GetDescendants()
            + #StarterGui:GetDescendants()
            + #StarterPack:GetDescendants()
            + #StarterPlayer:GetDescendants()
            + #SoundService:GetDescendants()
            + #ReplicatedStorage:GetDescendants()
            + #ReplicatedFirst:GetDescendants()
            + 15, 1
        )
        local started = false
        local bytesWritten = 0
        local terrainNote = ""
        local whole = {}

        local function flush()
            if #pending == 0 then return end
            local chunk = table.concat(pending)
            pending = {}
            bytesWritten += #chunk
            if appendfile then
                if not started then
                    writefile(pathFile, chunk)
                    started = true
                else
                    appendfile(pathFile, chunk)
                end
            else
                whole[#whole + 1] = chunk
            end
        end

        local function step()
            processed += 1
            if processed % 150 == 0 then
                if #pending > 1800 then flush() end
                setPct(math.min(processed / total * 97, 97))
                setStatus(("Menyimpan (%s)... %d / %d"):format(ext, processed, total))
                RunService.Heartbeat:Wait()
                if not running then error("dibatalkan") end
            end
        end

        local function emitCachedNode(node)
            step()
            refN += 1
            local rId = refN
            pending[#pending + 1] = ('<Item class="%s" referent="RBX%d"><Properties>%s</Properties>'):format(node.cls, rId, node.propsXml)
            for _, childNode in pairs(node.children) do
                emitCachedNode(childNode)
            end
            pending[#pending + 1] = "</Item>"
        end

        local function emitLive(inst)
            local cls, kind = classFor(inst)
            if not cls then return end
            step()
            refN += 1
            local rId = refN
            local buf = { WRITE.string("Name", inst.Name) }
            if kind == "part" then
                serializeProps(inst, BASE, buf)
                serializeProps(inst, PARTCLASS[cls] or {}, buf)
                if cls == "MeshPart" then serializeMeshInitial(inst, buf) end
            elseif kind == "union" then
                serializeProps(inst, BASE, buf)
                serializeProps(inst, UNION, buf)
            else
                serializeProps(inst, SPEC[cls] or {}, buf)
                serializeScriptSource(inst, buf)
            end
            pending[#pending + 1] = ('<Item class="%s" referent="RBX%d"><Properties>%s</Properties>'):format(cls, rId, table.concat(buf))
            for _, child in ipairs(inst:GetChildren()) do
                emitLive(child)
            end
            pending[#pending + 1] = "</Item>"
        end

        local function emitServiceLive(inst, name, props)
            refN += 1
            local rId = refN
            local buf = { WRITE.string("Name", inst.Name) }
            if props then serializeProps(inst, props, buf) end
            pending[#pending + 1] = ('<Item class="%s" referent="RBX%d"><Properties>%s</Properties>'):format(name, rId, table.concat(buf))
            for _, child in ipairs(inst:GetChildren()) do
                emitLive(child)
            end
            pending[#pending + 1] = "</Item>"
        end

        local function emitServerService(svcName, asClass)
            local svc = getServerSvc(svcName)
            refN += 1
            pending[#pending + 1] = ('<Item class="%s" referent="RBX%d"><Properties>%s</Properties>')
                :format(asClass, refN, WRITE.string("Name", svcName))
            if svc then
                for _, child in ipairs(svc:GetChildren()) do
                    if child.Name ~= KERANGKA_NAME then emitLive(child) end
                end
            end
            if svcName == "ServerScriptService" then
                local okK, src = pcall(buildKerangkaSrc)
                if okK and type(src) == "string" then
                    refN += 1
                    pending[#pending + 1] = ('<Item class="Script" referent="RBX%d"><Properties>%s%s%s</Properties></Item>')
                        :format(refN, WRITE.string("Name", KERANGKA_NAME), WRITE.bool("Disabled", false),
                            WRITE.ProtectedString("Source", src))
                end
            end
            pending[#pending + 1] = "</Item>"
        end

        local ok, err = pcall(function()
            setStatus("Menyusun data " .. ext .. "...")

            pending[#pending + 1] = '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
            pending[#pending + 1] = '<Meta name="ExplicitAutoJoints">true</Meta>'

            if ext == ".rbxm" then
                refN += 1
                pending[#pending + 1] = ('<Item class="Model" referent="RBX%d"><Properties>'):format(refN)
                pending[#pending + 1] = WRITE.string("Name", namaGame .. "_Model")
                pending[#pending + 1] = "</Properties>"

                refN += 1
                pending[#pending + 1] = ('<Item class="Folder" referent="RBX%d"><Properties>'):format(refN)
                pending[#pending + 1] = WRITE.string("Name", "Map_Workspace")
                pending[#pending + 1] = "</Properties>"
                for _, childNode in pairs(cacheRoot.children) do
                    emitCachedNode(childNode)
                end
                pending[#pending + 1] = "</Item>"

                if #StarterGui:GetChildren() > 0 then
                    emitServiceLive(StarterGui, "Folder", nil)
                end
                if #StarterPlayer:GetDescendants() > 0 then
                    emitServiceLive(StarterPlayer, "Folder", nil)
                end
                if #ReplicatedStorage:GetChildren() > 0 then
                    emitServiceLive(ReplicatedStorage, "Folder", nil)
                end
                emitServerService("ServerScriptService", "Folder")
                emitServerService("ServerStorage", "Folder")

                pending[#pending + 1] = "</Item>"
            else
                refN += 1
                local wsRef = refN
                local camRef = wsRef + 1
                refN = camRef
                pending[#pending + 1] = ('<Item class="Workspace" referent="RBX%d"><Properties>'):format(wsRef)
                pending[#pending + 1] = WRITE.string("Name", "Workspace")
                pending[#pending + 1] = ('<Ref name="CurrentCamera">RBX%d</Ref>'):format(camRef)
                pending[#pending + 1] = "</Properties>"

                pending[#pending + 1] = ('<Item class="Camera" referent="RBX%d"><Properties>'):format(camRef)
                pending[#pending + 1] = WRITE.string("Name", "Camera")
                pending[#pending + 1] = WRITE.CFrame("CFrame", lastCamCF)
                pending[#pending + 1] = WRITE.CFrame("Focus", lastFocusCF)
                pending[#pending + 1] = WRITE.float("FieldOfView", 70)
                pending[#pending + 1] = "</Properties></Item>"

                refN += 1
                pending[#pending + 1] = ('<Item class="Part" referent="RBX%d"><Properties>'):format(refN)
                pending[#pending + 1] = WRITE.string("Name", "POSISI_TERAKHIR_CP")
                pending[#pending + 1] = WRITE.bool("Anchored", true)
                pending[#pending + 1] = WRITE.bool("CanCollide", false)
                pending[#pending + 1] = WRITE.float("Transparency", 0.5)
                pending[#pending + 1] = WRITE.Color3uint8("Color3uint8", Color3.fromRGB(220, 38, 38))
                pending[#pending + 1] = WRITE.Vector3("size", Vector3.new(4, 1, 4))
                pending[#pending + 1] = WRITE.CFrame("CFrame", lastFocusCF)
                pending[#pending + 1] = "</Properties></Item>"

                setStatus("Menyalin terrain...")
                local okT, tXml, tErr = pcall(buildTerrainXml)
                if okT and tXml then
                    refN += 1
                    pending[#pending + 1] = '<Item class="Terrain" referent="RBX' .. refN .. '"><Properties>' .. tXml .. '</Properties></Item>'
                    terrainNote = "\nTerrain ikut tersalin."
                else
                    terrainNote = "\nTerrain dilewati: " .. cleanAsciiText(tostring(okT and tErr or tXml))
                end

                for _, childNode in pairs(cacheRoot.children) do
                    emitCachedNode(childNode)
                end
                pending[#pending + 1] = "</Item>"

                emitServiceLive(Lighting, "Lighting", LIGHTING_PROPS)
                if #MaterialService:GetChildren() > 0 then
                    emitServiceLive(MaterialService, "MaterialService", nil)
                end
                if #StarterGui:GetChildren() > 0 then
                    emitServiceLive(StarterGui, "StarterGui", nil)
                end
                if #StarterPack:GetChildren() > 0 then
                    emitServiceLive(StarterPack, "StarterPack", nil)
                end
                if #StarterPlayer:GetDescendants() > 0 then
                    emitServiceLive(StarterPlayer, "StarterPlayer", STARTERPLAYER_PROPS)
                end
                if #SoundService:GetChildren() > 0 then
                    emitServiceLive(SoundService, "SoundService", nil)
                end
                if #ReplicatedStorage:GetChildren() > 0 then
                    emitServiceLive(ReplicatedStorage, "ReplicatedStorage", nil)
                end
                if #ReplicatedFirst:GetChildren() > 0 then
                    emitServiceLive(ReplicatedFirst, "ReplicatedFirst", nil)
                end
                if #Teams:GetChildren() > 0 then
                    emitServiceLive(Teams, "Teams", nil)
                end
                emitServerService("ServerScriptService", "ServerScriptService")
                emitServerService("ServerStorage", "ServerStorage")
            end

            if ext == ".rbxm" then terrainNote = "\nTerrain tidak ikut di .RBXM, pakai .RBXL." end
            pending[#pending + 1] = "</roblox>"

            setStatus("Menulis file...")
            setPct(98)
            flush()
            if not appendfile then
                writefile(pathFile, table.concat(whole))
            end
            -- Cek ukuran file di disk vs yang ditulis (deteksi file terpotong oleh executor)
            local diskSize
            if type(getfilesize) == "function" then
                local okS, v = pcall(getfilesize, pathFile)
                if okS and tonumber(v) then diskSize = tonumber(v) end
            end
            if not diskSize and type(filesize) == "function" then
                local okS, v = pcall(filesize, pathFile)
                if okS and tonumber(v) then diskSize = tonumber(v) end
            end
            if diskSize and diskSize ~= bytesWritten then
                terrainNote = terrainNote .. ("\nPERINGATAN: ukuran file di disk (%d) beda dari yang ditulis (%d). File mungkin terpotong."):format(diskSize, bytesWritten)
            end
        end)

        if not ok then
            -- File setengah jadi = XML rusak ("ill-formed XML") di Studio, jadi dihapus
            pcall(function()
                if isfile and delfile and isfile(pathFile) then delfile(pathFile) end
            end)
        end

        if not running then return end

        if ok then
            setPct(100)
            barFill.BackgroundColor3 = GOOD
            setStatus(("SELESAI (%s, %d map + %d decompile)! File:\nworkspace/%s"):format(ext, cachedObjCount, decompileCount, pathFile) .. terrainNote, GOOD)
            startBtn.Text = "SELESAI - COPY LAGI"
        else
            barFill.BackgroundColor3 = BAD
            setStatus("Gagal: " .. cleanAsciiText(tostring(err)) .. "\n(File setengah jadi sudah dihapus, coba lagi)", BAD)
            startBtn.Text = "COBA LAGI"
        end
        running = false
        startBtn.Active = true
        resetBtn.Active = true
        decRow.Active = true
        btnRbxm.Active = true
        btnRbxl.Active = true
        startBtn.BackgroundColor3 = ACCENT
        startBtn.TextColor3 = INK
    end)
end

startBtn.MouseButton1Click:Connect(mulaiCopy)

    return {
        onStatus = function(cb) copyStatusCB = cb end,
        setFormat = function(f) selectedFormat = f end,
        setDecompile = function(x) decompileEnabled = x and true or false end,
        getCount = function() return cachedObjCount end,
        reset = function()
            cacheRoot = { name = "Workspace", cls = "Workspace", propsXml = "", children = {} }
            cachedObjCount = 0
            seenRefs = setmetatable({}, { __mode = "k" })
            scanInitialCache()
        end,
        start = function() mulaiCopy() end,
    }
end)
if not _copyOk then warn("[NX] Copy core gagal load: "..tostring(NXCopy)); NXCopy = nil end

-- ===== FLY MODULE (Auto / Velocity / CFrame, noclip, PC + HP) =====
local NXFly
local _flyOk
_flyOk, NXFly = pcall(function()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Workspace = game:GetService("Workspace")
    local LP = Players.LocalPlayer

    local fly = {
        on = false, speed = 50, mode = "Auto", noclip = true,
        keys = { w = false, a = false, s = false, d = false, up = false, down = false },
    }
    local gyro, vel, flyConn, noclipConn
    local savedCollide = setmetatable({}, { __mode = "k" })
    local usingCFrame = false
    local syncCB = nil
    local statusCB = nil
    local conns = {}
    local mobileGui = nil
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled

    local function say(t) if statusCB then pcall(statusCB, tostring(t)) end end

    local function getRoot()
        local c = LP.Character
        return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso"))
    end
    local function getHum()
        local c = LP.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end

    local function restoreCollide()
        for p in pairs(savedCollide) do
            if p.Parent then pcall(function() p.CanCollide = true end) end
            savedCollide[p] = nil
        end
    end

    local function startNoclip()
        if noclipConn then noclipConn:Disconnect() end
        noclipConn = RunService.Stepped:Connect(function()
            if not fly.on or not fly.noclip then return end
            local c = LP.Character
            if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    savedCollide[p] = true
                    p.CanCollide = false
                end
            end
        end)
    end

    local function destroyMovers()
        if gyro then pcall(function() gyro:Destroy() end) gyro = nil end
        if vel then pcall(function() vel:Destroy() end) vel = nil end
    end

    local function makeMovers(r)
        destroyMovers()
        local ok = pcall(function()
            gyro = Instance.new("BodyGyro")
            gyro.P = 9e4
            gyro.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
            gyro.CFrame = r.CFrame
            gyro.Parent = r
            vel = Instance.new("BodyVelocity")
            vel.Velocity = Vector3.zero
            vel.MaxForce = Vector3.new(9e5, 9e5, 9e5)
            vel.Parent = r
        end)
        return ok and gyro and gyro.Parent and vel and vel.Parent
    end

    local function wishDir()
        local cam = Workspace.CurrentCamera
        local dir = Vector3.zero
        if not cam then return dir end
        if fly.keys.w then dir = dir + cam.CFrame.LookVector end
        if fly.keys.s then dir = dir - cam.CFrame.LookVector end
        if fly.keys.a then dir = dir - cam.CFrame.RightVector end
        if fly.keys.d then dir = dir + cam.CFrame.RightVector end
        if fly.keys.up then dir = dir + Vector3.new(0, 1, 0) end
        if fly.keys.down then dir = dir - Vector3.new(0, 1, 0) end
        return dir
    end

    local function stopFly()
        fly.on = false
        if flyConn then flyConn:Disconnect() flyConn = nil end
        destroyMovers()
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        restoreCollide()
        local hum = getHum()
        if hum then pcall(function() hum.PlatformStand = false end) end
        for k in pairs(fly.keys) do fly.keys[k] = false end
        if mobileGui then mobileGui.Enabled = false end
        say("Fly OFF")
    end

    local function switchToCFrame(reason)
        usingCFrame = true
        destroyMovers()
        say("Mode CFrame aktif (" .. tostring(reason) .. ")")
    end

    local function startFly()
        local r, hum = getRoot(), getHum()
        if not r or not hum then say("Karakter belum siap") return false end
        if fly.on then stopFly() end
        pcall(function() hum.PlatformStand = true end)

        usingCFrame = (fly.mode == "CFrame")
        if not usingCFrame then
            if not makeMovers(r) then
                usingCFrame = true
            end
        end

        fly.on = true
        startNoclip()
        if mobileGui then mobileGui.Enabled = true end
        say("Fly ON - " .. (usingCFrame and "CFrame" or "Velocity"))

        flyConn = RunService.Heartbeat:Connect(function(dt)
            local root = getRoot()
            local cam = Workspace.CurrentCamera
            if not fly.on or not root or not cam then return end
            local dir = wishDir()
            local look = cam.CFrame.LookVector

            if not usingCFrame then
                if not (vel and vel.Parent and gyro and gyro.Parent) then
                    -- map menghapus mover -> pindah CFrame, kecuali user paksa Velocity
                    if fly.mode == "Velocity" then
                        say("Mover dihapus map (coba mode CFrame)")
                    else
                        if not makeMovers(root) then switchToCFrame("mover diblokir") end
                    end
                    return
                end
                local target = Vector3.zero
                if dir.Magnitude > 0 then target = dir.Unit * fly.speed end
                vel.Velocity = vel.Velocity:Lerp(target, 0.3)
                gyro.CFrame = gyro.CFrame:Lerp(CFrame.new(root.Position, root.Position + look), 0.2)
            else
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    local move = Vector3.zero
                    if dir.Magnitude > 0 then move = dir.Unit * fly.speed * dt end
                    local pos = root.Position + move
                    local flat = Vector3.new(look.X, 0, look.Z)
                    if flat.Magnitude < 0.01 then flat = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
                    if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
                    root.CFrame = CFrame.new(pos, pos + flat.Unit)
                end)
            end
        end)
        return true
    end

    -- Keyboard (PC)
    local function keyFor(code)
        if code == Enum.KeyCode.W then return "w"
        elseif code == Enum.KeyCode.A then return "a"
        elseif code == Enum.KeyCode.S then return "s"
        elseif code == Enum.KeyCode.D then return "d"
        elseif code == Enum.KeyCode.Space or code == Enum.KeyCode.E then return "up"
        elseif code == Enum.KeyCode.LeftControl or code == Enum.KeyCode.LeftShift or code == Enum.KeyCode.Q then return "down" end
        return nil
    end
    conns[#conns + 1] = UIS.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == Enum.KeyCode.F then
            if fly.on then stopFly() else startFly() end
            if syncCB then pcall(syncCB, fly.on) end
            return
        end
        if not fly.on then return end
        local k = keyFor(input.KeyCode)
        if k then fly.keys[k] = true end
    end)
    conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
        local k = keyFor(input.KeyCode)
        if k then fly.keys[k] = false end
    end)

    -- Mobile: tombol NAIK / TURUN (gerak pakai joystick bawaan)
    if isMobile then
        pcall(function()
            local parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
            local sg = Instance.new("ScreenGui")
            sg.Name = "NX_FlyMobile"
            sg.ResetOnSpawn = false
            sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            sg.Enabled = false
            sg.Parent = parent
            local holder = Instance.new("Frame")
            holder.Size = UDim2.fromOffset(84, 116)
            holder.Position = UDim2.new(1, -98, 0.5, -58)
            holder.BackgroundTransparency = 1
            holder.Parent = sg
            local function mk(text, y, key)
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, 0, 0, 52)
                b.Position = UDim2.fromOffset(0, y)
                b.BackgroundColor3 = Color3.fromRGB(180, 30, 50)
                b.BackgroundTransparency = 0.1
                b.Text = text
                b.TextColor3 = Color3.new(1, 1, 1)
                b.Font = Enum.Font.GothamBold
                b.TextSize = 13
                b.Parent = holder
                Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
                b.InputBegan:Connect(function(i)
                    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then fly.keys[key] = true end
                end)
                b.InputEnded:Connect(function(i)
                    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then fly.keys[key] = false end
                end)
            end
            mk("NAIK", 0, "up")
            mk("TURUN", 64, "down")
            mobileGui = sg
        end)
    end

    -- Respawn: matikan fly
    conns[#conns + 1] = LP.CharacterAdded:Connect(function()
        if fly.on then
            stopFly()
            if syncCB then pcall(syncCB, false) end
        end
    end)

    return {
        onStatus = function(cb) statusCB = cb end,
        onSync = function(cb) syncCB = cb end,
        setSpeed = function(v) fly.speed = math.clamp(tonumber(v) or fly.speed, 10, 500) end,
        setMode = function(m) fly.mode = m if fly.on then stopFly() startFly() if syncCB then pcall(syncCB, fly.on) end end end,
        setNoclip = function(b)
            fly.noclip = b and true or false
            if not fly.noclip and fly.on then
                local c = LP.Character
                if c then for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") and (p.Name == "HumanoidRootPart" or p.Name:find("Torso") or p.Name == "Head") then pcall(function() p.CanCollide = true end) end
                end end
            end
        end,
        isMobile = isMobile,
        start = function() return startFly() end,
        stop = function() stopFly() end,
        toggle = function() if fly.on then stopFly() else startFly() end return fly.on end,
    }
end)
if not _flyOk then warn("[NX] Fly gagal load: "..tostring(NXFly)); NXFly = nil end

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

-- COPY MAP TAB
step(function()
    if not Tabs.CopyTab then return end
    if not NXCopy then Tabs.CopyTab:Paragraph({ Title = "Copy Map", Desc = "Modul copy gagal dimuat. Cek console executor." }); return end
    local CT = Tabs.CopyTab
    CT:Section({ Title = "Copy Map" })
    CT:Paragraph({
        Title = "Cara Pakai",
        Desc = "Jalan / terbang keliling map sampai semua ter-render (sampai puncak), lalu tekan MULAI COPY. Hasil tersimpan di folder workspace/NX Community Copy Map.",
    })
    local stPara = CT:Paragraph({ Title = "Status", Desc = "Merekam map... objek bertambah saat kamu jalan." })
    NXCopy.onStatus(function(t) pcall(function() stPara:SetDesc(tostring(t)) end) end)

    CT:Dropdown({
        Title = "Format File",
        Desc = ".rbxl = map penuh (+terrain), .rbxm = model saja",
        Values = { ".rbxl (Map penuh)", ".rbxm (Model)" },
        Value = ".rbxl (Map penuh)",
        Callback = function(v)
            if type(v) == "table" then v = v[1] end
            NXCopy.setFormat(tostring(v):find("rbxm") and ".rbxm" or ".rbxl")
        end
    })

    CT:Toggle({
        Title = "Decompile Script Client",
        Desc = "Ikut simpan isi LocalScript / ModuleScript (lebih lama).",
        Default = false,
        Callback = function(v) NXCopy.setDecompile(v) end
    })

    CT:Button({
        Title = "MULAI COPY",
        Desc = "Simpan semua yang sudah ter-render ke file.",
        Icon = "save",
        Callback = function() task.spawn(NXCopy.start) end
    })

    CT:Button({
        Title = "Reset Rekaman",
        Desc = "Mulai rekam ulang dari posisi sekarang.",
        Icon = "refresh-ccw",
        Callback = function()
            NXCopy.reset()
            DimszyHUB16:Notify({ Title = "Copy Map", Content = "Rekaman di-reset.", Duration = 2 })
        end
    })
end)

-- IMPORTER TAB
step(function()
    if not Tabs.ImportTab then return end
    if not NXImport then Tabs.ImportTab:Paragraph({ Title = "Importer", Desc = "Modul importer gagal dimuat. Cek console executor." }); return end
    local IT = Tabs.ImportTab
    IT:Section({ Title = "Importer RBXM / RBXL" })
    IT:Paragraph({
        Title = "Cara Pakai",
        Desc = "Taruh file .rbxm / .rbxmx / .rbxl / .rbxlx di folder workspace executor. Tekan SCAN, pilih file, lalu IMPORT.",
    })
    local impStat = IT:Paragraph({ Title = "Status", Desc = "Tekan SCAN untuk mencari file." })
    local files = {}
    local selected = nil
    local dropRef = nil

    NXImport.setProgressCB(function(v, msg)
        if msg then pcall(function() impStat:SetDesc(("%d%% - %s"):format(math.floor((tonumber(v) or 0) * 100), tostring(msg))) end) end
    end)

    local function label(info) return tostring(info.name) .. "  [" .. tostring(info.ftype) .. "]" end

    dropRef = IT:Dropdown({
        Title = "Pilih File",
        Values = { "(Scan dulu)" },
        Value = "(Scan dulu)",
        SearchBarEnabled = true,
        Callback = function(v)
            for _, info in ipairs(files) do
                if label(info) == v then selected = info end
            end
        end
    })

    IT:Button({
        Title = "SCAN",
        Desc = "Cari file map di folder workspace.",
        Icon = "search",
        Callback = function()
            if type(listfiles) ~= "function" then
                pcall(function() impStat:SetDesc("Executor tidak support listfiles.") end)
                return
            end
            task.spawn(function()
                local ok, res = pcall(NXImport.scanAllSupported)
                if not ok then
                    pcall(function() impStat:SetDesc("Scan gagal: " .. tostring(res)) end)
                    return
                end
                files = res or {}
                local labels = {}
                for _, info in ipairs(files) do labels[#labels + 1] = label(info) end
                if #labels == 0 then labels = { "(Tidak ada file)" } end
                pcall(function() dropRef:Refresh(labels) end)
                selected = files[1]
                pcall(function() dropRef:Select(labels[1]) end)
                pcall(function() impStat:SetDesc("Ditemukan " .. #files .. " file.") end)
            end)
        end
    })

    IT:Button({
        Title = "IMPORT",
        Desc = "Import file yang dipilih ke game.",
        Icon = "download",
        Callback = function()
            local info = selected
            if not info then
                pcall(function() impStat:SetDesc("Pilih file dulu (tekan SCAN).") end)
                return
            end
            task.spawn(function()
                local ok, message, root = false, "", nil
                local okCall, errCall = pcall(function()
                    if info.ftype == "RBXM" then
                        ok, message, root = NXImport.importRBXM(info)
                    else
                        ok, message, root = NXImport.importRBXL(info)
                        if ok then ok, message = NXImport.activateImportRoot(root) end
                    end
                end)
                if not okCall then ok, message = false, errCall end
                pcall(function() impStat:SetDesc(ok and ("Selesai: " .. tostring(message)) or ("Gagal: " .. tostring(message))) end)
                DimszyHUB16:Notify({ Title = "Importer", Content = ok and "Import berhasil!" or "Import gagal.", Duration = 3 })
            end)
        end
    })
end)

-- FLY TAB
step(function()
    if not Tabs.FlyTab then return end
    if not NXFly then Tabs.FlyTab:Paragraph({ Title = "Fly", Desc = "Modul fly gagal dimuat. Cek console executor." }); return end
    local FT = Tabs.FlyTab
    FT:Section({ Title = "Fly & Noclip" })
    FT:Paragraph({
        Title = "Kontrol",
        Desc = "PC: WASD gerak, Space/E naik, Ctrl/Shift/Q turun, tombol F = on/off.\nHP: joystick bawaan untuk gerak, tombol NAIK/TURUN di kanan layar.\nArah terbang ikut kamera.",
    })
    local fStat = FT:Paragraph({ Title = "Status", Desc = "Fly OFF" })
    NXFly.onStatus(function(t) pcall(function() fStat:SetDesc(tostring(t)) end) end)

    local flyTgl
    local syncing = false
    flyTgl = FT:Toggle({
        Title = "Fly",
        Desc = "Terbang + noclip",
        Default = false,
        Callback = function(v)
            if syncing then return end
            if v then
                if not NXFly.start() then
                    syncing = true
                    pcall(function() flyTgl:Set(false, false) end)
                    syncing = false
                end
            else
                NXFly.stop()
            end
        end
    })
    NXFly.onSync(function(on)
        syncing = true
        pcall(function() flyTgl:Set(on, false) end)
        syncing = false
    end)

    FT:Slider({
        Title = "Fly Speed",
        Desc = "Kecepatan terbang (maks 500)",
        Step = 5,
        Value = { Min = 10, Max = 500, Default = 50 },
        Callback = function(v) NXFly.setSpeed(v) end
    })

    FT:Dropdown({
        Title = "Mode Fly",
        Desc = "Auto = Velocity, pindah CFrame kalau map anti-fly",
        Values = { "Auto", "Velocity", "CFrame" },
        Value = "Auto",
        Callback = function(v) if type(v) == "table" then v = v[1] end NXFly.setMode(v) end
    })

    FT:Toggle({
        Title = "Noclip saat Fly",
        Desc = "Tembus tembok waktu terbang",
        Default = true,
        Callback = function(v) NXFly.setNoclip(v) end
    })

    FT:Paragraph({
        Title = "Kalau tetap tidak bisa terbang",
        Desc = "Ganti Mode Fly = CFrame (tidak pakai BodyVelocity/BodyGyro, jadi lolos map anti-fly). Kalau malah ke-kick / teleport balik, map-nya punya anti-cheat server.",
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
    {"CopyTab",       {Icon = "save",              Title = "COPY MAP"}},
    {"ImportTab",     {Icon = "upload",            Title = "IMPORTER"}},
    {"FlyTab",        {Icon = "plane",             Title = "FLY"}},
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
        DimszyHUB16:Notify({ Title = "NX COMMUNITY", Content = "Semua menu sudah siap!", Duration = 2 })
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
    Desc = "1. Klik Get Key di atas\n2. Join Discord NX COMMUNITY\n3. Beli/ambil key di store\n4. Paste key di kolom Access Key\n5. Klik Verify Key"
})

---------------------------------------------------------------------
-- AUTO LOGIN
---------------------------------------------------------------------
-- Key cukup dimasukkan 1x: disimpan di NX COMMUNITY/auth/key.json,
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

CreditTab:Section({ Title = "NX COMMUNITY | Account", TextSize = 20 })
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
            DimszyHUB16:Notify({ Title = "⚠️ Key Hampir Habis", Content = "Sisa " .. fmtLeft(left) .. ". Perpanjang di Discord NX COMMUNITY!", Duration = 8 })
        end
        task.wait(30)
    end
end)


CreditTab:Paragraph({
    Title = "✨ NX COMMUNITY",
    Desc = [[
RESOURCES
• SYSTEMS & ASSETS BY NX COMMUNITY
• UI & LAYOUT BY NX COMMUNITY
]],
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})

CreditTab:Paragraph({
    Title = "🛠 DEVELOPMENT",
    Desc = [[
• NX COMMUNITY — OWNER & LEAD DEVELOPER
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
  KECUALI OLEH OWNER RESMI NX COMMUNITY

• JIKA ADA BUG / ERROR:
  - LANGSUNG PM NX COMMUNITY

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
    Desc = "©️ NX COMMUNITY. ALL RIGHTS RESERVED.",
    TextSize = 20,
    Font = Enum.Font.SourceSansBold
})
