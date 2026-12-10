--- ImGui Sincerely WIP
-- (internal structures/api)

--- @meta

local type   = ImGui._GetTypeFunc()
local rawget = rawget

local mathMin   = math.min; local mathMax    = math.max
local mathFloor = math.floor; local mathCeil = math.ceil

local bitNot    = bit.bnot
local bitAnd    = bit.band; local bitOr       = bit.bor
local bitLShift = bit.lshift; local bitRShift = bit.rshift

local t_sort = table.sort

IMGUI_PAYLOAD_TYPE_WINDOW = "_IMWINDOW"

--- @alias ImGuiTableColumnIdx ImS16
--- @alias ImGuiTableDrawChannelIdx ImU16

-- TODO: Implement actual ImString type
--- @alias ImString char[]|string
--- @alias ImStringBuffer char[]

--- @type ImGuiContext?
local GImGui

-- Sets local `GImGui` in this file(imgui_internal.lua).
-- This is currently only used in main code `ImGui.SetCurrentContext()`
--- @param ctx ImGuiContext?
function ImGui._SetCurrentContext_Internal(ctx)
    GImGui = ctx
end

local setmetatable = setmetatable

IM_TABSIZE = 4

FLT_MIN = 1.1754943508223e-38
FLT_MAX = 3.4028234663853e+38
FLT_EPSILON = 1.1920928955078e-07
DBL_MAX = 1.7976931348623e+308
INT_MIN = -0x7fffffff - 1
INT_MAX = 0x7fffffff
UINT_MAX = 0x7fffffff * 2 + 1

NAV_WINDOWING_HIGHLIGHT_DELAY = 0.5
NAV_ACTIVATE_HIGHLIGHT_TIMER = 0.10
NAV_ACTIVATE_INPUT_WITH_GAMEPAD_DELAY = 0.60

IM_PI  = math.pi
ImPow  = math.pow
ImLog  = math.log
ImAbs  = math.abs
ImFabs = math.abs
ImFmod = function(a, b) if b < 0 then b = -b end; if a < 0 then return -(-a % b) else return a % b end; end

ImMod = ImFmod

ImRoundPositive64 = function(val) return math.floor(val + 0.5) end

local function _RoundSigned(val) return val >= 0.0 and math.floor(val + 0.5) or math.ceil(val - 0.5) end

--- @overload fun(val: float): float
--- @overload fun(val: ImVec2): ImVec2
function ImRoundSigned(val)
    if     type(val) == "number" then return _RoundSigned(val)
    elseif type(val) == "table"  then return ImVec2(_RoundSigned(val[1]), _RoundSigned(val[2]))
    end
end

--- @param val float
--- @return float
function ImRoundSigned64(val) return _RoundSigned(val) end

ImCeil  = math.ceil
ImSin   = math.sin
ImCos   = math.cos
ImAcos  = math.acos
ImAtan2 = math.atan2
ImSqrt  = math.sqrt

--- @generic T: number
--- @param a  T
--- @param b  T
--- @param mn T
--- @param mx T
--- @return T
function ImAddClampOverflow(a, b, mn, mx)
    if b < 0 and (a < mn - b) then return mn end
    if b > 0 and (a > mx - b) then return mx end
    return a + b
end

--- @generic T: number
--- @param a  T
--- @param b  T
--- @param mn T
--- @param mx T
--- @return T
function ImSubClampOverflow(a, b, mn, mx)
    if b > 0 and (a < mn + b) then return mn end
    if b < 0 and (a > mx + b) then return mx end
    return a - b
end

--- @overload fun(lhs: number, rhs: number): number
--- @overload fun(lhs: ImVec2, rhs: ImVec2): ImVec2
function ImMin(lhs, rhs)
    if     type(lhs) == "number" and type(rhs) == "number" then return mathMin(lhs, rhs)
    elseif type(lhs) == "table"  and type(rhs) == "table"  then return ImVec2(mathMin(lhs[1], rhs[1]), mathMin(lhs[2], rhs[2]))
    end
end

--- @overload fun(lhs: number, rhs: number): number
--- @overload fun(lhs: ImVec2, rhs: ImVec2): ImVec2
function ImMax(lhs, rhs)
    if     type(lhs) == "number" and type(rhs) == "number" then return mathMax(lhs, rhs)
    elseif type(lhs) == "table"  and type(rhs) == "table"  then return ImVec2(mathMax(lhs[1], rhs[1]), mathMax(lhs[2], rhs[2]))
    end
end

--- @param base     table
--- @param begin    int # 1-based start of the span
--- @param count    int
--- @param cmp_func fun(lhs, rhs): bool
ImStd.ImQsort = function(base, begin, count, cmp_func)
    if count <= 1 then return end
    if begin == 1 and count == #base then
        t_sort(base, cmp_func)
        return
    end

    local sorted = {}
    for i = 1, count do sorted[i] = base[begin + i - 1] end
    t_sort(sorted, cmp_func)
    for i = 1, count do base[begin + i - 1] = sorted[i] end
end

--- @overload fun(v: number, mn: number, mx: number): number
--- @overload fun(v: ImVec2, mn: ImVec2, mx: ImVec2): ImVec2
function ImClamp(v, mn, mx)
    if     type(v) == "number" and type(mn) == "number" and type(mx) == "number" then return mathMin(mathMax(v, mn), mx)
    elseif type(v) == "table"  and type(mn) == "table"  and type(mx) == "table"  then return ImVec2(mathMax(mn[1], mathMin(v[1], mx[1])), mathMax(mn[2], mathMin(v[2], mx[2])))
    end
end

--- @overload fun(a: number, b: number, t: number): number
--- @overload fun(a: ImVec2, b: ImVec2, t: number): ImVec2
--- @overload fun(a: ImVec2, b: ImVec2, t: ImVec2): ImVec2
function ImLerp(a, b, t)
    if     type(a) == "number" and type(b) == "number" and type(t) == "number" then return ((a) + ((b) - (a)) * (t))
    elseif type(a) == "table"  and type(b) == "table"  and type(t) == "number" then return ImVec2(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
    elseif type(a) == "table"  and type(b) == "table"  and type(t) == "table"  then return ImVec2(a[1] + (b[1] - a[1]) * t[1], a[2] + (b[2] - a[2]) * t[2])
    end
end

--- @param current float
--- @param target  float
--- @param speed   float
--- @return float
function ImLinearSweep(current, target, speed)
    if current < target then return ImMin(current + speed, target) end
    if current > target then return ImMax(current - speed, target) end
    return current
end

local function _Trunc(val) if val >= 0 then return mathFloor(val) else return mathCeil(val) end end

--- @overload fun(v: float): float
--- @overload fun(v: ImVec2): ImVec2
function ImTrunc(v)
    if     type(v) == "number" then return _Trunc(v)
    elseif type(v) == "table"  then return ImVec2(_Trunc(v[1]), _Trunc(v[2]))
    end
end

--- @param x float
--- @return bool
function ImIsTruncated(x) return _Trunc(x) == x end

-- LUA: Numbers are doubles
local DBL_INT_PRECISION_LIM = math.pow(2, 53)

--- @param f double
--- @return bool
function ImIsFloatAboveGuaranteedIntegerPrecision(f)
    return f <= -DBL_INT_PRECISION_LIM or f >= DBL_INT_PRECISION_LIM
end

--- @param x float
--- @param y float
--- @param z float
--- @param w float
--- @return bool
function ImIsTruncated4(x, y, z, w)
    return _Trunc(x) == x and _Trunc(y) == y and _Trunc(z) == z and _Trunc(w) == w
end

ImTrunc64 = _Trunc

--- @param f float
function ImCeilFast(f)
    local i
    if f >= 0 then i = math.floor(f) else i = math.ceil(f) end -- same as `_Trunc()`
    if f > i then return i + 1 end
    return i
end

function IM_ROUNDUP_TO_EVEN(n) return (ImCeil((n) / 2) * 2) end
function ImRsqrt(x)            return (1 / ImSqrt(x))       end
ImRsqrtPrecise = ImRsqrt

function IM_TRUNC(VAL) return math.floor(VAL) end -- Positive values only!
function IM_ROUND(VAL) return math.floor(VAL + 0.5) end

function ImFloor(f) return math.floor(f) end

--- @param v int
function ImIsPowerOfTwo(v)
    return (v ~= 0) and (bitAnd(v, (v - 1)) == 0)
end

function ImUpperPowerOfTwo(v)
    if v <= 0 then return 0 end
    if v <= 1 then return 1 end

    v = v - 1
    v = bitOr(v, bitRShift(v, 1))
    v = bitOr(v, bitRShift(v, 2))
    v = bitOr(v, bitRShift(v, 4))
    v = bitOr(v, bitRShift(v, 8))
    v = bitOr(v, bitRShift(v, 16))
    return v + 1
end

--- @param v unsigned_int
--- @return unsigned_int
function ImCountSetBits(v)
    local count = 0
    while v > 0 do
        v = bitAnd(v, v - 1)
        count = count + 1
    end
    return count
end

--- @param avg    float
--- @param sample float
--- @param n      int
--- @return float
function ImStd.ImExponentialMovingAverage(avg, sample, n)
    avg = avg - avg / n
    avg = avg + sample / n
    return avg
end

-- Uses `string.match` internally
--- @param str string
function ImAtof(str)
    return tonumber(string.match(str, "[+-]?%d*%.?%d+"))
end

--- @param s table # 1-based
--- @param c any
--- @param n int
function ImStd.memset(s, c, n)
    for i = 1, n do s[i] = c end
end

do

local _memmove = function(dest, dest_start, src, src_start, count)
    if count <= 0 then return end

    -- more compact instead of writing separate if-else and for loops
    local c = (dest == src and dest_start >= src_start)
    for i = (c and count - 1 or 0), (c and 0 or count - 1), (c and -1 or 1) do
        dest[dest_start + i] = src[src_start + i]
    end
end

if table.move then
    --- [GMod] Platform specific: the `table.move` polyfill in non-x86-64 currently uses `unpack` which will break if too many elements
    -- Remove this check when the polyfill is fixed or removed
    if not gmod or (gmod and BRANCH == "x86-64") then
        _memmove = function(dest, dest_start, src, src_start, count)
            table.move(src, src_start, src_start + count - 1, dest_start, dest)
        end
    end
end

ImStd.memmove = _memmove

end

--- @param str1 ImStringBuffer
--- @param str2 ImStringBuffer
function ImStd.strcmp(str1, str2)
    local i = 1
    while true do
        local c1 = str1[i] or 0
        local c2 = str2[i] or 0

        if c1 ~= c2 then
            return c1 - c2
        end

        if c1 == 0 then
            return 0
        end

        i = i + 1
    end
end

--- @param str1      ImStringBuffer
--- @param str2      ImStringBuffer
--- @param max_count int
function ImStd.strncmp(str1, str2, max_count)
    for i = 1, max_count do
        local c1 = str1[i] or 0
        local c2 = str2[i] or 0

        if c1 ~= c2 then
            return c1 - c2
        end

        if c1 == 0 then
            return 0
        end
    end
    return 0
end

function ImSaturate(f) return ((f < 0.0 and 0.0) or (f > 1.0 and 1.0) or f) end

IM_F32_TO_INT8_UNBOUND = function(val) return math.floor(val * 255.0 + (val >= 0 and 0.5 or -0.5)) end
IM_F32_TO_INT8_SAT = function(val) return math.floor(ImSaturate(val) * 255.0 + 0.5) end

--- @param s ImString
--- @param i int
--- @return char
function ImStrByte(s, i)
    if type(s) == "string" then
        return string.byte(s, i, i)
    else --- @cast s char[]
        return s[i]
    end
end

--- @class ImGuiColorMod
--- @field Col         ImGuiCol
--- @field BackupValue ImVec4

--- @param col          ImGuiCol
--- @param backup_value ImVec4
--- @return ImGuiColorMod
function ImGuiColorMod(col, backup_value)
    local this = {
        Col = col,
        BackupValue = ImVec4()
    }

    ImVec4_Copy(this.BackupValue, backup_value)

    return this
end

--- @param lhs ImVec2
--- @return float
function ImLengthSqr(lhs) return (lhs[1] * lhs[1]) + (lhs[2] * lhs[2]) end

--- @param v     ImVec2
--- @param cos_a float
--- @param sin_a float
--- @return ImVec2
--- @nodiscard
function ImRotate(v, cos_a, sin_a) return ImVec2(v[1] * cos_a - v[2] * sin_a, v[1] * sin_a + v[2] * cos_a) end

--- @param a ImVec2
--- @param b ImVec2
function ImDot(a, b) return a[1] * b[1] + a[2] * b[2] end

--- @param lhs ImVec2
--- @param rhs ImVec2
--- @nodiscard
function ImMul(lhs, rhs) return ImVec2(lhs[1] * rhs[1], lhs[2] * rhs[2]) end

--- @param str    ImString
--- @param begin? int
function ImStd.ImStrlen(str, begin)
    if begin == nil then begin = 1 end

    if     type(str) == "table" then
        for i = begin, #str do
            if str[i] == 0 then
                return i - begin
            end
        end
    elseif type(str) == "string" then
        return (string.find(str, "\0", begin, true) or (#str + 1)) - begin
    end

    IM_ASSERT(false)
end

--- @param str       ImString
--- @param s         string|char
--- @param start_pos int
--- @param count     int
--- @return int? # Absolute 1-based index
function ImStd.ImMemchr(str, s, start_pos, count)
    IM_ASSERT(start_pos >= 1 and count >= 0 and start_pos + count <= #str + 1)
    if count == 0 then return nil end

    if     type(str) == "table" then
        if type(s) == "string" then IM_ASSERT(#s == 1) s = string.byte(s) end
        for i = start_pos, start_pos + count - 1 do
            if str[i] == s then return i end
        end
    elseif type(str) == "string" then
        if type(s) == "number" then IM_ASSERT(s >= 0 and s < 256) s = string.char(s) end
        IM_ASSERT(#s == 1)
        local pos = string.find(str, s, start_pos, true)
        if pos ~= nil and pos < start_pos + count then return pos end
    end

    return nil
end

--- @param str        ImString
--- @param s          string|char
--- @param start_pos? int
--- @return int? # Absolute 1-based index
function ImStd.strchr(str, s, start_pos)
    local start = start_pos or 1
    IM_ASSERT(start >= 1 and start <= #str + 1)

    if     type(str) == "table" then
        if type(s) == "string" then IM_ASSERT(#s == 1) s = string.byte(s) end
        for i = start, #str do
            if str[i] == s then return i end
            if str[i] == 0 then return nil end
        end
    elseif type(str) == "string" then
        if type(s) == "number" then IM_ASSERT(s >= 0 and s < 256) s = string.char(s) end
        IM_ASSERT(#s == 1)
        if s == "\0" then return string.find(str, "\0", start, true) or (#str + 1) end
        local pos = string.find(str, s, start, true)
        if pos == nil then return nil end
        -- check if there's a terminator before the found char
if IMGUI_LJ_STRFIND then
        -- NOTE: Only the prefix before the found char may be copied, not the remaining chars,
        -- so we can probably afford the allocation/copy waste in uncompiled paths.
        if ImLJ.StrFind(str, "\0", start, pos - 1) then return nil end
else
        for i = start, pos - 1 do
            if string.byte(str, i) == 0 then return nil end
        end
end
        return pos
    end

    return nil
end

IMGUI_FONT_SIZE_MAX                                = 512.0
IMGUI_FONT_SIZE_THRESHOLD_FOR_LOADADVANCEXONLYMODE = 128.0

IMGUI_WINDOW_HARD_MIN_SIZE = 4.0

IM_DRAWLIST_ARCFAST_TABLE_SIZE = 48
IM_DRAWLIST_ARCFAST_SAMPLE_MAX = IM_DRAWLIST_ARCFAST_TABLE_SIZE

function IM_ASSERT_USER_ERROR(_EXPR, _MSG) if not (_EXPR) or (_EXPR) == 0 then error(_MSG, 2) end end
function IM_ASSERT_USER_ERROR_RET(_EXPR, _MSG) if not (_EXPR) or (_EXPR) == 0 then error(_MSG, 2) end end

function IMGUI_DEBUG_LOG_ACTIVEID(_str, ...) local g  = GImGui if bitAnd(g.DebugLogFlags, ImGuiDebugLogFlags.EventActiveId) ~= 0 then print(string.format(_str, ...)) end end
function IMGUI_DEBUG_LOG_CLIPPER(_str, ...)  local g  = GImGui if bitAnd(g.DebugLogFlags, ImGuiDebugLogFlags.EventClipper) ~= 0 then print(string.format(_str, ...)) end end
function IMGUI_DEBUG_LOG_POPUP(_str, ...)    local g  = GImGui if bitAnd(g.DebugLogFlags, ImGuiDebugLogFlags.EventPopup) ~= 0 then print(string.format(_str, ...)) end end
function IMGUI_DEBUG_LOG_FONT(_str, ...)     local g2 = GImGui if g2 and bitAnd(g2.DebugLogFlags, ImGuiDebugLogFlags.EventFont) ~= 0 then print(string.format(_str, ...)) end end
function IMGUI_DEBUG_LOG_VIEWPORT(_str, ...) local g  = GImGui if bitAnd(g.DebugLogFlags, ImGuiDebugLogFlags.EventViewport) ~= 0 then print(string.format(_str, ...)) end end

--- @alias ImGuiSelectionUserData any
ImGuiSelectionUserData_Invalid = -1

ImGuiKeyOwner_Any     = 0
ImGuiKeyOwner_NoOwner = 4294967295

--- @param button ImGuiMouseButton
--- @return ImGuiKey
function ImGui.MouseButtonToKey(button) IM_ASSERT(button >= 0 and button < ImGuiMouseButton.COUNT) return ImGuiKey.MouseLeft + button end

--- @param key ImGuiKey
function ImGui.IsNamedKey(key)
    return key >= ImGuiKey.NamedKey_BEGIN and key < ImGuiKey.NamedKey_END
end

--- @param key ImGuiKey
function ImGui.IsKeyboardKey(key)
    return key >= ImGuiKey_Keyboard_BEGIN and key < ImGuiKey_Keyboard_END
end

--- @param key ImGuiKey
function ImGui.IsGamepadKey(key)
    return key >= ImGuiKey_Gamepad_BEGIN and key < ImGuiKey_Gamepad_END
end

--- @param key ImGuiKey
function ImGui.IsMouseKey(key)
    return key >= ImGuiKey_Mouse_BEGIN and key < ImGuiKey_Mouse_END
end

--- @param key ImGuiKey
function ImGui.IsAliasKey(key)
    return key >= ImGuiKey_Aliases_BEGIN and key < ImGuiKey_Aliases_END
end

--- @param key ImGuiKey
function ImGui.IsLRModKey(key)
    return key >= ImGuiKey.LeftCtrl and key <= ImGuiKey.RightSuper
end

--- @param key ImGuiKey
--- @return bool
function ImGui.IsNamedKeyOrMod(key)
    return (key >= ImGuiKey.NamedKey_BEGIN and key < ImGuiKey.NamedKey_END) or key == ImGuiMod_Ctrl or key == ImGuiMod_Shift or key == ImGuiMod_Alt or key == ImGuiMod_Super
end

--- @param key ImGuiKey
--- @return ImGuiKey
function ImGui.ConvertSingleModFlagToKey(key)
    if key == ImGuiMod_Ctrl then
        return ImGuiKey.ReservedForModCtrl
    elseif key == ImGuiMod_Shift then
        return ImGuiKey.ReservedForModShift
    elseif key == ImGuiMod_Alt then
        return ImGuiKey.ReservedForModAlt
    elseif key == ImGuiMod_Super then
        return ImGuiKey.ReservedForModSuper
    end
    return key
end

--- @param ctx ImGuiContext
--- @param key ImGuiKey
function ImGui.GetKeyOwnerData(ctx, key)
    if bitAnd(key, ImGuiMod_Mask_) ~= 0 then key = ImGui.ConvertSingleModFlagToKey(key) end
    IM_ASSERT(ImGui.IsNamedKey(key))
    return ctx.KeysOwnerData[key - ImGuiKey.NamedKey_BEGIN]
end

--- @class ImGuiKeyOwnerData

--- @return ImGuiKeyOwnerData
--- @nodiscard
function ImGuiKeyOwnerData()
    return {
        OwnerCurr        = ImGuiKeyOwner_NoOwner,
        OwnerNext        = ImGuiKeyOwner_NoOwner,
        LockThisFrame    = false,
        LockUntilRelease = false
    }
end

--- @param size float
--- @return float
function ImGui.GetRoundedFontSize(size) return IM_ROUND(size) end

--- @param window ImGuiWindow
--- @param r      ImRect
--- @return ImRect
--- @nodiscard
function ImGui.WindowRectAbsToRel(window, r) local off = window.DC.CursorStartPos return ImRect(r.Min.x - off.x, r.Min.y - off.y, r.Max.x - off.x, r.Max.y - off.y) end

--- @param window ImGuiWindow
--- @param r      ImRect
--- @nodiscard
function ImGui.WindowRectRelToAbs(window, r) local off = window.DC.CursorStartPos return ImRect(r.Min.x + off.x, r.Min.y + off.y, r.Max.x + off.x, r.Max.y + off.y) end

--- @param dir ImGuiDir
--- @return bool
function ImGui.IsActiveIdUsingNavDir(dir)
    local g = GImGui
    return bit.band(g.ActiveIdUsingNavDirMask, bit.lshift(1, dir)) ~= 0
end

--- @param window ImGuiWindow
--- @param p      ImVec2
--- @return ImVec2
--- @nodiscard
function ImGui.WindowPosAbsToRel(window, p) local off = window.DC.CursorStartPos return ImVec2(p.x - off.x, p.y - off.y) end

--- @param c char
--- @return bool # True if this character is a ' ' or '\t'
function ImCharIsBlankA(c) return c == 32 or c == 9 end

--- @param c char
function ImCharIsBlankW(c) return c == 32 or c == 9 or c == 0x3000 end

--- @enum ImGuiNavMoveFlags
ImGuiNavMoveFlags =
{
    None                  = 0,
    LoopX                 = bitLShift(1, 0),
    LoopY                 = bitLShift(1, 1),
    WrapX                 = bitLShift(1, 2),
    WrapY                 = bitLShift(1, 3),
    AllowCurrentNavId     = bitLShift(1, 4),
    AlsoScoreVisibleSet   = bitLShift(1, 5),
    ScrollToEdgeY         = bitLShift(1, 6),
    Forwarded             = bitLShift(1, 7),
    DebugNoResult         = bitLShift(1, 8),
    FocusApi              = bitLShift(1, 9),
    IsTabbing             = bitLShift(1, 10),
    IsPageMove            = bitLShift(1, 11),
    Activate              = bitLShift(1, 12),
    NoSelect              = bitLShift(1, 13),
    NoSetNavCursorVisible = bitLShift(1, 14),
    NoClearActiveId       = bitLShift(1, 15),
}

ImGuiNavMoveFlags.WrapMask_ = bitOr(ImGuiNavMoveFlags.LoopX, ImGuiNavMoveFlags.LoopY, ImGuiNavMoveFlags.WrapX, ImGuiNavMoveFlags.WrapY)

--- @enum ImGuiNavLayer
ImGuiNavLayer =
{
    Main  = 0,
    Menu  = 1,
    COUNT = 2
}

ImGuiItemFlags.ReadOnly               = bitLShift(1, 11)
ImGuiItemFlags.NoWindowHoverableCheck = bitLShift(1, 13)
ImGuiItemFlags.AllowOverlap           = bitLShift(1, 14)
ImGuiItemFlags.NoNavDisableMouseHover = bitLShift(1, 15)
ImGuiItemFlags.NoMarkEdited           = bitLShift(1, 16)
ImGuiItemFlags.NoFocus                = bitLShift(1, 17)

ImGuiItemFlags.Inputable            = bitLShift(1, 20)
ImGuiItemFlags.HasSelectionUserData = bitLShift(1, 21)
ImGuiItemFlags.IsMultiSelect        = bitLShift(1, 22)

ImGuiItemFlags.Default_ = bitOr(ImGuiItemFlags.AutoClosePopups, ImGuiItemFlags.LiveEditOnInputText)

--- @enum ImDrawTextFlags
ImDrawTextFlags =
{
    None           = 0,
    CpuFineClip    = bitLShift(1, 0),
    WrapKeepBlanks = bitLShift(1, 1),
    StopOnNewLine  = bitLShift(1, 2)
}

--- @enum ImGuiFocusRequestFlags
ImGuiFocusRequestFlags =
{
    None                = 0,
    RestoreFocusedChild = bitLShift(1, 0),
    UnlessBelowModal    = bitLShift(1, 1)
}

--- @enum ImGuiTextFlags
ImGuiTextFlags =
{
    None                       = 0,
    NoWidthForLargeClippedText = bitLShift(1, 0)
}

--- @enum ImWcharClass
ImWcharClass =
{
    Blank = 0,
    Punct = 1,
    Other = 2
}

--- @class ImVec1
--- @field x number
local IM_VEC1 = {}
IM_VEC1.__index = IM_VEC1

local function ImVec1(x) return setmetatable({x = x or 0}, IM_VEC1) end

function IM_VEC1:__tostring() return string.format("ImVec1(%g)", self.x) end

--- @param dest ImVec1
--- @param src  ImVec1
function ImVec1_Copy(dest, src)
    dest.x = src.x
end

--- @class ImRect
--- @field [1] ImVec2
--- @field [2] ImVec2
--- @field Min ImVec2
--- @field Max ImVec2
local IM_RECT = {}

--- @param t ImRect
--- @param k string
IM_RECT.__index = function(t, k)
    local method = IM_RECT[k]
    if method ~= nil  then return method end
    if     k == "Min" then return rawget(t, 1)
    elseif k == "Max" then return rawget(t, 2)
    end
end

--- @param t ImRect
--- @param k string
--- @param v ImVec2
IM_RECT.__newindex = function(t, k, v)
    if     k == "Min" then ImVec2_Copy(rawget(t, 1), v)
    elseif k == "Max" then ImVec2_Copy(rawget(t, 2), v)
    else IM_ASSERT(false)
    end
end

--- @return ImRect
--- @nodiscard
function ImRect(a, b, c, d) if c and d then return setmetatable({ ImVec2(a, b), ImVec2(c, d) }, IM_RECT) end return setmetatable({ ImVec2(a and a.x or 0, a and a.y or 0), ImVec2(b and b.x or 0, b and b.y or 0) }, IM_RECT) end

function IM_RECT:__eq(other) return self[1] == other[1] and self[2] == other[2] end
function IM_RECT:__tostring() return string.format("ImRect(Min: %g,%g, Max: %g,%g)", self.Min.x, self.Min.y, self.Max.x, self.Max.y) end

--- @param p ImRect|ImVec2
function IM_RECT:Contains(p)
    if p.Min then
        --- @cast p ImRect
        return p[1][1] >= self[1][1] and p[2][1] <= self[2][1] and p[1][2] >= self[1][2] and p[2][2] <= self[2][2]
    else
        --- @cast p ImVec2
        return p[1] >= self[1][1] and p[2] >= self[1][2] and p[1] < self[2][1] and p[2] < self[2][2]
    end
end

--- @param p   ImVec2
--- @param pad ImVec2
function IM_RECT:ContainsWithPad(p, pad)
    return p[1] >= self[1][1] - pad[1] and p[2] >= self[1][2] - pad[2] and p[1] < self[2][1] + pad[1] and p[2] < self[2][2] + pad[2]
end

--- @param r ImRect
function IM_RECT:Overlaps(r)
    return r[1][2] < self[2][2] and r[2][2] > self[1][2] and r[1][1] < self[2][1] and r[2][1] > self[1][1]
end

--- @nodiscard
function IM_RECT:GetCenter() return ImVec2((self[1][1] + self[2][1]) * 0.5, (self[1][2] + self[2][2]) * 0.5) end
function IM_RECT:GetWidth() return self[2][1] - self[1][1] end
function IM_RECT:GetHeight() return self[2][2] - self[1][2] end
--- @nodiscard
function IM_RECT:GetSize() return ImVec2(self[2][1] - self[1][1], self[2][2] - self[1][2]) end

--- @nodiscard
function IM_RECT:GetTL() return ImVec2(self[1][1], self[1][2]) end
--- @nodiscard
function IM_RECT:GetTR() return ImVec2(self[2][1], self[1][2]) end
--- @nodiscard
function IM_RECT:GetBL() return ImVec2(self[1][1], self[2][2]) end
--- @nodiscard
function IM_RECT:GetBR() return ImVec2(self[2][1], self[2][2]) end

--- @param r ImRect
function IM_RECT:ClipWith(r)
    ImVec2_Copy(self[1], ImMax(self[1], r[1])); ImVec2_Copy(self[2], ImMin(self[2], r[2]))
end

--- @param r ImRect
function IM_RECT:ClipWithFull(r)
    ImVec2_Copy(self[1], ImClamp(self[1], r[1], r[2])); ImVec2_Copy(self[2], ImClamp(self[2], r[1], r[2]))
end

--- @param inset_min ImVec2
--- @param inset_max ImVec2
function IM_RECT:ShrinkClamp(inset_min, inset_max)
    self.Min.x = ImMin(self.Min.x + inset_min.x, self.Max.x)
    self.Min.y = ImMin(self.Min.y + inset_min.y, self.Max.y)
    self.Max.x = ImMax(self.Max.x - inset_max.x, self.Min.x)
    self.Max.y = ImMax(self.Max.y - inset_max.y, self.Min.y)
end

--- @param p ImRect|ImVec2
function IM_RECT:Add(p)
    if p.Min then
        --- @cast p ImRect
        if (self[1][1] > p[1][1]) then self[1][1] = p[1][1] end
        if (self[1][2] > p[1][2]) then self[1][2] = p[1][2] end
        if (self[2][1] < p[2][1]) then self[2][1] = p[2][1] end
        if (self[2][2] < p[2][2]) then self[2][2] = p[2][2] end
    else
        --- @cast p ImVec2
        if p[1] < self[1][1] then self[1][1] = p[1] end
        if p[2] < self[1][2] then self[1][2] = p[2] end
        if p[1] > self[2][1] then self[2][1] = p[1] end
        if p[2] > self[2][2] then self[2][2] = p[2] end
    end
end

--- @param amount float|ImVec2
function IM_RECT:Expand(amount)
    if     type(amount) == "number" then
        self[1][1] = self[1][1] - amount; self[1][2] = self[1][2] - amount
        self[2][1] = self[2][1] + amount; self[2][2] = self[2][2] + amount
    elseif type(amount) == "table"  then
        self[1][1] = self[1][1] - amount[1]; self[1][2] = self[1][2] - amount[2]
        self[2][1] = self[2][1] + amount[1]; self[2][2] = self[2][2] + amount[2]
    end
end

--- @nodiscard
function IM_RECT:ToVec4()
    return ImVec4(self[1][1], self[1][2], self[2][1], self[2][2])
end

--- @param d ImVec2
function IM_RECT:Translate(d)
    self[1][1] = self[1][1] + d[1]; self[1][2] = self[1][2] + d[2]
    self[2][1] = self[2][1] + d[1]; self[2][2] = self[2][2] + d[2]
end

--- @param dy float
function IM_RECT:TranslateY(dy)
    self[1][2] = self[1][2] + dy; self[2][2] = self[2][2] + dy
end

function IM_RECT:IsInverted() return self[1][1] > self[2][1] or self[1][2] > self[2][2] end

function IM_RECT:GetArea() return (self[2][1] - self[1][1]) * (self[2][2] - self[1][2]) end

--- @nodiscard
function IM_RECT:AsVec4() return ImVec4(self[1][1], self[1][2], self[2][1], self[2][2]) end

--- @param dest ImRect
--- @param src  ImRect
function ImRect_Copy(dest, src)
    dest[1][1] = src[1][1]; dest[1][2] = src[1][2]
    dest[2][1] = src[2][1]; dest[2][2] = src[2][2]
end

--- @param dest ImRect
--- @param src  ImVec4
function ImRect_CopyFromV4(dest, src)
    dest[1][1] = src[1]; dest[1][2] = src[2]
    dest[2][1] = src[3]; dest[2][2] = src[4]
end

--- @param _ARRAY ImU32[]
--- @param _N     int # 0-based
function IM_BITARRAY_TESTBIT(_ARRAY, _N)
    return bitAnd(_ARRAY[bitRShift(_N, 5) + 1], bitLShift(1, bitAnd(_N, 31))) ~= 0
end

--- @param _ARRAY ImU32[]
--- @param _N     int # 0-based
function IM_BITARRAY_CLEARBIT(_ARRAY, _N)
    local idx = bitRShift(_N, 5) + 1
    _ARRAY[idx] = bitAnd(_ARRAY[idx], bitNot(bitLShift(1, bitAnd(_N, 31))))
end

--- @param bitcount int
--- @return size_t
function ImBitArrayGetStorageSizeInBytes(bitcount)
    return bitLShift(bitRShift(bitcount + 31, 5), 2)
end

--- @param arr      ImU32[]
--- @param bitcount int
function ImBitArrayClearAllBits(arr, bitcount)
    for i = 1, bitRShift(bitcount + 31, 5) do
        arr[i] = 0
    end
end

--- @param arr ImU32[]
--- @param n   int # 0-based
--- @return bool
function ImBitArrayTestBit(arr, n)
    local mask = bitLShift(1, bitAnd(n, 31))
    return bitAnd(arr[bitRShift(n, 5) + 1], mask) ~= 0
end

--- @param arr ImU32[]
--- @param n   int # 0-based
function ImBitArrayClearBit(arr, n)
    local mask = bitLShift(1, bitAnd(n, 31))
    local idx = bitRShift(n, 5) + 1
    arr[idx] = bitAnd(arr[idx], bitNot(mask))
end

--- @param arr ImU32[]
--- @param n   int # 0-based
function ImBitArraySetBit(arr, n)
    local mask = bitLShift(1, bitAnd(n, 31))
    local idx = bitRShift(n, 5) + 1
    arr[idx] = bitOr(arr[idx], mask)
end

-- Works on range [n..n2)
--- @param arr ImU32[]
--- @param n   int # 0-based
--- @param n2  int # exclusive
function ImBitArraySetBitRange(arr, n, n2)
    n2 = n2 - 1
    while n <= n2 do
        local a_mod = bitAnd(n, 31)
        local b_mod = (n2 > bitOr(n, 31) and 31 or bitAnd(n2, 31)) + 1
        -- LUA: handle the 32-bit endpoint explicitly because LuaJIT shifts wrap modulo 32
        local mask_hi = -1
        if b_mod < 32 then
            mask_hi = bitLShift(1, b_mod) - 1
        end
        local mask = bitAnd(mask_hi, bitNot(bitLShift(1, a_mod) - 1))
        local idx = bitRShift(n, 5) + 1
        arr[idx] = bitOr(arr[idx], mask)
        n = bitAnd(n + 32, bitNot(31))
    end
end

--- @alias ImBitArrayPtr ImU32[]|ImSpan<ImU32>

--- @alias ImBitArrayForNamedKeys ImBitArray

--- @class (exact) ImBitArray<BITCOUNT, OFFSET>
--- @field Data              ImU32[]
--- @field private _BitCount int
--- @field private _Offset   int
local IM_BITARRAY = {}
IM_BITARRAY.__index = IM_BITARRAY

function IM_BITARRAY:ClearAllBits()
    local data = self.Data
    for i = 1, bitRShift(self._BitCount + 31, 5) do data[i] = 0 end
end

function IM_BITARRAY:SetAllBits()
    local data = self.Data
    for i = 1, bitRShift(self._BitCount + 31, 5) do data[i] = 0xFFFFFFFF end
end

--- @param n int # 0-based
--- @return boolean
function IM_BITARRAY:TestBit(n)
    n = n + self._Offset
    IM_ASSERT(n >= 0 and n < self._BitCount)
    return IM_BITARRAY_TESTBIT(self.Data, n)
end

--- @param n int # 0-based
function IM_BITARRAY:SetBit(n)
    n = n + self._Offset
    IM_ASSERT(n >= 0 and n < self._BitCount)
    ImBitArraySetBit(self.Data, n)
end

--- @param n int # 0-based
function IM_BITARRAY:ClearBit(n)
    n = n + self._Offset
    IM_ASSERT(n >= 0 and n < self._BitCount)
    ImBitArrayClearBit(self.Data, n)
end

-- Works on range [n..n2)
--- @param n  int # 0-based
--- @param n2 int # exclusive
function IM_BITARRAY:SetBitRange(n, n2)
    n = n + self._Offset
    n2 = n2 + self._Offset
    IM_ASSERT(n >= 0 and n < self._BitCount and n2 > n and n2 <= self._BitCount)
    ImBitArraySetBitRange(self.Data, n, n2)
end

--- @param BITCOUNT int
--- @param OFFSET?  int
--- @return ImBitArray
function ImBitArray(BITCOUNT, OFFSET)
    if OFFSET == nil then OFFSET = 0 end
    local this = setmetatable({ Data = {}, _BitCount = BITCOUNT, _Offset = OFFSET }, IM_BITARRAY)
    this:ClearAllBits()
    return this
end

--- @class (exact) ImBitVector
--- @field Storage ImVector<ImU32>
local IM_BITVECTOR = {}
IM_BITVECTOR.__index = IM_BITVECTOR

--- @param sz int
function IM_BITVECTOR:Create(sz)
    self.Storage:resize(bitRShift(sz + 31, 5))
    for i = 1, self.Storage.Size do
        self.Storage.Data[i] = 0
    end
end

function IM_BITVECTOR:Clear()
    self.Storage:clear()
end

--- @param n int # 0-based
--- @return bool
function IM_BITVECTOR:TestBit(n)
    IM_ASSERT(n < bitLShift(self.Storage.Size, 5))
    return IM_BITARRAY_TESTBIT(self.Storage.Data, n)
end

--- @param n int # 0-based
function IM_BITVECTOR:SetBit(n)
    IM_ASSERT(n < bitLShift(self.Storage.Size, 5))
    ImBitArraySetBit(self.Storage.Data, n)
end

--- @param n int # 0-based
function IM_BITVECTOR:ClearBit(n)
    IM_ASSERT(n < bitLShift(self.Storage.Size, 5))
    ImBitArrayClearBit(self.Storage.Data, n)
end

--- @return ImBitVector
--- @nodiscard
function ImBitVector()
    return setmetatable({ Storage = ImVector() }, IM_BITVECTOR)
end

function IM_DRAW_LIST:PathClear() self._Path:clear() end

--- @param pos ImVec2
function IM_DRAW_LIST:PathLineTo(pos) self._Path:push_back(pos) end

function IM_DRAW_LIST:PathLineToMergeDuplicate(pos)
    local path_size = self._Path.Size
    if path_size == 0 or self._Path.Data[path_size].x ~= pos.x or self._Path.Data[path_size].y ~= pos.y then
        self._Path:push_back(pos)
    end
end

function IM_DRAW_LIST:PathFillConvex(col, flags)
    if flags == nil then flags = 0 end

    self:AddConvexPolyFilled(self._Path.Data, self._Path.Size, col, flags)
    self._Path.Size = 0
end

function IM_DRAW_LIST:PathFillConcave(col)
    self:AddConcavePolyFilled(self._Path.Data, self._Path.Size, col)
    self._Path.Size = 0
end

--- @param col        ImU32
--- @param thickness? float
--- @param flags?     ImDrawFlags
function IM_DRAW_LIST:PathStroke(col, thickness, flags)
    if not thickness then thickness = 1.0 end
    if not flags     then flags     = 0   end

    self:_AddPolyline(self._Path.Data, self._Path.Size, col, thickness, flags, FLT_MAX)
    self._Path.Size = 0
end

--- @param col ImU32
function ImGui.SetNextItemColorMarker(col)
    local g = GImGui
    g.NextItemData.HasFlags = bitOr(g.NextItemData.HasFlags, ImGuiNextItemDataFlags.HasColorMarker)
    g.NextItemData.ColorMarker = col
end

--- @class ImDrawListSharedData
--- @field TexUvWhitePixel            ImVec2
--- @field TexUvLines                 ImVec4[]
--- @field TexUvCorners               ImVec4[]
--- @field FontAtlas                  ImFontAtlas
--- @field Font                       ImFont
--- @field FontSize                   float
--- @field FontScale                  float
--- @field CurveTessellationMaxError  float
--- @field CircleTessellationMaxError float
--- @field InitialDrawFlags           ImDrawFlags
--- @field ClipRectFullscreen?        ImVec4
--- @field TempBuffer                 ImVector<ImVec2>
--- @field _TempBuffer                table                   # LUA: Flat triangulator storage
--- @field DrawLists                  table<ImDrawList, true> # LUA: Weak-key non-owning registry
--- @field Context?                   ImGuiContext
--- @field ArcFastVtx                 table<ImVec2>           # 1-based table
--- @field ArcFastRadiusCutoff        float
--- @field CircleSegmentCounts        table<int>              # 1-based table
IM_DRAW_LIST_SHARED_DATA = {}
IM_DRAW_LIST_SHARED_DATA.__index = IM_DRAW_LIST_SHARED_DATA

--- @return ImDrawListSharedData
--- @nodiscard
function ImDrawListSharedData()
    local this = setmetatable({
        TexUvWhitePixel = nil,
        TexUvLines      = nil,
        TexUvCorners    = nil,
        FontAtlas       = nil,

        Font      = nil,
        FontSize  = 0,
        FontScale = 0,

        CurveTessellationMaxError  = 0,
        CircleTessellationMaxError = 0,

        InitialDrawFlags   = 0,
        ClipRectFullscreen = nil,
        TempBuffer         = ImVector(ImVec2),
        _TempBuffer        = {},
        DrawLists          = setmetatable({}, { __mode = "k" }),

        ArcFastVtx          = {},
        ArcFastRadiusCutoff = nil,
        CircleSegmentCounts = {},

        Context = nil
    }, IM_DRAW_LIST_SHARED_DATA)

    for i = 1, IM_DRAWLIST_ARCFAST_TABLE_SIZE do
        local a = ((i - 1) * 2 * IM_PI) / IM_DRAWLIST_ARCFAST_TABLE_SIZE
        this.ArcFastVtx[i] = ImVec2(ImCos(a), ImSin(a))
    end

    return this
end

local ImFontAtlasRectEntry_TCopy

--- @class ImFontAtlasBuilder
--- @field PackContext               stbrp_context
--- @field PackNodes                 ImVector<stbrp_node>
--- @field Rects                     ImVector<ImTextureRect>
--- @field RectsIndex                ImVector<ImFontAtlasRectEntry>
--- @field TempBuffer                ImVector<char>
--- @field RectsIndexFreeListStart   int
--- @field RectsPackedCount          int
--- @field RectsPackedSurface        int
--- @field RectsDiscardedCount       int
--- @field RectsDiscardedSurface     int
--- @field FrameCount                int
--- @field MaxRectSize               ImVec2
--- @field MaxRectBounds             ImVec2
--- @field LockDisableResize         bool
--- @field PreloadedAllGlyphsRanges  bool
--- @field LoadedFontDefaultAsVector ImS8
--- @field BakedPool                 ImVector<ImFontBaked>
--- @field BakedMap                  ImGuiStorage<ImFontBaked>
--- @field BakedDiscardedCount       int
--- @field PackIdMouseCursors        ImFontAtlasRectId
--- @field PackIdLinesTexData        ImFontAtlasRectId
--- @field PackIdCornersTexData      ImFontAtlasRectId
--- @field TexUvLines                ImVec4[]                       # 0-based table
--- @field TexUvCorners              ImVec4[]                       # 1-based table
local IM_FONT_ATLAS_BUILDER = {}
IM_FONT_ATLAS_BUILDER.__index = IM_FONT_ATLAS_BUILDER

--- @return ImFontAtlasBuilder
function ImFontAtlasBuilder()
    --- @type ImFontAtlasBuilder
    local this = setmetatable({}, IM_FONT_ATLAS_BUILDER)

    this.PackContext              = nil -- struct stbrp_context_opaque { char data[80]; };
    this.PackNodes                = ImVector()
    this.Rects                    = ImVector()
    this.RectsIndex               = ImVector(ImFontAtlasRectEntry, ImFontAtlasRectEntry_TCopy)
    this.TempBuffer               = ImVector()
    this.RectsIndexFreeListStart  = -1
    this.RectsPackedCount         = 0
    this.RectsPackedSurface       = 0
    this.RectsDiscardedCount      = 0
    this.RectsDiscardedSurface    = 0
    this.FrameCount               = -1
    this.MaxRectSize              = ImVec2()
    this.MaxRectBounds            = ImVec2()
    this.LockDisableResize        = false
    this.PreloadedAllGlyphsRanges = false
    this.LoadedFontDefaultAsVector = -1

    this.BakedPool           = ImVector() -- ImStableVector<ImFontBaked,32>
    this.BakedMap            = {}
    this.BakedDiscardedCount = 0

    this.PackIdMouseCursors   = -1
    this.PackIdLinesTexData   = -1
    this.PackIdCornersTexData = -1

    this.TexUvLines   = {}
    this.TexUvCorners = {}

    return this
end

--- @class ImFontStackData
--- @field Font                  ImFont
--- @field FontSizeBeforeScaling float
--- @field FontSizeAfterScaling  float

--- @return ImFontStackData
--- @param font                     ImFont
--- @param font_size_before_scaling float
--- @param font_size_after_scaling  float
--- @nodiscard
function ImFontStackData(font, font_size_before_scaling, font_size_after_scaling)
    return {
        Font                  = font,
        FontSizeBeforeScaling = font_size_before_scaling,
        FontSizeAfterScaling  = font_size_after_scaling
    }
end

ImGuiCol.TextMixedValue = ImGuiCol.TextDisabled

--- `GetVarPtr()` is currently only used on `g.Style` in Dear ImGui, and we don't have pointers!
--- @class ImGuiStyleVarInfo
--- @field Count    ImU32
--- @field DataType ImGuiDataType
--- @field Key      string        # key in parent structure. Note that the cpp Dear ImGui uses `ImU32 Offset`!

--- @param count     ImU32
--- @param data_type ImGuiDataType
--- @param key       string
--- @return ImGuiStyleVarInfo
--- @nodiscard
function ImGuiStyleVarInfo(count, data_type, key)
    return { Count = count, DataType = data_type, Key = key }
end

--- @class ImGuiStyleMod
--- @field VarIdx       ImGuiStyleVar
--- @field BackupVal    table

--- @param idx ImGuiStyleVar
--- @param v   int|float|ImVec2
function ImGuiStyleMod(idx, v)
    local this = { VarIdx = idx, BackupVal = {nil, nil} }
    --- @cast this ImGuiStyleMod

    if type(v) == "number" then
        this.BackupVal[1] = v
    else -- ImVec2
        this.BackupVal[1] = v.x; this.BackupVal[2] = v.y
    end

    return this
end

--- Type information associated to one ImGuiDataType. Retrieve with DataTypeGetInfo()
--- @class ImGuiDataTypeInfo
--- @field Size     size_t # Size in bytes
--- @field Name     string # Short descriptive name for the type, for debugging
--- @field PrintFmt string # Default printf format for the type
--- @field ScanFmt  string # Default scanf format for the type

--- @class ImGuiLastItemData
--- @field ID          ImGuiID
--- @field ItemFlags   ImGuiItemFlags
--- @field StatusFlags ImGuiItemStatusFlags
--- @field Rect        ImRect
--- @field NavRect     ImRect
--- @field DisplayRect ImRect
--- @field ClipRect    ImRect
--- @field Shortcut    ImGuiKeyChord

--- @return ImGuiLastItemData
--- @nodiscard
function ImGuiLastItemData()
    return {
        ID          = 0,
        ItemFlags   = 0,
        StatusFlags = 0,
        Rect        = ImRect(),
        NavRect     = ImRect(),

        DisplayRect = ImRect(),
        ClipRect    = ImRect(),
        Shortcut    = 0
    }
end

--- @param dest ImGuiLastItemData
--- @param src  ImGuiLastItemData
function ImGuiLastItemData_Copy(dest, src)
    dest.ID = src.ID
    dest.ItemFlags = src.ItemFlags
    dest.StatusFlags = src.StatusFlags
    ImRect_Copy(dest.Rect, src.Rect)
    ImRect_Copy(dest.NavRect, src.NavRect)
    ImRect_Copy(dest.DisplayRect, src.DisplayRect)
    ImRect_Copy(dest.ClipRect, src.ClipRect)
    dest.Shortcut = src.Shortcut
end

--- @class ImGuiTreeNodeStackData
--- @field ID                   ImGuiID
--- @field TreeFlags            ImGuiTreeNodeFlags
--- @field ItemFlags            ImGuiItemFlags
--- @field NavRect              ImRect
--- @field DrawLinesX1          float
--- @field DrawLinesToNodesY2   float
--- @field DrawLinesTableColumn ImGuiTableColumnIdx

--- @return ImGuiTreeNodeStackData
--- @nodiscard
local function ImGuiTreeNodeStackData()
    return {
        ID                   = nil,
        TreeFlags            = nil,
        ItemFlags            = nil,
        NavRect              = ImRect(),
        DrawLinesX1          = nil,
        DrawLinesToNodesY2   = nil,
        DrawLinesTableColumn = nil
    }
end

--- @class ImGuiNextItemData
--- @field HasFlags          ImGuiNextItemDataFlags
--- @field ItemFlagsSet      ImGuiItemFlags
--- @field FocusScopeId      ImGuiID
--- @field SelectionUserData any
--- @field Width             number
--- @field Shortcut          ImGuiKeyChord
--- @field ShortcutFlags     ImGuiInputFlags
--- @field OpenVal           boolean
--- @field OpenCond          ImGuiCond
--- @field RefVal            any
--- @field StorageId         ImGuiID
--- @field ColorMarker       ImU32
local IMGUI_NEXT_ITEM_DATA = {}
IMGUI_NEXT_ITEM_DATA.__index = IMGUI_NEXT_ITEM_DATA

function IMGUI_NEXT_ITEM_DATA:ClearFlags()
    self.HasFlags = ImGuiNextItemDataFlags.None
    self.ItemFlagsSet = ImGuiItemFlags.None
end

--- @return ImGuiNextItemData
--- @nodiscard
function ImGuiNextItemData()
    return setmetatable({
        HasFlags          = 0,
        ItemFlagsSet      = 0,

        FocusScopeId      = 0,
        SelectionUserData = -1,
        Width             = 0.0,
        Shortcut          = 0,
        ShortcutFlags     = 0,
        OpenVal           = false,
        OpenCond          = 0,
        RefVal            = 0,
        StorageId         = 0,
        ColorMarker       = 0
    }, IMGUI_NEXT_ITEM_DATA)
end

--- @param dest ImGuiNextItemData
--- @param src  ImGuiNextItemData
function ImGuiNextItemData_Copy(dest, src)
    dest.HasFlags          = src.HasFlags
    dest.ItemFlagsSet      = src.ItemFlagsSet
    dest.FocusScopeId      = src.FocusScopeId
    dest.SelectionUserData = src.SelectionUserData
    dest.Width             = src.Width
    dest.Shortcut          = src.Shortcut
    dest.ShortcutFlags     = src.ShortcutFlags
    dest.OpenVal           = src.OpenVal
    dest.OpenCond          = src.OpenCond
    dest.RefVal            = src.RefVal
    dest.StorageId         = src.StorageId
    dest.ColorMarker       = src.ColorMarker
end

--- @class ImGuiNextWindowData
--- @field HasFlags             ImGuiNextWindowDataFlags
--- @field PosCond              ImGuiCond
--- @field SizeCond             ImGuiCond
--- @field CollapsedCond        ImGuiCond
--- @field PosVal               ImVec2?
--- @field PosPivotVal          ImVec2?
--- @field SizeVal              ImVec2?
--- @field ContentSizeVal       ImVec2?
--- @field ScrollVal            ImVec2?
--- @field WindowFlagsSet       ImGuiWindowFlags? # Flags to set. Use SetNextWindowFlags()
--- @field WindowFlagsClear     ImGuiWindowFlags?
--- @field ChildFlagsSet        ImGuiChildFlags?  # Flags to set. Use SetNextWindowChildFlags()
--- @field ChildFlagsClear      ImGuiChildFlags?
--- @field CollapsedVal         boolean?
--- @field SizeConstraintRect   ImRect?
--- @field SizeCallback         function?
--- @field SizeCallbackUserData any
--- @field BgAlphaVal           number?
--- @field MenuBarOffsetMinVal  ImVec2?
--- @field RefreshFlagsVal      int?
local IMGUI_NEXT_WINDOW_DATA = {}
IMGUI_NEXT_WINDOW_DATA.__index = IMGUI_NEXT_WINDOW_DATA

function IMGUI_NEXT_WINDOW_DATA:ClearFlags()
    self.HasFlags = ImGuiNextWindowDataFlags.None
end

--- @return ImGuiNextWindowData
--- @nodiscard
function ImGuiNextWindowData()
    return setmetatable({
        HasFlags = 0,

        PosCond              = 0,
        SizeCond             = 0,
        CollapsedCond        = 0,
        PosVal               = ImVec2(),
        PosPivotVal          = ImVec2(),
        SizeVal              = ImVec2(),
        ContentSizeVal       = ImVec2(),
        ScrollVal            = ImVec2(),
        WindowFlagsSet       = nil,
        WindowFlagsClear     = nil,
        ChildFlagsSet        = nil,
        ChildFlagsClear      = nil,
        CollapsedVal         = nil,
        SizeConstraintRect   = nil,
        SizeCallback         = nil,
        SizeCallbackUserData = nil,
        BgAlphaVal           = nil,
        MenuBarOffsetMinVal  = ImVec2(),
        RefreshFlagsVal      = nil
    }, IMGUI_NEXT_WINDOW_DATA)
end

--- @enum ImGuiWindowBgClickFlags
ImGuiWindowBgClickFlags = {
    None = 0,
    Move = bitLShift(1, 0),
}

--- @enum ImGuiNextWindowDataFlags
ImGuiNextWindowDataFlags = {
    None              = 0,
    HasPos            = bitLShift(1, 0),
    HasSize           = bitLShift(1, 1),
    HasContentSize    = bitLShift(1, 2),
    HasCollapsed      = bitLShift(1, 3),
    HasSizeConstraint = bitLShift(1, 4),
    HasFocus          = bitLShift(1, 5),
    HasBgAlpha        = bitLShift(1, 6),
    HasScroll         = bitLShift(1, 7),
    HasWindowFlags    = bitLShift(1, 8),
    HasChildFlags     = bitLShift(1, 9),
    HasRefreshPolicy  = bitLShift(1, 10),
    HasViewport       = bitLShift(1, 11),
    HasDock           = bitLShift(1, 12),
    HasWindowClass    = bitLShift(1, 13)
}

--- @enum ImGuiLayoutType
ImGuiLayoutType =
{
    Horizontal = 0,
    Vertical   = 1
}

--- @enum ImGuiSeparatorFlags
ImGuiSeparatorFlags =
{
    None           = 0,
    Horizontal     = bitLShift(1, 0), -- Axis default to current layout type, so generally Horizontal unless e.g. in a menu bar
    Vertical       = bitLShift(1, 1),
    SpanAllColumns = bitLShift(1, 2)  -- Make separator cover all columns of a legacy Columns() set
}

--- @class ImGuiStyle
IMGUI_STYLE = {}
IMGUI_STYLE.__index = IMGUI_STYLE

--- @return ImGuiStyle
--- @nodiscard
function ImGuiStyle()
    --- @type ImGuiStyle
    local this = {
        FontSizeBase  = 0.0,
        FontScaleMain = 1.0,
        FontScaleDpi  = 1.0,

        Alpha = 1.0,
        DisabledAlpha = 0.60,

        FramePadding = ImVec2(4, 3),
        FrameRounding = 0.0,
        FrameBorderSize = 0.0,
        WindowPadding = ImVec2(8, 8),

        TouchExtraPadding = ImVec2(0, 0),
        IndentSpacing = 21.0,

        WindowRounding = 0,
        WindowBorderSize = 1,

        ScrollbarSize     = 14.0,
        ScrollbarRounding = 9.0,
        ScrollbarPadding  = 2.0,
        GrabMinSize = 12.0,
        GrabRounding = 0.0,
        ImageRounding = 0.0,
        ImageBorderSize = 0.0,

        WindowBorderHoverPadding = 4.0,

        TreeLinesFlags = ImGuiTreeNodeFlags.DrawLinesNone,
        TreeLinesSize  = 1.0,
        TreeLinesRounding = 0.0,
        MenuItemRounding = 0.0,
        SelectableRounding = 0.0,

        ColorMarkerSize = 3.0,
        ColorButtonPosition = ImGuiDir.Right,

        InputTextCursorSize = 1.0,
        SeparatorSize           = 1.0,
        SeparatorTextBorderSize = 3.0,
        SeparatorTextAlign      = ImVec2(0.0, 0.5),
        SeparatorTextPadding    = ImVec2(20.0, 3.0),

        DisplaySafeAreaPadding = ImVec2(3, 3),
        DisplayWindowPadding = ImVec2(19, 19),

        SymbolArrowSizeFactor      = ImVec2(0.72, 0.40),
        SymbolArrowThicknessFactor = 0.30,

        AntiAliasedLines    = true,
        AntiAliasedLineEnds = false,
        AntiAliasedFill     = true,

        CurveTessellationMaxError  = 1.12,
        CircleTessellationMaxError = 0.30,

        HoverStationaryDelay = 0.15,
        HoverDelayShort = 0.15,
        HoverDelayNormal = 0.40,

        Colors = {},

        ButtonTextAlign = ImVec2(0.5, 0.5),
        SelectableTextAlign = ImVec2(0.0, 0.0),

        WindowMinSize = ImVec2(32, 32),
        WindowTitleAlign = ImVec2(0.0, 0.5),
        WindowMenuButtonPosition = ImGuiDir.Left,
        ChildRounding = 0.0,
        ChildBorderSize = 1.0,
        PopupRounding = 0.0,
        PopupBorderSize = 1.0,

        DockingSeparatorSize = 2.0,
        MouseCursorScale = 1.0,

        ItemSpacing = ImVec2(8, 4),
        ItemInnerSpacing = ImVec2(4, 4),
        CellPadding = ImVec2(4, 2),

        ColumnsMinSpacing = 6.0,

        LogSliderDeadzone = 4.0,

        TabRounding = 5.0,
        TabBorderSize = 0.0,
        TabMinWidthBase = 1.0,
        TabMinWidthShrink = 80.0,
        TabCloseButtonMinWidthSelected = -1.0,
        TabCloseButtonMinWidthUnselected = 0.0,
        TabBarBorderSize = 1.0,
        TabBarOverlineSize = 1.0,
        TableAngledHeadersAngle = 35.0 * (IM_PI / 180.0),
        TableAngledHeadersTextAlign = ImVec2(0.5, 0.0),

        DragDropTargetRounding = 0.0,
        DragDropTargetBorderSize = 2.0,
        DragDropTargetPadding = 3.0,

        HoverFlagsForTooltipMouse = bitOr(ImGuiHoveredFlags.Stationary, ImGuiHoveredFlags.DelayShort, ImGuiHoveredFlags.AllowWhenDisabled),
        HoverFlagsForTooltipNav = bitOr(ImGuiHoveredFlags.NoSharedDelay, ImGuiHoveredFlags.DelayNormal, ImGuiHoveredFlags.AllowWhenDisabled),

        -- [Internal]
        _MainScale = 1.0,
        _NextFrameFontSizeBase = 0.0
    }

    ImGui.StyleColorsDark(this)

    setmetatable(this, IMGUI_STYLE)

    return this
end

--- @class ImGuiWindowStackData

--- @return ImGuiWindowStackData
--- @nodiscard
function ImGuiWindowStackData()
    return {
        Window                              = nil,
        ParentLastItemDataBackup            = ImGuiLastItemData(),
        StackSizesInBegin                   = nil,
        DisabledOverrideReenable            = nil,
        DisabledOverrideReenableAlphaBackup = nil,
        ParentLastComboPreviewRect          = ImRect()
    }
end

--- @class ImGuiComboPreviewData
--- @field PreviewRect                  ImRect
--- @field BackupCursorPos              ImVec2
--- @field BackupCursorMaxPos           ImVec2
--- @field BackupCursorPosPrevLine      ImVec2
--- @field BackupPrevLineTextBaseOffset float
--- @field BackupWorkRectMaxX           float
--- @field BackupContentRectMaxX        float
--- @field BackupLayout                 ImGuiLayoutType
--- @field WithinPreview                bool

--- @return ImGuiComboPreviewData
--- @nodiscard
local function ImGuiComboPreviewData()
    return {
        PreviewRect                  = ImRect(),
        BackupCursorPos              = ImVec2(),
        BackupCursorMaxPos           = ImVec2(),
        BackupCursorPosPrevLine      = ImVec2(),
        BackupPrevLineTextBaseOffset = 0.0,
        BackupWorkRectMaxX           = 0.0,
        BackupContentRectMaxX        = 0.0,
        BackupLayout                 = 0,
        WithinPreview                = false
    }
end

--- @alias IMSTB_TEXTEDIT_STRING ImGuiInputTextState

--- @alias ImStbTexteditState STB_TexteditState

--- @class ImGuiInputTextState
--- @field Ctx                  ImGuiContext        # parent UI context (needs to be set explicitly by parent)
--- @field Stb                  ImStbTexteditState  # State for stb_textedit.lua
--- @field Flags                ImGuiInputTextFlags
--- @field ID                   ImGuiID             # widget id owning the text state
--- @field LastFrameActive      int
--- @field TextLen              int                 # UTF-8 length of the string in TextA (in bytes)
--- @field TextSrc              ImStringBuffer      # == TextA.Data unless read-only, in which case == buf passed to InputText(). For _ReadOnly fields, pointer will be null outside the InputText() call
--- @field TextA                ImVector<char>      # main UTF8 buffer. TextA.Size is a buffer size! Should always be >= buf_size passed by user (and of course >= CurLenA + 1)
--- @field TextToRevertTo       ImVector<char>      # value to revert to when pressing Escape = backup of end-user buffer at the time of focus (in UTF-8, unaltered)
--- @field CallbackTextBackup   ImVector<char>      # temporary storage for callback to support automatic reconcile of undo-stack
--- @field BufCapacity          int                 # end-user buffer capacity (include zero terminator)
--- @field Scroll               ImVec2              # horizontal offset (managed manually) + vertical scrolling (pulled from child window's own Scroll.y)
--- @field LineCount            int                 # last line count (solely for debugging)
--- @field WrapWidth            float               # word-wrapping width
--- @field CursorAnim           float               # timer for cursor blink, reset on every user action so the cursor reappears immediately
--- @field CursorFollow         bool                # set when we want scrolling to follow the current cursor position (not always!)
--- @field CursorCenterY        bool                # set when we want scrolling to be centered over the cursor position (while resizing a word-wrapping field)
--- @field SelectedAllMouseLock bool                # after a double-click to select all, we ignore further mouse drags to update selection
--- @field EditedBefore         bool                # edited since activated
--- @field EditedThisFrame      bool                # edited this frame
--- @field ValidatedThisFrame   bool
IMGUI_INPUT_TEXT_STATE = {}
IMGUI_INPUT_TEXT_STATE.__index = IMGUI_INPUT_TEXT_STATE

local function ImGuiInputTextState()
    local this = {
        Ctx   = nil,
        Stb   = STB_TexteditState(), -- FIXME: no global!
        Flags = 0,
        ID    = 0,

        TextLen            = 0,
        TextSrc            = nil,
        TextA              = ImVector(),
        TextToRevertTo     = ImVector(),
        CallbackTextBackup = ImVector(),

        BufCapacity = 0,
        Scroll      = ImVec2(),
        LineCount   = 0,
        WrapWidth   = 0.0,

        CursorAnim    = 0.0,
        CursorFollow  = false,
        CursorCenterY = false,
        SelectedAllMouseLock = false,
        EditedBefore = false,
        EditedThisFrame = false,
        ValidatedThisFrame = false,
    }

    return setmetatable(this, IMGUI_INPUT_TEXT_STATE)
end

--- @class ImGuiInputTextDeactivatedState
--- @field ID          ImGuiID        # widget id owning the text state (which just got deactivated)
--- @field ElapseFrame int
--- @field TextA       ImVector<char> # text buffer
local IMGUI_INPUT_TEXT_DEACTIVATED_STATE = {}
IMGUI_INPUT_TEXT_DEACTIVATED_STATE.__index = IMGUI_INPUT_TEXT_DEACTIVATED_STATE

function IMGUI_INPUT_TEXT_DEACTIVATED_STATE:ClearFreeMemory()
    self.ID = 0
    self.ElapseFrame = 0
    self.TextA:clear()
end

--- @return ImGuiInputTextDeactivatedState
--- @nodiscard
local function ImGuiInputTextDeactivatedState()
    return setmetatable({
        ID          = 0,
        ElapseFrame = 0,
        TextA       = ImVector()
    }, IMGUI_INPUT_TEXT_DEACTIVATED_STATE)
end

--- @alias ImGuiKeyRoutingIndex ImS16

--- @class ImGuiKeyRoutingData
--- @field NextEntryIndex   ImGuiKeyRoutingIndex
--- @field Mods             ImU16
--- @field RoutingCurrScore ImU16
--- @field RoutingNextScore ImU16
--- @field RoutingCurr      ImGuiID
--- @field RoutingNext      ImGuiID

--- @return ImGuiKeyRoutingData
--- @nodiscard
function ImGuiKeyRoutingData()
    return {
        NextEntryIndex = -1,
        Mods = 0,
        RoutingCurrScore = 0,
        RoutingNextScore = 0,
        RoutingCurr = ImGuiKeyOwner_NoOwner,
        RoutingNext = ImGuiKeyOwner_NoOwner
    }
end

--- @class ImGuiKeyRoutingTable
--- @field Index       ImGuiKeyRoutingIndex[]
--- @field Entries     ImVector<ImGuiKeyRoutingData>
--- @field EntriesNext ImVector<ImGuiKeyRoutingData>
local _ImGuiKeyRoutingTable = {}
_ImGuiKeyRoutingTable.__index = _ImGuiKeyRoutingTable

function _ImGuiKeyRoutingTable:Clear()
    for n = 1, ImGuiKey.NamedKey_COUNT do self.Index[n] = -1 end
    self.Entries:clear()
    self.EntriesNext:clear()
end

--- @return ImGuiKeyRoutingTable
local function ImGuiKeyRoutingTable()
    local this = setmetatable({
        Index       = {},
        Entries     = ImVector(),
        EntriesNext = ImVector()
    }, _ImGuiKeyRoutingTable)

    this:Clear()

    return this
end

--- @alias ImPool<T> table<ImGuiID, T>

ImPool =
{
    --- @generic T
    --- @param pool ImPool<T>
    --- @param key  ImGuiID
    --- @return T?
    GetByKey = function(pool, key)
        return pool[key]
    end,

    --- @generic T
    --- @param pool        ImPool<T>
    --- @param key         ImGuiID
    --- @param constructor fun(): T
    --- @return T
    GetOrAddByKey = function(pool, key, constructor)
        local value = pool[key]
        if value == nil then
            value = constructor()
            pool[key] = value
        end
        return value
    end,

    --- @generic T
    --- @param pool ImPool<T>
    --- @param key  ImGuiID
    Remove = function(pool, key)
        pool[key] = nil
    end
}

-- LUA: spans index a flat backing table using slot offsets instead of typed pointers
--- @class (exact) ImSpan<T>: { [integer]: T }
--- @field Data            table?
--- @field private _Offset int
--- @field private _Size   int
local IM_SPAN = {}

--- @param key string|int
--- @return any
function IM_SPAN:__index(key)
    if type(key) == "number" then
        IM_ASSERT(key >= 1 and key <= self._Size)
        return self.Data[self._Offset + key]
    end
    return IM_SPAN[key]
end

--- @param key   string|int
--- @param value any
function IM_SPAN:__newindex(key, value)
    if type(key) == "number" then
        IM_ASSERT(key >= 1 and key <= self._Size)
        self.Data[self._Offset + key] = value
    else
        rawset(self, key, value)
    end
end

--- @param data?   table
--- @param size?   int
--- @param offset? int # number of slots before the span
--- @return ImSpan
--- @nodiscard
function ImSpan(data, size, offset)
    return setmetatable({ Data = data, _Offset = offset or 0, _Size = size or 0 }, IM_SPAN)
end

--- @param data    table?
--- @param size    int
--- @param offset? int # number of slots before the span
function IM_SPAN:set(data, size, offset)
    self.Data = data
    self._Offset = offset or 0
    self._Size = size
end

function IM_SPAN:clear()
    self.Data = nil
    self._Offset = 0
    self._Size = 0
end

--- @return bool
function IM_SPAN:empty() return self._Size == 0 end
--- @return int
function IM_SPAN:size() return self._Size end

--- @return int? # 1-based backing-table index
function IM_SPAN:begin()
    if self.Data == nil then
        return nil
    end
    return self._Offset + 1
end

--- @return int? # exclusive backing-table index
function IM_SPAN:end_()
    if self.Data == nil then
        return nil
    end
    return self._Offset + self._Size + 1
end

--- @param it int # 1-based backing-table index
--- @return int # 1-based span index
function IM_SPAN:index_from_ptr(it)
    IM_ASSERT(it > self._Offset and it <= self._Offset + self._Size)
    return it - self._Offset
end

--- @param dest ImSpan
--- @param src  ImSpan
function ImSpan_Copy(dest, src)
    local first = src:begin()
    dest:set(src.Data, src:size(), first ~= nil and first - 1 or 0)
end

-- LUA: sizes use slots instead of bytes; no alignment
--- @class (exact) ImSpanAllocator<CHUNKS>
--- @field BasePtr         table?
--- @field CurrOff         int
--- @field CurrIdx         int
--- @field Offsets         int[]
--- @field Sizes           int[]
--- @field private _Chunks int
local IM_SPAN_ALLOCATOR = {}
IM_SPAN_ALLOCATOR.__index = IM_SPAN_ALLOCATOR

--- @param CHUNKS int
--- @return ImSpanAllocator
--- @nodiscard
function ImSpanAllocator(CHUNKS)
    local this = setmetatable({ BasePtr = nil, CurrOff = 0, CurrIdx = 1, Offsets = {}, Sizes = {}, _Chunks = CHUNKS }, IM_SPAN_ALLOCATOR)
    for n = 1, CHUNKS do
        this.Offsets[n] = 0
        this.Sizes[n] = 0
    end
    return this
end

--- @param n  int # 1-based chunk index
--- @param sz size_t
function IM_SPAN_ALLOCATOR:Reserve(n, sz)
    IM_ASSERT(n == self.CurrIdx and n <= self._Chunks)
    self.Offsets[n] = self.CurrOff
    self.Sizes[n] = sz
    self.CurrIdx = self.CurrIdx + 1
    self.CurrOff = self.CurrOff + sz
end

-- _NOT_ `GetArenaSizeInBytes`!
--- @return int
function IM_SPAN_ALLOCATOR:GetArenaSizeInSlots()
    return self.CurrOff
end

--- @param base_ptr table
function IM_SPAN_ALLOCATOR:SetArenaBasePtr(base_ptr)
    self.BasePtr = base_ptr
end

--- @param n int # 1-based chunk index
--- @return int # 1-based backing-table index
function IM_SPAN_ALLOCATOR:GetSpanPtrBegin(n)
    IM_ASSERT(n >= 1 and n <= self._Chunks and self.CurrIdx == self._Chunks + 1)
    return self.Offsets[n] + 1
end

--- @param n int # 1-based chunk index
--- @return int # exclusive backing-table index
function IM_SPAN_ALLOCATOR:GetSpanPtrEnd(n)
    IM_ASSERT(n >= 1 and n <= self._Chunks and self.CurrIdx == self._Chunks + 1)
    return self.Offsets[n] + self.Sizes[n] + 1
end

--- @param n     int # 1-based chunk index
--- @param owner table
--- @param field string|int
function IM_SPAN_ALLOCATOR:GetSpan(n, owner, field)
    local first = self:GetSpanPtrBegin(n)
    local last = self:GetSpanPtrEnd(n)
    owner[field] = ImSpan(self.BasePtr, last - first, first - 1)
end

--- @class ImGuiTextIndex
--- @field Offsets   ImVector<int>
--- @field EndOffset int
local IMGUI_TEXT_INDEX = {}
IMGUI_TEXT_INDEX.__index = IMGUI_TEXT_INDEX

function IMGUI_TEXT_INDEX:clear() self.Offsets:clear(); self.EndOffset = 0; end

function IMGUI_TEXT_INDEX:get_line_begin(base, n)
    return base + (self.Offsets.Size ~= 0 and self.Offsets[n] or 0)
end

function IMGUI_TEXT_INDEX:get_line_end(base, n)
    return base + ((n + 1 < self.Offsets.Size) and (self.Offsets[n + 1] - 1) or self.EndOffset)
end

--- @return ImGuiTextIndex
local function ImGuiTextIndex()
    return setmetatable({ Offsets = ImVector(), EndOffset = 0 }, IMGUI_TEXT_INDEX)
end

--- @class (exact) ImGuiPackedDate
--- @field Year  ImU16
--- @field Month ImU16
--- @field Day   ImU16
local IMGUI_PACKED_DATE = {}
IMGUI_PACKED_DATE.__index = IMGUI_PACKED_DATE

--- @param yyyymmdd? int
--- @return ImGuiPackedDate
--- @nodiscard
function ImGuiPackedDate(yyyymmdd)
    local this = setmetatable({ Year = 0, Month = 0, Day = 0 }, IMGUI_PACKED_DATE)
    if yyyymmdd ~= nil then
        local year = ImTrunc(yyyymmdd / 10000)
        local month = ImTrunc(yyyymmdd / 100)
        this.Year = bitAnd(year - 2000, 0x7F)
        this.Month = bitAnd(month - year * 100, 0xF)
        this.Day = bitAnd(yyyymmdd - month * 100, 0x1F)
    end
    return this
end

--- @return bool
function IMGUI_PACKED_DATE:IsValid()
    return self.Year ~= 0 and self.Month ~= 0 and self.Day ~= 0
end

--- @return int
function IMGUI_PACKED_DATE:Unpack()
    return self:IsValid() and ((self.Year + 2000) * 10000 + self.Month * 100 + self.Day) or 0
end

--- @param m int
function IMGUI_PACKED_DATE:SubtractMonths(m)
    while m > 0 do
        self.Year = bitAnd(self.Year - (self.Month == 1 and 1 or 0), 0x7F)
        self.Month = self.Month == 1 and 12 or bitAnd(self.Month - 1, 0xF)
        m = m - 1
    end
end

--- @param dest ImGuiPackedDate
--- @param src  ImGuiPackedDate
function ImGuiPackedDate_Copy(dest, src)
    dest.Year = src.Year
    dest.Month = src.Month
    dest.Day = src.Day
end

--- @class ImGuiDebugAllocEntry
--- @field FrameCount int
--- @field AllocCount int
--- @field FreeCount  int

--- @return ImGuiDebugAllocEntry
local function ImGuiDebugAllocEntry()
    return { FrameCount = 0, AllocCount = 0, FreeCount = 0 }
end

--- @class ImGuiDebugAllocInfo
--- @field TotalAllocCount int
--- @field TotalFreeCount  int
--- @field LastEntriesIdx  ImS16
--- @field LastEntriesBuf  ImGuiDebugAllocEntry[]

--- @return ImGuiDebugAllocInfo
local function ImGuiDebugAllocInfo()
    local this = {
        TotalAllocCount = 0,
        TotalFreeCount = 0,
        LastEntriesIdx = 1,
        LastEntriesBuf = {nil, nil, nil, nil, nil, nil},
    }

    for i = 1, 6 do
        this.LastEntriesBuf[i] = ImGuiDebugAllocEntry()
    end

    return this
end

--- @class ImGuiMetricsConfig

--- @return ImGuiMetricsConfig
local function ImGuiMetricsConfig()
    return
    {
        HighlightMonitorIdx = -1,
        HighlightViewportID = 0,
    }
end

---------------------------------------------------------------------------------------
-- [SECTION] CLIPPER SUPPORT
---------------------------------------------------------------------------------------

--- @class (exact) ImGuiListClipperRange
--- @field Min                 int  # 1-based item index, or truncated Y position before conversion
--- @field Max                 int  # Exclusive item index, or truncated Y position before conversion
--- @field PosToIndexConvert   bool
--- @field PosToIndexOffsetMin ImS8
--- @field PosToIndexOffsetMax ImS8

--- @param min int
--- @param max int
--- @return ImGuiListClipperRange
function ImGuiListClipperRange_FromIndices(min, max)
    return {
        Min = min,
        Max = max,
        PosToIndexConvert = false,
        PosToIndexOffsetMin = 0,
        PosToIndexOffsetMax = 0,
    }
end

--- @param y1      float
--- @param y2      float
--- @param off_min int
--- @param off_max int
--- @return ImGuiListClipperRange
function ImGuiListClipperRange_FromPositions(y1, y2, off_min, off_max)
    return {
        Min = ImTrunc(y1),
        Max = ImTrunc(y2),
        PosToIndexConvert = true,
        PosToIndexOffsetMin = ImS8(off_min),
        PosToIndexOffsetMax = ImS8(off_max),
    }
end

--- @class ImGuiListClipperData
--- @field ListClipper     ImGuiListClipper?
--- @field LossynessOffset float
--- @field StepNo          int
--- @field ItemsFrozen     int
--- @field Ranges          ImVector<ImGuiListClipperRange>
local IMGUI_LIST_CLIPPER_DATA = {}
IMGUI_LIST_CLIPPER_DATA.__index = IMGUI_LIST_CLIPPER_DATA

--- @param clipper ImGuiListClipper
function IMGUI_LIST_CLIPPER_DATA:Reset(clipper)
    self.ListClipper = clipper
    self.StepNo = 0
    self.ItemsFrozen = 0
    self.Ranges:resize(0)
end

--- @return ImGuiListClipperData
function ImGuiListClipperData()
    return setmetatable({
        ListClipper     = nil,
        LossynessOffset = 0.0,
        StepNo          = 0,
        ItemsFrozen     = 0,
        Ranges          = ImVector(),
    }, IMGUI_LIST_CLIPPER_DATA)
end

---------------------------------------------------------------------------------------
-- [SECTION] BOX-SELECT SUPPORT
---------------------------------------------------------------------------------------

--- @class ImGuiBoxSelectState
--- @field ID                    ImGuiID
--- @field IsActive              bool
--- @field IsStarting            bool
--- @field IsStartedFromVoid     bool
--- @field IsStartedSetNavIdOnce bool
--- @field RequestClear          bool
--- @field KeyMods               ImGuiKeyChord
--- @field StartPosRel           ImVec2
--- @field EndPosRel             ImVec2
--- @field ScrollAccum           ImVec2
--- @field Window                ImGuiWindow?
--- @field UnclipMode            bool
--- @field UnclipRect            ImRect
--- @field UnclipRects           [ImRect, ImRect]
--- @field BoxSelectRectPrev     ImRect
--- @field BoxSelectRectCurr     ImRect
--- @return ImGuiBoxSelectState
function ImGuiBoxSelectState()
    return {
        ID                    = 0,
        IsActive              = false,
        IsStarting            = false,
        IsStartedFromVoid     = false,
        IsStartedSetNavIdOnce = false,
        RequestClear          = false,
        KeyMods               = 0,
        StartPosRel           = ImVec2(),
        EndPosRel             = ImVec2(),
        ScrollAccum           = ImVec2(),
        Window                = nil,

        UnclipMode        = false,
        UnclipRect        = ImRect(),
        UnclipRects       = { ImRect(), ImRect() },
        BoxSelectRectPrev = ImRect(),
        BoxSelectRectCurr = ImRect(),
    }
end

--- @class ImGuiNavItemData
--- @field Window             ImGuiWindow?
--- @field ID                 ImGuiID
--- @field FocusScopeId       ImGuiID
--- @field RectRel            ImRect
--- @field ItemFlags          ImGuiItemFlags
--- @field SelectionUserData  ImGuiSelectionUserData
--- @field DistBox            float
--- @field DistCenter         float
--- @field DistAxial          float
local IMGUI_NAV_ITEM_DATA = {}
IMGUI_NAV_ITEM_DATA.__index = IMGUI_NAV_ITEM_DATA

function IMGUI_NAV_ITEM_DATA:Clear()
    self.Window             = nil
    self.ID                 = 0
    self.FocusScopeId       = 0
    self.ItemFlags          = 0
    self.SelectionUserData  = ImGuiSelectionUserData_Invalid
    self.DistBox    = FLT_MAX
    self.DistCenter = FLT_MAX
    self.DistAxial  = FLT_MAX
end

--- @return ImGuiNavItemData
local function ImGuiNavItemData()
    local this = setmetatable({ }, IMGUI_NAV_ITEM_DATA)
    this.RectRel = ImRect()
    this:Clear()
    return this
end

--- @class ImGuiShrinkWidthItem
--- @field Index        int
--- @field Width        float
--- @field InitialWidth float

--- @return ImGuiShrinkWidthItem
function ImGuiShrinkWidthItem()
    return { Index = 0, Width = 0.0, InitialWidth = 0.0 }
end

--- @alias ImGuiPtrOrIndex table

---------------------------------------------------------------------------------------
-- [SECTION] DOCKING SUPPORT
---------------------------------------------------------------------------------------

ImGuiDockNodeFlags.DockSpace                 = bitLShift(1, 10)
ImGuiDockNodeFlags.CentralNode               = bitLShift(1, 11)
ImGuiDockNodeFlags.NoTabBar                  = bitLShift(1, 12)
ImGuiDockNodeFlags.HiddenTabBar              = bitLShift(1, 13)
ImGuiDockNodeFlags.NoWindowMenuButton        = bitLShift(1, 14)
ImGuiDockNodeFlags.NoCloseButton             = bitLShift(1, 15)
ImGuiDockNodeFlags.NoResizeX                 = bitLShift(1, 16)
ImGuiDockNodeFlags.NoResizeY                 = bitLShift(1, 17)
ImGuiDockNodeFlags.DockedWindowsInFocusRoute = bitLShift(1, 18)
ImGuiDockNodeFlags.NoDockingSplitOther       = bitLShift(1, 19)
ImGuiDockNodeFlags.NoDockingOverMe           = bitLShift(1, 20)
ImGuiDockNodeFlags.NoDockingOverOther        = bitLShift(1, 21)
ImGuiDockNodeFlags.NoDockingOverEmpty        = bitLShift(1, 22)
ImGuiDockNodeFlags.NoDocking                 = bitOr(ImGuiDockNodeFlags.NoDockingOverMe, ImGuiDockNodeFlags.NoDockingOverOther, ImGuiDockNodeFlags.NoDockingOverEmpty, ImGuiDockNodeFlags.NoDockingSplit, ImGuiDockNodeFlags.NoDockingSplitOther)
ImGuiDockNodeFlags.SharedFlagsInheritMask_   = bitNot(0)
ImGuiDockNodeFlags.NoResizeFlagsMask_        = bitOr(ImGuiDockNodeFlags.NoResize, ImGuiDockNodeFlags.NoResizeX, ImGuiDockNodeFlags.NoResizeY)
ImGuiDockNodeFlags.LocalFlagsTransferMask_   = bitOr(ImGuiDockNodeFlags.NoDockingSplit, ImGuiDockNodeFlags.NoResizeFlagsMask_, ImGuiDockNodeFlags.AutoHideTabBar, ImGuiDockNodeFlags.CentralNode, ImGuiDockNodeFlags.NoTabBar, ImGuiDockNodeFlags.HiddenTabBar, ImGuiDockNodeFlags.NoWindowMenuButton, ImGuiDockNodeFlags.NoCloseButton)
ImGuiDockNodeFlags.SavedFlagsMask_           = bitOr(ImGuiDockNodeFlags.NoResizeFlagsMask_, ImGuiDockNodeFlags.DockSpace, ImGuiDockNodeFlags.CentralNode, ImGuiDockNodeFlags.NoTabBar, ImGuiDockNodeFlags.HiddenTabBar, ImGuiDockNodeFlags.NoWindowMenuButton, ImGuiDockNodeFlags.NoCloseButton)

--- @enum ImGuiDataAuthority
ImGuiDataAuthority = {
    Auto     = 0,
    DockNode = 1,
    Window   = 2,
}

--- @enum ImGuiDockNodeState
ImGuiDockNodeState = {
    Unknown                                   = 0,
    HostWindowHiddenBecauseSingleWindow       = 1,
    HostWindowHiddenBecauseWindowsAreResizing = 2,
    HostWindowVisible                         = 3,
}

--- @class ImGuiDockNode
--- @field ID                     ImGuiID
--- @field SharedFlags            ImGuiDockNodeFlags
--- @field LocalFlags             ImGuiDockNodeFlags
--- @field LocalFlagsInWindows    ImGuiDockNodeFlags
--- @field MergedFlags            ImGuiDockNodeFlags
--- @field State                  ImGuiDockNodeState
--- @field ParentNode             ImGuiDockNode?
--- @field ChildNodes             [ImGuiDockNode?, ImGuiDockNode?]
--- @field Windows                ImVector<ImGuiWindow>
--- @field TabBar                 ImGuiTabBar?
--- @field Pos                    ImVec2
--- @field Size                   ImVec2
--- @field SizeRef                ImVec2
--- @field SplitAxis              ImGuiAxis
--- @field LastBgColor            ImU32
--- @field WindowClass            ImGuiWindowClass
--- @field HostWindow             ImGuiWindow?
--- @field VisibleWindow          ImGuiWindow?
--- @field CentralNode            ImGuiDockNode?
--- @field OnlyNodeWithWindows    ImGuiDockNode?
--- @field CountNodeWithWindows   int
--- @field LastFrameAlive         int
--- @field LastFrameActive        int
--- @field LastFrameFocused       int
--- @field LastFocusedNodeId      ImGuiID
--- @field SelectedTabId          ImGuiID
--- @field WantCloseTabId         ImGuiID
--- @field RefViewportId          ImGuiID
--- @field AuthorityForPos        ImU8
--- @field AuthorityForSize       ImU8
--- @field AuthorityForViewport   ImU8
--- @field IsVisible              bool
--- @field IsFocused              bool
--- @field IsBgDrawnThisFrame     bool
--- @field HasCloseButton         bool
--- @field HasWindowMenuButton    bool
--- @field HasCentralNodeChild    bool
--- @field WantCloseAll           bool
--- @field WantLockSizeOnce       bool
--- @field WantMouseMove          bool
--- @field WantHiddenTabBarUpdate bool
--- @field WantHiddenTabBarToggle bool
local IMGUI_DOCK_NODE = {}
IMGUI_DOCK_NODE.__index = IMGUI_DOCK_NODE

function IMGUI_DOCK_NODE:IsRootNode()     return self.ParentNode == nil end
function IMGUI_DOCK_NODE:IsDockSpace()    return bitAnd(self.MergedFlags, ImGuiDockNodeFlags.DockSpace) ~= 0 end
function IMGUI_DOCK_NODE:IsFloatingNode() return self.ParentNode == nil and bitAnd(self.MergedFlags, ImGuiDockNodeFlags.DockSpace) == 0 end
function IMGUI_DOCK_NODE:IsCentralNode()  return bitAnd(self.MergedFlags, ImGuiDockNodeFlags.CentralNode) ~= 0 end
function IMGUI_DOCK_NODE:IsHiddenTabBar() return bitAnd(self.MergedFlags, ImGuiDockNodeFlags.HiddenTabBar) ~= 0 end
function IMGUI_DOCK_NODE:IsNoTabBar()     return bitAnd(self.MergedFlags, ImGuiDockNodeFlags.NoTabBar) ~= 0 end
function IMGUI_DOCK_NODE:IsSplitNode()    return self.ChildNodes[1] ~= nil end
function IMGUI_DOCK_NODE:IsLeafNode()     return self.ChildNodes[1] == nil end
function IMGUI_DOCK_NODE:IsEmpty()        return self.ChildNodes[1] == nil and self.Windows.Size == 0 end
function IMGUI_DOCK_NODE:Rect()           return ImRect(self.Pos.x, self.Pos.y, self.Pos.x + self.Size.x, self.Pos.y + self.Size.y) end

--- @param flags ImGuiDockNodeFlags
function IMGUI_DOCK_NODE:SetLocalFlags(flags)
    self.LocalFlags = flags
    self:UpdateMergedFlags()
end

function IMGUI_DOCK_NODE:UpdateMergedFlags()
    self.MergedFlags = bitOr(self.SharedFlags, self.LocalFlags, self.LocalFlagsInWindows)
end

--- @param id ImGuiID
--- @return ImGuiDockNode
function ImGuiDockNode(id)
    return setmetatable({
        ID                     = id,
        SharedFlags            = ImGuiDockNodeFlags.None,
        LocalFlags             = ImGuiDockNodeFlags.None,
        LocalFlagsInWindows    = ImGuiDockNodeFlags.None,
        MergedFlags            = ImGuiDockNodeFlags.None,
        State                  = ImGuiDockNodeState.Unknown,
        ParentNode             = nil,
        ChildNodes             = { nil, nil },
        Windows                = ImVector(),
        TabBar                 = nil,
        Pos                    = ImVec2(),
        Size                   = ImVec2(),
        SizeRef                = ImVec2(),
        SplitAxis              = ImGuiAxis.None,
        LastBgColor            = IM_COL32_WHITE,
        WindowClass            = ImGuiWindowClass(),

        HostWindow             = nil,
        VisibleWindow          = nil,
        CentralNode            = nil,
        OnlyNodeWithWindows    = nil,
        CountNodeWithWindows   = 0,
        LastFrameAlive         = -1,
        LastFrameActive        = -1,
        LastFrameFocused       = -1,
        LastFocusedNodeId      = 0,
        SelectedTabId          = 0,
        WantCloseTabId         = 0,
        RefViewportId          = 0,
        AuthorityForPos        = ImGuiDataAuthority.DockNode,
        AuthorityForSize       = ImGuiDataAuthority.DockNode,
        AuthorityForViewport   = ImGuiDataAuthority.Auto,
        IsVisible              = true,
        IsFocused              = false,
        IsBgDrawnThisFrame     = false,
        HasCloseButton         = false,
        HasWindowMenuButton    = false,
        HasCentralNodeChild    = false,
        WantCloseAll           = false,
        WantLockSizeOnce       = false,
        WantMouseMove          = false,
        WantHiddenTabBarUpdate = false,
        WantHiddenTabBarToggle = false,
    }, IMGUI_DOCK_NODE)
end

--- @class ImGuiContext
--- @field Initialized                        bool
--- @field WithinFrameScope                   bool
--- @field WithinFrameScopeWithImplicitWindow bool
--- @field FrameCount                         int
--- @field FrameCountEnded                    int
--- @field WindowsById                        ImGuiStorage<ImGuiWindow>
--- @field CurrentWindow                      ImGuiWindow
--- @field HoveredWindow                      ImGuiWindow
--- @field Style                              ImGuiStyle
--- @field FontAtlases                        ImVector<ImFontAtlas>
--- @field Font                               ImFont
--- @field FontBaked                          ImFontBaked?
--- @field FontSize                           float
--- @field FontSizeBase                       float
--- @field FontBakedScale                     float
--- @field CurrentPixelDensity                float
--- @field DrawListSharedData                 ImDrawListSharedData
--- @field NextItemData                       ImGuiNextItemData
--- @field LastItemData                       ImGuiLastItemData
--- @field NextWindowData                     ImGuiNextWindowData
--- @field WithinEndChildID                   ImGuiID
--- @field WithinEndPopupID                   ImGuiID
--- @field StyleVarStack                      ImVector
--- @field AnyIdHasBeenEditedThisFrame        bool
--- @field MixedValueLabel                    string?
--- @field ActiveId                           ImGuiID
--- @field ActiveIdMouseButton                ImS8
--- @field Windows                            ImVector<ImGuiWindow>
--- @field WindowsFocusOrder                  ImVector<ImGuiWindow>
--- @field WindowsTempSortBuffer              ImVector<ImGuiWindow>
--- @field CurrentWindowStack                 ImVector<ImGuiWindowStackData>
--- @field FocusScopeStack                    ImVector<ImGuiFocusScopeData>
--- @field ItemFlagsStack                     ImVector<ImGuiItemFlags>
--- @field GroupStack                         ImVector<ImGuiGroupData>
--- @field OpenPopupStack                     ImVector<ImGuiPopupData>
--- @field BeginPopupStack                    ImVector<ImGuiPopupData>
--- @field TreeNodeStack                      ImVector<ImGuiTreeNodeStackData>
--- @field IO                                 ImGuiIO
--- @field PlatformIO                         ImGuiPlatformIO
--- @field Viewports                          ImVector<ImGuiViewportP>
--- @field ClipperTempDataStacked             int
--- @field ClipperTempData                    ImVector<ImGuiListClipperData>
--- @field TabBars                            ImPool<ImGuiTabBar>
--- @field CurrentTabBar                      ImGuiTabBar?
--- @field CurrentTabBarStack                 ImVector<ImGuiPtrOrIndex>
--- @field ShrinkWidthBuffer                  ImVector<ImGuiShrinkWidthItem>
--- @field SessionDate                        ImGuiPackedDate
--- @field SettingsDirtyTimer                 float
--- @field SettingsTables                     ImVector<ImGuiTableSettings>
--- @field CurrentTable                       ImGuiTable?
--- @field TablesTempDataStacked              int
--- @field TablesTempData                     ImVector<ImGuiTableTempData>
--- @field Tables                             ImPool<ImGuiTable>
--- @field TablesLastTimeActive               table<ImGuiID, float>
--- @field DrawChannelsTempMergeBuffer        ImVector<ImDrawChannel>
--- @field BoxSelectState                     ImGuiBoxSelectState
--- @field DragDropPayload                    ImGuiPayload
--- @field LogEnabled                         bool
--- @field LogLineFirstItem                   bool
--- @field LogFile                            any # File object
--- @field LogBuffer                          ImGuiTextBuffer
--- @field LogDepthRef                        int
--- @field LogDepthToExpand                   int
--- @field LogDepthToExpandDefault            int
--- @field LogNextPrefix                      string?
--- @field LogNextSuffix                      string?
--- @field LogLinePosY                        float
--- @field DebugLogFlags                      ImGuiDebugLogFlags
--- @field DebugFlashStyleColorIdx            ImGuiCol
--- @field ColorEditCurrentID                 ImGuiID                        # Set temporarily while inside of the parent-most ColorEdit4/ColorPicker4 (because they call each others)
--- @field ColorEditSavedID                   ImGuiID                        # ID we are saving/restoring HS for
--- @field ColorEditSavedHue                  float                          # Backup of last Hue associated to LastColor, so we can restore Hue in lossy RGB<>HSV round trips
--- @field ColorEditSavedSat                  float                          # Backup of last Saturation associated to LastColor, so we can restore Saturation in lossy RGB<>HSV round trips
--- @field ColorEditSavedColor                ImU32                          # RGB value with alpha set to 0
--- @field ColorPickerRef                     ImVec4                         # Initial/reference color at the time of opening the color picker
--- @field MenusIdSubmittedThisFrame          ImVector<ImGuiID>
--- @field InputTextState                     ImGuiInputTextState
--- @field InputTextLineIndex                 ImGuiTextIndex
--- @field InputTextDeactivatedState          ImGuiInputTextDeactivatedState
--- @field InputTextPasswordFontBackupBaked   ImFontBaked
--- @field KeysMayBeCharInput                 ImBitArrayForNamedKeys
--- @field KeysOwnerData                      ImGuiKeyOwnerData[]
--- @field KeysRoutingTable                   ImGuiKeyRoutingTable
--- @field NavFocusRoute                      ImVector<ImGuiFocusScopeData>
--- @field PlatformImeData                    ImGuiPlatformImeData
--- @field PlatformImeDataPrev                ImGuiPlatformImeData
--- @field UserTextures                       ImVector<ImTextureData>
--- @field DebugMetricsConfig                 ImGuiMetricsConfig
--- @field DebugAllocInfo                     ImGuiDebugAllocInfo
--- @field TempBuffer                         ImVector<char>
--- @field _TempBuffer                        table

--- @param shared_font_atlas? ImFontAtlas
--- @return ImGuiContext
--- @nodiscard
function ImGuiContext(shared_font_atlas) -- TODO: tidy up / complete this structure
    local this = {
        Style = ImGuiStyle(),
        ColorStack = ImVector(),
        StyleVarStack = ImVector(),

        Config = nil,
        Initialized = false,
        WithinFrameScope = false,
        WithinFrameScopeWithImplicitWindow = false,

        Windows = ImVector(), -- Windows sorted in display order, back to front
        WindowsById = {}, -- Map window's ID to window ref

        WindowsBorderHoverPadding = 0,

        WindowsActiveCount = 0,

        WindowsTempSortBuffer = ImVector(),
        CurrentWindowStack = ImVector(),
        CurrentWindow = nil,

        WindowsFocusOrder = ImVector(),

        IO = ImGuiIO(),
        PlatformIO = ImGuiPlatformIO(),

        ConfigFlagsCurrFrame = ImGuiConfigFlags.None,
        ConfigFlagsLastFrame = ImGuiConfigFlags.None,

        MouseLastValidPos = ImVec2(),

        KeysMayBeCharInput = ImBitArray(ImGuiKey.NamedKey_COUNT, -ImGuiKey.NamedKey_BEGIN),
        KeysOwnerData = {}, -- size = ImGuiKey.NamedKey_COUNT
        KeysRoutingTable = ImGuiKeyRoutingTable(),

        InputEventsQueue = ImVector(),

        InputEventsNextMouseSource = ImGuiMouseSource.Mouse,
        InputEventsNextEventId = 1,

        MovingWindow = nil,

        WheelingWindow = nil,
        WheelingWindowStartFrame = -1, WheelingWindowScrolledFrame = -1,
        WheelingWindowReleaseTimer = 0.0,
        WheelingWindowRefMousePos = ImVec2(),
        WheelingWindowWheelRemainder = ImVec2(),
        WheelingAxisAvg = ImVec2(),

        ActiveIdClickOffset = ImVec2(),

        HoveredWindow = nil,
        HoveredWindowUnderMovingWindow = nil,
        HoveredIdIsDisabled = false,

        ActiveIdFromShortcut = false,

        AnyIdHasBeenEditedThisFrame = false,
        ActiveId = 0,
        ActiveIdWindow = nil,

        ActiveIdMouseButton = -1,

        ActiveIdIsJustActivated = false,

        ActiveIdWasSelected = false, ActiveIdWasSoleSelected = false,
        LastActiveIdWasSelected = false, LastActiveIdWasSoleSelected = false,

        ActiveIdNoClearOnFocusLoss = false,
        ActiveIdHasBeenPressedBefore = false,

        ActiveIdIsAlive = nil,

        ActiveIdPreviousFrame = 0,

        ActiveIdTimer = 0.0,

        LastActiveId = 0,
        LastActiveIdTimer = 0.0,

        ActiveIdUsingNavDirMask = 0x00,
        ActiveIdUsingAllKeyboardKeys = false,

        DeactivatedItemData = {
            ID = 0,
            ElapseFrame = 0,
            HasBeenEditedBefore = false,
            IsAlive = false
        },

        HoveredId = 0,
        HoveredIdTimer = 0.0,
        HoveredIdNotActiveTimer = 0.0,
        HoveredIdAllowOverlap = false,

        HoverItemDelayId = 0, HoverItemDelayIdPreviousFrame = 0, HoverItemUnlockedStationaryId = 0, HoverWindowUnlockedStationaryId = 0,
        HoverItemDelayTimer = 0.0, HoverItemDelayClearTimer = 0.0,

        ActiveIdAllowOverlap = false,

        NavLayer = ImGuiNavLayer.Main,
        NavId = 0,
        NavOpenContextMenuItemId = 0, NavOpenContextMenuWindowId = 0,
        NavWindow = nil,
        NavHighlightActivatedId = 0,
        NavHighlightActivatedTimer = 0.0,
        NavCursorVisible = false,
        NavCursorHideFrames = 0,
        NavHighlightItemUnderNav = false,
        NavIdIsAlive = false,
        NavJustMovedToIsInit = false,
        NavInputSource = ImGuiInputSource.Keyboard,
        NavWindowingTarget = nil, NavWindowingTargetAnim = nil, NavWindowingListWindow = nil,
        NavWindowingTimer = 0.0, NavWindowingHighlightAlpha = 0.0,
        NavWindowingToggleLayer = false,
        NavWindowingToggleKey = ImGuiKey.None,
        NavWindowingInputSource = ImGuiInputSource.None,
        NavWindowingAccumDeltaPos = ImVec2(0.0, 0.0), NavWindowingAccumDeltaSize = ImVec2(0.0, 0.0),
        DimBgRatio = 0.0,
        LastKeyboardKeyPressTime = -1.0, LastKeyModsChangeTime = -1.0, LastKeyModsChangeFromNoneTime = -1.0,
        ConfigNavWindowingKeyNext = bit.bor(ImGuiMod_Ctrl, ImGuiKey.Tab),
        ConfigNavWindowingKeyPrev = bit.bor(ImGuiMod_Ctrl, ImGuiMod_Shift, ImGuiKey.Tab),
        ConfigNavWindowingWithGamepad = true,

        NavFocusRoute = ImVector(),

        NavAnyRequest = false,
        NavInitRequest = false,
        NavInitRequestFromMove = false,
        NavInitResult = ImGuiNavItemData(),
        NavMoveSubmitted = false,
        NavMoveScoringItems = false,
        NavMoveForwardToNextFrame = false,
        NavMoveFlags = ImGuiNavMoveFlags.None,
        NavMoveScrollFlags = ImGuiScrollFlags.None,
        NavMoveKeyMods = ImGuiMod_None,
        NavMoveDir = ImGuiDir.None, NavMoveDirForDebug = ImGuiDir.None, NavMoveClipDir = ImGuiDir.None,
        NavMoveResultLocal = ImGuiNavItemData(),
        NavMoveResultOther = ImGuiNavItemData(),
        NavMoveResultLocalVisible = ImGuiNavItemData(),
        NavTabbingResultFirst = ImGuiNavItemData(),
        NavScoringRect = ImRect(),
        NavScoringNoClipRect = ImRect(),
        ConfigNavEnableTabbing = true,
        NavTabbingCounter = 0,
        NavTabbingDir = 0,
        NavNextActivateId = 0,
        NavNextActivateFlags = ImGuiActivateFlags.None,
        NavActivateId = 0, NavActivateDownId = 0, NavActivatePressedId = 0,
        NavActivateFlags = ImGuiActivateFlags.None,

        FrameCount = -1,

        FrameCountEnded = -1,
        FrameCountPlatformEnded = -1,
        FrameCountRendered = -1,

        Time = 0,

        NextItemData = ImGuiNextItemData(),
        LastItemData = ImGuiLastItemData(),
        NextWindowData = ImGuiNextWindowData(),

        Viewports = ImVector(),

        FallbackMonitor = ImGuiPlatformMonitor(),

        GcCompactAll = false,

        CurrentViewport = nil,
        MouseViewport = nil, MouseLastHoveredViewport = nil,
        PlatformLastFocusedViewportId = 1,
        ViewportCreatedCount = 0, PlatformWindowsCreatedCount = 0,
        ViewportFocusedStampCount = 0,

        Font = nil,
        FontSize = 0.0,
        FontSizeBase = 0.0,
        CurrentDpiScale = 0.0,

        FontRefSize = 0.0,

        CurrentPixelDensity = 1.0,

        FontAtlases = ImVector(),

        FontStack = ImVector(),

        OpenPopupStack = ImVector(),
        BeginPopupStack = ImVector(),

        TreeNodeStack = ImVector(ImGuiTreeNodeStackData),

        WithinEndChildID = 0, WithinEndPopupID = 0,

        BeginMenuDepth = 0, BeginComboDepth = 0,

        ColorEditCurrentID = 0, ColorEditSavedID = 0,
        ColorEditSavedHue = 0.0, ColorEditSavedSat = 0.0,
        ColorEditSavedColor = 0,
        ColorPickerRef = ImVec4(),

        MenusIdSubmittedThisFrame = ImVector(),

        DrawListSharedData = ImDrawListSharedData(),

        StackSizesInBeginForCurrentWindow = nil,

        MouseCursor = ImGuiMouseCursor.Arrow,
        MouseStationaryTimer = 0.0,

        MixedValueLabel = "-",
        InputTextState = ImGuiInputTextState(),
        InputTextLineIndex = ImGuiTextIndex(),
        InputTextDeactivatedState = ImGuiInputTextDeactivatedState(),
        InputTextPasswordFontBackupBaked = ImFontBaked(),
        InputTextReactivateId = 0,
        TempInputId = 0,

        ActiveIdValueOnActivation = 0,
        DataTypeZeroValue = 0,

        ComboPreviewData = ImGuiComboPreviewData(),

        WindowResizeBorderExpectedRect = ImRect(),
        WindowResizeRelativeMode = false,

        ScrollbarSeekMode = 0,
        ScrollbarClickDeltaToGrabCenter = 0.0,

        SliderGrabClickOffset = 0.0,
        SliderCurrentAccum = 0.0,
        SliderCurrentAccumDirty = false,
        DragCurrentAccumDirty = false,
        DragCurrentAccum = 0.0,
        DragSpeedDefaultRatio = 1.0 / 100.0,

        TooltipOverrideCount = 0,
        TooltipPreviousWindow = nil,

        FocusScopeStack = ImVector(),
        CurrentFocusScopeId = 0,
        CurrentItemFlags = ImGuiItemFlags.None,

        DisabledAlphaBackup = 0.0,
        DisabledStackSize = 0,

        ItemFlagsStack = ImVector(),
        GroupStack = ImVector(),

        PlatformImeData = ImGuiPlatformImeData(),
        PlatformImeDataPrev = ImGuiPlatformImeData(),

        -- Extensions
        UserTextures = ImVector(),

        -- Settings
        SessionDate = ImGuiPackedDate(),
        SettingsDirtyTimer = 0.0,
        SettingsWindows = ImVector(),
        SettingsTables = ImVector(ImGuiTableSettings),

        -- Drag and Drop
        DragDropActive = false,
        DragDropWithinSource = false,
        DragDropWithinTarget = false,
        DragDropSourceFlags = 0,
        DragDropPayload = ImGuiPayload(),

        DragDropAcceptIdPrev = 0, DragDropAcceptIdCurr = 0,

        ClipperTempDataStacked = 0,
        ClipperTempData = ImVector(ImGuiListClipperData),

        TabBars = {},
        CurrentTabBar = nil,
        CurrentTabBarStack = ImVector(),
        ShrinkWidthBuffer = ImVector(ImGuiShrinkWidthItem),

        CurrentTable = nil,
        TablesTempDataStacked = 0,
        TablesTempData = ImVector(ImGuiTableTempData),
        Tables = {},
        TablesLastTimeActive = {},
        DrawChannelsTempMergeBuffer = ImVector(ImDrawChannel),

        BoxSelectState = ImGuiBoxSelectState(),

        LocalizationTable = {},

        LogEnabled = false,
        LogLineFirstItem = false,
        LogFile = nil,
        LogBuffer = ImGuiTextBuffer(),
        LogDepthRef = 0,
        LogDepthToExpand = 2,
        LogDepthToExpandDefault = 2,
        LogNextPrefix = nil,
        LogNextSuffix = nil,
        LogLinePosY = FLT_MAX,

        DebugLogFlags = bitOr(ImGuiDebugLogFlags.EventError, ImGuiDebugLogFlags.OutputToTTY),
        DebugFlashStyleColorIdx = nil,

        DebugMetricsConfig = ImGuiMetricsConfig(),
        DebugAllocInfo = ImGuiDebugAllocInfo(),

        --- Misc
        FramerateSecPerFrame = {}, -- size = 60
        FramerateSecPerFrameIdx = 0,
        FramerateSecPerFrameCount = 0,
        FramerateSecPerFrameAccum = 0,

        WantCaptureMouseNextFrame = -1,
        WantCaptureKeyboardNextFrame = -1,
        WantTextInputNextFrame = -1,
        TempBuffer = ImVector(),
        _TempBuffer = {},
    }

    for i = 0, 59 do this.FramerateSecPerFrame[i] = 0 end

    this.IO.Fonts = (shared_font_atlas ~= nil) and shared_font_atlas or ImFontAtlas()
    if shared_font_atlas == nil then
        this.IO.Fonts.OwnerContext = this
    end

    for i = 0, ImGuiKey.NamedKey_COUNT - 1 do
        this.KeysOwnerData[i] = ImGuiKeyOwnerData()
    end

    this.IO.Ctx = this
    this.InputTextState.Ctx = this

    ImVec2_Copy(this.PlatformImeDataPrev.InputPos, ImVec2(-1.0, -1.0))

    return this
end

---------------------------------------------------------------------------------------
-- [SECTION] TAB BAR / ITEM SUPPORT
---------------------------------------------------------------------------------------

ImGuiTabBarFlags.DockNode     = bitLShift(1, 20)
ImGuiTabBarFlags.IsFocused    = bitLShift(1, 21)
ImGuiTabBarFlags.SaveSettings = bitLShift(1, 22)

ImGuiTabItemFlags.SectionMask_  = bitOr(ImGuiTabItemFlags.Leading, ImGuiTabItemFlags.Trailing)
ImGuiTabItemFlags.NoCloseButton = bitLShift(1, 20)
ImGuiTabItemFlags.Button        = bitLShift(1, 21)
ImGuiTabItemFlags.Invisible     = bitLShift(1, 22)
ImGuiTabItemFlags.Unsorted      = bitLShift(1, 23)

--- @class ImGuiTabItem
--- @field ID                ImGuiID
--- @field Flags             ImGuiTabItemFlags
--- @field Window            ImGuiWindow?
--- @field LastFrameVisible  int
--- @field LastFrameSelected int
--- @field Offset            float
--- @field Width             float
--- @field ContentWidth      float
--- @field RequestedWidth    float
--- @field NameOffset        ImS32
--- @field BeginOrder        ImS16
--- @field IndexDuringLayout ImS16
--- @field WantClose         bool
--- @field ContentsIsVisible bool

--- @return ImGuiTabItem
--- @nodiscard
function ImGuiTabItem()
    return {
        ID                = 0,
        Flags             = 0,
        Window            = nil,
        LastFrameVisible  = -1,
        LastFrameSelected = -1,
        Offset            = 0.0,
        Width             = 0.0,
        ContentWidth      = 0.0,
        RequestedWidth    = -1.0,
        NameOffset        = -1,
        BeginOrder        = -1,
        IndexDuringLayout = -1,
        WantClose         = false,
        ContentsIsVisible = false,
    }
end

--- @class ImGuiTabBar
--- @field Window                          ImGuiWindow?
--- @field Tabs                            ImVector<ImGuiTabItem>
--- @field Flags                           ImGuiTabBarFlags
--- @field ID                              ImGuiID
--- @field SelectedTabId                   ImGuiID
--- @field NextSelectedTabId               ImGuiID
--- @field NextScrollToTabId               ImGuiID
--- @field VisibleTabContentsId            ImGuiID
--- @field CurrFrameVisible                int
--- @field PrevFrameVisible                int
--- @field BarRect                         ImRect
--- @field BarRectPrevWidth                float
--- @field CurrTabsContentsHeight          float
--- @field PrevTabsContentsHeight          float
--- @field WidthAllTabs                    float
--- @field WidthAllTabsIdeal               float
--- @field ScrollingAnim                   float
--- @field ScrollingTarget                 float
--- @field ScrollingTargetDistToVisibility float
--- @field ScrollingSpeed                  float
--- @field ScrollingRectMinX               float
--- @field ScrollingRectMaxX               float
--- @field SeparatorMinX                   float
--- @field SeparatorMaxX                   float
--- @field ReorderRequestTabId             ImGuiID
--- @field ReorderRequestOffset            ImS16
--- @field BeginCount                      ImS8
--- @field WantLayout                      bool
--- @field VisibleTabWasSubmitted          bool
--- @field LastTabItemContentsAppearing    bool
--- @field TabsAddedNew                    bool
--- @field ScrollButtonEnabled             bool
--- @field TabsActiveCount                 ImS16
--- @field LastTabItemIdx                  ImS16
--- @field ItemSpacingY                    float
--- @field FramePadding                    ImVec2
--- @field BackupCursorPos                 ImVec2
--- @field TabsNames                       ImGuiTextBuffer

--- @return ImGuiTabBar
--- @nodiscard
function ImGuiTabBar()
    return {
        Window                          = nil,
        Tabs                            = ImVector(ImGuiTabItem),
        Flags                           = 0,
        ID                              = 0,
        SelectedTabId                   = 0,
        NextSelectedTabId               = 0,
        NextScrollToTabId               = 0,
        VisibleTabContentsId            = 0,
        CurrFrameVisible                = -1,
        PrevFrameVisible                = -1,
        BarRect                         = ImRect(),
        BarRectPrevWidth                = 0.0,
        CurrTabsContentsHeight          = 0.0,
        PrevTabsContentsHeight          = 0.0,
        WidthAllTabs                    = 0.0,
        WidthAllTabsIdeal               = 0.0,
        ScrollingAnim                   = 0.0,
        ScrollingTarget                 = 0.0,
        ScrollingTargetDistToVisibility = 0.0,
        ScrollingSpeed                  = 0.0,
        ScrollingRectMinX               = 0.0,
        ScrollingRectMaxX               = 0.0,
        SeparatorMinX                   = 0.0,
        SeparatorMaxX                   = 0.0,
        ReorderRequestTabId             = 0,
        ReorderRequestOffset            = 0,
        BeginCount                      = 0,
        WantLayout                      = false,
        VisibleTabWasSubmitted          = false,
        LastTabItemContentsAppearing    = false,
        TabsAddedNew                    = false,
        ScrollButtonEnabled             = false,
        TabsActiveCount                 = 0,
        LastTabItemIdx                  = -1,
        ItemSpacingY                    = 0.0,
        FramePadding                    = ImVec2(),
        BackupCursorPos                 = ImVec2(),
        TabsNames                       = ImGuiTextBuffer(),
    }
end

IM_COL32_DISABLE = IM_COL32(0, 0, 0, 1)
IMGUI_TABLE_MAX_COLUMNS = 512

--- @class (exact) ImGuiTableColumn
--- @field Flags                      ImGuiTableColumnFlags
--- @field WidthGiven                 float
--- @field MinX                       float
--- @field MaxX                       float
--- @field WidthRequest               float
--- @field WidthAuto                  float
--- @field WidthMax                   float
--- @field StretchWeight              float
--- @field InitStretchWeightOrWidth   float
--- @field ClipRect                   ImRect
--- @field ID                         ImGuiID
--- @field UserData                   ImGuiID
--- @field WorkMinX                   float
--- @field WorkMaxX                   float
--- @field ItemWidth                  float
--- @field ContentMaxXFrozen          float
--- @field ContentMaxXUnfrozen        float
--- @field ContentMaxXHeadersUsed     float
--- @field ContentMaxXHeadersIdeal    float
--- @field NameOffset                 ImS16
--- @field DisplayOrder               ImGuiTableColumnIdx
--- @field IndexWithinEnabledSet      ImGuiTableColumnIdx
--- @field PrevEnabledColumn          ImGuiTableColumnIdx
--- @field NextEnabledColumn          ImGuiTableColumnIdx
--- @field SortOrder                  ImGuiTableColumnIdx
--- @field DrawChannelCurrent         ImGuiTableDrawChannelIdx
--- @field DrawChannelFrozen          ImGuiTableDrawChannelIdx
--- @field DrawChannelUnfrozen        ImGuiTableDrawChannelIdx
--- @field IsEnabled                  bool
--- @field IsUserEnabled              bool
--- @field IsUserEnabledNextFrame     bool
--- @field IsVisibleX                 bool
--- @field IsVisibleY                 bool
--- @field IsRequestOutput            bool
--- @field IsSkipItems                bool
--- @field IsPreserveWidthAuto        bool
--- @field IsJustCreated              bool
--- @field IsLoadedSettings           bool
--- @field IsNeedReconcileSrc         bool
--- @field IsNeedReconcileDst         bool
--- @field NavLayerCurrent            ImS8
--- @field AutoFitQueue               ImU8
--- @field CannotSkipItemsQueue       ImU8
--- @field SortDirection              ImU8
--- @field SortDirectionsAvailCount   ImU8
--- @field SortDirectionsAvailMask    ImU8
--- @field SortDirectionsAvailList    ImU8

--- @param zero_init? bool
--- @return ImGuiTableColumn
--- @nodiscard
function ImGuiTableColumn(zero_init)
    return {
        Flags                    = 0,
        WidthGiven               = 0.0,
        MinX                     = 0.0,
        MaxX                     = 0.0,
        WidthRequest             = zero_init and 0.0 or -1.0,
        WidthAuto                = 0.0,
        WidthMax                 = 0.0,
        StretchWeight            = zero_init and 0.0 or -1.0,
        InitStretchWeightOrWidth = 0.0,
        ClipRect                 = ImRect(),
        ID                       = 0,
        UserData                 = 0,
        WorkMinX                 = 0.0,
        WorkMaxX                 = 0.0,
        ItemWidth                = 0.0,
        ContentMaxXFrozen        = 0.0,
        ContentMaxXUnfrozen      = 0.0,
        ContentMaxXHeadersUsed   = 0.0,
        ContentMaxXHeadersIdeal  = 0.0,
        NameOffset               = zero_init and 0 or -1,
        DisplayOrder             = zero_init and 0 or -1,
        IndexWithinEnabledSet    = zero_init and 0 or -1,
        PrevEnabledColumn        = zero_init and 0 or -1,
        NextEnabledColumn        = zero_init and 0 or -1,
        SortOrder                = zero_init and 0 or -1,
        DrawChannelCurrent       = zero_init and 0 or 255,
        DrawChannelFrozen        = zero_init and 0 or 255,
        DrawChannelUnfrozen      = zero_init and 0 or 255,
        IsEnabled                = false,
        IsUserEnabled            = false,
        IsUserEnabledNextFrame   = false,
        IsVisibleX               = false,
        IsVisibleY               = false,
        IsRequestOutput          = false,
        IsSkipItems              = false,
        IsPreserveWidthAuto      = false,
        IsJustCreated            = not zero_init,
        IsLoadedSettings         = false,
        IsNeedReconcileSrc       = false,
        IsNeedReconcileDst       = false,
        NavLayerCurrent          = 0,
        AutoFitQueue             = 0,
        CannotSkipItemsQueue     = 0,
        SortDirection            = ImGuiSortDirection.None,
        SortDirectionsAvailCount = 0,
        SortDirectionsAvailMask  = 0,
        SortDirectionsAvailList  = 0,
    }
end

--- @param dest ImGuiTableColumn
--- @param src  ImGuiTableColumn
function ImGuiTableColumn_Copy(dest, src)
    dest.Flags                    = src.Flags
    dest.WidthGiven               = src.WidthGiven
    dest.MinX                     = src.MinX
    dest.MaxX                     = src.MaxX
    dest.WidthRequest             = src.WidthRequest
    dest.WidthAuto                = src.WidthAuto
    dest.WidthMax                 = src.WidthMax
    dest.StretchWeight            = src.StretchWeight
    dest.InitStretchWeightOrWidth = src.InitStretchWeightOrWidth
    ImRect_Copy(dest.ClipRect, src.ClipRect)
    dest.ID                       = src.ID
    dest.UserData                 = src.UserData
    dest.WorkMinX                 = src.WorkMinX
    dest.WorkMaxX                 = src.WorkMaxX
    dest.ItemWidth                = src.ItemWidth
    dest.ContentMaxXFrozen        = src.ContentMaxXFrozen
    dest.ContentMaxXUnfrozen      = src.ContentMaxXUnfrozen
    dest.ContentMaxXHeadersUsed   = src.ContentMaxXHeadersUsed
    dest.ContentMaxXHeadersIdeal  = src.ContentMaxXHeadersIdeal
    dest.NameOffset               = src.NameOffset
    dest.DisplayOrder             = src.DisplayOrder
    dest.IndexWithinEnabledSet    = src.IndexWithinEnabledSet
    dest.PrevEnabledColumn        = src.PrevEnabledColumn
    dest.NextEnabledColumn        = src.NextEnabledColumn
    dest.SortOrder                = src.SortOrder
    dest.DrawChannelCurrent       = src.DrawChannelCurrent
    dest.DrawChannelFrozen        = src.DrawChannelFrozen
    dest.DrawChannelUnfrozen      = src.DrawChannelUnfrozen
    dest.IsEnabled                = src.IsEnabled
    dest.IsUserEnabled            = src.IsUserEnabled
    dest.IsUserEnabledNextFrame   = src.IsUserEnabledNextFrame
    dest.IsVisibleX               = src.IsVisibleX
    dest.IsVisibleY               = src.IsVisibleY
    dest.IsRequestOutput          = src.IsRequestOutput
    dest.IsSkipItems              = src.IsSkipItems
    dest.IsPreserveWidthAuto      = src.IsPreserveWidthAuto
    dest.IsJustCreated            = src.IsJustCreated
    dest.IsLoadedSettings         = src.IsLoadedSettings
    dest.IsNeedReconcileSrc       = src.IsNeedReconcileSrc
    dest.IsNeedReconcileDst       = src.IsNeedReconcileDst
    dest.NavLayerCurrent          = src.NavLayerCurrent
    dest.AutoFitQueue             = src.AutoFitQueue
    dest.CannotSkipItemsQueue     = src.CannotSkipItemsQueue
    dest.SortDirection            = src.SortDirection
    dest.SortDirectionsAvailCount = src.SortDirectionsAvailCount
    dest.SortDirectionsAvailMask  = src.SortDirectionsAvailMask
    dest.SortDirectionsAvailList  = src.SortDirectionsAvailList
end

--- @class (exact) ImGuiTableReconcileColumnData
--- @field ID                ImGuiID
--- @field NameOffset        ImS16
--- @field Flags             ImGuiTableColumnFlags
--- @field InitWidthOrWeight float
--- @field UserData          ImGuiID
--- @field ColumnNewIdx      ImGuiTableColumnIdx
--- @field ColumnOldIdx      ImGuiTableColumnIdx
--- @field ColumnOldData     ImGuiTableColumn

--- @return ImGuiTableReconcileColumnData
--- @nodiscard
function ImGuiTableReconcileColumnData()
    return {
        -- Setup data
        ID                = 0,
        NameOffset        = 0,
        Flags             = 0,
        InitWidthOrWeight = 0.0,
        UserData          = 0,

        -- Reconcile data
        ColumnNewIdx      = 0,
        ColumnOldIdx      = 0,
        ColumnOldData     = ImGuiTableColumn(),
    }
end

--- @class (exact) ImGuiTableCellData
--- @field BgColor ImU32
--- @field Column  ImGuiTableColumnIdx

--- @return ImGuiTableCellData
--- @nodiscard
function ImGuiTableCellData()
    return {
        BgColor = 0,
        Column  = 0,
    }
end

--- @class (exact) ImGuiTableHeaderData
--- @field Index     ImGuiTableColumnIdx
--- @field TextColor ImU32
--- @field BgColor0  ImU32
--- @field BgColor1  ImU32

--- @return ImGuiTableHeaderData
--- @nodiscard
function ImGuiTableHeaderData()
    return {
        Index     = 0,
        TextColor = 0,
        BgColor0  = 0,
        BgColor1  = 0,
    }
end

--- @class (exact) ImGuiTableInstanceData
--- @field TableInstanceID         ImGuiID
--- @field LastOuterHeight         float
--- @field LastTopHeadersRowHeight float
--- @field LastFrozenHeight        float
--- @field HoveredRowLast          int
--- @field HoveredRowNext          int

--- @param zero_init? bool
--- @return ImGuiTableInstanceData
--- @nodiscard
function ImGuiTableInstanceData(zero_init)
    return {
        TableInstanceID         = 0,
        LastOuterHeight         = 0.0,
        LastTopHeadersRowHeight = 0.0,
        LastFrozenHeight        = 0.0,
        HoveredRowLast          = zero_init and 0 or -1,
        HoveredRowNext          = zero_init and 0 or -1,
    }
end

--- @class (exact) ImGuiTable
--- @field ID                         ImGuiID
--- @field Flags                      ImGuiTableFlags
--- @field RawData                    table?
--- @field TempData                   ImGuiTableTempData?
--- @field Columns                    ImSpan<ImGuiTableColumn>
--- @field DisplayOrderToIndex        ImSpan<ImGuiTableColumnIdx>
--- @field RowCellData                ImSpan<ImGuiTableCellData>
--- @field EnabledMaskByDisplayOrder  ImBitArrayPtr?
--- @field EnabledMaskByIndex         ImBitArrayPtr?
--- @field VisibleMaskByIndex         ImBitArrayPtr?
--- @field SettingsLoadedFlags        ImGuiTableFlags
--- @field SettingsOffset             int
--- @field LastFrameActive            int
--- @field ColumnsCount               int
--- @field CurrentRow                 int
--- @field CurrentColumn              int
--- @field InstanceCurrent            ImS16
--- @field InstanceInteracted         ImS16
--- @field RowPosY1                   float
--- @field RowPosY2                   float
--- @field RowMinHeight               float
--- @field RowCellPaddingY            float
--- @field RowTextBaseline            float
--- @field RowIndentOffsetX           float
--- @field RowFlags                   ImGuiTableRowFlags
--- @field LastRowFlags               ImGuiTableRowFlags
--- @field RowBgColorCounter          int
--- @field RowBgColor                 ImU32[]
--- @field BorderColorStrong          ImU32
--- @field BorderColorLight           ImU32
--- @field BorderX1                   float
--- @field BorderX2                   float
--- @field BorderSize                 float
--- @field HostIndentX                float
--- @field MinColumnWidth             float
--- @field OuterPaddingX              float
--- @field CellPaddingX               float
--- @field CellSpacingX1              float
--- @field CellSpacingX2              float
--- @field InnerWidth                 float
--- @field ColumnsGivenWidth          float
--- @field ColumnsAutoFitWidth        float
--- @field ColumnsStretchSumWeights   float
--- @field ResizedColumnNextWidth     float
--- @field ResizeLockMinContentsX2    float
--- @field RefScale                   float
--- @field AngledHeadersHeight        float
--- @field AngledHeadersSlope         float
--- @field OuterRect                  ImRect
--- @field InnerRect                  ImRect
--- @field WorkRect                   ImRect
--- @field InnerClipRect              ImRect
--- @field BgClipRect                 ImRect
--- @field Bg0ClipRectForDrawCmd      ImRect
--- @field Bg2ClipRectForDrawCmd      ImRect
--- @field HostClipRect               ImRect
--- @field HostBackupInnerClipRect    ImRect
--- @field OuterWindow                ImGuiWindow?
--- @field InnerWindow                ImGuiWindow?
--- @field ColumnsNames               string[] # No point in using `ImGuiTextBuffer` here.
--- @field DrawSplitter               ImDrawListSplitter?
--- @field InstanceDataFirst          ImGuiTableInstanceData
--- @field InstanceDataExtra          ImVector<ImGuiTableInstanceData>
--- @field SortSpecs                  ImGuiTableSortSpecs
--- @field SortSpecsMulti             ImVector<ImGuiTableColumnSortSpecs>
--- @field SortSpecsSingle            ImGuiTableColumnSortSpecs
--- @field SortSpecsCount             ImGuiTableColumnIdx
--- @field ColumnsEnabledCount        ImGuiTableColumnIdx
--- @field ColumnsEnabledFixedCount   ImGuiTableColumnIdx
--- @field DeclColumnsCount           ImGuiTableColumnIdx
--- @field AngledHeadersCount         ImGuiTableColumnIdx
--- @field HoveredColumnBody          ImGuiTableColumnIdx
--- @field HoveredColumnBorder        ImGuiTableColumnIdx
--- @field HighlightColumnHeader      ImGuiTableColumnIdx
--- @field AutoFitSingleColumn        ImGuiTableColumnIdx
--- @field ResizedColumn              ImGuiTableColumnIdx
--- @field LastResizedColumn          ImGuiTableColumnIdx
--- @field HeldHeaderColumn           ImGuiTableColumnIdx
--- @field LastHeldHeaderColumn       ImGuiTableColumnIdx
--- @field ReorderColumn              ImGuiTableColumnIdx
--- @field ReorderColumnDstOrder      ImGuiTableColumnIdx
--- @field LeftMostEnabledColumn      ImGuiTableColumnIdx
--- @field RightMostEnabledColumn     ImGuiTableColumnIdx
--- @field LeftMostStretchedColumn    ImGuiTableColumnIdx
--- @field RightMostStretchedColumn   ImGuiTableColumnIdx
--- @field ContextPopupColumn         ImGuiTableColumnIdx
--- @field FreezeRowsRequest          ImGuiTableColumnIdx
--- @field FreezeRowsCount            ImGuiTableColumnIdx
--- @field FreezeColumnsRequest       ImGuiTableColumnIdx
--- @field FreezeColumnsCount         ImGuiTableColumnIdx
--- @field RowCellDataCurrent         ImGuiTableColumnIdx
--- @field DummyDrawChannel           ImGuiTableDrawChannelIdx
--- @field Bg2DrawChannelCurrent      ImGuiTableDrawChannelIdx
--- @field Bg2DrawChannelUnfrozen     ImGuiTableDrawChannelIdx
--- @field NavLayer                   ImS8
--- @field IsLayoutLocked             bool
--- @field IsInsideRow                bool
--- @field IsNewTable                 bool
--- @field IsInitializing             bool
--- @field IsReconcileMode            bool
--- @field IsSortSpecsDirty           bool
--- @field IsUsingHeaders             bool
--- @field IsContextPopupOpen         bool
--- @field DisableDefaultContextMenu  bool
--- @field IsSettingsRequestLoad      bool
--- @field IsSettingsDirty            bool
--- @field IsDefaultDisplayOrder      bool
--- @field IsDefaultVisibility        bool
--- @field IsResetAllRequest          bool
--- @field IsResetDisplayOrderRequest bool
--- @field IsResetVisibilityRequest   bool
--- @field IsResetSizesRequest        bool
--- @field IsUnfrozenRows             bool
--- @field IsDefaultSizingPolicy      bool
--- @field IsActiveIdAliveBeforeTable bool
--- @field IsActiveIdInTable          bool
--- @field HasScrollbarYCurr          bool
--- @field HasScrollbarYPrev          bool
--- @field MemoryCompacted            bool
--- @field HostSkipItems              bool

--- @return ImGuiTable
--- @nodiscard
function ImGuiTable()
    return {
        ID                         = 0,
        Flags                      = 0,
        RawData                    = nil,
        TempData                   = nil,
        Columns                    = ImSpan(),
        DisplayOrderToIndex        = ImSpan(),
        RowCellData                = ImSpan(),
        EnabledMaskByDisplayOrder  = nil,
        EnabledMaskByIndex         = nil,
        VisibleMaskByIndex         = nil,
        SettingsLoadedFlags        = 0,
        SettingsOffset             = 0,
        LastFrameActive            = -1,
        ColumnsCount               = 0,
        CurrentRow                 = 0,
        CurrentColumn              = 0,
        InstanceCurrent            = 0,
        InstanceInteracted         = 0,
        RowPosY1                   = 0.0,
        RowPosY2                   = 0.0,
        RowMinHeight               = 0.0,
        RowCellPaddingY            = 0.0,
        RowTextBaseline            = 0.0,
        RowIndentOffsetX           = 0.0,
        RowFlags                   = 0,
        LastRowFlags               = 0,
        RowBgColorCounter          = 0,
        RowBgColor                 = { 0, 0 },
        BorderColorStrong          = 0,
        BorderColorLight           = 0,
        BorderX1                   = 0.0,
        BorderX2                   = 0.0,
        BorderSize                 = 0.0,
        HostIndentX                = 0.0,
        MinColumnWidth             = 0.0,
        OuterPaddingX              = 0.0,
        CellPaddingX               = 0.0,
        CellSpacingX1              = 0.0,
        CellSpacingX2              = 0.0,
        InnerWidth                 = 0.0,
        ColumnsGivenWidth          = 0.0,
        ColumnsAutoFitWidth        = 0.0,
        ColumnsStretchSumWeights   = 0.0,
        ResizedColumnNextWidth     = 0.0,
        ResizeLockMinContentsX2    = 0.0,
        RefScale                   = 0.0,
        AngledHeadersHeight        = 0.0,
        AngledHeadersSlope         = 0.0,
        OuterRect                  = ImRect(),
        InnerRect                  = ImRect(),
        WorkRect                   = ImRect(),
        InnerClipRect              = ImRect(),
        BgClipRect                 = ImRect(),
        Bg0ClipRectForDrawCmd      = ImRect(),
        Bg2ClipRectForDrawCmd      = ImRect(),
        HostClipRect               = ImRect(),
        HostBackupInnerClipRect    = ImRect(),
        OuterWindow                = nil,
        InnerWindow                = nil,
        ColumnsNames               = {},
        DrawSplitter               = nil,
        InstanceDataFirst          = ImGuiTableInstanceData(true),
        InstanceDataExtra          = ImVector(ImGuiTableInstanceData),
        SortSpecs                  = ImGuiTableSortSpecs(),
        SortSpecsMulti             = ImVector(ImGuiTableColumnSortSpecs),
        SortSpecsSingle            = ImGuiTableColumnSortSpecs(),
        SortSpecsCount             = 0,
        ColumnsEnabledCount        = 0,
        ColumnsEnabledFixedCount   = 0,
        DeclColumnsCount           = 0,
        AngledHeadersCount         = 0,
        HoveredColumnBody          = 0,
        HoveredColumnBorder        = 0,
        HighlightColumnHeader      = 0,
        AutoFitSingleColumn        = 0,
        ResizedColumn              = 0,
        LastResizedColumn          = 0,
        HeldHeaderColumn           = 0,
        LastHeldHeaderColumn       = 0,
        ReorderColumn              = 0,
        ReorderColumnDstOrder      = 0,
        LeftMostEnabledColumn      = 0,
        RightMostEnabledColumn     = 0,
        LeftMostStretchedColumn    = 0,
        RightMostStretchedColumn   = 0,
        ContextPopupColumn         = 0,
        FreezeRowsRequest          = 0,
        FreezeRowsCount            = 0,
        FreezeColumnsRequest       = 0,
        FreezeColumnsCount         = 0,
        RowCellDataCurrent         = 0,
        DummyDrawChannel           = 0,
        Bg2DrawChannelCurrent      = 0,
        Bg2DrawChannelUnfrozen     = 0,
        NavLayer                   = 0,
        IsLayoutLocked             = false,
        IsInsideRow                = false,
        IsNewTable                 = false,
        IsInitializing             = false,
        IsReconcileMode            = false,
        IsSortSpecsDirty           = false,
        IsUsingHeaders             = false,
        IsContextPopupOpen         = false,
        DisableDefaultContextMenu  = false,
        IsSettingsRequestLoad      = false,
        IsSettingsDirty            = false,
        IsDefaultDisplayOrder      = false,
        IsDefaultVisibility        = false,
        IsResetAllRequest          = false,
        IsResetDisplayOrderRequest = false,
        IsResetVisibilityRequest   = false,
        IsResetSizesRequest        = false,
        IsUnfrozenRows             = false,
        IsDefaultSizingPolicy      = false,
        IsActiveIdAliveBeforeTable = false,
        IsActiveIdInTable          = false,
        HasScrollbarYCurr          = false,
        HasScrollbarYPrev          = false,
        MemoryCompacted            = false,
        HostSkipItems              = false,
    }
end

--- @class (exact) ImGuiTableTempData
--- @field WindowID                     ImGuiID
--- @field TableIndex                   ImGuiID # LUA: ID replaces pool index
--- @field LastTimeActive               float
--- @field AngledHeadersExtraWidth      float
--- @field BorderOuterSizes             ImRect
--- @field AngledHeadersRequests        ImVector<ImGuiTableHeaderData>
--- @field ReconcileColumnsRequests     ImVector<ImGuiTableReconcileColumnData>
--- @field OldColumnsRawData            table?
--- @field OldColumnsData               ImSpan<ImGuiTableColumn>
--- @field UserOuterSize                ImVec2
--- @field DrawSplitter                 ImDrawListSplitter
--- @field HostBackupWorkRect           ImRect
--- @field HostBackupParentWorkRect     ImRect
--- @field HostBackupPrevLineSize       ImVec2
--- @field HostBackupCurrLineSize       ImVec2
--- @field HostBackupCursorMaxPos       ImVec2
--- @field HostBackupColumnsOffset      ImVec1
--- @field HostBackupItemWidth          float
--- @field HostBackupItemWidthStackSize int
--- @field HostBackupLayoutType         ImGuiLayoutType

--- @return ImGuiTableTempData
--- @nodiscard
function ImGuiTableTempData()
    return {
        WindowID                     = 0,
        TableIndex                   = 0,
        LastTimeActive               = -1.0,
        AngledHeadersExtraWidth      = 0.0,
        BorderOuterSizes             = ImRect(),
        AngledHeadersRequests        = ImVector(ImGuiTableHeaderData),

        ReconcileColumnsRequests     = ImVector(ImGuiTableReconcileColumnData),
        OldColumnsRawData            = nil,
        OldColumnsData               = ImSpan(),

        UserOuterSize                = ImVec2(0.0, 0.0),
        DrawSplitter                 = ImDrawListSplitter(),

        HostBackupWorkRect           = ImRect(),
        HostBackupParentWorkRect     = ImRect(),
        HostBackupPrevLineSize       = ImVec2(0.0, 0.0),
        HostBackupCurrLineSize       = ImVec2(0.0, 0.0),
        HostBackupCursorMaxPos       = ImVec2(0.0, 0.0),
        HostBackupColumnsOffset      = ImVec1(0.0),
        HostBackupItemWidth          = 0.0,
        HostBackupItemWidthStackSize = 0,
        HostBackupLayoutType         = 0,
    }
end

--- @class (exact) ImGuiTableColumnSettings
--- @field WidthOrWeight float
--- @field ID            ImGuiID
--- @field Index         ImGuiTableColumnIdx
--- @field DisplayOrder  ImGuiTableColumnIdx
--- @field SortOrder     ImGuiTableColumnIdx
--- @field SortDirection ImU8
--- @field IsEnabled     ImS8
--- @field IsStretch     ImU8
--- @field IsLoaded      bool

--- @return ImGuiTableColumnSettings
--- @nodiscard
function ImGuiTableColumnSettings()
    return {
        WidthOrWeight = 0.0,
        ID            = 0,
        Index         = -1,
        DisplayOrder  = -1,
        SortOrder     = -1,
        SortDirection = ImGuiSortDirection.None,
        IsEnabled     = -1,
        IsStretch     = 0,
        IsLoaded      = false,
    }
end

--- @class (exact) ImGuiTableSettings
--- @field ID                      ImGuiID
--- @field SaveFlags               ImGuiTableFlags
--- @field RefScale                float
--- @field ColumnsCount            ImGuiTableColumnIdx
--- @field ColumnsCountMax         ImGuiTableColumnIdx
--- @field LastUsedDate            ImGuiPackedDate
--- @field WantApply               bool
--- @field private _ColumnSettings ImGuiTableColumnSettings[] # LUA: Tail column records live in a separate array
local IMGUI_TABLE_SETTINGS = {}
IMGUI_TABLE_SETTINGS.__index = IMGUI_TABLE_SETTINGS

--- @return ImGuiTableSettings
--- @nodiscard
function ImGuiTableSettings()
    return setmetatable({
        ID              = 0,
        SaveFlags       = 0,
        RefScale        = 0.0,
        ColumnsCount    = 0,
        ColumnsCountMax = 0,
        LastUsedDate    = ImGuiPackedDate(),
        WantApply       = false,
        _ColumnSettings = {},
    }, IMGUI_TABLE_SETTINGS)
end

--- @return ImGuiTableColumnSettings[]
function IMGUI_TABLE_SETTINGS:GetColumnSettings()
    return self._ColumnSettings
end

--- @param tbl         ImGuiTable
--- @param instance_no int # 0-based
--- @return ImGuiTableInstanceData
function ImGui.TableGetInstanceData(tbl, instance_no)
    if instance_no == 0 then
        return tbl.InstanceDataFirst
    end
    return tbl.InstanceDataExtra.Data[instance_no]
end

--- @param tbl         ImGuiTable
--- @param instance_no int # 0-based
--- @return ImGuiID
function ImGui.TableGetInstanceID(tbl, instance_no)
    return ImGui.TableGetInstanceData(tbl, instance_no).TableInstanceID
end

--- @class ImGuiWindowSettings
--- @field ID           int     # Window ID
--- @field Pos          ImVec2  # Window position
--- @field Size         ImVec2  # Window size
--- @field Collapsed    bool    # Whether window is collapsed
--- @field IsChild      bool    # Whether window is a child window
--- @field WantApply    bool    # Set when loaded from .ini data
--- @field WantDelete   bool    # Set to invalidate/delete the settings entry
--- @field Name         string  # Window name
local IMGUI_WINDOW_SETTINGS = {}
IMGUI_WINDOW_SETTINGS.__index = IMGUI_WINDOW_SETTINGS

function IMGUI_WINDOW_SETTINGS:GetName()
    return self.Name
end

function ImGuiWindowSettings()
    return setmetatable({
        ID           = 0,
        Pos          = ImVec2(0, 0),
        Size         = ImVec2(0, 0),
        Collapsed    = false,
        IsChild      = false,
        WantApply    = false,
        WantDelete   = false,
        Name         = "",
    }, IMGUI_WINDOW_SETTINGS)
end

--- @class ImGuiMenuColumns
--- @field TotalWidth     ImU32
--- @field NextTotalWidth ImU32
--- @field Spacing        ImU16
--- @field OffsetIcon     ImU16   # Always zero for now
--- @field OffsetLabel    ImU16   # Offsets are locked in Update()
--- @field OffsetShortcut ImU16
--- @field OffsetMark     ImU16
--- @field Widths         ImU16[] # Width of: Icon, Label, Shortcut, Mark (accumulators for current frame)
IMGUI_MENU_COLUMNS = {}
IMGUI_MENU_COLUMNS.__index = IMGUI_MENU_COLUMNS

--- @return ImGuiMenuColumns
local function ImGuiMenuColumns()
    return setmetatable({
        TotalWidth     = 0,
        NextTotalWidth = 0,
        Spacing        = 0,
        OffsetIcon     = 0,
        OffsetLabel    = 0,
        OffsetShortcut = 0,
        OffsetMark     = 0,
        Widths         = {0, 0, 0, 0}
    }, IMGUI_MENU_COLUMNS)
end

--- @class ImGuiWindowTempData
--- @field CursorPos                     ImVec2
--- @field CursorPosPrevLine             ImVec2
--- @field CursorStartPos                ImVec2
--- @field CursorMaxPos                  ImVec2
--- @field IdealMaxPos                   ImVec2
--- @field CurrLineSize                  ImVec2
--- @field PrevLineSize                  ImVec2
--- @field CurrLineTextBaseOffset        float
--- @field PrevLineTextBaseOffset        float
--- @field IsSameLine                    bool
--- @field IsSetPos                      bool
--- @field Indent                        ImVec1
--- @field ColumnsOffset                 ImVec1
--- @field GroupOffset                   ImVec1
--- @field CursorStartPosLossyness       ImVec2
--- @field NavLayerCurrent               ImGuiNavLayer
--- @field NavLayersActiveMask           short
--- @field NavLayersActiveMaskNext       short
--- @field NavIsScrollPushableX          bool
--- @field NavHideHighlightOneFrame      bool
--- @field NavWindowHasScrollY           bool
--- @field TextWrapPos                   float
--- @field TextWrapPosStack              ImVector
--- @field MenuBarAppending              bool
--- @field MenuBarOffset                 ImVec2
--- @field MenuColumns                   ImGuiMenuColumns
--- @field TreeDepth                     int
--- @field TreeHasStackDataDepthMask     ImU32
--- @field TreeRecordsClippedNodesY2Mask ImU32
--- @field StateStorage                  ImGuiStorage<int>?
--- @field ChildWindows                  ImVector<ImGuiWindow>
--- @field CurrentTableIdx               ImGuiID? # LUA: ID replaces pool index; nil denotes no table
--- @field LayoutType                    ImGuiLayoutType
--- @field ChildItemStatusFlags          ImGuiItemStatusFlags

--- @return ImGuiWindowTempData
--- @nodiscard
local function ImGuiWindowTempData()
    return {
        CursorPos         = ImVec2(),
        CursorPosPrevLine = ImVec2(),
        CursorStartPos    = ImVec2(),
        CursorMaxPos      = ImVec2(),
        IdealMaxPos       = ImVec2(),
        CurrLineSize      = ImVec2(),
        PrevLineSize      = ImVec2(),

        CurrLineTextBaseOffset = 0,
        PrevLineTextBaseOffset = 0,

        IsSameLine = false,
        IsSetPos = false,

        Indent                  = ImVec1(),
        ColumnsOffset           = ImVec1(),
        GroupOffset             = ImVec1(),
        CursorStartPosLossyness = ImVec2(),

        NavLayerCurrent          = ImGuiNavLayer.Main,
        NavLayersActiveMask      = 0,
        NavLayersActiveMaskNext  = 0,
        NavIsScrollPushableX     = false,
        NavHideHighlightOneFrame = false,
        NavWindowHasScrollY      = false,

        ItemWidth = 0,
        ItemWidthDefault = 0,
        TextWrapPos = 0,
        ItemWidthStack = ImVector(),
        TextWrapPosStack = ImVector(),

        MenuBarAppending = false, -- FIXME: Remove this
        MenuBarOffset = ImVec2(),
        MenuColumns = ImGuiMenuColumns(),
        TreeDepth = 0,
        TreeHasStackDataDepthMask = nil,
        TreeRecordsClippedNodesY2Mask = nil,

        ChildWindows = ImVector(),
        StateStorage = nil,
        CurrentTableIdx = nil,

        LayoutType = nil,
        ChildItemStatusFlags = ImGuiItemStatusFlags.None
    }
end

--- @class ImGuiWindow
--- @field Ctx                                ImGuiContext
--- @field Name                               string
--- @field ID                                 ImGuiID
--- @field TabId                              ImGuiID
--- @field Flags                              ImGuiWindowFlags
--- @field FlagsPreviousFrame                 ImGuiWindowFlags
--- @field ChildFlags                         ImGuiChildFlags
--- @field WindowClass                        ImGuiWindowClass
--- @field Viewport                           ImGuiViewportP
--- @field ViewportId                         ImGuiID
--- @field ViewportPos                        ImVec2
--- @field ViewportAllowPlatformMonitorExtend int
--- @field Pos                                ImVec2
--- @field Size                               ImVec2
--- @field SizeFull                           ImVec2
--- @field ContentSize                        ImVec2
--- @field ContentSizeIdeal                   ImVec2
--- @field ContentSizeExplicit                ImVec2
--- @field Scroll                             ImVec2
--- @field IsExplicitChild                    bool
--- @field FocusOrder                         short               # 1-based, order within WindowsFocusOrder, altered when windows are focused. Can be -1 if invalid
--- @field IDStack                            ImVector<ImGuiID>
--- @field DC                                 ImGuiWindowTempData
--- @field OuterRectClipped                   ImRect
--- @field InnerRect                          ImRect
--- @field InnerClipRect                      ImRect
--- @field WorkRect                           ImRect
--- @field ParentWorkRect                     ImRect
--- @field ClipRect                           ImRect
--- @field ContentRegionRect                  ImRect
--- @field DrawList                           ImDrawList          # Points to DrawListInst
--- @field DrawListInst                       ImDrawList
--- @field ParentWindow?                      ImGuiWindow
--- @field RootWindow                         ImGuiWindow
--- @field RootWindowPopupTree                ImGuiWindow
--- @field RootWindowDockTree                 ImGuiWindow
--- @field DockIsActive                       bool
--- @field DockTabWantClose                   bool
--- @field DockNode                           ImGuiDockNode?
--- @field DockNodeAsHost                     ImGuiDockNode?
--- @field StateStorage                       ImGuiStorage<int>
--- @field MemoryDrawListIdxCapacity          int
--- @field MemoryDrawListVtxCapacity          int
--- @field MemoryCompacted                    bool
IMGUI_WINDOW = {}
IMGUI_WINDOW.__index = IMGUI_WINDOW

--- @return ImRect
--- @nodiscard
function IMGUI_WINDOW:Rect()
    return ImRect(self.Pos.x, self.Pos.y, self.Pos.x + self.Size.x, self.Pos.y + self.Size.y)
end

--- @return ImRect
--- @nodiscard
function IMGUI_WINDOW:TitleBarRect()
    return ImRect(self.Pos, ImVec2(self.Pos.x + self.SizeFull.x, self.Pos.y + self.TitleBarHeight))
end

--- @return ImRect
--- @nodiscard
function IMGUI_WINDOW:MenuBarRect()
    local y1 = self.Pos.y + self.TitleBarHeight
    return ImRect(self.Pos.x, y1, self.Pos.x + self.SizeFull.x, y1 + self.MenuBarHeight)
end

--- @return ImGuiWindow
--- @nodiscard
function ImGuiWindow(ctx, name)
    local this = {
        ID = 0,

        MoveId = 0,

        Ctx = ctx,
        Name = name,

        Flags = 0,

        ChildFlags = 0,
        WindowClass = ImGuiWindowClass(),

        Pos = ImVec2(),
        Size = ImVec2(), -- Current size (==SizeFull or collapsed title bar size)
        SizeFull = ImVec2(),

        Active = false,
        WasActive = false,

        Collapsed = false,

        SkipItems = false,

        SkipRefresh = false,

        Appearing = false,

        Hidden = false,
        IsFallbackWindow = false,

        IsExplicitChild = nil,

        ResizeBorderHovered = -1,
        ResizeBorderHeld = -1,

        BeginCount = 0,
        BeginCountPreviousFrame = 0,
        BeginOrderWithinParent = 0,
        BeginOrderWithinContext = 0,

        FocusOrder = nil,

        HiddenFramesCanSkipItems = 0,
        HiddenFramesCannotSkipItems = 0,
        HiddenFramesForRenderOnly = 0,

        DisableInputsFrames = 0,

        WindowRounding = 0,
        WindowBorderSize = 1,

        TitleBarHeight = 0, MenuBarHeight = 0,

        DecoOuterSizeX1 = 0, DecoOuterSizeY1 = 0,
        DecoOuterSizeX2 = 0, DecoOuterSizeY2 = 0,
        DecoInnerSizeX1 = 0, DecoInnerSizeY1 = 0,

        ContentSize = ImVec2(),
        ContentSizeIdeal = ImVec2(),
        ContentSizeExplicit = ImVec2(),

        AutoFitFramesX = -1, AutoFitFramesY = -1,
        AutoFitOnlyGrows = false,

        HasCloseButton = true,

        BgClickFlags = 0,

        SetWindowPosAllowFlags = 0, SetWindowSizeAllowFlags = 0, SetWindowCollapsedAllowFlags = 0,
        SetWindowPosVal = ImVec2(FLT_MAX, FLT_MAX),
        SetWindowPosPivot = ImVec2(FLT_MAX, FLT_MAX),

        SettingsOffset = -1,

        ScrollbarSizes = ImVec2(),
        Scroll = ImVec2(),

        ScrollbarX = false,
        ScrollbarY = false,
        ScrollMax = ImVec2(),
        ScrollTarget = ImVec2(FLT_MAX, FLT_MAX),
        ScrollTargetCenterRatio = ImVec2(0.5, 0.5),
        ScrollTargetEdgeSnapDist = ImVec2(),

        ScrollbarXStabilizeToggledHistory = 0,

        DrawList = nil,
        DrawListInst = ImDrawList(ctx.DrawListSharedData),

        RootWindow = nil,
        RootWindowPopupTree = nil,
        RootWindowDockTree = nil,

        ParentWindow = nil,
        ParentWindowInBeginStack = nil,

        IDStack = ImVector(),

        ViewportAllowPlatformMonitorExtend = -1,
        Viewport = nil,
        ViewportId = 0,
        ViewportPos = ImVec2(FLT_MAX, FLT_MAX),
        ViewportOwned = nil,

        DC = ImGuiWindowTempData(),

        OuterRectClipped  = ImRect(),
        InnerRect         = ImRect(),
        InnerClipRect     = ImRect(),
        WorkRect          = ImRect(),
        ParentWorkRect    = ImRect(),
        ContentRegionRect = ImRect(),

        ClipRect = ImRect(),

        LastFrameActive = -1,
        LastFrameJustFocused = -1,
        LastTimeActive = -1.0,

        StateStorage = {},

        WriteAccessed = false,

        FontWindowScale = 1.0,
        FontWindowScaleParents = 1.0,

        HitTestHoleSize = ImVec2(),

        NavLastChildNavWindow = nil,
        NavLastIds = {[0] = 0, [1] = 0}, -- FIXME: 1-based instead
        NavRectRel = {[0] = ImRect(), [1] = ImRect()},
        NavPreferredScoringPosRel = {[0] = ImVec2(), [1] = ImVec2()},
        NavRootFocusScopeId = 0,

        DockIsActive = false,
        DockTabWantClose = false
    }

    this.DrawList = this.DrawListInst
    this.DrawList._OwnerName = name

    setmetatable(this, IMGUI_WINDOW)

    this.ID = ImHashStr(name)
    this.IDStack:push_back(this.ID)
    this.MoveId = this:GetID("#MOVE")
    this.TabId = this:GetID("#TAB")

    return this
end

--- @class ImDrawDataBuilder
--- @field Layers     [ImVector<ImDrawList>?, ImVector<ImDrawList>?]
--- @field LayerData1 ImVector<ImDrawList>

--- @return ImDrawDataBuilder
--- @nodiscard
local function ImDrawDataBuilder()
    return
    {
        Layers     = {nil, nil},
        LayerData1 = ImVector()
    }
end

--- @class ImGuiViewportP : ImGuiViewport
--- @field Window?                      ImGuiWindow
--- @field Idx                          int                      # Initial value = -1, then becomes 1-based index
--- @field LastFrameActive              int
--- @field LastFocusedStampCount        int
--- @field LastNameHash                 ImGuiID
--- @field LastPos                      ImVec2
--- @field LastSize                     ImVec2
--- @field Alpha                        float
--- @field LastAlpha                    float
--- @field LastFocusedHadNavWindow      bool
--- @field PlatformMonitor              short
--- @field BgFgDrawListsLastFrameActive [int, int]               # 1-based
--- @field BgFgDrawListsLastTimeActive  [int, int]               # 1-based
--- @field BgFgDrawLists                [ImDrawList, ImDrawList] # 1-based
--- @field DrawDataP                    ImDrawData
--- @field DrawDataBuilder              ImDrawDataBuilder
--- @field LastPlatformPos              ImVec2
--- @field LastPlatformSize             ImVec2
--- @field LastRendererSize             ImVec2
--- @field WorkInsetMin                 ImVec2
--- @field WorkInsetMax                 ImVec2
--- @field BuildWorkInsetMin            ImVec2
--- @field BuildWorkInsetMax            ImVec2
local IMGUI_VIEWPORT_P = {}
IMGUI_VIEWPORT_P.__index = IMGUI_VIEWPORT_P

setmetatable(IMGUI_VIEWPORT_P, {__index = IMGUI_VIEWPORT})

function IMGUI_VIEWPORT_P:ClearRequestFlags()
    self.PlatformRequestClose  = false
    self.PlatformRequestMove   = false
    self.PlatformRequestResize = false
end

function IMGUI_VIEWPORT_P:CalcWorkRectPos(inset_min)
    return ImVec2(self.Pos.x + inset_min.x, self.Pos.y + inset_min.y)
end

function IMGUI_VIEWPORT_P:CalcWorkRectSize(inset_min, inset_max)
    return ImVec2(ImMax(0.0, self.Size.x - inset_min.x - inset_max.x), ImMax(0.0, self.Size.y - inset_min.y - inset_max.y))
end

function IMGUI_VIEWPORT_P:UpdateWorkRect()
    self.WorkPos = self:CalcWorkRectPos(self.WorkInsetMin)
    self.WorkSize = self:CalcWorkRectSize(self.WorkInsetMin, self.WorkInsetMax)
end

--- @nodiscard
function IMGUI_VIEWPORT_P:GetMainRect()
    return ImRect(self.Pos.x, self.Pos.y,
        self.Pos.x + self.Size.x,
        self.Pos.y + self.Size.y)
end

--- @nodiscard
function IMGUI_VIEWPORT_P:GetWorkRect()
    return ImRect(self.WorkPos.x, self.WorkPos.y,
        self.WorkPos.x + self.WorkSize.x,
        self.WorkPos.y + self.WorkSize.y)
end

--- @nodiscard
function IMGUI_VIEWPORT_P:GetBuildWorkRect()
    local pos = self:CalcWorkRectPos(self.BuildWorkInsetMin)
    local size = self:CalcWorkRectSize(self.BuildWorkInsetMin, self.BuildWorkInsetMax)
    return ImRect(pos.x, pos.y, pos.x + size.x, pos.y + size.y)
end

--- @return ImGuiViewportP
--- @nodiscard
function ImGuiViewportP()
    local this = setmetatable(ImGuiViewport(), IMGUI_VIEWPORT_P) --- @cast this ImGuiViewportP

    this.Window = nil
    this.Idx = -1

    this.LastFrameActive       = -1
    this.LastFocusedStampCount = -1
    this.LastNameHash          = 0
    this.LastPos               = ImVec2() -- ImGuiViewport() { memset(this, 0, sizeof(*this)); }
    this.LastSize              = ImVec2()

    this.Alpha     = 1.0
    this.LastAlpha = 1.0

    this.LastFocusedHadNavWindow = false
    this.PlatformMonitor = -1

    this.BgFgDrawListsLastFrameActive = {-1, -1}
    this.BgFgDrawListsLastTimeActive = {-1, -1}
    this.BgFgDrawLists = {nil, nil}
    this.DrawDataP = ImDrawData()
    this.DrawDataBuilder = ImDrawDataBuilder()

    this.LastPlatformPos  = ImVec2(FLT_MAX, FLT_MAX)
    this.LastPlatformSize = ImVec2(FLT_MAX, FLT_MAX)
    this.LastRendererSize = ImVec2(FLT_MAX, FLT_MAX)

    this.WorkInsetMin = ImVec2(0, 0)
    this.WorkInsetMax = ImVec2(0, 0)
    this.BuildWorkInsetMin = ImVec2(0, 0)
    this.BuildWorkInsetMax = ImVec2(0, 0)

    return this
end

--- @class ImFontLoader
--- @field Name                              string
--- @field LoaderInit?                       fun(atlas: ImFontAtlas): bool
--- @field LoaderShutdown?                   fun(atlas: ImFontAtlas)
--- @field FontSrcInit?                      fun(atlas: ImFontAtlas, src: ImFontConfig): bool
--- @field FontSrcDestroy?                   fun(atlas: ImFontAtlas, src: ImFontConfig)
--- @field FontSrcGetGlyphIndexFromCodepoint fun(atlas: ImFontAtlas, src: ImFontConfig, codepoint: ImWchar): int
--- @field FontSrcContainsGlyph?             fun(atlas: ImFontAtlas, src: ImFontConfig, glyph_index: int): bool
--- @field FontBakedInit?                    fun(atlas: ImFontAtlas, src: ImFontConfig, baked: ImFontBaked, loader_data_for_baked_src?: any): bool
--- @field FontBakedDestroy?                 fun(atlas: ImFontAtlas, src: ImFontConfig, baked: ImFontBaked, loader_data_for_baked_src?: any)
--- @field FontBakedLoadGlyph                fun(atlas: ImFontAtlas, src: ImFontConfig, baked: ImFontBaked, loader_data_for_baked_src?: any, glyph_index: int, out_glyph?: ImFontGlyph, advance_x?: float): bool, float?
--- @field FontBakedSrcLoaderDataSize        unsigned_int
local IM_FONT_LOADER = {}
IM_FONT_LOADER.__index = IM_FONT_LOADER

--- @return ImFontLoader
--- @nodiscard
function ImFontLoader()
    --- @type ImFontLoader
    local this = setmetatable({}, IM_FONT_LOADER)

    this.Name                              = nil
    this.LoaderInit                        = nil
    this.LoaderShutdown                    = nil
    this.FontSrcInit                       = nil
    this.FontSrcDestroy                    = nil
    this.FontSrcGetGlyphIndexFromCodepoint = nil
    this.FontSrcContainsGlyph              = nil
    this.FontBakedInit                     = nil
    this.FontBakedDestroy                  = nil
    this.FontBakedLoadGlyph                = nil

    this.FontBakedSrcLoaderDataSize = 0

    return this
end

--- @class ImFontAtlasRectEntry
--- @field TargetIndex int          # 0-based! When IsUsed = true, TargetIndex = this rect's index in Rects; IsUsed = false, TargetIndex = the next unused RectsIndex entry's index
--- @field Generation  unsigned_int # How many times this entry is reused
--- @field IsUsed      bool
--- @field [1]         int          # TargetIndex
--- @field [2]         unsigned_int # Generation
--- @field [3]         bool         # IsUsed
local IM_FONT_ATLAS_RECT_ENTRY = {}

--- @param t ImFontAtlasRectEntry
--- @param k string|integer
IM_FONT_ATLAS_RECT_ENTRY.__index = function(t, k)
    if     k == "TargetIndex" then return rawget(t, 1)
    elseif k == "Generation"  then return rawget(t, 2)
    elseif k == "IsUsed"      then return rawget(t, 3)
    end
end

--- @param t ImFontAtlasRectEntry
--- @param k string|integer
--- @param v int|bool
IM_FONT_ATLAS_RECT_ENTRY.__newindex = function(t, k, v)
    if     k == "TargetIndex" then rawset(t, 1, v)
    elseif k == "Generation"  then rawset(t, 2, v)
    elseif k == "IsUsed"      then rawset(t, 3, v)
    else IM_ASSERT(false)
    end
end

--- @return ImFontAtlasRectEntry
--- @nodiscard
function ImFontAtlasRectEntry() return setmetatable({0, 0, false}, IM_FONT_ATLAS_RECT_ENTRY) end

--- @param t ImFontAtlasRectEntry[]
--- @param k int
--- @param v ImFontAtlasRectEntry
function ImFontAtlasRectEntry_TCopy(t, k, v)
    local dest = t[k]
    dest.TargetIndex = v.TargetIndex
    dest.Generation = v.Generation
    dest.IsUsed = v.IsUsed
end

local ImFontAtlasRectId_IndexMask_       = 0x0007FFFF
local ImFontAtlasRectId_GenerationMask_  = 0x3FF00000
local ImFontAtlasRectId_GenerationShift_ = 20

--- @param id ImFontAtlasRectId # Expects 0-based!
--- @return int                 # 0-based!
function ImFontAtlasRectId_GetIndex(id) return bitAnd(id, ImFontAtlasRectId_IndexMask_) end

--- @param id ImFontAtlasRectId # Expects 0-based!
--- @return unsigned_int
function ImFontAtlasRectId_GetGeneration(id) return bitRShift(bitAnd(id, ImFontAtlasRectId_GenerationMask_), ImFontAtlasRectId_GenerationShift_) end

--- @param index_idx int      # Expects 0-based!
--- @param gen_idx int
--- @return ImFontAtlasRectId # 0-based!
function ImFontAtlasRectId_Make(index_idx, gen_idx)
    IM_ASSERT(index_idx >= 0 and index_idx <= ImFontAtlasRectId_IndexMask_ and gen_idx <= bitRShift(ImFontAtlasRectId_GenerationMask_, ImFontAtlasRectId_GenerationShift_))
    return bitOr(index_idx, bitLShift(gen_idx, ImFontAtlasRectId_GenerationShift_))
end

--- @class ImFontAtlasPostProcessData
--- @field FontAtlas   ImFontAtlas
--- @field Font        ImFont
--- @field FontSrc     ImFontConfig
--- @field FontBaked   ImFontBaked
--- @field Glyph       ImFontGlyph
--- @field Pixels      unsigned_char[]
--- @field _PixelsBase int             # LUA: In cpp code the `Pixels` is a pointer. we can do this to avoid creating another custom structure to mimic it
--- @field Format      ImTextureFormat
--- @field Pitch       int
--- @field Width       int
--- @field Height      int

--- @param atlas       ImFontAtlas
--- @param font        ImFont
--- @param font_src    ImFontConfig
--- @param font_baked  ImFontBaked
--- @param glyph       ImFontGlyph
--- @param pixels      unsigned_char[]
--- @param pixels_base int
--- @param format      ImTextureFormat
--- @param pitch       int
--- @param width       int
--- @param height      int
--- @return ImFontAtlasPostProcessData
--- @nodiscard
function ImFontAtlasPostProcessData(atlas, font, font_src, font_baked, glyph, pixels, pixels_base, format, pitch, width, height)
    return {
        FontAtlas = atlas,
        Font      = font,
        FontSrc   = font_src,
        FontBaked = font_baked,
        Glyph     = glyph,

        Pixels = pixels,
        _PixelsBase = pixels_base,
        Format = format,
        Pitch  = pitch,
        Width  = width,
        Height = height,
    }
end

--- @enum ImGuiInputSource
ImGuiInputSource = {
    None     = 0,
    Mouse    = 1,
    Keyboard = 2,
    Gamepad  = 3,
    COUNT    = 4
}

--- @class ImGuiInputEventMousePos
--- @field PosX float
--- @field PosY float
--- @field MouseSource ImGuiMouseSource

--- @return ImGuiInputEventMousePos
--- @nodiscard
function ImGuiInputEventMousePos()
    return { PosX = 0, PosY = 0, MouseSource = ImGuiMouseSource.Mouse }
end

--- @class ImGuiInputEventMouseButton
--- @field Button int
--- @field Down   bool
--- @field MouseSource ImGuiMouseSource

--- @return ImGuiInputEventMouseButton
--- @nodiscard
function ImGuiInputEventMouseButton()
    return { Button = 0, Down = false, MouseSource = ImGuiMouseSource.Mouse }
end

--- @class ImGuiInputEventMouseWheel
--- @field WheelX float
--- @field WheelY float
--- @field MouseSource ImGuiMouseSource

--- @return ImGuiInputEventMouseWheel
--- @nodiscard
function ImGuiInputEventMouseWheel()
    return { WheelX = 0, WheelY = 0, MouseSource = ImGuiMouseSource.Mouse }
end

--- @class ImGuiInputEventKey
--- @field Key         ImGuiKey
--- @field Down        bool
--- @field AnalogValue float

--- @return ImGuiInputEventKey
--- @nodiscard
function ImGuiInputEventKey()
    return { Key = 0, Down = false, AnalogValue = 0 }
end

--- @class ImGuiInputEventText
--- @field Char unsigned_int

--- @return ImGuiInputEventText
--- @nodiscard
function ImGuiInputEventText()
    return { Char = nil }
end

--- @class ImGuiInputEventAppFocused
--- @field Focused bool

--- @return ImGuiInputEventAppFocused
--- @nodiscard
function ImGuiInputEventAppFocused()
    return { Focused = nil }
end

--- @class ImGuiInputEventMouseViewport
--- @field HoveredViewportID ImGuiID

--- @return ImGuiInputEventMouseViewport
--- @nodiscard
function ImGuiInputEventMouseViewport()
    return { HoveredViewportID = 0 }
end

--- @class ImGuiInputEvent

--- @return ImGuiInputEvent
--- @nodiscard
function ImGuiInputEvent()
    return {
        Type    = 0,
        Source  = 0,
        EventId = 0,

        -- union
        MousePos      = nil, -- if Type == ImGuiInputEventType.MousePos
        MouseWheel    = nil, -- if Type == ImGuiInputEventType.MouseWheel
        MouseButton   = nil, -- if Type == ImGuiInputEventType.MouseButton
        MouseViewport = nil, -- if Type == ImGuiInputEventType.MouseViewport
        Key           = nil, -- if Type == ImGuiInputEventType.Key
        Text          = nil, -- if Type == ImGuiInputEventType.Text
        AppFocused    = nil, -- if Type == ImGuiInputEventType.Focus
    }
end

ImGuiKey_Keyboard_BEGIN = ImGuiKey.NamedKey_BEGIN
ImGuiKey_Keyboard_END   = ImGuiKey.GamepadStart
ImGuiKey_Gamepad_BEGIN  = ImGuiKey.GamepadStart
ImGuiKey_Gamepad_END    = ImGuiKey.GamepadRStickDown + 1
ImGuiKey_Mouse_BEGIN    = ImGuiKey.MouseLeft
ImGuiKey_Mouse_END      = ImGuiKey.MouseWheelY + 1
ImGuiKey_Aliases_BEGIN  = ImGuiKey_Mouse_BEGIN
ImGuiKey_Aliases_END    = ImGuiKey_Mouse_END

ImGuiKey.NavKeyboardTweakSlow = ImGuiMod_Ctrl
ImGuiKey.NavKeyboardTweakFast = ImGuiMod_Shift
ImGuiKey.NavGamepadTweakSlow = ImGuiKey.GamepadL1
ImGuiKey.NavGamepadTweakFast = ImGuiKey.GamepadR1
--- @return ImGuiKey
function ImGuiKey_NavGamepadActivate() return (GImGui.IO.ConfigNavSwapGamepadButtons and ImGuiKey.GamepadFaceRight or ImGuiKey.GamepadFaceDown) end
--- @return ImGuiKey
function ImGuiKey_NavGamepadCancel() return (GImGui.IO.ConfigNavSwapGamepadButtons and ImGuiKey.GamepadFaceDown or ImGuiKey.GamepadFaceRight) end
ImGuiKey.NavGamepadMenu = ImGuiKey.GamepadFaceLeft
ImGuiKey.NavGamepadContextMenu = ImGuiKey.GamepadFaceUp

--- @enum ImGuiInputEventType
ImGuiInputEventType = {
    None          = 0,
    MousePos      = 1,
    MouseWheel    = 2,
    MouseButton   = 3,
    MouseViewport = 4,
    Key           = 5,
    Text          = 6,
    Focus         = 7,
    COUNT         = 8
}

ImGuiInputFlags.RepeatRateDefault                = bitLShift(1, 1)
ImGuiInputFlags.RepeatRateNavMove                = bitLShift(1, 2)
ImGuiInputFlags.RepeatRateNavTweak               = bitLShift(1, 3)
ImGuiInputFlags.RepeatUntilRelease               = bitLShift(1, 4)
ImGuiInputFlags.RepeatUntilKeyModsChange         = bitLShift(1, 5)
ImGuiInputFlags.RepeatUntilKeyModsChangeFromNone = bitLShift(1, 6)
ImGuiInputFlags.RepeatUntilOtherKeyPress         = bitLShift(1, 7)
ImGuiInputFlags.LockThisFrame                    = bitLShift(1, 20)
ImGuiInputFlags.LockUntilRelease                 = bitLShift(1, 21)
ImGuiInputFlags.CondHovered                      = bitLShift(1, 22)
ImGuiInputFlags.CondActive                       = bitLShift(1, 23)

ImGuiInputFlags.CondDefault_                   = bitOr(ImGuiInputFlags.CondHovered, ImGuiInputFlags.CondActive)
ImGuiInputFlags.RepeatRateMask_                = bitOr(ImGuiInputFlags.RepeatRateDefault, ImGuiInputFlags.RepeatRateNavMove, ImGuiInputFlags.RepeatRateNavTweak)
ImGuiInputFlags.RepeatUntilMask_               = bitOr(ImGuiInputFlags.RepeatUntilRelease, ImGuiInputFlags.RepeatUntilKeyModsChange, ImGuiInputFlags.RepeatUntilKeyModsChangeFromNone, ImGuiInputFlags.RepeatUntilOtherKeyPress)
ImGuiInputFlags.RepeatMask_                    = bitOr(ImGuiInputFlags.Repeat, ImGuiInputFlags.RepeatRateMask_, ImGuiInputFlags.RepeatUntilMask_)
ImGuiInputFlags.CondMask_                      = bitOr(ImGuiInputFlags.CondHovered, ImGuiInputFlags.CondActive)
ImGuiInputFlags.RouteTypeMask_                 = bitOr(ImGuiInputFlags.RouteActive, ImGuiInputFlags.RouteFocused, ImGuiInputFlags.RouteGlobal, ImGuiInputFlags.RouteAlways)
ImGuiInputFlags.RouteOptionsMask_              = bitOr(ImGuiInputFlags.RouteOverFocused, ImGuiInputFlags.RouteOverActive, ImGuiInputFlags.RouteUnlessBgFocused, ImGuiInputFlags.RouteFromRootWindow)
ImGuiInputFlags.SupportedByIsKeyPressed        = ImGuiInputFlags.RepeatMask_
ImGuiInputFlags.SupportedByIsMouseClicked      = ImGuiInputFlags.Repeat
ImGuiInputFlags.SupportedByShortcut            = bitOr(ImGuiInputFlags.RepeatMask_, ImGuiInputFlags.RouteTypeMask_, ImGuiInputFlags.RouteOptionsMask_)
ImGuiInputFlags.SupportedBySetNextItemShortcut = bitOr(ImGuiInputFlags.RepeatMask_, ImGuiInputFlags.RouteTypeMask_, ImGuiInputFlags.RouteOptionsMask_, ImGuiInputFlags.Tooltip)
ImGuiInputFlags.SupportedBySetKeyOwner         = bitOr(ImGuiInputFlags.LockThisFrame, ImGuiInputFlags.LockUntilRelease)
ImGuiInputFlags.SupportedBySetItemKeyOwner     = bitOr(ImGuiInputFlags.SupportedBySetKeyOwner, ImGuiInputFlags.CondMask_)

--- @enum ImGuiAxis # can be used to index ImVec2
ImGuiAxis =
{
    None = 0,
    X    = 1,
    Y    = 2
}

--- @enum ImGuiPlotType
ImGuiPlotType =
{
    Lines     = 0,
    Histogram = 1
}

--- @enum ImGuiActivateFlags
ImGuiActivateFlags = {
    None               = 0,
    PreferInput        = bitLShift(1, 0),
    PreferTweak        = bitLShift(1, 1),
    TryToPreserveState = bitLShift(1, 2),
    FromTabbing        = bitLShift(1, 3),
    FromShortcut       = bitLShift(1, 4),
    FromFocusApi       = bitLShift(1, 5)
}

--- @enum ImGuiScrollFlags
ImGuiScrollFlags = {
    None               = 0,
    KeepVisibleEdgeX   = bitLShift(1, 0),
    KeepVisibleEdgeY   = bitLShift(1, 1),
    KeepVisibleCenterX = bitLShift(1, 2),
    KeepVisibleCenterY = bitLShift(1, 3),
    AlwaysCenterX      = bitLShift(1, 4),
    AlwaysCenterY      = bitLShift(1, 5),
    NoScrollParent     = bitLShift(1, 6),
}

ImGuiScrollFlags.MaskX_ = bitOr(ImGuiScrollFlags.KeepVisibleEdgeX, ImGuiScrollFlags.KeepVisibleCenterX, ImGuiScrollFlags.AlwaysCenterX)
ImGuiScrollFlags.MaskY_ = bitOr(ImGuiScrollFlags.KeepVisibleEdgeY, ImGuiScrollFlags.KeepVisibleCenterY, ImGuiScrollFlags.AlwaysCenterY)

--- @class ImGuiGroupData
--- @field WindowID                          ImGuiID
--- @field BackupCursorPos                   ImVec2
--- @field BackupCursorMaxPos                ImVec2
--- @field BackupCursorPosPrevLine           ImVec2
--- @field BackupIndent                      ImVec1
--- @field BackupGroupOffset                 ImVec1
--- @field BackupCurrLineSize                ImVec2
--- @field BackupCurrLineTextBaseOffset      float
--- @field BackupActiveIdIsAlive             ImGuiID
--- @field BackupAnyIdHasBeenEditedThisFrame bool
--- @field BackupDeactivatedIdIsAlive        bool
--- @field BackupHoveredIdIsAlive            bool
--- @field BackupIsSameLine                  bool
--- @field EmitItem                          bool

--- @return ImGuiGroupData
--- @nodiscard
function ImGuiGroupData()
    return
    {
        WindowID                          = nil,
        BackupCursorPos                   = ImVec2(),
        BackupCursorMaxPos                = ImVec2(),
        BackupCursorPosPrevLine           = ImVec2(),
        BackupIndent                      = ImVec1(),
        BackupGroupOffset                 = ImVec1(),
        BackupCurrLineSize                = ImVec2(),
        BackupCurrLineTextBaseOffset      = nil,
        BackupActiveIdIsAlive             = nil,
        BackupAnyIdHasBeenEditedThisFrame = nil,
        BackupDeactivatedIdIsAlive        = nil,
        BackupHoveredIdIsAlive            = nil,
        BackupIsSameLine                  = nil,
        EmitItem                          = nil
    }
end

--- @enum ImGuiTooltipFlags
ImGuiTooltipFlags =
{
    None             = 0,
    OverridePrevious = bitLShift(1, 1)
}

--- @enum ImGuiPopupPositionPolicy
ImGuiPopupPositionPolicy =
{
    Default  = 0,
    ComboBox = 1,
    Tooltip  = 2
}

--- @class ImGuiPopupData
--- @field PopupId          ImGuiID
--- @field Window           ImGuiWindow
--- @field RestoreNavWindow ImGuiWindow
--- @field ParentNavLayer   int
--- @field OpenFrameCount   int
--- @field OpenParentId     ImGuiID
--- @field OpenPopupPos     ImVec2
--- @field OpenMousePos     ImVec2

--- @return ImGuiPopupData
--- @nodiscard
function ImGuiPopupData()
    return {
        PopupId          = 0,
        Window           = nil,
        RestoreNavWindow = nil,
        ParentNavLayer   = -1,
        OpenFrameCount   = -1,
        OpenParentId     = 0,
        OpenPopupPos     = ImVec2(),
        OpenMousePos     = ImVec2()
    }
end

--- @enum ImGuiWindowRefreshFlags
ImGuiWindowRefreshFlags = {
    None              = 0,
    TryToAvoidRefresh = bitLShift(1, 0),
    RefreshOnHover    = bitLShift(1, 1),
    RefreshOnFocus    = bitLShift(1, 2)
}

--- @enum ImGuiNavRenderCursorFlags
ImGuiNavRenderCursorFlags = {
    None       = 0,
    Compact    = bitLShift(1, 1), -- Compact highlight, no padding/distance from focused item
    AlwaysDraw = bitLShift(1, 2), -- Draw rectangular highlight if (g.NavId == id) even when g.NavCursorVisible == false, aka even when using the mouse
}

--- @enum ImGuiDebugLogFlags
ImGuiDebugLogFlags = {
    -- Event types
    None              = 0,
    EventError        = bitLShift(1, 0), -- Error submitted by IM_ASSERT_USER_ERROR()
    EventActiveId     = bitLShift(1, 1),
    EventFocus        = bitLShift(1, 2),
    EventPopup        = bitLShift(1, 3),
    EventNav          = bitLShift(1, 4),
    EventClipper      = bitLShift(1, 5),
    EventSelection    = bitLShift(1, 6),
    EventIO           = bitLShift(1, 7),
    EventFont         = bitLShift(1, 8),
    EventInputRouting = bitLShift(1, 9),
    EventDocking      = bitLShift(1, 10),
    EventViewport     = bitLShift(1, 11),
    EventTable        = bitLShift(1, 12),

    OutputToTTY        = bitLShift(1, 20),
    OutputToDebugger   = bitLShift(1, 21),
    OutputToTestEngine = bitLShift(1, 22),
}

ImGuiDebugLogFlags.EventMask_ = bitOr(
    ImGuiDebugLogFlags.EventError,
    ImGuiDebugLogFlags.EventActiveId,
    ImGuiDebugLogFlags.EventFocus,
    ImGuiDebugLogFlags.EventPopup,
    ImGuiDebugLogFlags.EventNav,
    ImGuiDebugLogFlags.EventClipper,
    ImGuiDebugLogFlags.EventSelection,
    ImGuiDebugLogFlags.EventTable,
    ImGuiDebugLogFlags.EventIO,
    ImGuiDebugLogFlags.EventFont,
    ImGuiDebugLogFlags.EventInputRouting,
    ImGuiDebugLogFlags.EventDocking,
    ImGuiDebugLogFlags.EventViewport
)

--- @enum ImGuiLocKey
ImGuiLocKey = {
    VersionStr                    = 1,
    TableSizeOne                  = 2,
    TableSizeAllFit               = 3,
    TableSizeAllDefault           = 4,
    TableReset                    = 5,
    TableResetOrder               = 6,
    TableResetVisibility          = 7,
    TableResetSizing              = 8,
    WindowingMainMenuBar          = 9,
    WindowingPopup                = 10,
    WindowingUntitled             = 11,
    OpenLink_s                    = 12,
    CopyLink                      = 13,
    DockingHideTabBar             = 14,
    DockingHoldShiftToDock        = 15,
    DockingDragToUndockOrMoveNode = 16,
    COUNT                         = 16
}

--- @class ImGuiLocEntry
--- @field Key  ImGuiLocKey
--- @field Text string

--- @param key ImGuiLocKey
--- @return string
function ImGui.LocalizeGetMsg(key)
    local g = GImGui
    local msg = g.LocalizationTable[key]
    if msg then return msg else return "*Missing Text*" end
end

--- @param id ImGuiID
function ImGui.TempInputIsActive(id)
    local g = GImGui
    return (g.TempInputId == id and g.ActiveId == id) or (g.InputTextDeactivatedState.ID == id)
end

--- @param id ImGuiID
--- @return ImGuiInputTextState?
function ImGui.GetInputTextState(id)
    local g = GImGui
    if id ~= 0 and g.InputTextState.ID == id then
        return g.InputTextState
    end
    return nil
end

-- Storage for PushFocusScope(), g.FocusScopeStack[], g.NavFocusRoute[]
--- @class ImGuiFocusScopeData
--- @field ID       ImGuiID
--- @field WindowID ImGuiID

--- @return ImGuiFocusScopeData
--- @nodiscard
function ImGuiFocusScopeData() return { ID = nil, WindowID = nil } end
