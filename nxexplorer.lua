-- https://discord.gg/PEHZVFQSx
-- NX COMMUNITY | EXPLORER (tanpa key, versi tes)
-- Tampilan seperti Explorer di Roblox Studio.
-- Pilih objek -> Simpan (.rbxm) / Copy Path / Teleport / Hapus (lokal).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local FOLDER = "NX Community Explorer"
pcall(function()
    if makefolder and isfolder and not isfolder(FOLDER) then makefolder(FOLDER) end
end)

local envTable = (type(getgenv) == "function" and getgenv()) or _G
local decompileFn = (type(decompile) == "function" and decompile)
    or (envTable and type(envTable.decompile) == "function" and envTable.decompile)
    or nil
local decompileEnabled = (decompileFn ~= nil) -- script ikut di-decompile saat Simpan

local SCRIPT_HEADER = "-- https://discord.gg/PEHZVFQSx\n-- Disalin dengan NX Community Explorer\n\n"

local DIM = Color3.fromRGB(110, 110, 110)
local statusHook = nil
local function setStatus(t)
    if statusHook then pcall(statusHook, t) end
end

----------------------------------------------------------------------
-- Serializer (sama dengan NX Copy Map)
----------------------------------------------------------------------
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


local function isPlayerCharacter(inst)
    local cur = inst
    while cur and cur ~= Workspace do
        if Players:GetPlayerFromCharacter(cur) then return true end
        cur = cur.Parent
    end
    return false
end

----------------------------------------------------------------------
-- IKON CLASS (sprite bawaan Roblox: ClassImages.PNG, 16x16)
----------------------------------------------------------------------
local ICON_SHEET = "rbxasset://textures/ClassImages.PNG"
local ICON = {
    Accessory = 32, Accoutrement = 32, Animation = 60, AnimationController = 60, Animator = 60,
    Attachment = 81, Backpack = 20, BillboardGui = 64, BindableEvent = 67, BindableFunction = 66,
    BlockMesh = 8, BoolValue = 4, BrickColorValue = 4, Camera = 5, CFrameValue = 4,
    ClickDetector = 41, Color3Value = 4, Configuration = 58, CornerWedgePart = 1, CylinderMesh = 8,
    Decal = 7, Dialog = 62, DialogChoice = 63, Explosion = 36, FileMesh = 8, Fire = 61,
    Folder = 70, ForceField = 37, Frame = 48, Hat = 45, Humanoid = 9, ImageButton = 52,
    ImageLabel = 49, IntValue = 4, Keyframe = 60, Lighting = 13, LocalScript = 18,
    MeshPart = 73, Model = 2, ModuleScript = 71, Motor6D = 34, NetworkClient = 16,
    NumberValue = 4, ObjectValue = 4, Pants = 44, Part = 1, ParticleEmitter = 69, Player = 12,
    PlayerGui = 46, Players = 21, PlayerScripts = 82, PointLight = 13, RemoteEvent = 80,
    RemoteFunction = 79, ReplicatedFirst = 72, ReplicatedStorage = 72, ScreenGui = 47, Script = 6,
    Seat = 35, SelectionBox = 54, ServerScriptService = 71, ServerStorage = 74, Shirt = 43,
    ShirtGraphic = 40, Sky = 28, Sound = 11, SoundGroup = 85, SoundService = 31, Sparkles = 42,
    SpawnLocation = 25, SpecialMesh = 8, SpotLight = 13, StarterCharacterScripts = 82, StarterGear = 20,
    StarterGui = 46, StarterPack = 20, StarterPlayer = 79, StarterPlayerScripts = 82, StringValue = 4,
    SurfaceGui = 64, SurfaceLight = 13, Team = 24, Teams = 23, Terrain = 65, TestService = 68,
    TextBox = 51, TextButton = 51, TextLabel = 50, TextChatService = 33, Texture = 10, Tool = 17,
    TrussPart = 1, UnionOperation = 73, Vector3Value = 4, VehicleSeat = 35, WedgePart = 1,
    Weld = 34, WeldConstraint = 34, Workspace = 19, MaterialService = 70,
}
local function iconIndex(inst)
    local i = ICON[inst.ClassName]
    if i then return i end
    if inst:IsA("BasePart") then return 1 end
    if inst:IsA("LuaSourceContainer") then return 6 end
    if inst:IsA("GuiObject") then return 48 end
    if inst:IsA("ValueBase") then return 4 end
    if inst:IsA("Light") then return 13 end
    if inst:IsA("JointInstance") or inst:IsA("Constraint") then return 34 end
    return 70
end

----------------------------------------------------------------------
-- UI (gaya Explorer Studio, tema terang)
----------------------------------------------------------------------
-- Tema gelap seperti Studio dark
local C = {
    BG = Color3.fromRGB(46, 46, 46),
    HEAD = Color3.fromRGB(37, 37, 37),
    LINE = Color3.fromRGB(26, 26, 26),
    SEARCH = Color3.fromRGB(30, 30, 30),
    TEXT = Color3.fromRGB(215, 215, 215),
    DIM = Color3.fromRGB(150, 150, 150),
    SEL = Color3.fromRGB(11, 90, 175),
    HOVER = Color3.fromRGB(66, 66, 66),
    BTN = Color3.fromRGB(60, 60, 60),
    BAD = Color3.fromRGB(255, 100, 100),
    GOOD = Color3.fromRGB(110, 210, 120),
    CODE = Color3.fromRGB(30, 30, 30),
}

local parentGui = game:GetService("CoreGui")
if gethui then
    local ok, h = pcall(gethui)
    if ok and typeof(h) == "Instance" then parentGui = h end
end
pcall(function()
    local old = parentGui:FindFirstChild("NXExplorer")
    if old then old:Destroy() end
end)

local function new(class, props)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        if k ~= "Parent" then o[k] = v end
    end
    o.Parent = props.Parent
    return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 6), Parent = p }) end

local W, H = 280, 470
local gui = new("ScreenGui", { Name = "NXExplorer", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parentGui })
local main = new("Frame", {
    Size = UDim2.fromOffset(W, H), Position = UDim2.new(1, -W - 16, 0.5, -H / 2),
    BackgroundColor3 = C.BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = gui,
})
corner(main, 6)
new("UIStroke", { Color = C.LINE, Thickness = 1, Parent = main })
pcall(function()
    local vp = Workspace.CurrentCamera.ViewportSize
    if vp.Y < H + 20 then
        new("UIScale", { Scale = math.max((vp.Y - 20) / H, 0.55), Parent = main })
    end
end)

-- Judul "Eksplorer"
local head = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.HEAD, BorderSizePixel = 0, Parent = main })
new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = C.LINE, BorderSizePixel = 0, Parent = head })
new("TextLabel", {
    Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
    Text = "Eksplorer", Font = Enum.Font.SourceSansSemibold, TextSize = 15, TextColor3 = C.TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = head,
})
local function headBtn(text, x)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(24, 20), Position = UDim2.new(1, x, 0, 3), BackgroundColor3 = C.HEAD,
        BorderSizePixel = 0, Text = text, Font = Enum.Font.SourceSansBold, TextSize = 16,
        TextColor3 = C.TEXT, AutoButtonColor = true, Parent = head,
    })
    corner(b, 4)
    return b
end
local closeBtn = headBtn("×", -28)
local minBtn = headBtn("–", -54)

do -- drag lewat judul
    local dragging, startPos, startInput
    head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput = true, main.Position, i.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

local body = new("Frame", { Size = UDim2.new(1, 0, 1, -26), Position = UDim2.fromOffset(0, 26), BackgroundTransparency = 1, Parent = main })

-- Kolom "Pencarian"
local search = new("TextBox", {
    Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = C.SEARCH,
    BorderSizePixel = 0, Text = "", PlaceholderText = "Pencarian", PlaceholderColor3 = C.DIM,
    ClearTextOnFocus = false, Font = Enum.Font.SourceSans, TextSize = 15, TextColor3 = C.TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = body,
})
corner(search, 12)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = search })

-- Pohon
local TREE_H = 250
local tree = new("ScrollingFrame", {
    Size = UDim2.new(1, -4, 0, TREE_H), Position = UDim2.fromOffset(2, 34), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = C.LINE,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = body,
})
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = tree })

-- Properti
local propTop = 34 + TREE_H + 4
new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, propTop), BackgroundColor3 = C.LINE, BorderSizePixel = 0, Parent = body })
new("TextLabel", {
    Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(8, propTop + 2), BackgroundTransparency = 1,
    Text = "Properti", Font = Enum.Font.SourceSansSemibold, TextSize = 14, TextColor3 = C.TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = body,
})
local propLbl = new("TextLabel", {
    Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, propTop + 22), BackgroundTransparency = 1,
    Text = "Pilih objek di atas.", Font = Enum.Font.SourceSans, TextSize = 13, TextColor3 = C.DIM,
    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Parent = body,
})

-- Tombol aksi
local actRow = new("Frame", { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.new(0, 6, 1, -32), BackgroundTransparency = 1, Parent = body })
local function actBtn(i, text)
    local b = new("TextButton", {
        Size = UDim2.new(0.25, -4, 1, 0), Position = UDim2.new((i - 1) * 0.25, 2, 0, 0), BackgroundColor3 = C.BTN,
        BorderSizePixel = 0, Text = text, Font = Enum.Font.SourceSansSemibold, TextSize = 13,
        TextColor3 = C.TEXT, AutoButtonColor = true, Parent = actRow,
    })
    corner(b, 4)
    return b
end
local skelBtn = new("TextButton", {
    Size = UDim2.new(1, -12, 0, 24), Position = UDim2.new(0, 6, 1, -60), BackgroundColor3 = C.SEL,
    BorderSizePixel = 0, Text = "Simpan Semua Map (.rbxl)", Font = Enum.Font.SourceSansSemibold,
    TextSize = 13, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, Parent = body,
})
corner(skelBtn, 4)
local saveBtn = actBtn(1, "Simpan")
local pathBtn = actBtn(2, "Path")
local tpBtn = actBtn(3, "Teleport")
local delBtn = actBtn(4, "Hapus")

local function setProp(t, col)
    propLbl.Text = t
    propLbl.TextColor3 = col or C.DIM
end
statusHook = function(t) setProp(t) end

----------------------------------------------------------------------
-- Data pohon
----------------------------------------------------------------------
local SERVICE_ORDER = {
    "Workspace", "Players", "Lighting", "MaterialService", "NetworkClient", "ReplicatedFirst",
    "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack",
    "StarterPlayer", "Teams", "SoundService", "TextChatService",
}
local function getRoots()
    local roots = {}
    for _, nm in ipairs(SERVICE_ORDER) do
        local svc = game:FindFirstChildOfClass(nm)
        if not svc then
            local ok, s = pcall(function() return game:GetService(nm) end)
            if ok then svc = s end
        end
        if typeof(svc) == "Instance" then roots[#roots + 1] = svc end
    end
    return roots
end

local MAX_ROWS = 400
local ROW_H = 20
local expanded = setmetatable({}, { __mode = "k" })
local selected = nil
local rows = {}
local searchText = ""
local confirmDel = false
local busy = false

local function kidsOf(inst)
    local ok, list = pcall(function() return inst:GetChildren() end)
    return ok and list or {}
end

local function describe(inst)
    if not inst or (not inst.Parent and inst ~= game) then return "Objek sudah tidak ada." end
    local okF, full = pcall(function() return inst:GetFullName() end)
    local t = {
        "Name: " .. cleanAsciiText(inst.Name),
        "ClassName: " .. inst.ClassName,
        "Parent: " .. (inst.Parent and cleanAsciiText(inst.Parent.Name) or "-") .. "   Anak: " .. #kidsOf(inst),
    }
    if inst:IsA("BasePart") then
        local p, s = inst.Position, inst.Size
        t[#t + 1] = ("Position: %.1f, %.1f, %.1f"):format(p.X, p.Y, p.Z)
        t[#t + 1] = ("Size: %.1f, %.1f, %.1f"):format(s.X, s.Y, s.Z)
    elseif okF then
        t[#t + 1] = cleanAsciiText(full)
    end
    return table.concat(t, "\n")
end

----------------------------------------------------------------------
-- Penampil script (tekan script di daftar -> isinya muncul)
----------------------------------------------------------------------
local VW, VH = 460, 360
local viewer = new("Frame", {
    Size = UDim2.fromOffset(VW, VH), Position = UDim2.new(0.5, -VW / 2, 0.5, -VH / 2),
    BackgroundColor3 = C.BG, BorderSizePixel = 0, Visible = false, ZIndex = 10, Parent = gui,
})
corner(viewer, 6)
new("UIStroke", { Color = C.LINE, Thickness = 1, Parent = viewer })
pcall(function()
    local vp = Workspace.CurrentCamera.ViewportSize
    local sc = math.min((vp.X - 20) / VW, (vp.Y - 20) / VH, 1)
    if sc < 1 then new("UIScale", { Scale = math.max(sc, 0.5), Parent = viewer }) end
end)
local vHead = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.HEAD, BorderSizePixel = 0, ZIndex = 10, Parent = viewer })
local vTitle = new("TextLabel", {
    Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
    Text = "Script", Font = Enum.Font.SourceSansSemibold, TextSize = 15, TextColor3 = C.TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 10, Parent = vHead,
})
local vCopy = new("TextButton", {
    Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -94, 0, 3), BackgroundColor3 = C.BTN,
    BorderSizePixel = 0, Text = "Copy", Font = Enum.Font.SourceSansSemibold, TextSize = 13,
    TextColor3 = C.TEXT, ZIndex = 10, Parent = vHead,
})
corner(vCopy, 4)
local vClose = new("TextButton", {
    Size = UDim2.fromOffset(24, 20), Position = UDim2.new(1, -28, 0, 3), BackgroundColor3 = C.HEAD,
    BorderSizePixel = 0, Text = "×", Font = Enum.Font.SourceSansBold, TextSize = 16,
    TextColor3 = C.TEXT, ZIndex = 10, Parent = vHead,
})
corner(vClose, 4)
local vScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, -8, 1, -32), Position = UDim2.fromOffset(4, 28), BackgroundColor3 = C.CODE,
    BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = C.BTN,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY, ZIndex = 10, Parent = viewer,
})
local vText = new("TextBox", {
    Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
    Text = "", Font = Enum.Font.Code, TextSize = 13, TextColor3 = C.TEXT, MultiLine = true,
    ClearTextOnFocus = false, TextEditable = false, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 10, Parent = vScroll,
})
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = vText })
do -- drag penampil
    local dragging, startPos, startInput
    vHead.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput = true, viewer.Position, i.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            viewer.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

local MAX_VIEW = 120000
local srcCache = setmetatable({}, { __mode = "k" })
local viewingFull = ""
local viewToken = 0

local function readSource(scr)
    if srcCache[scr] then return srcCache[scr] end
    local okS, direct = pcall(function() return scr.Source end)
    if okS and type(direct) == "string" and #direct > 0 then
        srcCache[scr] = direct
        return direct
    end
    if decompileFn then
        local okD, res = pcall(decompileFn, scr)
        if okD and type(res) == "string" and #res > 0 then
            res = res:gsub("%-%-%s*https?://lua%.expert[^\r\n]*\r?\n?", "")
            srcCache[scr] = res
            return res
        end
        if scr.ClassName == "Script" then
            return "-- Server Script: source tidak bisa diambil dari client.\n-- Roblox tidak mengirim kode server ke pemain.\n-- (decompile: " .. tostring(res) .. ")"
        end
        return "-- Decompile gagal: " .. tostring(res)
    end
    return "-- Executor kamu tidak punya fungsi decompile, jadi isi script tidak bisa ditampilkan."
end

local function showText(t)
    viewingFull = t
    if #t > MAX_VIEW then
        t = t:sub(1, MAX_VIEW) .. "\n\n-- [Tampilan dipotong karena terlalu panjang. Tekan Copy untuk ambil semua.]"
    end
    vText.Text = cleanAsciiText(t:gsub("\t", "    "))
    vScroll.CanvasPosition = Vector2.new(0, 0)
end

local function openScript(scr)
    viewToken += 1
    local my = viewToken
    vTitle.Text = cleanAsciiText(scr.Name) .. "  (" .. scr.ClassName .. ")"
    viewer.Visible = true
    showText("-- Mengambil isi script...")
    task.spawn(function()
        local src = readSource(scr)
        if my == viewToken then showText(src) end
    end)
end

vClose.MouseButton1Click:Connect(function()
    viewToken += 1
    viewer.Visible = false
end)
vCopy.MouseButton1Click:Connect(function()
    if setclipboard and pcall(setclipboard, viewingFull) then
        vCopy.Text = "Ter-copy"
        task.delay(1.5, function() vCopy.Text = "Copy" end)
    end
end)

local rebuild

local function getRow(i)
    local r = rows[i]
    if r then return r end
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, ROW_H), BackgroundColor3 = C.SEL, BackgroundTransparency = 1,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = i, Parent = tree,
    })
    local arrow = new("TextButton", {
        Size = UDim2.fromOffset(16, ROW_H), BackgroundTransparency = 1, Text = "▶",
        Font = Enum.Font.SourceSans, TextSize = 9, TextColor3 = C.TEXT, Parent = btn,
    })
    local icon = new("ImageLabel", {
        Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Image = ICON_SHEET,
        ImageRectSize = Vector2.new(16, 16), Parent = btn,
    })
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Text = "",
        Font = Enum.Font.SourceSans, TextSize = 15, TextColor3 = C.TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
    })
    r = { btn = btn, arrow = arrow, icon = icon, lbl = lbl }
    btn.MouseEnter:Connect(function()
        if r.inst and r.inst ~= selected then btn.BackgroundColor3 = C.HOVER btn.BackgroundTransparency = 0 end
    end)
    btn.MouseLeave:Connect(function()
        if r.inst ~= selected then btn.BackgroundTransparency = 1 end
    end)
    btn.MouseButton1Click:Connect(function()
        if not r.inst then return end
        selected = r.inst
        confirmDel = false
        delBtn.Text = "Hapus"
        setProp(describe(selected), C.TEXT)
        rebuild()
        if r.inst:IsA("LuaSourceContainer") then openScript(r.inst) end
    end)
    arrow.MouseButton1Click:Connect(function()
        if not r.inst then return end
        expanded[r.inst] = not expanded[r.inst] or nil
        rebuild()
    end)
    rows[i] = r
    return r
end

local function fillRow(i, inst, depth, hasKids)
    local r = getRow(i)
    r.inst = inst
    r.btn.Visible = true
    local x = 4 + depth * 14
    r.arrow.Position = UDim2.fromOffset(x, 0)
    r.arrow.Visible = hasKids
    r.arrow.Rotation = expanded[inst] and 90 or 0
    r.icon.Position = UDim2.fromOffset(x + 16, (ROW_H - 16) / 2)
    r.icon.ImageRectOffset = Vector2.new(iconIndex(inst) * 16, 0)
    r.lbl.Position = UDim2.fromOffset(x + 38, 0)
    r.lbl.Size = UDim2.new(1, -(x + 42), 1, 0)
    r.lbl.Text = cleanAsciiText(inst.Name)
    local on = inst == selected
    r.btn.BackgroundColor3 = C.SEL
    r.btn.BackgroundTransparency = on and 0 or 1
end

rebuild = function()
    local n = 0
    if searchText ~= "" then
        local q = searchText:lower()
        for _, root in ipairs(getRoots()) do
            local ok, list = pcall(function() return root:GetDescendants() end)
            if ok then
                for _, d in ipairs(list) do
                    if n >= MAX_ROWS then break end
                    if d.Name:lower():find(q, 1, true) then
                        n += 1
                        fillRow(n, d, 0, false)
                    end
                end
            end
            if n >= MAX_ROWS then break end
        end
    else
        local function walk(inst, depth)
            if n >= MAX_ROWS then return end
            local kids = kidsOf(inst)
            n += 1
            fillRow(n, inst, depth, #kids > 0)
            if expanded[inst] then
                table.sort(kids, function(a, b) return a.Name:lower() < b.Name:lower() end)
                for _, c in ipairs(kids) do
                    if n >= MAX_ROWS then return end
                    walk(c, depth + 1)
                end
            end
        end
        for _, root in ipairs(getRoots()) do walk(root, 0) end
    end
    for i = n + 1, #rows do
        rows[i].btn.Visible = false
        rows[i].inst = nil
    end
end

search:GetPropertyChangedSignal("Text"):Connect(function()
    searchText = search.Text
    rebuild()
end)

----------------------------------------------------------------------
-- Aksi
----------------------------------------------------------------------
local overrideSrc = setmetatable({}, { __mode = "k" })
local KERANGKA_NAME = "NX_KerangkaServer"
local kerangkaSrc = nil

local function kerangkaItemXml(ctx, src)
    ctx.count += 1
    return ('<Item class="Script" referent="RBX%d"><Properties>%s%s%s</Properties></Item>'):format(
        ctx.count, WRITE.string("Name", KERANGKA_NAME), WRITE.bool("Disabled", false),
        WRITE.ProtectedString("Source", src))
end

local function emitInst(inst, buf, ctx)
    if overrideSrc[inst] then
        buf[#buf + 1] = kerangkaItemXml(ctx, overrideSrc[inst])
        return
    end
    local cls, kind = classFor(inst)
    if not cls then
        if inst:IsA("Terrain") or inst:IsA("Camera") then return end
        cls, kind = "Folder", "folder"
    end
    ctx.count += 1
    if ctx.count % 200 == 0 then
        setProp(("Menyimpan... %d objek"):format(ctx.count))
        RunService.Heartbeat:Wait()
    end
    local props = { WRITE.string("Name", inst.Name) }
    if kind == "part" then
        serializeProps(inst, BASE, props)
        serializeProps(inst, PARTCLASS[cls] or {}, props)
        if cls == "MeshPart" then serializeMeshInitial(inst, props) end
    elseif kind == "union" then
        serializeProps(inst, BASE, props)
        serializeProps(inst, UNION, props)
    elseif kind == "spec" then
        serializeProps(inst, SPEC[cls] or {}, props)
        serializeScriptSource(inst, props)
    end
    buf[#buf + 1] = ('<Item class="%s" referent="RBX%d"><Properties>%s</Properties>'):format(cls, ctx.count, table.concat(props))
    local hasK = false
    for _, c in ipairs(kidsOf(inst)) do
        if overrideSrc[c] then hasK = true end
        if not isPlayerCharacter(c) then emitInst(c, buf, ctx) end
    end
    if inst.ClassName == "ServerScriptService" and not hasK and kerangkaSrc then
        buf[#buf + 1] = kerangkaItemXml(ctx, kerangkaSrc)
    end
    buf[#buf + 1] = "</Item>"
end

saveBtn.MouseButton1Click:Connect(function()
    if busy then return end
    local inst = selected
    if not inst or not inst.Parent then setProp("Pilih objek dulu.", C.BAD) return end
    if not writefile then setProp("Executor tidak punya writefile.", C.BAD) return end
    busy = true
    saveBtn.Text = "..."
    task.spawn(function()
        local ctx = { count = 0 }
        local buf = {
            '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
            '<Meta name="ExplicitAutoJoints">true</Meta>',
        }
        local name = cleanAsciiText(inst.Name):gsub("[^%w_%- ]", ""):gsub("%s+", "_"):sub(1, 40)
        if name == "" then name = inst.ClassName end
        local path = FOLDER .. "/" .. name .. "_" .. os.date("%H%M%S") .. ".rbxm"
        local ok, err = pcall(function()
            emitInst(inst, buf, ctx)
            buf[#buf + 1] = "</roblox>"
            writefile(path, table.concat(buf))
        end)
        busy = false
        saveBtn.Text = "Simpan"
        if ok then
            setProp(("Tersimpan %d objek:\nworkspace/%s"):format(ctx.count, path), C.GOOD)
        else
            setProp("Gagal: " .. cleanAsciiText(tostring(err)), C.BAD)
        end
    end)
end)

pathBtn.MouseButton1Click:Connect(function()
    local inst = selected
    if not inst then setProp("Pilih objek dulu.", C.BAD) return end
    local ok, full = pcall(function() return inst:GetFullName() end)
    if not ok then setProp("Objek sudah tidak ada.", C.BAD) return end
    local code = "game." .. full
    if setclipboard and pcall(setclipboard, code) then
        setProp("Path ter-copy:\n" .. cleanAsciiText(code), C.GOOD)
    else
        setProp(cleanAsciiText(code), C.TEXT)
    end
end)

tpBtn.MouseButton1Click:Connect(function()
    local inst = selected
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not inst or not hrp then setProp("Pilih objek dan pastikan karakter ada.", C.BAD) return end
    local cf
    if inst:IsA("BasePart") then
        cf = inst.CFrame
    elseif inst:IsA("Model") then
        local ok, piv = pcall(function() return inst:GetPivot() end)
        if ok then cf = piv end
    end
    if not cf then setProp("Objek ini tidak punya posisi.", C.BAD) return end
    hrp.CFrame = cf + Vector3.new(0, 5, 0)
    setProp("Teleport ke " .. cleanAsciiText(inst.Name), C.GOOD)
end)

delBtn.MouseButton1Click:Connect(function()
    local inst = selected
    if not inst or not inst.Parent then setProp("Pilih objek dulu.", C.BAD) return end
    if not confirmDel then
        confirmDel = true
        delBtn.Text = "Yakin?"
        setProp("Tekan Yakin? sekali lagi untuk menghapus (cuma di layar kamu).", C.BAD)
        return
    end
    confirmDel = false
    delBtn.Text = "Hapus"
    local ok = pcall(function() inst:Destroy() end)
    selected = nil
    setProp(ok and "Objek dihapus (lokal)." or "Objek tidak bisa dihapus.", ok and C.GOOD or C.BAD)
    rebuild()
end)

----------------------------------------------------------------------
-- Kerangka ServerScriptService: dibuat dari RemoteEvent/RemoteFunction
-- yang ada di game (isi server asli tidak bisa diambil dari client).
----------------------------------------------------------------------
local REMOTE_CLASSES = { RemoteEvent = true, UnreliableRemoteEvent = true, RemoteFunction = true }

local function remoteExpr(inst)
    local chain = {}
    local cur = inst
    while cur and cur.Parent and cur.Parent ~= game do
        table.insert(chain, 1, cur.Name)
        cur = cur.Parent
    end
    if not cur or cur.Parent ~= game then return nil end
    local expr = ('game:GetService(%q)'):format(cur.ClassName)
    for _, nm in ipairs(chain) do
        expr = expr .. (':WaitForChild(%q)'):format(nm)
    end
    return expr, cur.ClassName .. "." .. table.concat(chain, ".")
end

local function buildSkeleton()
    local found, seen = {}, {}
    for _, root in ipairs(getRoots()) do
        local ok, list = pcall(function() return root:GetDescendants() end)
        if ok and root.ClassName ~= "Players" then
            for _, d in ipairs(list) do
                if REMOTE_CLASSES[d.ClassName] and not seen[d] and not isPlayerCharacter(d) then
                    seen[d] = true
                    local expr, label = remoteExpr(d)
                    if expr then found[#found + 1] = { inst = d, expr = expr, label = label } end
                end
            end
        end
    end
    table.sort(found, function(a, b) return a.label < b.label end)

    local placeName = "Game"
    pcall(function()
        placeName = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
    end)
    local L = {
        "-- https://discord.gg/PEHZVFQSx",
        "-- NX Community | KERANGKA SERVER",
        "-- Game: " .. cleanAsciiText(placeName):gsub("[\r\n]", " ") .. " (PlaceId " .. tostring(game.PlaceId) .. ")",
        "-- Dibuat otomatis dari " .. #found .. " RemoteEvent/RemoteFunction yang ditemukan.",
        "-- INI BUKAN KODE ASLI GAME. Kode server asli tidak bisa diambil dari client.",
        "-- Taruh Script ini di ServerScriptService, lalu isi bagian TODO sesuai kebutuhanmu.",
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
            L[#L + 1] = ("\t\t-- TODO: logika server untuk %s, lalu return hasilnya"):format(nm)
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
    if #found == 0 then
        L[#L + 1] = "-- Tidak ada RemoteEvent/RemoteFunction yang terlihat di game ini."
    end
    return table.concat(L, "\n"), #found
end


-- Kerangka otomatis masuk ke ServerScriptService
local function ensureKerangka()
    local ok, src = pcall(buildSkeleton)
    if not ok then return end
    kerangkaSrc = src
    local sss = game:FindFirstChildOfClass("ServerScriptService")
    if not sss then
        local okS, svc = pcall(function() return game:GetService("ServerScriptService") end)
        if okS then sss = svc end
    end
    if not sss then return end
    local scr = sss:FindFirstChild(KERANGKA_NAME)
    if not scr then
        pcall(function()
            scr = Instance.new("Script")
            scr.Name = KERANGKA_NAME
            scr.Disabled = true -- cuma tampilan, tidak dijalankan di client
            scr.Parent = sss
        end)
    end
    if scr and scr.Parent == sss then
        overrideSrc[scr] = src
        srcCache[scr] = src
    end
end

-- Simpan semua service ke satu file .rbxl (SSS berisi kerangka, SS ikut)
local SAVE_SERVICES = {
    "Workspace", "Lighting", "MaterialService", "ReplicatedFirst", "ReplicatedStorage",
    "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack", "StarterPlayer",
    "Teams", "SoundService",
}
skelBtn.MouseButton1Click:Connect(function()
    if busy then return end
    if not writefile then setProp("Executor tidak punya writefile.", C.BAD) return end
    busy = true
    skelBtn.Text = "Menyimpan semua..."
    task.spawn(function()
        ensureKerangka()
        local ctx = { count = 0 }
        local buf = {
            '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
            '<Meta name="ExplicitAutoJoints">true</Meta>',
        }
        local placeName = "Map"
        pcall(function()
            placeName = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
        end)
        placeName = cleanAsciiText(placeName):gsub("[^%w_%- ]", ""):gsub("%s+", "_"):sub(1, 30)
        if placeName == "" then placeName = "Map" end
        local path = FOLDER .. "/" .. placeName .. "_" .. os.date("%H%M%S") .. ".rbxl"
        local ok, err = pcall(function()
            for _, nm in ipairs(SAVE_SERVICES) do
                local svc = game:FindFirstChildOfClass(nm)
                if not svc then
                    local okS, s2 = pcall(function() return game:GetService(nm) end)
                    if okS then svc = s2 end
                end
                ctx.count += 1
                buf[#buf + 1] = ('<Item class="%s" referent="RBX%d"><Properties>%s</Properties>'):format(
                    nm, ctx.count, WRITE.string("Name", nm))
                local hasK = false
                if typeof(svc) == "Instance" then
                    for _, c in ipairs(kidsOf(svc)) do
                        if overrideSrc[c] then hasK = true end
                        if not isPlayerCharacter(c) then emitInst(c, buf, ctx) end
                    end
                end
                if nm == "ServerScriptService" and not hasK and kerangkaSrc then
                    buf[#buf + 1] = kerangkaItemXml(ctx, kerangkaSrc)
                end
                buf[#buf + 1] = "</Item>"
            end
            buf[#buf + 1] = "</roblox>"
            writefile(path, table.concat(buf))
        end)
        busy = false
        skelBtn.Text = "Simpan Semua Map (.rbxl)"
        if ok then
            setProp(("Tersimpan %d objek (SSS berisi %s):\nworkspace/%s"):format(ctx.count, KERANGKA_NAME, path), C.GOOD)
        else
            setProp("Gagal: " .. cleanAsciiText(tostring(err)), C.BAD)
        end
    end)
end)

task.defer(function()
    pcall(ensureKerangka)
    pcall(rebuild)
end)

-- Minimize / tutup
local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(W, 26) or UDim2.fromOffset(W, H)
end)

local alive = true
closeBtn.MouseButton1Click:Connect(function()
    alive = false
    gui:Destroy()
end)

-- Refresh otomatis tiap 2 detik (kalau tidak sedang mencari)
task.spawn(function()
    while alive do
        task.wait(2)
        if alive and not minimized and searchText == "" then pcall(rebuild) end
    end
end)

rebuild()
