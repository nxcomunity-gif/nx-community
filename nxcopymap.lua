-- https://discord.gg/PEHZVFQSx
-- ███╗   ██╗██╗  ██╗     ██████╗ ██████╗ ███╗   ███╗███╗   ███╗██╗   ██╗███╗   ██╗██╗████████╗██╗   ██╗
-- ████╗  ██║╚██╗██╔╝    ██╔════╝██╔═══██╗████╗ ████║████╗ ████║██║   ██║████╗  ██║██║╚══██╔══╝╚██╗ ██╔╝
-- ██╔██╗ ██║ ╚███╔╝     ██║     ██║   ██║██╔████╔██║██╔████╔██║██║   ██║██╔██╗ ██║██║   ██║    ╚████╔╝ 
-- ██║╚██╗██║ ██╔██╗     ██║     ██║   ██║██║╚██╔╝██║██║╚██╔╝██║██║   ██║██║╚██╗██║██║   ██║     ╚██╔╝  
-- ██║ ╚████║██╔╝ ██╗    ╚██████╗╚██████╔╝██║ ╚═╝ ██║██║ ╚═╝ ██║╚██████╔╝██║ ╚████║██║   ██║      ██║   
-- ╚═╝  ╚═══╝╚═╝  ╚═╝     ╚═════╝ ╚═════╝ ╚═╝     ╚═╝╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═══╝╚═╝   ╚═╝      ╚═╝   
-- NX COMMUNITY | COPY MAP V7.9 (Full NX COMMUNITY Header + Clean lua.expert)
-- ServerStorage (SS) & ServerScriptService (SSS) ikut sebagai service (isinya cuma yang terlihat dari client).
-- Server Script ikut nama & posisinya; source-nya tidak bisa diambil dari client.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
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

local LocalPlayer = Players.LocalPlayer
local FOLDER = "NX Community Copy Map"
local BG_IMAGE_ID = "rbxassetid://96116968066327"
-- Opsi: taruh file gambar (png/jpg) bernama background.png di folder workspace/NX Community Copy Map/
-- maka gambar itu otomatis dipakai sebagai latar (mengalahkan BG_IMAGE_ID).
local BG_IMAGE_FILE = FOLDER .. "/background.png"

----------------------------------------------------------------------
-- KEY SYSTEM (atur di sini)
----------------------------------------------------------------------
local KEYCFG = {
    -- Daftar key yang valid. Tambah / ganti sesukamu.
    KEYS = { "NX-COMMUNITY-2026" },
    -- Opsional: link raw berisi daftar key (1 key per baris), misal raw GitHub / Pastebin.
    -- Kalau diisi, key dari link ini juga dianggap valid. Kosongkan ("") kalau tidak dipakai.
    KEY_URL = "",
    -- Link yang di-copy saat tombol GET KEY ditekan.
    GET_KEY_LINK = "https://discord.gg/PEHZVFQSx",
    -- true = key disimpan, jadi tidak perlu masukin key lagi selama key masih valid.
    SAVE_KEY = true,
    SAVE_FILE = FOLDER .. "/key.txt",
    -- false = tanpa key (semua tab langsung terbuka). Ganti ke true kalau mau pakai key lagi.
    ENABLED = false,
    verified = false,
    onLocked = nil,
}
KEYCFG.verified = not KEYCFG.ENABLED

local envTable = (type(getgenv) == "function" and getgenv()) or _G
local decompileFn = (type(decompile) == "function" and decompile)
    or (envTable and type(envTable.decompile) == "function" and envTable.decompile)
    or nil

local SCRIPT_HEADER = table.concat({
    "-- https://discord.gg/PEHZVFQSx",
    "-- ███╗   ██╗██╗  ██╗     ██████╗ ██████╗ ███╗   ███╗███╗   ███╗██╗   ██╗███╗   ██╗██╗████████╗██╗   ██╗",
    "-- ████╗  ██║╚██╗██╔╝    ██╔════╝██╔═══██╗████╗ ████║████╗ ████║██║   ██║████╗  ██║██║╚══██╔══╝╚██╗ ██╔╝",
    "-- ██╔██╗ ██║ ╚███╔╝     ██║     ██║   ██║██╔████╔██║██╔████╔██║██║   ██║██╔██╗ ██║██║   ██║    ╚████╔╝ ",
    "-- ██║╚██╗██║ ██╔██╗     ██║     ██║   ██║██║╚██╔╝██║██║╚██╔╝██║██║   ██║██║╚██╗██║██║   ██║     ╚██╔╝  ",
    "-- ██║ ╚████║██╔╝ ██╗    ╚██████╗╚██████╔╝██║ ╚═╝ ██║██║ ╚═╝ ██║╚██████╔╝██║ ╚████║██║   ██║      ██║   ",
    "-- ╚═╝  ╚═══╝╚═╝  ╚═╝     ╚═════╝ ╚═════╝ ╚═╝     ╚═╝╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═══╝╚═╝   ╚═╝      ╚═╝   ",
    "",
}, "\n")

----------------------------------------------------------------------
-- IMPORTER CORE (parser RBXL/RBXLX/RBXM/RBXMX + builder + aktivasi)
-- Dibungkus fungsi supaya local-nya tidak menambah batas 200 local script utama.
----------------------------------------------------------------------
local Importer = (function()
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
end)()

-- ===== Parent GUI =====
local parentGui = game:GetService("CoreGui")
if gethui then
    local ok, h = pcall(gethui)
    if ok and typeof(h) == "Instance" then parentGui = h end
end
pcall(function()
    local lama = parentGui:FindFirstChild("NXCopyMapUI")
    if lama then lama:Destroy() end
end)

pcall(function()
    if makefolder and isfolder and not isfolder(FOLDER) then makefolder(FOLDER) end
end)

-- ===== Helper UI (Hitam Putih) =====
local function new(class, props)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        if k ~= "Parent" then o[k] = v end
    end
    o.Parent = props.Parent
    return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = p }) end

-- ===== Palet warna (bisa diganti lewat tab TEMA) =====
local DEFAULT_PALETTE = {
    BG = Color3.fromRGB(8, 8, 8), SIDE = Color3.fromRGB(13, 13, 13),
    PANEL = Color3.fromRGB(28, 28, 28), CARD = Color3.fromRGB(14, 14, 14),
    ACCENT = Color3.fromRGB(255, 255, 255), TEXT = Color3.fromRGB(245, 245, 245),
    DIM = Color3.fromRGB(140, 140, 140), BAD = Color3.fromRGB(175, 175, 175),
}
local THEME_FILE = FOLDER .. "/theme.txt"
local function hsvPalette(h, s)
    return {
        BG = Color3.fromHSV(h, s * 0.55, 0.035),
        SIDE = Color3.fromHSV(h, s * 0.5, 0.055),
        CARD = Color3.fromHSV(h, s * 0.5, 0.065),
        PANEL = Color3.fromHSV(h, s * 0.45, 0.12),
        ACCENT = Color3.fromHSV(h, s, 1),
        TEXT = Color3.fromHSV(h, 0.05, 0.97),
        DIM = Color3.fromHSV(h, 0.14, 0.58),
        BAD = Color3.fromHSV(h, 0.1, 0.74),
    }
end
local savedH, savedS
pcall(function()
    if isfile and readfile and isfile(THEME_FILE) then
        local a, b = tostring(readfile(THEME_FILE)):match("([%d%.]+)%s+([%d%.]+)")
        if a and b then savedH, savedS = tonumber(a), tonumber(b) end
    end
end)
if savedH and savedS then
    savedH, savedS = math.clamp(savedH, 0, 1), math.clamp(savedS, 0.1, 1)
end
local PAL = (savedH and savedS) and hsvPalette(savedH, savedS) or DEFAULT_PALETTE
local BG, SIDE, PANEL, CARD, ACCENT, TEXT, DIM, BAD = PAL.BG, PAL.SIDE, PAL.PANEL, PAL.CARD, PAL.ACCENT, PAL.TEXT, PAL.DIM, PAL.BAD
local INK = BG
local GOOD = ACCENT

local UI_W, UI_H = 560, 356

local gui = new("ScreenGui", {
    Name = "NXCopyMapUI", ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parentGui,
})

local function makeDraggable(handle, target)
    local dragging, startPos, startInput
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput = true, target.Position, i.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

local main = new("Frame", {
    Size = UDim2.fromOffset(UI_W, UI_H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = gui,
})
corner(main, 16)
new("UIStroke", { Color = ACCENT, Thickness = 1.2, Transparency = 0.6, Parent = main })
new("UIGradient", {
    Color = ColorSequence.new(BG:Lerp(Color3.new(1, 1, 1), 0.09), BG:Lerp(Color3.new(0, 0, 0), 0.5)),
    Rotation = 35, Parent = main,
})

-- ===== Latar gambar =====
local bgImage = new("ImageLabel", {
    Name = "NXBackgroundImage",
    Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0),
    BackgroundTransparency = 1, Image = BG_IMAGE_ID, ImageTransparency = 0.55,
    ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Parent = main,
})
corner(bgImage, 16)
pcall(function()
    if getcustomasset and isfile and isfile(BG_IMAGE_FILE) then
        bgImage.Image = getcustomasset(BG_IMAGE_FILE)
    end
end)

-- ===== Dekorasi bawaan (tanpa aset, supaya tidak polos walau gambar gagal dimuat) =====
local function lightBand(cx, cy, w, h, rot, alpha)
    local f = new("Frame", {
        Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(cx, cy), Rotation = rot,
        BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 0, Parent = main,
    })
    new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, alpha),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = f,
    })
    return f
end
lightBand(0.60, 0.42, 900, 170, -28, 0.90)
lightBand(0.82, 0.66, 900, 60, -28, 0.94)
lightBand(0.30, 0.20, 900, 36, -28, 0.95)
new("TextLabel", {
    Name = "NXWatermark",
    Size = UDim2.fromOffset(300, 190), AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, 24, 1, 34), BackgroundTransparency = 1,
    Text = "NX", Font = Enum.Font.GothamBlack, TextSize = 170,
    TextColor3 = ACCENT, TextTransparency = 0.93, ZIndex = 0, Parent = main,
})

-- Skala otomatis biar muat di layar HP
local uiScale = new("UIScale", { Parent = main })
pcall(function()
    local vp = Workspace.CurrentCamera.ViewportSize
    uiScale.Scale = math.clamp(math.min((vp.X - 24) / UI_W, (vp.Y - 24) / UI_H), 0.5, 1)
end)

-- Area drag (bagian atas jendela)
local title = new("Frame", {
    Size = UDim2.new(1, -80, 0, 60), BackgroundTransparency = 1, ZIndex = 2, Parent = main,
})
makeDraggable(title, main)

-- ===== Sidebar =====
local sidebar = new("Frame", {
    Size = UDim2.fromOffset(160, UI_H - 16), Position = UDim2.fromOffset(8, 8),
    BackgroundColor3 = SIDE, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 2, Parent = main,
})
corner(sidebar, 12)
new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.88, Parent = sidebar })

local logo = new("Frame", {
    Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(12, 12),
    BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = sidebar,
})
corner(logo, 10)
new("TextLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "NX",
    Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = INK, Parent = logo,
})
new("TextLabel", {
    Size = UDim2.new(1, -62, 0, 16), Position = UDim2.fromOffset(56, 13),
    BackgroundTransparency = 1, Text = "NX COMMUNITY",
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = sidebar,
})
new("TextLabel", {
    Size = UDim2.new(1, -62, 0, 14), Position = UDim2.fromOffset(56, 30),
    BackgroundTransparency = 1, Text = "Copy Map V8.1",
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Left, Parent = sidebar,
})

local tabsHolder = new("Frame", {
    Size = UDim2.new(1, -16, 1, -130), Position = UDim2.fromOffset(8, 62),
    BackgroundTransparency = 1, Parent = sidebar,
})
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabsHolder })

-- Kartu user di bawah sidebar
local userCard = new("Frame", {
    Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 1, -56),
    BackgroundColor3 = CARD, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = sidebar,
})
corner(userCard, 10)
local avatarImg = new("ImageLabel", {
    Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(8, 8),
    BackgroundColor3 = PANEL, BorderSizePixel = 0,
    Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100",
    Parent = userCard,
})
corner(avatarImg, 16)
new("TextLabel", {
    Size = UDim2.new(1, -52, 0, 16), Position = UDim2.fromOffset(46, 8),
    BackgroundTransparency = 1, Text = LocalPlayer.DisplayName,
    Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    Parent = userCard,
})
new("TextLabel", {
    Size = UDim2.new(1, -52, 0, 14), Position = UDim2.fromOffset(46, 24),
    BackgroundTransparency = 1, Text = "@" .. LocalPlayer.Name,
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    Parent = userCard,
})

-- ===== Header konten + tombol jendela =====
local pageTitle = new("TextLabel", {
    Size = UDim2.fromOffset(300, 20), Position = UDim2.fromOffset(176, 12),
    BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold,
    TextSize = 15, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = main,
})
local pageInfo = new("TextLabel", {
    Size = UDim2.fromOffset(300, 26), Position = UDim2.fromOffset(176, 34),
    BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham,
    TextSize = 10, TextColor3 = DIM, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2, Parent = main,
})

local function windowBtn(text, xOff)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, xOff, 0, 10),
        BackgroundColor3 = PANEL, Text = text, Font = Enum.Font.GothamBold,
        TextSize = 14, TextColor3 = TEXT, AutoButtonColor = true, ZIndex = 3, Parent = main,
    })
    corner(b, 8)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = b })
    return b
end
local closeBtn = windowBtn("X", -38)
local miniBtn  = windowBtn("-", -70)

-- ===== Sistem tab =====
-- Tambah tab baru nanti cukup:
--   local page = makeTab("nama", "LABEL TAB", "Judul Halaman", "Keterangan singkat")
-- lalu isi `page` dengan UI-nya.
local tabs, pages = {}, {}
local function selectTab(name)
    if not KEYCFG.verified and name ~= "key" then
        if KEYCFG.onLocked then KEYCFG.onLocked() end
        return
    end
    if KEYCFG.verified and name == "key" then return end
    for n, t in pairs(tabs) do
        local on = (n == name)
        t.btn.BackgroundTransparency = on and 0 or 1
        t.btn.TextColor3 = on and TEXT or DIM
        t.ind.Visible = on
        pages[n].Visible = on
    end
    if tabs[name] then
        pageTitle.Text = tabs[name].title
        pageInfo.Text = tabs[name].info
    end
end
local tabOrder = 0
local function makeTab(name, label, titleText, infoText)
    tabOrder += 1
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = PANEL, BackgroundTransparency = 1,
        Text = label, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
        LayoutOrder = tabOrder, Parent = tabsHolder,
    })
    corner(btn, 9)
    new("UIPadding", { PaddingLeft = UDim.new(0, 16), Parent = btn })
    local ind = new("Frame", {
        Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, -12, 0.5, -8),
        BackgroundColor3 = ACCENT, BorderSizePixel = 0, Visible = false, Parent = btn,
    })
    corner(ind, 2)
    local page = new("Frame", {
        Size = UDim2.fromOffset(376, 284), Position = UDim2.fromOffset(176, 64),
        BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = main,
    })
    tabs[name] = { btn = btn, ind = ind, title = titleText, info = infoText }
    pages[name] = page
    if name ~= "key" and not KEYCFG.verified then
        btn.Visible = false
    end
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    return page
end

local function makeCard(parent, y, h, label)
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, y),
        BackgroundColor3 = CARD, BackgroundTransparency = 0.22, BorderSizePixel = 0, Parent = parent,
    })
    corner(f, 12)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.85, Parent = f })
    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, 8),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
        Parent = f,
    })
    return f
end

-- ===== Tab: KEY (wajib verifikasi dulu) =====
if KEYCFG.ENABLED then
    local keyPage = makeTab("key", "KEY", "VERIFIKASI KEY",
        "Masukkan key untuk membuka semua tab. Belum punya key? Tekan GET KEY.")

    local keyCard = makeCard(keyPage, 0, 150, "MASUKKAN KEY")
    local box = new("TextBox", {
        Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 32),
        BackgroundColor3 = PANEL, Text = "", PlaceholderText = "Tempel key di sini...",
        PlaceholderColor3 = DIM, ClearTextOnFocus = false, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = TEXT, Parent = keyCard,
    })
    corner(box, 8)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.75, Parent = box })

    local verBtn = new("TextButton", {
        Size = UDim2.new(0.5, -16, 0, 34), Position = UDim2.fromOffset(12, 78),
        BackgroundColor3 = ACCENT, Text = "VERIFIKASI", Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = INK, AutoButtonColor = true, Parent = keyCard,
    })
    corner(verBtn, 10)
    local getBtn = new("TextButton", {
        Size = UDim2.new(0.5, -16, 0, 34), Position = UDim2.new(0.5, 4, 0, 78),
        BackgroundColor3 = PANEL, Text = "GET KEY", Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = TEXT, AutoButtonColor = true, Parent = keyCard,
    })
    corner(getBtn, 10)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.75, Parent = getBtn })

    local keyStatus = new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 116),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
        TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
        Text = "Tab lain muncul setelah key benar.", Parent = keyCard,
    })
    local function setKeyStatus(t, warna)
        keyStatus.Text = t
        keyStatus.TextColor3 = warna or DIM
    end

    local infoCard = makeCard(keyPage, 158, 96, "INFO")
    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 60), Position = UDim2.fromOffset(12, 28),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        Text = "1. Tekan GET KEY, link Discord otomatis ter-copy.\n2. Ambil key di Discord, tempel di kotak atas.\n3. Tekan VERIFIKASI. Setelah benar, semua tab terbuka dan tab KEY dikunci.",
        Parent = infoCard,
    })

    KEYCFG.onLocked = function()
        setKeyStatus("Verifikasi key dulu.", BAD)
    end

    local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

    local remoteKeys
    local function getValidKeys()
        local list = {}
        for _, k in ipairs(KEYCFG.KEYS) do list[#list + 1] = trim(k) end
        if KEYCFG.KEY_URL ~= "" then
            if not remoteKeys then
                remoteKeys = {}
                pcall(function()
                    local body = game:HttpGet(KEYCFG.KEY_URL)
                    for line in tostring(body):gmatch("[^\r\n]+") do
                        local k = trim(line)
                        if k ~= "" then remoteKeys[#remoteKeys + 1] = k end
                    end
                end)
            end
            for _, k in ipairs(remoteKeys) do list[#list + 1] = k end
        end
        return list
    end

    local function isValidKey(input)
        input = trim(input)
        if input == "" then return false end
        for _, k in ipairs(getValidKeys()) do
            if k ~= "" and input == k then return true end
        end
        return false
    end

    local function unlock()
        KEYCFG.verified = true
        for n, t in pairs(tabs) do
            if n ~= "key" then
                t.btn.Visible = true
            end
        end
        local kt = tabs.key
        kt.btn.Text = "KEY  (TERVERIFIKASI)"
        kt.btn.TextTransparency = 0.6
        kt.btn.Active = false
        kt.btn.AutoButtonColor = false
        box.TextEditable = false
        verBtn.Active = false
        verBtn.AutoButtonColor = false
        verBtn.Text = "TERVERIFIKASI"
        setKeyStatus("Key benar! Semua tab sudah terbuka.", GOOD)
        selectTab("copy")
    end

    local checking = false
    verBtn.MouseButton1Click:Connect(function()
        if KEYCFG.verified or checking then return end
        checking = true
        verBtn.Text = "MENGECEK..."
        task.spawn(function()
            local input = box.Text
            local ok = isValidKey(input)
            checking = false
            if ok then
                if KEYCFG.SAVE_KEY and writefile then
                    pcall(writefile, KEYCFG.SAVE_FILE, trim(input))
                end
                unlock()
            else
                verBtn.Text = "VERIFIKASI"
                setKeyStatus("Key salah. Cek lagi atau tekan GET KEY.", BAD)
            end
        end)
    end)

    getBtn.MouseButton1Click:Connect(function()
        local copied = false
        if setclipboard then copied = pcall(setclipboard, KEYCFG.GET_KEY_LINK) end
        if copied then
            setKeyStatus("Link ter-copy: " .. KEYCFG.GET_KEY_LINK, GOOD)
        else
            setKeyStatus("Buka link ini: " .. KEYCFG.GET_KEY_LINK, TEXT)
        end
    end)

    KEYCFG.tryAutoLogin = function()
        if not KEYCFG.SAVE_KEY then return false end
        local saved
        pcall(function()
            if isfile and readfile and isfile(KEYCFG.SAVE_FILE) then saved = readfile(KEYCFG.SAVE_FILE) end
        end)
        if saved and isValidKey(saved) then
            box.Text = trim(saved)
            unlock()
            return true
        end
        return false
    end
end

-- ===== Tab: COPY MAP =====
local copyPage = makeTab("copy", "COPY MAP", "COPY MAP",
    "Semua ikut otomatis, tidak perlu pilih apa-apa. Di BC: RENDER DARI BC, lalu MULAI COPY.")

local optCard  = makeCard(copyPage, 0, 104, "FORMAT & OPSI")
local progCard = makeCard(copyPage, 112, 172, "PROGRESS")

local selectedFormat = ".rbxl"
local fmtRow = new("Frame", {
    Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 30),
    BackgroundTransparency = 1, Parent = optCard,
})

local btnRbxm = new("TextButton", {
    Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = PANEL, Text = ".RBXM (Model)",
    Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = DIM,
    AutoButtonColor = true, Parent = fmtRow,
})
corner(btnRbxm, 8)

local btnRbxl = new("TextButton", {
    Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0),
    BackgroundColor3 = ACCENT, Text = ".RBXL (Map)",
    Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = INK,
    AutoButtonColor = true, Parent = fmtRow,
})
corner(btnRbxl, 8)
new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = btnRbxl })

local function refreshFormatButtons()
    if selectedFormat == ".rbxm" then
        btnRbxm.BackgroundColor3 = ACCENT
        btnRbxm.TextColor3 = INK
        btnRbxl.BackgroundColor3 = PANEL
        btnRbxl.TextColor3 = DIM
    else
        btnRbxl.BackgroundColor3 = ACCENT
        btnRbxl.TextColor3 = INK
        btnRbxm.BackgroundColor3 = PANEL
        btnRbxm.TextColor3 = DIM
    end
end

btnRbxm.MouseButton1Click:Connect(function()
    selectedFormat = ".rbxm"
    refreshFormatButtons()
end)
btnRbxl.MouseButton1Click:Connect(function()
    selectedFormat = ".rbxl"
    refreshFormatButtons()
end)

-- Toggle Decompile
local decompileEnabled = (decompileFn ~= nil)
local decRow = new("TextButton", {
    Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 66),
    BackgroundColor3 = PANEL, Text = "", AutoButtonColor = false, Parent = optCard,
})
corner(decRow, 8)
new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = decRow })

new("TextLabel", {
    Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
    TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    Text = decompileFn and "Decompile LocalScript & ModuleScript" or "Decompile (Tidak terdeteksi di executor)",
    Parent = decRow,
})

local decBadge = new("TextLabel", {
    Size = UDim2.fromOffset(42, 20), Position = UDim2.new(1, -50, 0.5, -10),
    BackgroundColor3 = BG, Font = Enum.Font.GothamBold, TextSize = 10,
    TextColor3 = DIM, Text = "OFF", Parent = decRow,
})
corner(decBadge, 6)

local function refreshDecBadge()
    decBadge.Text = decompileEnabled and "ON" or "OFF"
    decBadge.TextColor3 = decompileEnabled and INK or DIM
    decBadge.BackgroundColor3 = decompileEnabled and ACCENT or BG
end
refreshDecBadge()

decRow.MouseButton1Click:Connect(function()
    if not decompileFn then return end
    decompileEnabled = not decompileEnabled
    refreshDecBadge()
end)

-- Progress
local pctLabel = new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 24),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 32,
    TextColor3 = TEXT, Text = "0%", Parent = progCard,
})

local barBack = new("Frame", {
    Size = UDim2.new(1, -24, 0, 10), Position = UDim2.fromOffset(12, 68),
    BackgroundColor3 = PANEL, BorderSizePixel = 0, Parent = progCard,
})
corner(barBack, 5)
local barFill = new("Frame", {
    Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT,
    BorderSizePixel = 0, Parent = barBack,
})
corner(barFill, 5)

local status = new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 44), Position = UDim2.fromOffset(12, 84),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
    TextColor3 = DIM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Top,
    Text = "Di BC: tekan RENDER DARI BC, tunggu selesai, lalu MULAI COPY.",
    Parent = progCard,
})

local resetBtn = new("TextButton", {
    Size = UDim2.fromOffset(80, 32), Position = UDim2.fromOffset(12, 132),
    BackgroundColor3 = PANEL, Text = "RESET", Font = Enum.Font.GothamBold,
    TextSize = 11, TextColor3 = TEXT, AutoButtonColor = true, Parent = progCard,
})
corner(resetBtn, 10)
new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.75, Parent = resetBtn })

local renderBtn = new("TextButton", {
    Size = UDim2.fromOffset(120, 32), Position = UDim2.fromOffset(98, 132),
    BackgroundColor3 = PANEL, Text = "RENDER DARI BC", Font = Enum.Font.GothamBold,
    TextSize = 11, TextColor3 = TEXT, AutoButtonColor = true, Parent = progCard,
})
corner(renderBtn, 10)
new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.75, Parent = renderBtn })

local startBtn = new("TextButton", {
    Size = UDim2.new(1, -236, 0, 32), Position = UDim2.fromOffset(224, 132),
    BackgroundColor3 = ACCENT, Text = "MULAI COPY", Font = Enum.Font.GothamBold,
    TextSize = 13, TextColor3 = INK, AutoButtonColor = true, Parent = progCard,
})
corner(startBtn, 10)

-- ===== Tab: IMPORTER =====
do
    local impPage = makeTab("importer", "IMPORTER", "IMPORTER",
        "Import .rbxm .rbxl .rbxmx .rbxlx dari folder workspace executor. SCAN, pilih file, lalu IMPORT.")

    local files, rows, selected = {}, {}, nil
    local importing, scanning = false, false

    local countLbl = new("TextLabel", {
        Size = UDim2.new(1, -96, 0, 28), BackgroundTransparency = 1, Text = "0 FILE",
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = impPage,
    })
    local scanBtn = new("TextButton", {
        Size = UDim2.fromOffset(88, 28), Position = UDim2.new(1, -88, 0, 0),
        BackgroundColor3 = PANEL, Text = "SCAN", Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = TEXT, AutoButtonColor = true, Parent = impPage,
    })
    corner(scanBtn, 8)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.75, Parent = scanBtn })

    local listCard = new("Frame", {
        Size = UDim2.new(1, 0, 0, 150), Position = UDim2.fromOffset(0, 34),
        BackgroundColor3 = CARD, BackgroundTransparency = 0.22, BorderSizePixel = 0, Parent = impPage,
    })
    corner(listCard, 12)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.85, Parent = listCard })

    local list = new("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = DIM, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = listCard,
    })
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

    local emptyLbl = new("TextLabel", {
        Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1, Text = "Belum ada file.\nTekan SCAN untuk mencari file di workspace.",
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM, TextWrapped = true, Parent = listCard,
    })

    local impBarBack = new("Frame", {
        Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromOffset(0, 192),
        BackgroundColor3 = PANEL, BorderSizePixel = 0, Parent = impPage,
    })
    corner(impBarBack, 4)
    local impBarFill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = impBarBack,
    })
    corner(impBarFill, 4)

    local impStatus = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 204),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
        TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
        Text = "Pilih file lalu tekan IMPORT.", Parent = impPage,
    })
    local impBtn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 244),
        BackgroundColor3 = ACCENT, Text = "IMPORT", Font = Enum.Font.GothamBold,
        TextSize = 13, TextColor3 = INK, AutoButtonColor = true, Parent = impPage,
    })
    corner(impBtn, 10)

    local function setImpStatus(t, warna)
        impStatus.Text = tostring(t)
        impStatus.TextColor3 = warna or DIM
    end

    Importer.setProgressCB(function(v, msg)
        impBarFill.Size = UDim2.fromScale(math.clamp(tonumber(v) or 0, 0, 1), 1)
        if msg then setImpStatus(msg, DIM) end
    end)

    local function selectRow(i)
        selected = i
        for n, r in ipairs(rows) do
            local on = (n == i)
            r.btn.BackgroundColor3 = on and ACCENT or PANEL
            r.name.TextColor3 = on and INK or TEXT
            r.sub.TextColor3 = on and INK or DIM
            r.badge.BackgroundColor3 = on and INK or BG
            r.badge.TextColor3 = TEXT
        end
    end

    local function populate(results)
        for _, r in ipairs(rows) do r.btn:Destroy() end
        rows, files, selected = {}, results, nil
        emptyLbl.Visible = (#results == 0)
        countLbl.Text = #results .. " FILE"
        for i, info in ipairs(results) do
            local btn = new("TextButton", {
                Size = UDim2.new(1, -4, 0, 38), BackgroundColor3 = PANEL, Text = "",
                AutoButtonColor = false, LayoutOrder = i, Parent = list,
            })
            corner(btn, 8)
            local nameL = new("TextLabel", {
                Size = UDim2.new(1, -72, 0, 16), Position = UDim2.fromOffset(10, 5),
                BackgroundTransparency = 1, Text = tostring(info.name), Font = Enum.Font.GothamBold,
                TextSize = 11, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
            })
            local subL = new("TextLabel", {
                Size = UDim2.new(1, -72, 0, 13), Position = UDim2.fromOffset(10, 21),
                BackgroundTransparency = 1, Text = tostring(info.size or "-"), Font = Enum.Font.Gotham,
                TextSize = 9, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = btn,
            })
            local badge = new("TextLabel", {
                Size = UDim2.fromOffset(46, 18), Position = UDim2.new(1, -54, 0.5, -9),
                BackgroundColor3 = BG, Text = tostring(info.ftype), Font = Enum.Font.GothamBold,
                TextSize = 9, TextColor3 = TEXT, Parent = btn,
            })
            corner(badge, 5)
            rows[i] = { btn = btn, name = nameL, sub = subL, badge = badge }
            btn.MouseButton1Click:Connect(function() selectRow(i) end)
        end
    end

    scanBtn.MouseButton1Click:Connect(function()
        if scanning or importing then return end
        if type(listfiles) ~= "function" then
            setImpStatus("listfiles tidak tersedia di executor ini.", BAD)
            return
        end
        scanning = true
        scanBtn.Text = "..."
        setImpStatus("Memindai folder workspace...", DIM)
        task.spawn(function()
            local ok, res = pcall(Importer.scanAllSupported)
            scanBtn.Text = "SCAN"
            scanning = false
            if not ok then
                setImpStatus("Scan gagal: " .. tostring(res), BAD)
                return
            end
            populate(res)
            setImpStatus(("Scan selesai: %d file ditemukan."):format(#res), GOOD)
        end)
    end)

    impBtn.MouseButton1Click:Connect(function()
        if importing or scanning then return end
        local info = selected and files[selected]
        if not info then
            setImpStatus("Belum ada file dipilih.", BAD)
            return
        end
        importing = true
        impBtn.Text = "MENGIMPOR..."
        impBtn.BackgroundColor3 = PANEL
        impBtn.TextColor3 = TEXT
        impBarFill.Size = UDim2.fromScale(0, 1)
        setImpStatus("Mengimpor " .. tostring(info.name) .. "...", DIM)
        task.spawn(function()
            local ok, message, root = false, "", nil
            local okCall, errCall = pcall(function()
                if info.ftype == "RBXM" then
                    ok, message, root = Importer.importRBXM(info)
                else
                    ok, message, root = Importer.importRBXL(info)
                    if ok then
                        impBtn.Text = "MENGAKTIFKAN..."
                        ok, message = Importer.activateImportRoot(root)
                    end
                end
            end)
            if not okCall then ok, message = false, errCall end
            importing = false
            impBtn.BackgroundColor3 = ACCENT
            impBtn.TextColor3 = INK
            if ok then
                impBarFill.Size = UDim2.fromScale(1, 1)
                impBtn.Text = "SELESAI - IMPORT LAGI"
                setImpStatus(message, GOOD)
            else
                impBtn.Text = "COBA LAGI"
                setImpStatus("Gagal: " .. tostring(message), BAD)
            end
        end)
    end)
end

-- ===== Tab: FLY (fly + noclip + atur speed) =====
do
    local flyPage = makeTab("fly", "FLY", "FLY & NOCLIP",
        "WASD gerak, Space naik, Ctrl/Shift turun. Noclip tanpa Fly = tembus lantai (jatuh).")

    local MIN_SPEED, MAX_SPEED = 10, 500
    local flying, noclipOn = false, false
    local flySpeed = 50
    local bodyGyro, bodyVel, flyConn, noclipConn
    local keys = { w = false, a = false, s = false, d = false, up = false, down = false }
    local conns = {}
    local savedCollide = setmetatable({}, { __mode = "k" })
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local mobileFrames = {}

    local function getRoot()
        local c = LocalPlayer.Character
        return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso"))
    end
    local function getHum()
        local c = LocalPlayer.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end

    -- ===== UI =====
    local togCard = makeCard(flyPage, 0, 112, "KONTROL")
    local spdCard = makeCard(flyPage, 120, 124, "KECEPATAN FLY (MAX 500)")

    local function makeToggleRow(y, text, onClick)
        local row = new("TextButton", {
            Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, y),
            BackgroundColor3 = PANEL, Text = "", AutoButtonColor = false, Parent = togCard,
        })
        corner(row, 8)
        new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = row })
        new("TextLabel", {
            Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(10, 0),
            BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 11,
            TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
        })
        local badge = new("TextLabel", {
            Size = UDim2.fromOffset(42, 20), Position = UDim2.new(1, -50, 0.5, -10),
            BackgroundColor3 = BG, Font = Enum.Font.GothamBold, TextSize = 10,
            TextColor3 = DIM, Text = "OFF", Parent = row,
        })
        corner(badge, 6)
        row.MouseButton1Click:Connect(onClick)
        return function(on)
            badge.Text = on and "ON" or "OFF"
            badge.TextColor3 = on and INK or DIM
            badge.BackgroundColor3 = on and ACCENT or BG
        end
    end

    local setFlyBadge, setNoclipBadge

    -- ===== Noclip =====
    local function setNoclip(on)
        noclipOn = on
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        if on then
            noclipConn = RunService.Stepped:Connect(function()
                local c = LocalPlayer.Character
                if not c then return end
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") and p.CanCollide then
                        savedCollide[p] = true
                        p.CanCollide = false
                    end
                end
            end)
        else
            for p in pairs(savedCollide) do
                if p.Parent then pcall(function() p.CanCollide = true end) end
                savedCollide[p] = nil
            end
        end
        if setNoclipBadge then setNoclipBadge(on) end
    end

    -- ===== Fly =====
    local function showMobile(v)
        for _, f in ipairs(mobileFrames) do f.Visible = v end
    end

    local function stopFly()
        flying = false
        if flyConn then flyConn:Disconnect() flyConn = nil end
        if bodyGyro then bodyGyro:Destroy() bodyGyro = nil end
        if bodyVel then bodyVel:Destroy() bodyVel = nil end
        local hum = getHum()
        if hum then hum.PlatformStand = false end
        for k in pairs(keys) do keys[k] = false end
        showMobile(false)
        if setFlyBadge then setFlyBadge(false) end
    end

    local function startFly()
        local root, hum = getRoot(), getHum()
        if not root or not hum then return end
        if flying then stopFly() end
        hum.PlatformStand = true

        bodyGyro = Instance.new("BodyGyro")
        bodyGyro.P = 9e4
        bodyGyro.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
        bodyGyro.CFrame = root.CFrame
        bodyGyro.Parent = root

        bodyVel = Instance.new("BodyVelocity")
        bodyVel.Velocity = Vector3.zero
        bodyVel.MaxForce = Vector3.new(9e5, 9e5, 9e5)
        bodyVel.Parent = root

        flying = true
        showMobile(true)
        if setFlyBadge then setFlyBadge(true) end

        flyConn = RunService.Heartbeat:Connect(function()
            local r = getRoot()
            local cam = Workspace.CurrentCamera
            if not flying or not r or not cam or not bodyVel or not bodyGyro then return end
            local dir = Vector3.zero
            if keys.w then dir += cam.CFrame.LookVector end
            if keys.s then dir -= cam.CFrame.LookVector end
            if keys.a then dir -= cam.CFrame.RightVector end
            if keys.d then dir += cam.CFrame.RightVector end
            if keys.up then dir += Vector3.new(0, 1, 0) end
            if keys.down then dir -= Vector3.new(0, 1, 0) end
            local target = Vector3.zero
            if dir.Magnitude > 0 then target = dir.Unit * flySpeed end
            bodyVel.Velocity = bodyVel.Velocity:Lerp(target, 0.3)
            bodyGyro.CFrame = bodyGyro.CFrame:Lerp(CFrame.new(r.Position, r.Position + cam.CFrame.LookVector), 0.2)
        end)
    end

    setFlyBadge = makeToggleRow(30, "FLY  (terbang bebas)", function()
        if flying then stopFly() else startFly() end
    end)
    setNoclipBadge = makeToggleRow(70, "NOCLIP  (tembus tembok)", function()
        setNoclip(not noclipOn)
    end)

    -- ===== Kecepatan =====
    local speedVal = new("TextLabel", {
        Size = UDim2.new(1, -120, 0, 30), Position = UDim2.fromOffset(60, 26),
        BackgroundTransparency = 1, Text = tostring(flySpeed), Font = Enum.Font.GothamBlack,
        TextSize = 24, TextColor3 = TEXT, Parent = spdCard,
    })
    local track = new("Frame", {
        Size = UDim2.new(1, -24, 0, 8), Position = UDim2.fromOffset(12, 68),
        BackgroundColor3 = PANEL, BorderSizePixel = 0, Parent = spdCard,
    })
    corner(track, 4)
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = track,
    })
    corner(fill, 4)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = track,
    })
    corner(knob, 8)

    local presetBtns = {}
    local function setSpeed(v)
        flySpeed = math.clamp(math.floor((tonumber(v) or flySpeed) + 0.5), MIN_SPEED, MAX_SPEED)
        speedVal.Text = tostring(flySpeed)
        local ratio = (flySpeed - MIN_SPEED) / (MAX_SPEED - MIN_SPEED)
        fill.Size = UDim2.fromScale(ratio, 1)
        knob.Position = UDim2.fromScale(ratio, 0.5)
        for val, b in pairs(presetBtns) do
            local on = (val == flySpeed)
            b.BackgroundColor3 = on and ACCENT or PANEL
            b.TextColor3 = on and INK or DIM
        end
    end

    local function stepBtn(text, xOff, delta)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(40, 30), Position = xOff,
            BackgroundColor3 = PANEL, Text = text, Font = Enum.Font.GothamBold, TextSize = 18,
            TextColor3 = TEXT, AutoButtonColor = true, Parent = spdCard,
        })
        corner(b, 8)
        new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = b })
        b.MouseButton1Click:Connect(function() setSpeed(flySpeed + delta) end)
    end
    stepBtn("-", UDim2.fromOffset(12, 26), -10)
    stepBtn("+", UDim2.new(1, -52, 0, 26), 10)

    -- Slider: tarik untuk mengatur speed
    local sliding = false
    local function slideTo(posX)
        local ratio = math.clamp((posX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        setSpeed(MIN_SPEED + ratio * (MAX_SPEED - MIN_SPEED))
    end
    local hit = new("TextButton", {
        Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 59),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3, Parent = spdCard,
    })
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            slideTo(i.Position.X)
        end
    end)
    conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
        if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            slideTo(i.Position.X)
        end
    end)
    conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)

    -- Preset cepat
    local presetRow = new("Frame", {
        Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 92),
        BackgroundTransparency = 1, Parent = spdCard,
    })
    for idx, val in ipairs({ 25, 50, 100, 250, 500 }) do
        local b = new("TextButton", {
            Size = UDim2.new(0.2, -4, 1, 0), Position = UDim2.new((idx - 1) * 0.2, 2, 0, 0),
            BackgroundColor3 = PANEL, Text = tostring(val), Font = Enum.Font.GothamBold, TextSize = 10,
            TextColor3 = DIM, AutoButtonColor = true, Parent = presetRow,
        })
        corner(b, 6)
        presetBtns[val] = b
        b.MouseButton1Click:Connect(function() setSpeed(val) end)
    end
    setSpeed(flySpeed)

    -- ===== Input keyboard (PC) =====
    local function keyFor(code)
        if code == Enum.KeyCode.W then return "w"
        elseif code == Enum.KeyCode.A then return "a"
        elseif code == Enum.KeyCode.S then return "s"
        elseif code == Enum.KeyCode.D then return "d"
        elseif code == Enum.KeyCode.Space then return "up"
        elseif code == Enum.KeyCode.LeftControl or code == Enum.KeyCode.LeftShift then return "down" end
        return nil
    end
    conns[#conns + 1] = UIS.InputBegan:Connect(function(input, processed)
        if processed or not flying then return end
        local k = keyFor(input.KeyCode)
        if k then keys[k] = true end
    end)
    conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
        local k = keyFor(input.KeyCode)
        if k then keys[k] = false end
    end)

    -- ===== Tombol layar (HP) =====
    if isMobile then
        local function holdBtn(parent, text, pos, size, key)
            local b = new("TextButton", {
                Size = size, Position = pos, BackgroundColor3 = PANEL, BackgroundTransparency = 0.15,
                Text = text, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT,
                AutoButtonColor = true, Parent = parent,
            })
            corner(b, 12)
            new("UIStroke", { Color = ACCENT, Thickness = 1.2, Transparency = 0.5, Parent = b })
            b.MouseButton1Down:Connect(function() keys[key] = true end)
            b.MouseButton1Up:Connect(function() keys[key] = false end)
            b.MouseLeave:Connect(function() keys[key] = false end)
            return b
        end
        local dpad = new("Frame", {
            Size = UDim2.fromOffset(150, 110), Position = UDim2.new(0, 12, 1, -125),
            BackgroundTransparency = 1, Visible = false, Parent = gui,
        })
        holdBtn(dpad, "^", UDim2.fromOffset(50, 0), UDim2.fromOffset(50, 50), "w")
        holdBtn(dpad, "<", UDim2.fromOffset(0, 55), UDim2.fromOffset(50, 50), "a")
        holdBtn(dpad, "v", UDim2.fromOffset(50, 55), UDim2.fromOffset(50, 50), "s")
        holdBtn(dpad, ">", UDim2.fromOffset(100, 55), UDim2.fromOffset(50, 50), "d")
        local ud = new("Frame", {
            Size = UDim2.fromOffset(86, 110), Position = UDim2.new(1, -98, 1, -125),
            BackgroundTransparency = 1, Visible = false, Parent = gui,
        })
        holdBtn(ud, "NAIK", UDim2.fromOffset(0, 0), UDim2.fromOffset(86, 50), "up")
        holdBtn(ud, "TURUN", UDim2.fromOffset(0, 55), UDim2.fromOffset(86, 50), "down")
        mobileFrames = { dpad, ud }
    end

    -- Respawn: hentikan fly (noclip tetap sesuai pilihan)
    conns[#conns + 1] = LocalPlayer.CharacterAdded:Connect(function()
        if flying then stopFly() end
    end)

    -- Bersih-bersih saat UI ditutup (tombol X)
    gui.Destroying:Connect(function()
        stopFly()
        setNoclip(false)
        for _, c in ipairs(conns) do c:Disconnect() end
    end)
end

-- ===== Tab: TEMA (ganti warna UI) =====
do
    local themePage = makeTab("theme", "TEMA", "TEMA WARNA",
        "Pilih preset atau geser slider untuk mengganti warna UI. Pilihan tersimpan otomatis.")

    local roles = { "BG", "SIDE", "PANEL", "CARD", "ACCENT", "TEXT", "DIM", "BAD" }
    local function near(a, b)
        return math.abs(a.R - b.R) < 0.002 and math.abs(a.G - b.G) < 0.002 and math.abs(a.B - b.B) < 0.002
    end

    -- Ganti palet: variabel warna diperbarui (dipakai kode berikutnya) dan
    -- semua elemen UI yang sudah ada dicat ulang sesuai perannya.
    local function applyPalette(np)
        local old = { BG = BG, SIDE = SIDE, PANEL = PANEL, CARD = CARD, ACCENT = ACCENT, TEXT = TEXT, DIM = DIM, BAD = BAD }
        BG, SIDE, PANEL, CARD, ACCENT, TEXT, DIM, BAD = np.BG, np.SIDE, np.PANEL, np.CARD, np.ACCENT, np.TEXT, np.DIM, np.BAD
        INK = BG
        GOOD = ACCENT
        local function fix(inst, prop)
            local ok, c = pcall(function() return inst[prop] end)
            if not ok or typeof(c) ~= "Color3" then return end
            for _, role in ipairs(roles) do
                if near(c, old[role]) then
                    inst[prop] = np[role]
                    return
                end
            end
        end
        for _, inst in ipairs(gui:GetDescendants()) do
            if not inst:GetAttribute("NoTheme") then
                if inst:IsA("GuiObject") then
                    fix(inst, "BackgroundColor3")
                    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
                        fix(inst, "TextColor3")
                    end
                    if inst:IsA("ScrollingFrame") then fix(inst, "ScrollBarImageColor3") end
                elseif inst:IsA("UIStroke") then
                    fix(inst, "Color")
                end
            end
        end
        local g = main:FindFirstChildOfClass("UIGradient")
        if g then
            g.Color = ColorSequence.new(BG:Lerp(Color3.new(1, 1, 1), 0.09), BG:Lerp(Color3.new(0, 0, 0), 0.5))
        end
    end

    local function saveTheme(h, s)
        pcall(function()
            if writefile then
                writefile(THEME_FILE, h and string.format("%.4f %.4f", h, s) or "default")
            end
        end)
    end

    local PRESETS = {
        { name = "PUTIH", default = true },
        { name = "MERAH", h = 0.99, s = 0.78 },
        { name = "EMAS",  h = 0.12, s = 0.78 },
        { name = "HIJAU", h = 0.38, s = 0.70 },
        { name = "CYAN",  h = 0.50, s = 0.72 },
        { name = "BIRU",  h = 0.60, s = 0.72 },
        { name = "UNGU",  h = 0.76, s = 0.68 },
        { name = "PINK",  h = 0.91, s = 0.65 },
    }

    local curH, curS = savedH or 0.6, savedS or 0.7
    local swatches = {}
    local hueSlider, satSlider
    local conns = {}

    local function markPreset(idx)
        for i, sw in ipairs(swatches) do
            local on = (i == idx)
            sw.stroke.Enabled = on
            sw.btn.Text = on and ("[" .. PRESETS[i].name .. "]") or PRESETS[i].name
        end
    end

    local function applyCustom(h, s)
        curH, curS = h, s
        applyPalette(hsvPalette(h, s))
        markPreset(nil)
    end

    -- ===== Kartu preset =====
    local presetCard = makeCard(themePage, 0, 118, "PRESET WARNA")
    local grid = new("Frame", {
        Size = UDim2.new(1, -24, 0, 80), Position = UDim2.fromOffset(12, 30),
        BackgroundTransparency = 1, Parent = presetCard,
    })
    for i, p in ipairs(PRESETS) do
        local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
        local preview = p.default and Color3.fromRGB(255, 255, 255) or hsvPalette(p.h, p.s).ACCENT
        local btn = new("TextButton", {
            Size = UDim2.new(0.25, -6, 0, 36), Position = UDim2.new(col * 0.25, 3, 0, row * 42),
            BackgroundColor3 = preview, Text = p.name, Font = Enum.Font.GothamBold, TextSize = 10,
            TextColor3 = Color3.fromRGB(12, 12, 12), AutoButtonColor = true, Parent = grid,
        })
        btn:SetAttribute("NoTheme", true)
        corner(btn, 8)
        local st = new("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Thickness = 2, Enabled = false, Parent = btn })
        st:SetAttribute("NoTheme", true)
        swatches[i] = { btn = btn, stroke = st }
        btn.MouseButton1Click:Connect(function()
            if p.default then
                applyPalette(DEFAULT_PALETTE)
                saveTheme(nil)
            else
                curH, curS = p.h, p.s
                applyPalette(hsvPalette(p.h, p.s))
                saveTheme(p.h, p.s)
                if hueSlider then hueSlider.set(p.h) end
                if satSlider then satSlider.set((p.s - 0.1) / 0.9) end
            end
            markPreset(i)
        end)
    end

    -- ===== Kartu custom (slider) =====
    local customCard = makeCard(themePage, 126, 112, "CUSTOM")

    local function smallLabel(text, y)
        new("TextLabel", {
            Size = UDim2.new(1, -24, 0, 12), Position = UDim2.fromOffset(12, y),
            BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 9,
            TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = customCard,
        })
    end

    local function makeSlider(y, rainbow, onChange, onDone)
        local track = new("Frame", {
            Size = UDim2.new(1, -24, 0, 12), Position = UDim2.fromOffset(12, y),
            BackgroundColor3 = rainbow and Color3.new(1, 1, 1) or PANEL, BorderSizePixel = 0, Parent = customCard,
        })
        corner(track, 6)
        if rainbow then
            track:SetAttribute("NoTheme", true)
            local kps = {}
            for i = 0, 6 do
                kps[#kps + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.85, 1))
            end
            new("UIGradient", { Color = ColorSequence.new(kps), Parent = track })
        end
        local fill
        if not rainbow then
            fill = new("Frame", {
                Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = track,
            })
            corner(fill, 6)
        end
        local knob = new("Frame", {
            Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0, ZIndex = 2, Parent = track,
        })
        knob:SetAttribute("NoTheme", true)
        corner(knob, 9)
        local ks = new("UIStroke", { Color = Color3.fromRGB(20, 20, 20), Thickness = 2, Parent = knob })
        ks:SetAttribute("NoTheme", true)

        local api = {}
        function api.set(r)
            r = math.clamp(r, 0, 1)
            knob.Position = UDim2.fromScale(r, 0.5)
            if fill then fill.Size = UDim2.fromScale(r, 1) end
        end
        local sliding = false
        local function fromX(x)
            local r = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            api.set(r)
            onChange(r)
        end
        local hit = new("TextButton", {
            Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, y - 8),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3, Parent = customCard,
        })
        hit.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                fromX(i.Position.X)
            end
        end)
        conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
            if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                fromX(i.Position.X)
            end
        end)
        conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
            if sliding and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                sliding = false
                if onDone then onDone() end
            end
        end)
        return api
    end

    smallLabel("WARNA (HUE)", 26)
    hueSlider = makeSlider(42, true,
        function(r) applyCustom(r, curS) end,
        function() saveTheme(curH, curS) end)
    smallLabel("KEJENUHAN", 62)
    satSlider = makeSlider(78, false,
        function(r) applyCustom(curH, 0.1 + 0.9 * r) end,
        function() saveTheme(curH, curS) end)

    hueSlider.set(curH)
    satSlider.set((curS - 0.1) / 0.9)

    -- Tandai preset yang sedang aktif
    local activeIdx = 1
    if savedH and savedS then
        activeIdx = nil
        for i, p in ipairs(PRESETS) do
            if not p.default and math.abs(p.h - savedH) < 0.005 and math.abs(p.s - savedS) < 0.005 then
                activeIdx = i
            end
        end
    end
    markPreset(activeIdx)

    gui.Destroying:Connect(function()
        for _, c in ipairs(conns) do c:Disconnect() end
    end)
end

if KEYCFG.ENABLED then
    selectTab("key")
    pcall(function() KEYCFG.tryAutoLogin() end)
else
    selectTab("copy")
end

-- ===== Minimize -> pill kecil =====
local mini = new("Frame", {
    Size = UDim2.fromOffset(180, 40), AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 18), BackgroundColor3 = BG,
    BorderSizePixel = 0, Visible = false, Parent = gui,
})
corner(mini, 20)
new("UIStroke", { Color = ACCENT, Thickness = 1.2, Transparency = 0.55, Parent = mini })
local miniGrip = new("TextLabel", {
    Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "::",
    Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = DIM, Parent = mini,
})
new("Frame", {
    Size = UDim2.fromOffset(1, 20), Position = UDim2.fromOffset(40, 10),
    BackgroundColor3 = ACCENT, BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = mini,
})
local miniText = new("TextButton", {
    Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(44, 0),
    BackgroundTransparency = 1, Text = "NX COPY MAP", Font = Enum.Font.GothamBold,
    TextSize = 12, TextColor3 = TEXT, AutoButtonColor = false, Parent = mini,
})
makeDraggable(miniGrip, mini)

miniBtn.MouseButton1Click:Connect(function()
    main.Visible = false
    mini.Visible = true
end)
miniText.MouseButton1Click:Connect(function()
    mini.Visible = false
    main.Visible = true
end)

local pct = 0
local running = false
local alive = true

local function setPct(v)
    pct = math.clamp(v, 0, 100)
    barFill.Size = UDim2.fromScale(pct / 100, 1)
    pctLabel.Text = string.format("%d%%", math.floor(pct))
    miniText.Text = (pct > 0) and string.format("NX COPY MAP  %d%%", math.floor(pct)) or "NX COPY MAP"
end
local function setStatus(t, warna)
    status.Text = t
    status.TextColor3 = warna or DIM
end

----------------------------------------------------------------------
-- Penulis XML (.rbxm / .rbxl) - Extra Safe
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
-- RENDER DARI BC: minta server kirim semua area map tanpa jalan ke puncak.
-- Area dipanggil melingkar keluar dari posisi sekarang; objek yang masuk
-- langsung terekam di cache, jadi tetap ikut walau nanti di-unload lagi.
----------------------------------------------------------------------
renderBusy = false
local function renderFromBC()
    if renderBusy or running then
        renderBusy = false
        return
    end
    if not Workspace.StreamingEnabled then
        setStatus("Map ini tidak pakai streaming, semua sudah ter-render. Langsung MULAI COPY.", GOOD)
        return
    end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        setStatus("Karakter belum ada.", BAD)
        return
    end
    renderBusy = true
    renderBtn.Text = "STOP RENDER"
    task.spawn(function()
        local origin = hrp.Position
        local STEP = 220
        local MAX_RING = 30
        local baseY = origin.Y
        local maxY = origin.Y
        local emptyRings = 0
        local requested = 0
        local function scanMaxY()
            local okB, list = pcall(function() return Workspace:GetDescendants() end)
            if not okB then return end
            for i, d in ipairs(list) do
                if d:IsA("BasePart") and not isPlayerCharacter(d) then
                    local y = d.Position.Y
                    if y > maxY and y < baseY + 20000 then maxY = y end
                end
                if i % 3000 == 0 then RunService.Heartbeat:Wait() end
            end
        end
        local function request(pos)
            requested += 1
            pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 3) end)
        end
        for ring = 0, MAX_RING do
            if not renderBusy or not alive then break end
            local before = cachedObjCount
            local points = {}
            if ring == 0 then
                points[1] = Vector2.new(origin.X, origin.Z)
            else
                for i = -ring, ring do
                    points[#points + 1] = Vector2.new(origin.X + i * STEP, origin.Z - ring * STEP)
                    points[#points + 1] = Vector2.new(origin.X + i * STEP, origin.Z + ring * STEP)
                end
                for i = -ring + 1, ring - 1 do
                    points[#points + 1] = Vector2.new(origin.X - ring * STEP, origin.Z + i * STEP)
                    points[#points + 1] = Vector2.new(origin.X + ring * STEP, origin.Z + i * STEP)
                end
            end
            local levels = { baseY }
            if maxY - baseY > 150 then
                levels[#levels + 1] = (baseY + maxY) / 2
                levels[#levels + 1] = maxY + 100
            else
                levels[#levels + 1] = baseY + 300
            end
            for _, pt in ipairs(points) do
                if not renderBusy or not alive then break end
                for _, y in ipairs(levels) do
                    request(Vector3.new(pt.X, y, pt.Y))
                end
                setStatus(("Render dari BC... cincin %d/%d, %d area diminta, %d objek terekam.")
                    :format(ring, MAX_RING, requested, cachedObjCount), DIM)
                setPct(math.min(ring / MAX_RING * 100, 99))
            end
            task.wait(0.3)
            scanMaxY()
            if cachedObjCount - before < 5 and ring > 2 then
                emptyRings += 1
                if emptyRings >= 3 then break end
            else
                emptyRings = 0
            end
        end
        local stopped = not renderBusy
        renderBusy = false
        renderBtn.Text = "RENDER DARI BC"
        setPct(0)
        if stopped then
            setStatus(("Render dihentikan. %d objek terekam."):format(cachedObjCount), DIM)
        else
            setStatus(("Render selesai: %d objek terekam. Tekan MULAI COPY."):format(cachedObjCount), GOOD)
        end
    end)
end
renderBtn.MouseButton1Click:Connect(renderFromBC)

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

----------------------------------------------------------------------
-- Tab: EXPLORER (lihat isi game seperti explorer, lalu copy / save
-- objek yang dipilih ke .rbxm). Disembunyikan supaya tidak membingungkan;
-- ganti SHOW_EXPLORER jadi true kalau mau dipakai lagi.
----------------------------------------------------------------------
local SHOW_EXPLORER = false
if SHOW_EXPLORER then
    local exPage = makeTab("explorer", "EXPLORER", "EXPLORER",
        "Lihat isi game. Tekan +/- untuk buka folder, pilih objek, lalu SAVE .RBXM untuk copy objek itu saja.")

    local ROOTS = {
        Workspace, Lighting, MaterialService, ReplicatedFirst, ReplicatedStorage,
        StarterGui, StarterPack, StarterPlayer, SoundService, Teams, Players,
    }
    for _, nm in ipairs({ "ServerScriptService", "ServerStorage" }) do
        local svc = getServerSvc(nm)
        if svc then ROOTS[#ROOTS + 1] = svc end
    end
    local MAX_ROWS = 300
    local expanded = setmetatable({}, { __mode = "k" })
    local selectedInst = nil
    local rowPool = {}
    local searchText = ""
    local busy = false
    local confirmDelete = false

    -- Baris atas: cari + refresh
    local searchBox = new("TextBox", {
        Size = UDim2.new(1, -96, 0, 28), BackgroundColor3 = PANEL, Text = "",
        PlaceholderText = "Cari nama objek...", PlaceholderColor3 = DIM,
        ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 11,
        TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = exPage,
    })
    corner(searchBox, 8)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = searchBox })
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = searchBox })
    local refreshBtn = new("TextButton", {
        Size = UDim2.fromOffset(88, 28), Position = UDim2.new(1, -88, 0, 0),
        BackgroundColor3 = PANEL, Text = "REFRESH", Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = TEXT, AutoButtonColor = true, Parent = exPage,
    })
    corner(refreshBtn, 8)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.75, Parent = refreshBtn })

    -- Daftar pohon
    local treeCard = new("Frame", {
        Size = UDim2.new(1, 0, 0, 160), Position = UDim2.fromOffset(0, 34),
        BackgroundColor3 = CARD, BackgroundTransparency = 0.22, BorderSizePixel = 0, Parent = exPage,
    })
    corner(treeCard, 12)
    new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.85, Parent = treeCard })
    local tree = new("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = DIM, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = treeCard,
    })
    new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tree })

    -- Info objek terpilih
    local infoLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 198),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = DIM,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        Text = "SAVE langsung = simpan semua. Ketik nama = simpan semua hasil cari. Pilih 1 objek = simpan objek itu saja.", Parent = exPage,
    })

    -- Tombol aksi
    local actRow = new("Frame", {
        Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 246),
        BackgroundTransparency = 1, Parent = exPage,
    })
    local function actBtn(idx, text, primary)
        local b = new("TextButton", {
            Size = UDim2.new(0.25, -4, 1, 0), Position = UDim2.new((idx - 1) * 0.25, 2, 0, 0),
            BackgroundColor3 = primary and ACCENT or PANEL, Text = text, Font = Enum.Font.GothamBold,
            TextSize = 10, TextColor3 = primary and INK or TEXT, AutoButtonColor = true, Parent = actRow,
        })
        corner(b, 8)
        if not primary then
            new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.8, Parent = b })
        end
        return b
    end
    local saveBtn = actBtn(1, "SAVE .RBXM", true)
    local pathBtn = actBtn(2, "COPY PATH")
    local tpBtn = actBtn(3, "TELEPORT")
    local delBtn = actBtn(4, "HAPUS")

    local function setInfo(t, warna)
        infoLbl.Text = t
        infoLbl.TextColor3 = warna or DIM
    end

    local function safeChildren(inst)
        local ok, list = pcall(function() return inst:GetChildren() end)
        return ok and list or {}
    end

    local function describe(inst)
        if not inst or not inst.Parent and inst ~= game then
            return "Objek sudah tidak ada."
        end
        local lines = {}
        local okName, full = pcall(function() return inst:GetFullName() end)
        lines[1] = cleanAsciiText(inst.Name) .. "  [" .. inst.ClassName .. "]  anak: " .. #safeChildren(inst)
        lines[2] = okName and cleanAsciiText(full) or ""
        if inst:IsA("BasePart") then
            local p, s = inst.Position, inst.Size
            lines[3] = ("Pos %.1f, %.1f, %.1f  |  Size %.1f, %.1f, %.1f"):format(p.X, p.Y, p.Z, s.X, s.Y, s.Z)
        end
        return table.concat(lines, "\n")
    end

    local rebuild

    local function getRow(i)
        local r = rowPool[i]
        if r then return r end
        local btn = new("TextButton", {
            Size = UDim2.new(1, -4, 0, 22), BackgroundColor3 = PANEL, BackgroundTransparency = 1,
            Text = "", AutoButtonColor = false, LayoutOrder = i, Parent = tree,
        })
        corner(btn, 6)
        local arrow = new("TextButton", {
            Size = UDim2.fromOffset(18, 22), BackgroundTransparency = 1, Text = "",
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = DIM, Parent = btn,
        })
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, Text = "",
            Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = TEXT, RichText = false,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
        })
        r = { btn = btn, arrow = arrow, lbl = lbl, inst = nil }
        btn.MouseButton1Click:Connect(function()
            if not r.inst then return end
            selectedInst = r.inst
            confirmDelete = false
            delBtn.Text = "HAPUS"
            setInfo(describe(r.inst))
            rebuild()
        end)
        arrow.MouseButton1Click:Connect(function()
            if not r.inst then return end
            expanded[r.inst] = not expanded[r.inst] or nil
            rebuild()
        end)
        rowPool[i] = r
        return r
    end

    local function fillRow(i, inst, depth, hasKids)
        local r = getRow(i)
        r.inst = inst
        r.btn.Visible = true
        local indent = depth * 12
        r.arrow.Position = UDim2.fromOffset(indent, 0)
        r.arrow.Text = hasKids and (expanded[inst] and "-" or "+") or ""
        r.lbl.Position = UDim2.fromOffset(indent + 20, 0)
        r.lbl.Size = UDim2.new(1, -(indent + 24), 1, 0)
        r.lbl.Text = cleanAsciiText(inst.Name) .. "   " .. inst.ClassName
        local on = (inst == selectedInst)
        r.btn.BackgroundTransparency = on and 0 or 1
        r.btn.BackgroundColor3 = on and ACCENT or PANEL
        r.lbl.TextColor3 = on and INK or TEXT
        r.arrow.TextColor3 = on and INK or DIM
    end

    local searchResults = {}
    rebuild = function()
        local n = 0
        searchResults = {}
        if searchText ~= "" then
            local q = searchText:lower()
            for _, root in ipairs(ROOTS) do
                local okD, list = pcall(function() return root:GetDescendants() end)
                if okD then
                    for _, d in ipairs(list) do
                        if n >= MAX_ROWS then break end
                        if d.Name:lower():find(q, 1, true) then
                            searchResults[#searchResults + 1] = d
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
                local kids = safeChildren(inst)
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
            for _, root in ipairs(ROOTS) do walk(root, 0) end
        end
        for i = n + 1, #rowPool do
            rowPool[i].btn.Visible = false
            rowPool[i].inst = nil
        end
        if n >= MAX_ROWS then
            setInfo(("Daftar dibatasi %d baris. Tutup folder lain atau pakai kolom cari."):format(MAX_ROWS), DIM)
        end
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        searchText = searchBox.Text
        selectedInst = nil
        rebuild()
    end)
    refreshBtn.MouseButton1Click:Connect(function() rebuild() end)

    -- ===== Save objek terpilih ke .rbxm =====
    local function emitInst(inst, buf, ctx)
        local cls, kind = classFor(inst)
        if not cls then
            -- Service / class yang tidak dikenal: jadikan Folder supaya anaknya tetap ikut
            if inst:IsA("Script") or inst:IsA("Terrain") or inst:IsA("Camera") then return end
            cls, kind = "Folder", "folder"
        end
        ctx.count += 1
        if ctx.count % 200 == 0 then
            setInfo(("Menyimpan... %d objek"):format(ctx.count))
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
        for _, c in ipairs(safeChildren(inst)) do
            if not isPlayerCharacter(c) then emitInst(c, buf, ctx) end
        end
        buf[#buf + 1] = "</Item>"
    end

    -- Target: objek dipilih; kalau tidak ada, hasil cari pertama
    local function pickTarget()
        if selectedInst and selectedInst.Parent then return selectedInst end
        if searchText ~= "" and searchResults[1] and searchResults[1].Parent then return searchResults[1] end
        return nil
    end

    saveBtn.MouseButton1Click:Connect(function()
        if busy then return end
        if not writefile then
            setInfo("Executor tidak punya writefile.", BAD)
            return
        end
        -- Tentukan apa yang disimpan
        local list, label
        if selectedInst and selectedInst.Parent then
            list, label = { selectedInst }, selectedInst.Name
        elseif searchText ~= "" then
            local set = {}
            for _, d in ipairs(searchResults) do set[d] = true end
            list = {}
            for _, d in ipairs(searchResults) do
                local cur, dup = d.Parent, false
                while cur do
                    if set[cur] then dup = true break end
                    cur = cur.Parent
                end
                if not dup and d.Parent then list[#list + 1] = d end
            end
            label = "Cari_" .. searchText
            if #list == 0 then
                setInfo("Tidak ada objek dengan nama itu. Coba kata lain atau kosongkan kolom cari.", BAD)
                return
            end
        else
            list, label = {}, "Semua"
            for _, r in ipairs(ROOTS) do list[#list + 1] = r end
        end
        busy = true
        saveBtn.Text = "MENYIMPAN..."
        task.spawn(function()
            local ctx = { count = 0 }
            local buf = {
                '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
                '<Meta name="ExplicitAutoJoints">true</Meta>',
            }
            local name = cleanAsciiText(label):gsub("[^%w_%- ]", ""):gsub("%s+", "_"):sub(1, 40)
            if name == "" then name = "Objek" end
            local path = FOLDER .. "/Explorer_" .. name .. "_" .. os.date("%H%M%S") .. ".rbxm"
            local ok, err = pcall(function()
                if #list == 1 then
                    emitInst(list[1], buf, ctx)
                else
                    ctx.count += 1
                    buf[#buf + 1] = ('<Item class="Folder" referent="RBX%d"><Properties>%s</Properties>'):format(ctx.count, WRITE.string("Name", name))
                    for _, inst in ipairs(list) do emitInst(inst, buf, ctx) end
                    buf[#buf + 1] = "</Item>"
                end
                buf[#buf + 1] = "</roblox>"
                writefile(path, table.concat(buf))
            end)
            busy = false
            saveBtn.Text = "SAVE .RBXM"
            if ok then
                setInfo(("Tersimpan %d objek:\nworkspace/%s"):format(ctx.count, path), GOOD)
            else
                setInfo("Gagal: " .. cleanAsciiText(tostring(err)), BAD)
            end
        end)
    end)

    pathBtn.MouseButton1Click:Connect(function()
        local inst = pickTarget()
        if not inst then setInfo("Pilih objek dulu.", BAD) return end
        local ok, full = pcall(function() return inst:GetFullName() end)
        if not ok then setInfo("Objek sudah tidak ada.", BAD) return end
        local code = 'game.' .. full
        if setclipboard and pcall(setclipboard, code) then
            setInfo("Path ter-copy:\n" .. cleanAsciiText(code), GOOD)
        else
            setInfo(cleanAsciiText(code), TEXT)
        end
    end)

    tpBtn.MouseButton1Click:Connect(function()
        local inst = pickTarget()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not inst or not hrp then setInfo("Pilih objek dan pastikan karakter ada.", BAD) return end
        local cf
        if inst:IsA("BasePart") then
            cf = inst.CFrame
        elseif inst:IsA("Model") then
            local ok, piv = pcall(function() return inst:GetPivot() end)
            if ok then cf = piv end
        end
        if not cf then setInfo("Objek ini tidak punya posisi.", BAD) return end
        hrp.CFrame = cf + Vector3.new(0, 5, 0)
        setInfo("Teleport ke " .. cleanAsciiText(inst.Name), GOOD)
    end)

    delBtn.MouseButton1Click:Connect(function()
        local inst = pickTarget()
        if not inst or not inst.Parent then setInfo("Pilih objek dulu.", BAD) return end
        if not confirmDelete then
            confirmDelete = true
            delBtn.Text = "YAKIN?"
            setInfo("Tekan YAKIN? sekali lagi untuk menghapus (cuma di layar kamu).", BAD)
            return
        end
        confirmDelete = false
        delBtn.Text = "HAPUS"
        local ok = pcall(function() inst:Destroy() end)
        selectedInst = nil
        setInfo(ok and "Objek dihapus (lokal)." or "Objek tidak bisa dihapus.", ok and GOOD or BAD)
        rebuild()
    end)

    rebuild()
end
