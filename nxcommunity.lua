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
local gethiddenFn = (type(gethiddenproperty) == "function" and gethiddenproperty)
    or (envTable and type(envTable.gethiddenproperty) == "function" and envTable.gethiddenproperty)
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

-- (dipakai serializer untuk skip GUI sendiri; WindUI ada di CoreGui jadi tidak ikut tersimpan)
local ScreenGui, NotifGui = nil, nil

-- Buang byte UTF-8 rusak (bikin Studio error "ill-formed XML")
local function fixUtf8(str)
    if not utf8 or type(utf8.len) ~= "function" then return str end
    if utf8.len(str) then return str end
    local out = {}
    local i = 1
    while i <= #str do
        local ok, bad = utf8.len(str, i)
        if ok then
            out[#out + 1] = str:sub(i)
            break
        end
        out[#out + 1] = str:sub(i, bad - 1)
        out[#out + 1] = "?"
        i = bad + 1
    end
    return table.concat(out)
end

-- Karakter kontrol tidak boleh ada di XML (kecuali tab / enter)
local function stripCtrl(c)
    if c == "\t" or c == "\n" or c == "\r" then return c end
    return ""
end

local function xmlEscape(str)
    str = fixUtf8(tostring(str or ""))
    str = str:gsub("%c", stripCtrl)
    str = str:gsub("&", "&amp;")
    str = str:gsub("<", "&lt;")
    str = str:gsub(">", "&gt;")
    str = str:gsub('"', "&quot;")
    str = str:gsub("'", "&apos;")
    return str
end

local function cdataEscape(str)
    str = fixUtf8(tostring(str or ""))
    str = str:gsub("%c", stripCtrl)
    str = str:gsub("%]%]>", "]]]]><![CDATA[>")
    return str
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
    if inst.Name == "NX_BasecampClone" then
        return true
    end
    if inst == ScreenGui or inst == NotifGui then
        return true
    end
    return false
end

local function getHidden(inst, prop)
    if not gethiddenFn then return nil end
    local ok, v = pcall(gethiddenFn, inst, prop)
    if ok then return v end
    return nil
end

local B64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function b64encodeStr(str)
    local out = {}
    for i = 1, #str, 3 do
        local a, b, c = string.byte(str, i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1 = math.floor(n / 262144) % 64
        local c2 = math.floor(n / 4096) % 64
        local c3 = math.floor(n / 64) % 64
        local c4 = n % 64
        out[#out + 1] = B64_CHARS:sub(c1 + 1, c1 + 1)
            .. B64_CHARS:sub(c2 + 1, c2 + 1)
            .. (b and B64_CHARS:sub(c3 + 1, c3 + 1) or "=")
            .. (c and B64_CHARS:sub(c4 + 1, c4 + 1) or "=")
    end
    return table.concat(out)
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

    -- Geometri mesh & union (tanpa ini mesh salah ukuran / union kosong di Studio)
    if inst:IsA("MeshPart") then
        local isz = safeGet(inst, "MeshSize") or getHidden(inst, "InitialSize")
        if typeof(isz) == "Vector3" then
            writeProp(buf, "InitialSize", "Vector3", isz, refMap)
        end
    elseif inst:IsA("PartOperation") then
        emitList(buf, inst, {
            { "UsePartColor", "bool" },
            { "RenderFidelity", "token" },
            { "CollisionFidelity", "token" },
            { "SmoothingAngle", "float" },
        }, refMap)
        local aid = getHidden(inst, "AssetId")
        if typeof(aid) == "Content" then aid = safeGet(aid, "Uri") end
        if aid ~= nil and tostring(aid) ~= "" then
            writeProp(buf, "AssetId", "Content", tostring(aid), refMap)
        end
        local isz = getHidden(inst, "InitialSize")
        if typeof(isz) == "Vector3" then
            writeProp(buf, "InitialSize", "Vector3", isz, refMap)
        end
        for _, bp in ipairs({ "ChildData", "MeshData" }) do
            local d = getHidden(inst, bp)
            if type(d) == "string" and #d > 0 then
                table.insert(buf, '<BinaryString name="' .. bp .. '">' .. b64encodeStr(d) .. '</BinaryString>')
            end
        end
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

    -- Banyak obby taruh obstacle lokal (dibuat LocalScript) di dalam Camera.
    -- Camera tidak disimpan, tapi isinya dipindah ke Workspace di file.
    local function addCameraObjects()
        local cam = workspace.CurrentCamera
        local wsTarget = targets[#targets]
        if not cam or not wsTarget or wsTarget.service ~= workspace then return end
        local okCh, children = pcall(function() return cam:GetChildren() end)
        if not okCh or not children then return end
        for _, child in ipairs(children) do
            if (child:IsA("BasePart") or child:IsA("Model") or child:IsA("Folder"))
                and not shouldSkipInstance(child, true) then
                table.insert(wsTarget.children, child)
                registerTree(child, false)
            end
        end
    end

    if config.saveAll then
        addTarget(workspace, "Workspace", true)
        addCameraObjects()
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
        if config.ws then
            addTarget(workspace, "Workspace", true)
            addCameraObjects()
        end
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
        .. '<!-- NX Community | Map: ' .. (xmlEscape(MAP_NAME):gsub("%-", "_")) .. ' | PlaceId: ' .. tostring(PLACE_ID) .. ' -->\n'
        .. '<External>null</External>\n<External>nil</External>\n'
    local buf = {}
    local streaming = hasAppendFile
    -- Semua potongan juga disimpan di memori, supaya kalau appendfile executor
    -- bermasalah, file bisa ditulis ulang utuh sekali jalan.
    local allParts = {}
    local expectedLen = 0

    if streaming then
        local okInit = pcall(writefile, config.fullPath, header)
        if not okInit then streaming = false end
    end
    allParts[1] = header
    expectedLen = #header

    local function flush(force)
        if force or #buf >= 1400 then
            if #buf > 0 then
                local chunk = table.concat(buf)
                table.clear(buf)
                allParts[#allParts + 1] = chunk
                expectedLen += #chunk
                if streaming then
                    if not pcall(appendfile, config.fullPath, chunk) then
                        streaming = false
                    end
                end
            end
        end
    end

    local processed = 0
    local function writeInstance(inst)
        local rid = refMap[inst]
        if not rid then return end

        -- Properti ditulis ke buffer sementara: kalau 1 objek error, XML tetap utuh
        local okCls, cls = pcall(function() return inst.ClassName end)
        if not okCls then return end
        local tmp = {}
        local okP, errP = pcall(serializeProperties, tmp, inst, refMap, config.decompile)
        if not okP then
            tmp = {}
            writeProp(tmp, "Name", "string", safeGet(inst, "Name") or cls, refMap)
            warn("[NX Community] Properti dilewati:", cls, errP)
        end
        table.insert(buf, '<Item class="' .. xmlEscape(cls) .. '" referent="' .. rid .. '">\n<Properties>\n')
        for _, piece in ipairs(tmp) do
            table.insert(buf, piece)
        end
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
    flush(true)

    local function fileOK()
        if type(readfile) ~= "function" then return true end
        local okR, data = pcall(readfile, config.fullPath)
        if not okR or type(data) ~= "string" then return false end
        return #data == expectedLen
            and data:sub(1, 7) == "<roblox"
            and data:sub(-12):find("</roblox>", 1, true) ~= nil
    end

    task.wait(0.3)
    if not streaming or not fileOK() then
        -- Tulis ulang sekali jalan
        if onProgress then onProgress("Menulis ulang file (mode aman)...", 99) end
        local okWrite, writeErr = pcall(writefile, config.fullPath, table.concat(allParts))
        if not okWrite then
            return false, "Gagal writefile: " .. tostring(writeErr)
        end
        task.wait(0.3)
        if not fileOK() then
            return false, "File tidak lengkap setelah ditulis ulang (executor bermasalah)"
        end
    end

    return true, totalCount
end


------------------------------------------------------------------
-- CACHE STREAMING
-- Di map StreamingEnabled, bagian yang jauh dihapus dari client (stream out).
-- Cache ini menyimpan salinan bagian yang dihapus, lalu waktu Copy Map
-- dimasukkan lagi sebentar supaya ikut tersimpan.
------------------------------------------------------------------
local NXCache = { enabled = false, count = 0, suspended = false }
do
    local entries = {}
    local removingRoots = setmetatable({}, { __mode = "k" })
    local conn

    local function posOf(inst)
        if inst:IsA("BasePart") then return inst.Position end
        local ok, p = pcall(function() return inst:GetPivot().Position end)
        return ok and p or nil
    end

    local function keyOf(inst, parentPath)
        local p = posOf(inst)
        local ps = p and string.format("%d,%d,%d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5)) or "-"
        return parentPath .. "|" .. inst.ClassName .. "|" .. inst.Name .. "|" .. ps
    end

    local function fullName(inst)
        local ok, n = pcall(function() return inst:GetFullName() end)
        return ok and n or "?"
    end

    -- Cari parent dari path; kalau foldernya sudah dihapus game, buat Folder pengganti.
    local function resolvePath(path, created)
        local cur = game
        local first = true
        for seg in tostring(path):gmatch("[^%.]+") do
            local nxt = cur:FindFirstChild(seg)
            if not nxt then
                if first or cur == game then return nil end
                local f = Instance.new("Folder")
                f.Name = seg
                f.Parent = cur
                if created then created[#created + 1] = f end
                nxt = f
            end
            cur = nxt
            first = false
        end
        return cur
    end

    local function eligible(inst)
        if not (inst:IsA("BasePart") or inst:IsA("Model") or inst:IsA("Folder")) then return false end
        if inst:IsA("Terrain") or inst.Name == "NX_BasecampClone" then return false end
        for _, pl in ipairs(Players:GetPlayers()) do
            local ch = pl.Character
            if ch and (inst == ch or inst:IsDescendantOf(ch)) then return false end
        end
        return true
    end

    local function onRemoving(inst)
        if not NXCache.enabled or NXCache.suspended then return end
        local a = inst.Parent
        while a and a ~= workspace do
            if removingRoots[a] then
                removingRoots[inst] = true
                return
            end
            a = a.Parent
        end
        local parent = inst.Parent
        if not parent or not eligible(inst) then return end
        removingRoots[inst] = true
        task.defer(function() removingRoots[inst] = nil end)
        local oldArch = inst.Archivable
        pcall(function() inst.Archivable = true end)
        local ok, clone = pcall(function() return inst:Clone() end)
        pcall(function() inst.Archivable = oldArch end)
        if ok and clone then
            local pPath = fullName(parent)
            local key = keyOf(inst, pPath)
            if not entries[key] then NXCache.count += 1 end
            entries[key] = { clone = clone, parent = parent, parentPath = pPath }
        end
    end

    function NXCache.setEnabled(v)
        NXCache.enabled = v and true or false
        if NXCache.enabled and not conn then
            conn = workspace.DescendantRemoving:Connect(onRemoving)
        elseif not NXCache.enabled and conn then
            conn:Disconnect()
            conn = nil
        end
    end

    function NXCache.clear()
        for _, e in pairs(entries) do pcall(function() e.clone:Destroy() end) end
        entries = {}
        NXCache.count = 0
    end

    -- Masukkan bagian cache yang sekarang tidak ada di map. Return list untuk dicabut lagi.
    function NXCache.restore()
        local inserted = {}
        local liveKeys = {}
        NXCache.suspended = true
        for _, e in pairs(entries) do
            local parent = e.parent
            if not parent or (parent ~= workspace and not parent:IsDescendantOf(game)) then
                parent = resolvePath(e.parentPath, inserted)
            end
            if parent then
                local pPath = fullName(parent)
                local lk = liveKeys[parent]
                if not lk then
                    lk = {}
                    for _, c in ipairs(parent:GetChildren()) do
                        if c:IsA("BasePart") or c:IsA("Model") or c:IsA("Folder") then
                            lk[keyOf(c, pPath)] = true
                        end
                    end
                    liveKeys[parent] = lk
                end
                local k = keyOf(e.clone, pPath)
                if not lk[k] then
                    if pcall(function() e.clone.Parent = parent end) then
                        inserted[#inserted + 1] = e.clone
                        lk[k] = true
                    end
                end
            end
        end
        NXCache.suspended = false
        return inserted
    end

    function NXCache.cleanup(inserted)
        NXCache.suspended = true
        for _, c in ipairs(inserted or {}) do
            pcall(function() c.Parent = nil end)
        end
        NXCache.suspended = false
    end
end
NXCache.setEnabled(workspace.StreamingEnabled)

------------------------------------------------------------------
-- Helper nama file + export
------------------------------------------------------------------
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

------------------------------------------------------------------
-- IMPORT CORE (RBXL / RBXLX / RBXM / RBXMX)
-- Diambil dari script BiiLxNL v3.1 (port dari NearX), tanpa whitelist/intro/UI lama.
-- Dibungkus "do ... end" supaya tidak bentrok dengan variabel lain.
------------------------------------------------------------------
local NXImport = {}
do
local HttpService       = game:GetService("HttpService")
local AssetService      = game:GetService("AssetService")
local LocalPlayer       = Players.LocalPlayer

_G.BiiLxNL_RAW_SOURCES = _G.BiiLxNL_RAW_SOURCES or {}
_G.BiiLxNL_RAW_SOURCE_BY_REF = _G.BiiLxNL_RAW_SOURCE_BY_REF or {}
if type(string.unpack) ~= "function" then
    warn("[NX IMPORT] string.unpack tidak tersedia. Binary RBXL tidak dapat dibaca di executor ini.")
end
local BINARY_BIT32_OK = type(bit32) == "table"
if not BINARY_BIT32_OK then
    warn("[NX IMPORT] bit32 tidak tersedia. Import binary tidak bisa berjalan.")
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
            warn(("[NX IMPORT] property skipped: %s (type 0x%02X)"):format(pname, typeID or 0))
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
    return base .. " NX IMPORT"
end
local function reportImportProgress(value, message)
    local cb = _G.BIILXNL_IMPORT_PROGRESS_CB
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
    local parseItemAt
    parseItemAt = function(startPos)
        local openEnd = data:find(">", startPos, true)
        if not openEnd then return nil, startPos, "Item open tag tidak selesai" end
        local openTag = data:sub(startPos, openEnd)
        local className = openTag:match('class="([^"]+)"')
        local referent = openTag:match('referent="([^"]+)"')
        if not className then
            return nil, openEnd + 1, "Item tanpa class"
        end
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
        local pos = openEnd + 1
        while pos <= #data do
            local nextTag = data:find("<", pos, true)
            if not nextTag then
                return nil, pos, "Item tidak memiliki closing tag"
            end
            if data:sub(nextTag, nextTag + 6) == "</Item>" then
                return node, nextTag + 7
            elseif data:sub(nextTag, nextTag + 11) == "<Properties>" then
                local closeStart, closeEnd = data:find("</Properties>", nextTag + 12, true)
                if not closeStart then
                    return nil, nextTag, "Properties tidak memiliki closing tag"
                end
                parseProperties(data:sub(nextTag + 12, closeStart - 1), node)
                pos = closeEnd + 1
            elseif data:sub(nextTag, nextTag + 4) == "<Item" then
                local child, newPos, err = parseItemAt(nextTag)
                if not child then return nil, newPos, err end
                node.Children[#node.Children + 1] = child
                pos = newPos
            elseif data:sub(nextTag, nextTag + 3) == "<!--" then
                local commentEnd = data:find("-->", nextTag + 4, true)
                pos = commentEnd and (commentEnd + 3) or (#data + 1)
            else
                local tagEnd = data:find(">", nextTag, true)
                pos = tagEnd and (tagEnd + 1) or (#data + 1)
            end
        end
        return nil, pos, "Unexpected end of XML"
    end
    local pos = 1
    while true do
        local itemStart = data:find("<Item", pos, true)
        if not itemStart then break end
        local node, newPos, err = parseItemAt(itemStart)
        if not node then
            return nil, "XML PARSE ERROR: " .. tostring(err)
        end
        roots[#roots + 1] = node
        pos = newPos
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
        "=NX_IMPORT/" .. tostring(scr:GetFullName())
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
            error("NX runtime require circular dependency: " .. target:GetFullName())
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
                "[NX IMPORT LIVE SCRIPT ERROR] "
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
    local function isGeneratedService(obj)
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
            if not isGeneratedService(obj) then
                chosen = obj
                break
            end
        end
        chosen = chosen or matches[1]
        for _, obj in ipairs(matches) do
            if obj ~= chosen and isGeneratedService(obj) then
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
            "[NX IMPORT] SERVICE FAILED: "
            .. serviceName
            .. " tidak tersedia di runtime ini. "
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
    tryForceVisibleService("SoundService", SoundServiceSvc)
    tryForceVisibleService("MaterialService", MaterialServiceSvc)
    tryForceVisibleService("TextChatService", TextChatServiceSvc)
    tryForceVisibleService("Chat", ChatSvc)
    tryForceVisibleService("LocalizationService", LocalizationServiceSvc)
    tryForceVisibleService("TestService", TestServiceSvc)
    tryForceVisibleService("HttpService", HttpServiceSvc)
    tryForceVisibleService("InsertService", InsertServiceSvc)
    tryForceVisibleService("TweenService", TweenServiceSvc)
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
    local runtimeStats = restoreImportedRuntimeState(importRoot)
    reportImportProgress(0.87, "RESTORING SCRIPT SOURCES")
    local moved = 0
    local failedServices = 0
    local stagedScriptCounts = {}
    for _, serviceFolder in ipairs(importRoot:GetChildren()) do
        if serviceFolder:IsA("Folder") then
            local key = serviceFolder:GetAttribute("BIILXNL_ServiceKey")
            if key then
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
        cloneImportedChildren(StarterGuiSvc, playerGui)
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
        cloneImportedChildren(StarterPackSvc, backpack)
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
    local editorInjectedCount = 0
    local sourceVisibleCount = 0
    local sssImportedScripts = 0
    local ssImportedScripts = 0
    local function restoreEditorForService(service, serviceKey)
        if not service then return end
        for _, obj in ipairs(service:GetDescendants()) do
            if obj:IsA("LuaSourceContainer")
                and obj:GetAttribute("BIILXNL_ImportedObject") == true then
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
        warn("[NX IMPORT] WARNING: ada " .. tostring(stagedScriptCounts.SSS)
            .. " script untuk ServerScriptService, tetapi tidak terlihat di service final.")
    end
    if (stagedScriptCounts.SS or 0) > 0 and ssImportedScripts == 0 then
        warn("[NX IMPORT] WARNING: ada " .. tostring(stagedScriptCounts.SS)
            .. " script untuk ServerStorage, tetapi tidak terlihat di service final.")
    end
    for _, service in pairs(destinationByKey) do
        if service then
            for _, obj in ipairs(service:GetDescendants()) do
                if obj:IsA("LuaSourceContainer")
                    and obj:GetAttribute("BIILXNL_ImportedObject") == true then
                    setScriptEnabledState(obj, importedScriptShouldRun(obj))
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
    return true, ("ACTIVE • moved:%d • scripts:%d active:%d • source:%d/%d • SSS:%d SS:%d • editor:%d/%d • service reused:%d created:%d getservice:%d failed:%d"):format(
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
                    format = (lower:match("%.(%w+)$") or ftype):upper(),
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

NXImport.importRBXL = importRBXL
NXImport.importRBXM = importRBXM
NXImport.activateImportRoot = activateImportRoot
NXImport.scanAllSupported = scanAllSupported
end

------------------------------------------------------------------
-- WindUI
------------------------------------------------------------------
local okLoad, WindUI = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)
if not okLoad or type(WindUI) ~= "table" then
    warn("[NX Community] Gagal memuat WindUI:", WindUI)
    return
end

-- Tema merah hitam
pcall(function()
    WindUI:AddTheme({
        Name = "NXRed",
        Accent = Color3.fromHex("#dc2626"),
        Dialog = Color3.fromHex("#0f0f12"),
        Outline = Color3.fromHex("#3b1114"),
        Text = Color3.fromHex("#f2f2f4"),
        Placeholder = Color3.fromHex("#7a7a85"),
        Background = Color3.fromHex("#0b0b0d"),
        Button = Color3.fromHex("#1c0b0e"),
        Icon = Color3.fromHex("#ef4444"),
    })
end)

-- Gambar background window.
-- Bisa link gambar (https://...jpg/png) atau "rbxassetid://ID_GAMBAR". Kosongkan = tanpa background.
local BG_ASSET = "https://raw.githubusercontent.com/nxcomunity-gif/nx-community/claude/gifted-gauss-99w2t3/assets/nx-bg2.jpg"
local BG_TRANSPARENCY = 0.45 -- 0 = jelas, 1 = hilang

local Window = WindUI:CreateWindow({
    Title = "NX COMMUNITY",
    Icon = "map",
    Author = "Map Copier",
    Folder = "NX Community",
    Size = UDim2.fromOffset(560, 400),
    Transparent = true,
    Theme = "NXRed",
    SideBarWidth = 190,
    HideSearchBar = true,
    ToggleKey = Enum.KeyCode.RightControl, -- PC: tekan Right Ctrl untuk buka/tutup
    Background = BG_ASSET ~= "" and BG_ASSET or nil,
    BackgroundImageTransparency = BG_TRANSPARENCY,
    Resizable = true,                    -- tarik pojok kanan bawah untuk ubah ukuran
    MinSize = Vector2.new(380, 260),     -- paling kecil
    MaxSize = Vector2.new(1100, 720),    -- paling besar
})

-- Tombol buka saat minimize (gaya pill + ikon geser), muncul di PC & HP
pcall(function()
    Window:EditOpenButton({
        Title = "NX Community",
        Icon = "map",
        Enabled = true,
        OnlyMobile = false,
        Draggable = true,
        CornerRadius = UDim.new(0, 10),
        StrokeThickness = 2,
        Color = ColorSequence.new(Color3.fromHex("#dc2626"), Color3.fromHex("#7f1111")),
    })
end)

local function notify(title, content, icon, duration)
    pcall(function()
        WindUI:Notify({
            Title = title,
            Content = content,
            Icon = icon or "info",
            Duration = duration or 4,
        })
    end)
end

local function setDesc(paragraph, text)
    if paragraph then
        pcall(function() paragraph:SetDesc(text) end)
    end
end

local function mark(ok) return ok and "✓" or "✗" end

------------------------------------------------------------------
-- TAB: Copy Map
------------------------------------------------------------------
local TabCopy = Window:Tab({ Title = "Copy Map", Icon = "map" })

TabCopy:Section({ Title = "Info Map" })

TabCopy:Paragraph({
    Title = MAP_NAME,
    Desc = "PlaceId: " .. tostring(PLACE_ID) .. "\nDisimpan ke: " .. (canUseFolder and ("workspace/" .. COPIER_FOLDER .. "/") or "workspace/"),
})

TabCopy:Section({ Title = "Map Copier Options" })

local optSaveFull = true
local optDecompile = true
local optFileName = ""
local currentFormat = ".rbxlx"

TabCopy:Toggle({
    Title = "Save Full Game + Decompile Scripts",
    Desc = "ON: semua isi game + isi LocalScript/ModuleScript. OFF: map saja (Workspace + Lighting)",
    Value = true,
    Default = true,
    Callback = function(state)
        optSaveFull = state
        optDecompile = state
    end,
})

TabCopy:Input({
    Title = "Nama File",
    Desc = "Kosongkan = " .. cleanName(MAP_NAME):sub(1, 40) .. "_" .. tostring(PLACE_ID),
    Placeholder = "Nama file (opsional)",
    Callback = function(text) optFileName = text end,
})

TabCopy:Dropdown({
    Title = "Format Output",
    Desc = ".rbxlx = place (buka di Studio)  ·  .rbxmx = model",
    Values = { ".rbxlx", ".rbxmx" },
    Value = ".rbxlx",
    Default = ".rbxlx",
    Callback = function(opt)
        if type(opt) == "table" then opt = opt[1] end
        if opt == ".rbxlx" or opt == ".rbxmx" then currentFormat = opt end
    end,
})

local StatusPara = TabCopy:Paragraph({
    Title = "Status",
    Desc = "Siap — tekan Copy / Save Map",
})

------------------------------------------------------------------
-- TAB: Riwayat
------------------------------------------------------------------
local TabHist = Window:Tab({ Title = "Riwayat", Icon = "history" })
TabHist:Section({ Title = "File Tersimpan" })
local HistEmpty = TabHist:Paragraph({
    Title = "Belum ada file",
    Desc = "File yang berhasil disimpan akan muncul di sini.",
})
local histCount = 0

local function addHistory(path, objCount, secs)
    histCount += 1
    if histCount == 1 then
        setDesc(HistEmpty, "Total tersimpan sesi ini: 1 file")
        pcall(function() HistEmpty:SetTitle("Riwayat Sesi") end)
    else
        setDesc(HistEmpty, "Total tersimpan sesi ini: " .. histCount .. " file")
    end
    pcall(function()
        TabHist:Paragraph({
            Title = "✅ " .. path,
            Desc = tostring(objCount) .. " objek  ·  " .. secs .. " detik  ·  " .. os.date("%H:%M:%S"),
        })
    end)
end

------------------------------------------------------------------
-- Tombol Copy / Save Map
------------------------------------------------------------------
local isCopying = false

TabCopy:Button({
    Title = "Copy / Save Map",
    Desc = "Mulai simpan map ke folder workspace/" .. COPIER_FOLDER .. "/",
    Icon = "download",
    Callback = function()
        if isCopying then
            notify("Sabar", "Masih proses copy map...", "loader", 2)
            return
        end
        isCopying = true

        local baseName = sanitizeFileName(optFileName)
        local fullPath = canUseFolder and (COPIER_FOLDER .. "/" .. baseName .. currentFormat) or (baseName .. currentFormat)

        setDesc(StatusPara, "Memindai " .. MAP_NAME .. "...")
        notify("NX Community", "Mulai mengekspor " .. baseName .. currentFormat, "loader", 2.5)

        task.spawn(function()
            local t0 = os.clock()
            local cacheInserted = {}
            if NXCache.count > 0 then
                setDesc(StatusPara, "Memasukkan " .. NXCache.count .. " bagian dari cache streaming...")
                local okR, res = pcall(NXCache.restore)
                if okR then cacheInserted = res end
            end
            local ok, result, errDetail = pcall(exportWithNXEngine, {
                saveAll = optSaveFull,
                ws = true,
                lighting = true,
                rs = false,
                sg = false,
                sps = false,
                decompile = optDecompile,
                format = currentFormat,
                baseName = baseName,
                fullPath = fullPath,
            }, function(msg)
                setDesc(StatusPara, msg)
            end)
            pcall(NXCache.cleanup, cacheInserted)

            local success, info = ok, result
            if ok and result == false then
                success = false
                info = errDetail
            elseif ok and result == true then
                info = errDetail
            end

            if success and type(info) == "number" then
                local elapsed = string.format("%.1f", os.clock() - t0)
                setDesc(StatusPara, "Selesai: " .. tostring(info) .. " objek (" .. elapsed .. " detik)\n" .. fullPath)
                addHistory(fullPath, info, elapsed)
                notify("Berhasil Disimpan!", fullPath .. " (" .. tostring(info) .. " objek)", "check", 5)
            else
                local errMsg = tostring(info):gsub("\n", " "):sub(1, 100)
                setDesc(StatusPara, "Gagal: " .. errMsg)
                warn("[NX Community Error]:", info)
                notify("Export Gagal", errMsg, "x", 5)
            end

            isCopying = false
        end)
    end,
})

------------------------------------------------------------------
-- Cek Objek (diagnosa kenapa obstacle tidak ikut kesimpan)
------------------------------------------------------------------
do
    TabCopy:Section({ Title = "Cek Obstacle" })
    local CekPara = TabCopy:Paragraph({
        Title = "Cek Objek di Dekat Saya",
        Desc = "Berdiri di samping obstacle yang tidak ikut kesimpan, lalu tekan tombol di bawah. Hasilnya otomatis ke-copy, kirim ke admin.",
    })
    TabCopy:Button({
        Title = "Cek Objek di Dekat Saya",
        Desc = "Daftar part dalam radius 30 stud + apakah ikut kesimpan",
        Icon = "search",
        Callback = function()
            local lp = Players.LocalPlayer
            local char = lp.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then
                notify("Cek", "Karakter belum ada", "x", 3)
                return
            end
            local params = OverlapParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local ignore = {}
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl.Character then ignore[#ignore + 1] = pl.Character end
            end
            params.FilterDescendantsInstances = ignore
            local ok, parts = pcall(function()
                return workspace:GetPartBoundsInRadius(hrp.Position, 30, params)
            end)
            if not ok or type(parts) ~= "table" then
                setDesc(CekPara, "Gagal cek: " .. tostring(parts))
                return
            end
            -- buang juga avatar/NPC (model yang punya Humanoid)
            local filtered = {}
            for _, pt in ipairs(parts) do
                local m = pt:FindFirstAncestorOfClass("Model")
                local isAvatar = false
                while m do
                    if m:FindFirstChildOfClass("Humanoid") then isAvatar = true break end
                    m = m:FindFirstAncestorOfClass("Model")
                end
                if not isAvatar then filtered[#filtered + 1] = pt end
            end
            parts = filtered
            table.sort(parts, function(a, b)
                return (a.Position - hrp.Position).Magnitude < (b.Position - hrp.Position).Magnitude
            end)
            local lines = {
                "Map: " .. MAP_NAME .. " (" .. tostring(PLACE_ID) .. ")",
                "Streaming: " .. tostring(workspace.StreamingEnabled) .. " | hidden: " .. mark(gethiddenFn ~= nil),
            }
            local cam = workspace.CurrentCamera
            for i = 1, math.min(#parts, 15) do
                local pt = parts[i]
                local where = "WS"
                if cam and pt:IsDescendantOf(cam) then where = "CAM" end
                local extra = ""
                if pt:IsA("PartOperation") then
                    extra = " union"
                elseif pt:IsA("MeshPart") then
                    extra = " mesh"
                end
                local mdl = pt:FindFirstAncestorOfClass("Model")
                local okA, arch = pcall(function() return pt.Archivable end)
                lines[#lines + 1] = string.format("%d. %s [%s%s] %s%s %dst anch:%s",
                    i, pt:GetFullName(), pt.ClassName, extra, where,
                    (okA and arch == false) and " noArch" or "",
                    math.floor((pt.Position - hrp.Position).Magnitude),
                    tostring(pt.Anchored))
                if mdl and i <= 3 then
                    local okM, mode = pcall(function() return mdl.ModelStreamingMode end)
                    if okM then lines[#lines] = lines[#lines] .. " mode:" .. tostring(mode.Name) end
                end
            end
            if #parts == 0 then lines[#lines + 1] = "Tidak ada part dalam 30 stud" end
            local txt = table.concat(lines, "\n")
            setDesc(CekPara, txt)
            if type(setclipboard) == "function" then
                pcall(setclipboard, txt)
                notify("Cek", "Hasil ke-copy, paste ke chat", "check", 4)
            end
        end,
    })
end

------------------------------------------------------------------
-- Bagian Bypass Render (V2 + Streaming) di tab Copy Map
------------------------------------------------------------------
local LocalPlayer = Players.LocalPlayer
local TabBypass = TabCopy -- digabung ke tab Copy Map

TabBypass:Section({ Title = "Bypass Render" })

TabBypass:Paragraph({
    Title = "Cara Pakai",
    Desc = "1. Berdiri di Basecamp (BC), nyalakan Bypass V2.\n"
        .. "2. Nyalakan Bypass Streaming (V2 otomatis ikut ON).\n"
        .. "3. Jalan / naik sampai Puncak (Summit), semua jalur ikut ke-render.\n"
        .. "4. Sudah di Puncak? Tekan 'Matikan Semua Bypass', lalu Copy Map.\n"
        .. "Catatan: cuma buat render, bukan auto summit.",
})

local bypassV2On = false
local streamingOn = false
local basecampCF = nil
local bcClone = nil
local pathPoints = {}
local toggleV2Obj, toggleStreamObj
local syncing = false
local POINT_GAP = 150 -- jarak antar titik render (stud), makin besar makin ringan

local BypassStatus = TabBypass:Paragraph({
    Title = "Status Bypass",
    Desc = "OFF",
})

local function getHRP()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function streamAround(pos)
    pcall(function()
        LocalPlayer:RequestStreamAroundAsync(pos, 4)
    end)
end

local function refreshBypassStatus()
    local txt
    if not bypassV2On then
        txt = "OFF"
    else
        txt = "Bypass V2: ON (BC terkunci)"
        if streamingOn then
            txt = txt .. "\nStreaming: ON | Titik render: " .. tostring(#pathPoints)
        else
            txt = txt .. "\nStreaming: OFF"
        end
    end
    if not workspace.StreamingEnabled then
        txt = txt .. "\n(Map ini tidak pakai StreamingEnabled, semua sudah ke-render)"
    else
        txt = txt .. "\nCache: " .. (NXCache.enabled and "ON" or "OFF") .. " | " .. tostring(NXCache.count) .. " bagian tersimpan"
    end
    setDesc(BypassStatus, txt)
end

local function makeBasecampClone(cf)
    local char = LocalPlayer.Character
    if not char then return end
    local oldArch = char.Archivable
    char.Archivable = true
    local ok, clone = pcall(function() return char:Clone() end)
    char.Archivable = oldArch
    if not ok or not clone then return end
    clone.Name = "NX_BasecampClone"
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("BaseScript") or d:IsA("ModuleScript") or d:IsA("Sound") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.CanTouch = false
            d.CanQuery = false
        end
    end
    local hum = clone:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        hum.PlatformStand = true
    end
    pcall(function() clone:PivotTo(cf) end)
    clone.Parent = workspace
    return clone
end

local function setStreaming(state) end -- diisi di bawah

local function setBypassV2(state)
    if state == bypassV2On then return end
    if state then
        local hrp = getHRP()
        if not hrp then
            notify("Bypass V2", "Karakter belum ada, coba lagi.", "x", 3)
            if toggleV2Obj then syncing = true pcall(function() toggleV2Obj:Set(false, false) end) syncing = false end
            return
        end
        bypassV2On = true
        basecampCF = hrp.CFrame
        bcClone = makeBasecampClone(basecampCF)
        task.spawn(function()
            while bypassV2On and basecampCF do
                streamAround(basecampCF.Position)
                task.wait(3)
            end
        end)
        notify("Bypass V2 ON", "Basecamp dikunci di posisi sekarang", "shield", 3)
    else
        bypassV2On = false
        if streamingOn then setStreaming(false) end
        if bcClone then bcClone:Destroy() bcClone = nil end
        basecampCF = nil
        notify("Bypass V2 OFF", "Clone basecamp dihapus", "shield", 3)
    end
    refreshBypassStatus()
end

setStreaming = function(state)
    if state == streamingOn then return end
    if state then
        -- Streaming butuh V2 dulu -> auto nyalakan V2
        if not bypassV2On then
            setBypassV2(true)
            if not bypassV2On then
                if toggleStreamObj then syncing = true pcall(function() toggleStreamObj:Set(false, false) end) syncing = false end
                return
            end
            if toggleV2Obj then syncing = true pcall(function() toggleV2Obj:Set(true, false) end) syncing = false end
        end
        streamingOn = true
        table.clear(pathPoints)
        if basecampCF then table.insert(pathPoints, basecampCF.Position) end

        -- catat jalur tiap POINT_GAP stud
        task.spawn(function()
            while streamingOn do
                local hrp = getHRP()
                if hrp then
                    local last = pathPoints[#pathPoints]
                    if not last or (hrp.Position - last).Magnitude >= POINT_GAP then
                        table.insert(pathPoints, hrp.Position)
                        refreshBypassStatus()
                    end
                end
                task.wait(0.5)
            end
        end)

        -- render ulang semua titik dari BC sampai posisi sekarang
        task.spawn(function()
            while streamingOn do
                for i = 1, #pathPoints do
                    if not streamingOn then break end
                    streamAround(pathPoints[i])
                    task.wait(0.5)
                end
                task.wait(2)
            end
        end)
        notify("Streaming ON", "Jalur BC -> Puncak akan tetap ke-render", "radio", 3)
    else
        streamingOn = false
        if toggleStreamObj then syncing = true pcall(function() toggleStreamObj:Set(false, false) end) syncing = false end
        notify("Streaming OFF", "Render jalur berhenti", "radio", 3)
    end
    refreshBypassStatus()
end

toggleV2Obj = TabBypass:Toggle({
    Title = "Bypass V2 (Clone Basecamp)",
    Desc = "Bikin klon diam di posisi awal (BC) buat tahan render",
    Value = false,
    Default = false,
    Callback = function(state)
        if syncing then return end
        setBypassV2(state)
    end,
})

toggleStreamObj = TabBypass:Toggle({
    Title = "Bypass Streaming",
    Desc = "Render semua jalur BC sampai Puncak. Otomatis nyalakan Bypass V2",
    Value = false,
    Default = false,
    Callback = function(state)
        if syncing then return end
        setStreaming(state)
    end,
})

local toggleCacheObj = TabBypass:Toggle({
    Title = "Cache Streaming (Simpan yang Hilang)",
    Desc = "Bagian map yang hilang karena jauh tetap disimpan & ikut ke file copy",
    Value = NXCache.enabled,
    Default = NXCache.enabled,
    Callback = function(state)
        NXCache.setEnabled(state)
        refreshBypassStatus()
    end,
})

local gridScanning = false
TabBypass:Button({
    Title = "Render Seluruh Map (Scan Grid)",
    Desc = "Minta server kirim semua area map (tanpa teleport). Pakai bareng Cache.",
    Icon = "scan",
    Callback = function()
        if not workspace.StreamingEnabled then
            notify("Scan Grid", "Map ini tidak pakai streaming, semua sudah ke-render", "check", 3)
            return
        end
        if gridScanning then
            gridScanning = false
            notify("Scan Grid", "Dihentikan", "x", 2)
            return
        end
        gridScanning = true
        if not NXCache.enabled then NXCache.setEnabled(true) end
        task.spawn(function()
            -- Batas map dari bagian yang sudah ke-load + jalur bypass
            local minV, maxV
            local function addPos(p)
                if not minV then minV, maxV = p, p return end
                minV = Vector3.new(math.min(minV.X, p.X), math.min(minV.Y, p.Y), math.min(minV.Z, p.Z))
                maxV = Vector3.new(math.max(maxV.X, p.X), math.max(maxV.Y, p.Y), math.max(maxV.Z, p.Z))
            end
            local n = 0
            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("BasePart") and not d:IsA("Terrain") and d.Size.Magnitude < 2000 then
                    addPos(d.Position)
                end
                n += 1
                if n % 3000 == 0 then task.wait() end
            end
            for _, p in ipairs(pathPoints) do addPos(p) end
            local hrp = getHRP()
            if hrp then addPos(hrp.Position) end
            if not minV then gridScanning = false return end
            local pad = 512
            minV = minV - Vector3.new(pad, pad, pad)
            maxV = maxV + Vector3.new(pad, pad, pad)
            local size = maxV - minV
            local step = 384
            local MAX_POINTS = 500
            while math.ceil(size.X / step) * math.ceil(size.Y / step) * math.ceil(size.Z / step) > MAX_POINTS do
                step += 64
            end
            local nx, ny, nz = math.ceil(size.X / step), math.ceil(size.Y / step), math.ceil(size.Z / step)
            local total, done = nx * ny * nz, 0
            notify("Scan Grid", "Render " .. total .. " titik, tunggu ya...", "scan", 4)
            for ix = 0, nx - 1 do
                for iz = 0, nz - 1 do
                    for iy = 0, ny - 1 do
                        if not gridScanning then break end
                        local pos = minV + Vector3.new((ix + 0.5) * step, (iy + 0.5) * step, (iz + 0.5) * step)
                        streamAround(pos)
                        done += 1
                        if done % 5 == 0 then
                            setDesc(BypassStatus, "Scan Grid: " .. done .. "/" .. total
                                .. "\nCache: " .. NXCache.count .. " bagian tersimpan")
                        end
                        task.wait(0.15)
                    end
                end
            end
            gridScanning = false
            refreshBypassStatus()
            notify("Scan Grid Selesai", "Sekarang tekan Copy / Save Map", "check", 5)
        end)
    end,
})

TabBypass:Button({
    Title = "Hapus Cache Streaming",
    Desc = "Kosongkan cache (kalau mau copy ulang dari awal)",
    Icon = "trash-2",
    Callback = function()
        NXCache.clear()
        refreshBypassStatus()
        notify("Cache", "Cache streaming dikosongkan", "trash-2", 2)
    end,
})

TabBypass:Button({
    Title = "Matikan Semua Bypass (Sudah di Puncak)",
    Desc = "Matikan V2 + Streaming + Scan Grid + Cache. Isi cache tetap disimpan buat Copy Map",
    Icon = "power",
    Callback = function()
        gridScanning = false
        if bypassV2On or streamingOn then
            syncing = true
            pcall(function() toggleV2Obj:Set(false, false) end)
            pcall(function() toggleStreamObj:Set(false, false) end)
            syncing = false
            setBypassV2(false)
            streamingOn = false
        end
        if NXCache.enabled then
            NXCache.setEnabled(false)
            pcall(function() toggleCacheObj:Set(false, false) end)
        end
        refreshBypassStatus()
        notify("Bypass OFF", "Semua bypass mati. Cache: " .. NXCache.count .. " bagian siap ikut Copy Map", "power", 5)
    end,
})

refreshBypassStatus()

local bypassAlive = true
task.spawn(function()
    while bypassAlive do
        task.wait(3)
        if not gridScanning then refreshBypassStatus() end
    end
end)

pcall(function()
    Window:OnDestroy(function()
        bypassAlive = false
        gridScanning = false
        NXCache.setEnabled(false)
        NXCache.clear()
        streamingOn = false
        bypassV2On = false
        if bcClone then bcClone:Destroy() end
    end)
end)

------------------------------------------------------------------
-- TAB: Import RBXM / RBXL
------------------------------------------------------------------
local TabImport = Window:Tab({ Title = "Import RBXM/RBXL", Icon = "upload" })

TabImport:Section({ Title = "Import File" })

TabImport:Paragraph({
    Title = "Cara Pakai",
    Desc = "1. Taruh file .rbxm / .rbxmx / .rbxl / .rbxlx di folder workspace executor.\n"
        .. "2. Tekan Scan File.\n"
        .. "3. Pilih file, lalu tekan Import.\n"
        .. "RBXM/RBXMX masuk ke Workspace. RBXL/RBXLX disebar ke service masing-masing.\n"
        .. "Paling cocok di game Studio Lite.",
})

local importFiles = {}
local importByLabel = {}
local selectedImport = nil
local importBusy = false

local ImportDetail = TabImport:Paragraph({
    Title = "Detail File",
    Desc = "Belum ada file dipilih.",
})

local ImportStatus = TabImport:Paragraph({
    Title = "Status Import",
    Desc = "Siap.",
})

local function importLabel(info)
    return info.name .. "  [" .. tostring(info.size) .. "]"
end

local function showImportDetail(info)
    if not info then
        setDesc(ImportDetail, "Belum ada file dipilih.")
        return
    end
    setDesc(ImportDetail,
        "Nama: " .. info.name
        .. "\nFormat: " .. tostring(info.format or info.ftype)
        .. "\nUkuran: " .. tostring(info.size)
        .. "\nPath: " .. tostring(info.path))
end

local FileDropdown = TabImport:Dropdown({
    Title = "Pilih File",
    Values = { "(Scan dulu)" },
    Value = "(Scan dulu)",
    Callback = function(v)
        selectedImport = importByLabel[v]
        showImportDetail(selectedImport)
    end,
})

local function doScan()
    if type(listfiles) ~= "function" then
        setDesc(ImportStatus, "Executor tidak mendukung listfiles.")
        notify("Import", "Executor tidak mendukung listfiles", "x", 4)
        return
    end
    setDesc(ImportStatus, "Memindai file...")
    local ok, res = pcall(NXImport.scanAllSupported)
    if not ok then
        setDesc(ImportStatus, "Scan gagal: " .. tostring(res))
        return
    end
    importFiles = res or {}
    importByLabel = {}
    local labels = {}
    for _, info in ipairs(importFiles) do
        local label = importLabel(info)
        if importByLabel[label] then label = label .. " (" .. tostring(info.path) .. ")" end
        importByLabel[label] = info
        labels[#labels + 1] = label
    end
    if #labels == 0 then labels = { "(Tidak ada file)" } end
    pcall(function() FileDropdown:Refresh(labels) end)
    selectedImport = importByLabel[labels[1]]
    pcall(function() FileDropdown:Select(labels[1]) end)
    showImportDetail(selectedImport)
    setDesc(ImportStatus, "Ditemukan " .. #importFiles .. " file.")
    notify("Import", "Ditemukan " .. #importFiles .. " file", "search", 3)
end

TabImport:Button({
    Title = "Scan File",
    Desc = "Cari file .rbxm .rbxmx .rbxl .rbxlx di workspace",
    Callback = function() task.spawn(doScan) end,
})

TabImport:Button({
    Title = "Import",
    Desc = "Import file yang dipilih ke game",
    Callback = function()
        if importBusy then
            notify("Import", "Import masih berjalan...", "loader", 3)
            return
        end
        local info = selectedImport
        if not info then
            notify("Import", "Pilih file dulu (Scan File)", "x", 3)
            return
        end
        importBusy = true
        task.spawn(function()
            _G.BIILXNL_IMPORT_PROGRESS_CB = function(v, msg)
                setDesc(ImportStatus, ("%d%% • %s"):format(math.floor((tonumber(v) or 0) * 100), tostring(msg)))
            end
            local t0 = os.clock()
            local ok, success, msg, root = pcall(function()
                if info.ftype == "RBXM" then
                    return NXImport.importRBXM(info)
                end
                local s, m, r = NXImport.importRBXL(info)
                if s and r then
                    local aOk, aMsg = NXImport.activateImportRoot(r)
                    m = tostring(m) .. "\n" .. tostring(aMsg)
                    if not aOk then s = false end
                end
                return s, m, r
            end)
            _G.BIILXNL_IMPORT_PROGRESS_CB = nil
            importBusy = false
            local elapsed = string.format("%.1f", os.clock() - t0)
            if ok and success then
                setDesc(ImportStatus, "Selesai (" .. elapsed .. " detik)\n" .. tostring(msg))
                notify("Import Berhasil", info.name, "check", 4)
            else
                local err = ok and tostring(msg) or tostring(success)
                setDesc(ImportStatus, "Gagal: " .. err)
                notify("Import Gagal", err, "x", 5)
            end
        end)
    end,
})

------------------------------------------------------------------
-- TAB: Fly
-- Logic diambil dari FIQQZR7 Fly, ditambah mode CFrame supaya tetap
-- bisa terbang di map yang menghapus BodyVelocity/BodyGyro (anti-fly).
------------------------------------------------------------------
do
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local TabFly = Window:Tab({ Title = "Fly", Icon = "plane" })

local fly = {
    on = false,
    speed = 50,
    mode = "Auto",        -- "Auto" | "Velocity" | "CFrame"
    activeMode = nil,     -- mode yang sedang jalan
    noclip = true,
    conn = nil,
    noclipConn = nil,
    gyro = nil,
    vel = nil,
    vertical = 0,         -- +1 naik, -1 turun (tombol / keyboard)
    keys = { w = false, a = false, s = false, d = false, up = false, down = false },
    mobileGui = nil,
}

local FlyStatus -- paragraph, diisi di bawah

local function getChar() return LP.Character end
local function getRoot()
    local c = getChar()
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"))
end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

-- ControlModule: baca joystick mobile + WASD sekaligus
local controlModule
pcall(function()
    local ps = LP:WaitForChild("PlayerScripts", 5)
    local pm = ps and ps:WaitForChild("PlayerModule", 5)
    if pm then
        controlModule = require(pm:WaitForChild("ControlModule", 5))
    end
end)

local function getMoveVector()
    local mv = Vector3.zero
    if controlModule then
        local ok, v = pcall(function() return controlModule:GetMoveVector() end)
        if ok and typeof(v) == "Vector3" then mv = v end
    end
    if mv.Magnitude < 0.01 then
        local k = fly.keys
        mv = Vector3.new((k.d and 1 or 0) - (k.a and 1 or 0), 0, (k.s and 1 or 0) - (k.w and 1 or 0))
    end
    return mv
end

local function getVertical()
    local v = fly.vertical
    if fly.keys.up then v = v + 1 end
    if fly.keys.down then v = v - 1 end
    return math.clamp(v, -1, 1)
end

local function setStatus()
    if not FlyStatus then return end
    local txt = "Fly: " .. (fly.on and "ON" or "OFF")
        .. "\nMode: " .. (fly.on and tostring(fly.activeMode) or fly.mode)
        .. "\nNoclip: " .. ((fly.on and fly.noclip) and "ON" or "OFF")
        .. "\nSpeed: " .. fly.speed
    setDesc(FlyStatus, txt)
end

local function clearMovers()
    if fly.gyro then pcall(function() fly.gyro:Destroy() end) fly.gyro = nil end
    if fly.vel then pcall(function() fly.vel:Destroy() end) fly.vel = nil end
end

local function noclipStart()
    if fly.noclipConn then fly.noclipConn:Disconnect() end
    fly.noclipConn = RunService.Stepped:Connect(function()
        if not fly.on or not fly.noclip then return end
        local c = getChar()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
        end
    end)
end

local function noclipStop()
    if fly.noclipConn then fly.noclipConn:Disconnect() fly.noclipConn = nil end
    local c = getChar()
    local root = getRoot()
    if c then
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and (p == root or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "Head") then
                p.CanCollide = true
            end
        end
    end
end

local function makeMovers(root)
    clearMovers()
    local ok = pcall(function()
        local g = Instance.new("BodyGyro")
        g.Name = "NX_FlyGyro"
        g.P = 9e4
        g.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        g.CFrame = root.CFrame
        g.Parent = root
        local v = Instance.new("BodyVelocity")
        v.Name = "NX_FlyVel"
        v.Velocity = Vector3.zero
        v.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        v.Parent = root
        fly.gyro, fly.vel = g, v
    end)
    return ok and fly.gyro ~= nil and fly.vel ~= nil
end

local function switchToCFrame(reason)
    if fly.activeMode == "CFrame" then return end
    clearMovers()
    fly.activeMode = "CFrame"
    setStatus()
    if reason then notify("Fly", "Pindah ke mode CFrame (" .. reason .. ")", "plane", 3) end
end

local currentVel = Vector3.zero

local function stopFly()
    fly.on = false
    if fly.conn then fly.conn:Disconnect() fly.conn = nil end
    clearMovers()
    noclipStop()
    local hum = getHum()
    if hum then pcall(function() hum.PlatformStand = false end) end
    local root = getRoot()
    if root then pcall(function() root.AssemblyLinearVelocity = Vector3.zero end) end
    if fly.mobileGui then fly.mobileGui.Enabled = false end
    fly.vertical = 0
    setStatus()
end

local function startFly()
    local root, hum = getRoot(), getHum()
    if not root or not hum then
        notify("Fly", "Karakter belum ada", "x", 3)
        return false
    end
    if fly.conn then fly.conn:Disconnect() end
    currentVel = Vector3.zero

    if fly.mode == "CFrame" then
        fly.activeMode = "CFrame"
    elseif makeMovers(root) then
        fly.activeMode = "Velocity"
    else
        fly.activeMode = "CFrame"
    end

    pcall(function() hum.PlatformStand = true end)
    fly.on = true
    noclipStart()
    if fly.mobileGui then fly.mobileGui.Enabled = true end
    setStatus()

    fly.conn = RunService.Heartbeat:Connect(function(dt)
        if not fly.on then return end
        local r, h = getRoot(), getHum()
        local cam = workspace.CurrentCamera
        if not r or not h or not cam then return end

        -- Beberapa map mengembalikan PlatformStand / state
        if not h.PlatformStand then pcall(function() h.PlatformStand = true end) end

        local mv = getMoveVector()
        local camCF = cam.CFrame
        local dir = camCF.LookVector * -mv.Z + camCF.RightVector * mv.X + Vector3.new(0, getVertical(), 0)
        if dir.Magnitude > 1 then dir = dir.Unit end
        local target = dir * fly.speed
        currentVel = currentVel:Lerp(target, math.clamp(dt * 12, 0, 1))

        local look = camCF.LookVector

        if fly.activeMode == "Velocity" then
            -- Anti-fly menghapus mover? (mode Auto -> pindah CFrame)
            if not (fly.vel and fly.vel.Parent == r and fly.gyro and fly.gyro.Parent == r) then
                if fly.mode == "Auto" then
                    switchToCFrame("mover dihapus map")
                else
                    if not makeMovers(r) then switchToCFrame("mover diblokir") end
                end
                return
            end
            fly.vel.Velocity = currentVel
            fly.gyro.CFrame = CFrame.new(r.Position, r.Position + look)
        else
            -- Mode CFrame: geser posisi langsung, netralkan gravitasi
            pcall(function()
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
                local pos = r.Position + currentVel * dt
                local flat = Vector3.new(look.X, 0, look.Z)
                if flat.Magnitude < 0.01 then flat = r.CFrame.LookVector * Vector3.new(1, 0, 1) end
                if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
                r.CFrame = CFrame.new(pos, pos + flat.Unit)
            end)
        end
    end)
    return true
end

-- Keyboard (PC): WASD dari ControlModule, naik/turun pakai Space / E dan LeftCtrl / Q
local inputConns = {}
inputConns[#inputConns + 1] = UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    local kc = input.KeyCode
    if kc == Enum.KeyCode.W then fly.keys.w = true
    elseif kc == Enum.KeyCode.A then fly.keys.a = true
    elseif kc == Enum.KeyCode.S then fly.keys.s = true
    elseif kc == Enum.KeyCode.D then fly.keys.d = true
    elseif kc == Enum.KeyCode.Space or kc == Enum.KeyCode.E then fly.keys.up = true
    elseif kc == Enum.KeyCode.LeftControl or kc == Enum.KeyCode.Q then fly.keys.down = true end
end)
inputConns[#inputConns + 1] = UserInputService.InputEnded:Connect(function(input)
    local kc = input.KeyCode
    if kc == Enum.KeyCode.W then fly.keys.w = false
    elseif kc == Enum.KeyCode.A then fly.keys.a = false
    elseif kc == Enum.KeyCode.S then fly.keys.s = false
    elseif kc == Enum.KeyCode.D then fly.keys.d = false
    elseif kc == Enum.KeyCode.Space or kc == Enum.KeyCode.E then fly.keys.up = false
    elseif kc == Enum.KeyCode.LeftControl or kc == Enum.KeyCode.Q then fly.keys.down = false end
end)

-- Mobile: gerak pakai joystick bawaan, cuma tombol NAIK / TURUN
if UserInputService.TouchEnabled then
    pcall(function()
        local old = UiParent:FindFirstChild("NX_FlyMobile")
        if old then old:Destroy() end
        local sg = Instance.new("ScreenGui")
        sg.Name = "NX_FlyMobile"
        sg.ResetOnSpawn = false
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        sg.Enabled = false
        sg.Parent = UiParent

        local holder = Instance.new("Frame")
        holder.Size = UDim2.new(0, 80, 0, 110)
        holder.Position = UDim2.new(1, -95, 0.5, -55)
        holder.BackgroundTransparency = 1
        holder.Parent = sg

        local function mkBtn(text, y, dirVal)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1, 0, 0, 50)
            b.Position = UDim2.new(0, 0, 0, y)
            b.BackgroundColor3 = Color3.fromRGB(180, 30, 50)
            b.BackgroundTransparency = 0.15
            b.Text = text
            b.TextColor3 = Color3.new(1, 1, 1)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 13
            b.AutoButtonColor = true
            b.Parent = holder
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
            local st = Instance.new("UIStroke", b)
            st.Color = Color3.fromRGB(255, 60, 80)
            st.Thickness = 1.5
            b.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
                    fly.vertical = dirVal
                end
            end)
            b.InputEnded:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
                    if fly.vertical == dirVal then fly.vertical = 0 end
                end
            end)
        end
        mkBtn("▲ NAIK", 0, 1)
        mkBtn("▼ TURUN", 58, -1)
        fly.mobileGui = sg
    end)
end

-- ---------- UI ----------
TabFly:Section({ Title = "Fly" })

TabFly:Paragraph({
    Title = "Kontrol",
    Desc = "PC: WASD gerak, Space/E naik, Ctrl/Q turun. Tombol F = on/off fly.\n"
        .. "HP: joystick bawaan untuk gerak, tombol NAIK/TURUN di kanan layar.\n"
        .. "Arah terbang ikut kamera.",
})

FlyStatus = TabFly:Paragraph({ Title = "Status Fly", Desc = "" })

local syncingFly = false
local FlyToggle
FlyToggle = TabFly:Toggle({
    Title = "Fly",
    Desc = "Terbang + noclip",
    Value = false,
    Callback = function(v)
        if syncingFly then return end
        if v then
            if not startFly() then
                syncingFly = true
                pcall(function() FlyToggle:Set(false, false) end)
                syncingFly = false
            end
        else
            stopFly()
        end
    end,
})

local function setFlyToggle(v)
    syncingFly = true
    pcall(function() FlyToggle:Set(v, false) end)
    syncingFly = false
end

TabFly:Slider({
    Title = "Fly Speed",
    Desc = "Kecepatan terbang (maks 500)",
    Step = 5,
    Value = { Min = 10, Max = 500, Default = 50 },
    Callback = function(v)
        fly.speed = tonumber(v) or fly.speed
        setStatus()
    end,
})

TabFly:Dropdown({
    Title = "Mode Fly",
    Desc = "Auto = Velocity, pindah ke CFrame kalau map blokir",
    Values = { "Auto", "Velocity", "CFrame" },
    Value = "Auto",
    Callback = function(v)
        fly.mode = v
        if fly.on then
            stopFly()
            startFly()
        end
        setStatus()
    end,
})

TabFly:Toggle({
    Title = "Noclip saat Fly",
    Desc = "Tembus tembok waktu terbang",
    Value = true,
    Callback = function(v)
        fly.noclip = v
        if not v and fly.on then
            local c = getChar()
            if c then
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") and (p.Name == "HumanoidRootPart" or p.Name:find("Torso") or p.Name == "Head") then
                        p.CanCollide = true
                    end
                end
            end
        end
        setStatus()
    end,
})

TabFly:Paragraph({
    Title = "Kalau tidak bisa terbang",
    Desc = "Pilih Mode Fly = CFrame. Mode ini tidak pakai BodyVelocity/BodyGyro, "
        .. "jadi tetap jalan di map yang anti-fly / menghapus mover.\n"
        .. "Kalau kamu malah ke-kick/teleport balik, berarti map punya anti-cheat server.",
})

-- Tombol F: toggle fly
inputConns[#inputConns + 1] = UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.F then
        if fly.on then
            stopFly()
            setFlyToggle(false)
        else
            if startFly() then setFlyToggle(true) end
        end
    end
end)

-- Respawn: matikan fly supaya tidak nyangkut
inputConns[#inputConns + 1] = LP.CharacterAdded:Connect(function()
    if fly.on then
        stopFly()
        setFlyToggle(false)
        notify("Fly", "Respawn, fly dimatikan", "plane", 3)
    end
end)

setStatus()

pcall(function()
    Window:OnDestroy(function()
        stopFly()
        for _, c in ipairs(inputConns) do pcall(function() c:Disconnect() end) end
        if fly.mobileGui then pcall(function() fly.mobileGui:Destroy() end) end
    end)
end)
end

------------------------------------------------------------------
-- TAB: Info
------------------------------------------------------------------
local TabInfo = Window:Tab({ Title = "Info", Icon = "info" })
TabInfo:Section({ Title = "Dukungan Executor" })
TabInfo:Paragraph({
    Title = "Fungsi Executor",
    Desc = "writefile: " .. mark(hasWriteFile)
        .. "\nappendfile: " .. mark(hasAppendFile)
        .. "\nmakefolder: " .. mark(hasMakeFolder)
        .. "\ndecompile: " .. mark(decompileFn ~= nil)
        .. "\ngethiddenproperty (union): " .. mark(gethiddenFn ~= nil),
})
TabInfo:Section({ Title = "Tentang" })
TabInfo:Paragraph({
    Title = "NX Community",
    Desc = "Map Copier v1.0\nFile hasil copy ada di folder workspace executor kamu.",
})

------------------------------------------------------------------
-- TAB: Pengaturan (ukuran UI & background)
------------------------------------------------------------------
local TabSet = Window:Tab({ Title = "Pengaturan", Icon = "settings" })
TabSet:Section({ Title = "Tampilan" })

TabSet:Slider({
    Title = "Ukuran UI (%)",
    Desc = "Perkecil / perbesar seluruh UI. Bisa juga tarik pojok kanan bawah window.",
    Step = 5,
    Value = { Min = 50, Max = 150, Default = 100 },
    Callback = function(v)
        local n = tonumber(v)
        if n then pcall(function() Window:SetUIScale(n / 100) end) end
    end,
})

TabSet:Slider({
    Title = "Transparansi Background (%)",
    Desc = "0 = foto jelas, 100 = foto hilang",
    Step = 5,
    Value = { Min = 0, Max = 100, Default = math.floor(BG_TRANSPARENCY * 100 + 0.5) },
    Callback = function(v)
        local n = tonumber(v)
        if n then pcall(function() Window:SetBackgroundImageTransparency(n / 100) end) end
    end,
})

TabSet:Button({
    Title = "Ukuran Kecil",
    Desc = "Window 400 x 290",
    Icon = "minimize-2",
    Callback = function()
        pcall(function() Window:SetSize(UDim2.fromOffset(400, 290)) end)
    end,
})

TabSet:Button({
    Title = "Ukuran Lebar",
    Desc = "Window 760 x 480",
    Icon = "maximize-2",
    Callback = function()
        pcall(function() Window:SetSize(UDim2.fromOffset(760, 480)) end)
    end,
})

TabSet:Button({
    Title = "Ukuran Normal",
    Desc = "Window 560 x 400",
    Icon = "rotate-ccw",
    Callback = function()
        pcall(function()
            Window:SetSize(UDim2.fromOffset(560, 400))
            Window:SetUIScale(1)
        end)
    end,
})

------------------------------------------------------------------
-- TAMBAH TAB BARU DI SINI. Contoh:
--
-- local TabBaru = Window:Tab({ Title = "Nama Tab", Icon = "star" })
-- TabBaru:Section({ Title = "Judul Bagian" })
-- TabBaru:Button({
--     Title = "Nama Tombol",
--     Desc = "Keterangan",
--     Callback = function()
--         -- isi fiturnya
--     end,
-- })
-- TabBaru:Toggle({
--     Title = "Nama Toggle",
--     Value = false,
--     Callback = function(state)
--         -- state = true / false
--     end,
-- })
------------------------------------------------------------------

pcall(function() Window:SelectTab(1) end)
