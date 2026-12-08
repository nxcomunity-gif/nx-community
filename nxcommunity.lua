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

-- (dipakai serializer untuk skip GUI sendiri; WindUI ada di CoreGui jadi tidak ikut tersimpan)
local ScreenGui, NotifGui = nil, nil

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
    if inst.Name == "NX_BasecampClone" then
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
        .. "4. Sudah di Puncak? MATIKAN dua-duanya, lalu Copy Map.\n"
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

TabBypass:Button({
    Title = "Matikan Semua (Sudah di Puncak)",
    Desc = "Matikan Bypass V2 + Streaming sekaligus",
    Icon = "power",
    Callback = function()
        if bypassV2On then
            if toggleV2Obj then syncing = true pcall(function() toggleV2Obj:Set(false, false) end) syncing = false end
            setBypassV2(false)
        end
    end,
})

refreshBypassStatus()

pcall(function()
    Window:OnDestroy(function()
        streamingOn = false
        bypassV2On = false
        if bcClone then bcClone:Destroy() end
    end)
end)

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
        .. "\ndecompile: " .. mark(decompileFn ~= nil),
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
