--- ImGui Sincerely WIP
-- (Definitions)

--- @meta

local type   = ImGui._GetTypeFunc()
local rawget = rawget; local rawset = rawset

-- [LuaBitOp](https://bitop.luajit.org/semantics.html)
local bitAnd    = bit.band; local bitOr = bit.bor
local bitLShift = bit.lshift

--- @class char          : integer
--- @class unsigned_char : integer

--- @alias ImS8 char
--- @alias ImU8 unsigned_char

--- @class ImU16 : integer
--- @class ImS16 : integer

--- @class ImU32 : integer
--- @class ImS32 : integer

--- @param val number
--- @return ImU8
function ImU8(val) return bitAnd(val, 0xFF) end
--- @param val number
--- @return ImS8
function ImS8(val) return bitAnd(val, 0xFF) - (bitAnd(val, 0x80) ~= 0 and 0x100 or 0) end

--- @param val number
--- @return ImU16
function ImU16(val) return bitAnd(val, 0xFFFF) end
--- @param val number
--- @return ImS16
function ImS16(val) return bitAnd(val, 0xFFFF) - (bitAnd(val, 0x8000) ~= 0 and 0x10000 or 0) end

--- @param val number
--- @return ImU32
function ImU32(val) return bitAnd(val, 0xFFFFFFFF) end
--- @param val number
--- @return ImS32
function ImS32(val) return bitAnd(val, 0xFFFFFFFF) end

--- @alias float          number
--- @class double : number

--- @alias int            integer
--- @alias unsigned_int   integer

--- @alias short          integer
--- @alias unsigned_short integer

--- @alias size_t unsigned_int

--- @alias ImWchar16 unsigned_short
--- @alias ImWchar   ImWchar16

--- @alias bool boolean

--- @alias ImGuiID unsigned_int

--- @alias ImTextureID integer

--- @alias ImGuiKeyChord int

--- @alias ImDrawIdx unsigned_int

IM_UNICODE_CODEPOINT_INVALID = 0xFFFD
IM_UNICODE_CODEPOINT_MAX     = 0xFFFF

--- Converts a Lua string to a NUL-terminated char[] buffer
--- @param str      string
--- @param buf_size int
--- @return char[]
function ImStr2Buf(str, buf_size)
    IM_ASSERT(buf_size > 0)
    local buf = { string.byte(str, 1, ImMin(#str, buf_size - 1)) }
    buf[#buf + 1] = 0
    return buf
end

--- Converts a NUL-terminated char[] buffer to a Lua string
--- @param buf     char[]
--- @param offset? int # 1-based start of the NUL-terminated span
--- @return string
function ImBuf2Str(buf, offset)
    offset = offset or 1
    local len = offset - 1
    while buf[len + 1] ~= nil and buf[len + 1] ~= 0 do
        len = len + 1
    end

    local CHUNK_SIZE = 1000
    local chunks = {}
    while offset <= len do
        local chunk_end = ImMin(offset + CHUNK_SIZE - 1, len)
        chunks[#chunks + 1] = string.char(unpack(buf, offset, chunk_end))
        offset = chunk_end + 1
    end

    return table.concat(chunks)
end

IM_ALLOC = ImGui.MemAlloc
IM_FREE = ImGui.MemFree

--- @param owner table
--- @param field string|int
IM_DELETE = function(owner, field) if owner[field] ~= nil then owner[field] = nil; ImGui.MemFree(owner, field); end end

--- @param _EXPR any
--- @param _MSG  string?
function IM_ASSERT(_EXPR, _MSG) assert((_EXPR), _MSG) end

IM_ASSERT_PARANOID = IM_ASSERT

--- Note that `S64` and `U64` are not supported
--- @enum ImGuiDataType
ImGuiDataType =
{
    S8     = 0, -- signed char / char
    U8     = 1, -- unsigned char
    S16    = 2, -- short
    U16    = 3, -- unsigned short
    S32    = 4, -- int
    U32    = 5, -- unsigned int
    Float  = 6, -- float
    Double = 7, -- double
    Bool   = 8, -- bool (provided for user convenience, not supported by scalar widgets)
    String = 9, -- string (provided for user convenience, not supported by scalar widgets)
    COUNT  = 10
}

ImTextureID_Invalid = -1

--- @enum ImTextureFormat
ImTextureFormat =
{
    RGBA32 = 0,
    Alpha8 = 1,
}

--- @enum ImTextureStatus
ImTextureStatus =
{
    OK          = 0,
    Destroyed   = 1,
    WantCreate  = 2,
    WantUpdates = 3,
    WantDestroy = 4,
}

--- @enum ImFontAtlasFlags
ImFontAtlasFlags =
{
    None                = 0,
    NoPowerOfTwoHeight  = bitLShift(1, 0),
    NoMouseCursors      = bitLShift(1, 1),
    NoBakedLines        = bitLShift(1, 2),
    NoBakedRoundCorners = bitLShift(1, 3)
}

--- @enum ImGuiDir
ImGuiDir =
{
    None  = -1,
    Left  = 0,
    Right = 1,
    Up    = 2,
    Down  = 3,
    COUNT = 4
}

--- @enum ImGuiMouseButton
ImGuiMouseButton =
{
    Left   = 0,
    Right  = 1,
    Middle = 2,
    COUNT  = 5
}

--- @enum ImGuiMouseCursor
ImGuiMouseCursor =
{
    None       = -1,
    Arrow      = 0,
    TextInput  = 1,
    ResizeAll  = 2,
    ResizeNS   = 3,
    ResizeEW   = 4,
    ResizeNESW = 5,
    ResizeNWSE = 6,
    Hand       = 7,
    Wait       = 8,
    Progress   = 9,
    NotAllowed = 10,
    COUNT      = 11
}

-- This structure supports indexing on string keys `x`, `y` and number keys 1, 2.
-- But note that the former is likely to be more expensive.
--- @class ImVec2
--- @operator add(ImVec2): ImVec2
--- @operator sub(ImVec2): ImVec2
--- @operator mul(number): ImVec2
--- @operator mul(ImVec2): ImVec2
--- @operator div(number): ImVec2
--- @operator div(ImVec2): ImVec2
--- @field [1] number
--- @field [2] number
--- @field x number
--- @field y number
local IM_VEC2 = {}

--- @param t ImVec2
--- @param k string
IM_VEC2.__index = function(t, k)
    if     k == "x" then return rawget(t, 1)
    elseif k == "y" then return rawget(t, 2)
    end
end

--- @param t ImVec2
--- @param k string
--- @param v number
IM_VEC2.__newindex = function(t, k, v)
    if     k == "x" then rawset(t, 1, v)
    elseif k == "y" then rawset(t, 2, v)
    else IM_ASSERT(false)
    end
end

--- @param x? number
--- @param y? number
--- @return ImVec2
--- @nodiscard
function ImVec2(x, y) return setmetatable({x or 0, y or 0}, IM_VEC2) end

function IM_VEC2.__add(lhs, rhs) return ImVec2(lhs[1] + rhs[1], lhs[2] + rhs[2]) end
function IM_VEC2.__sub(lhs, rhs) return ImVec2(lhs[1] - rhs[1], lhs[2] - rhs[2]) end

--- @overload fun(lhs: ImVec2, rhs: number): ImVec2
--- @overload fun(lhs: ImVec2, rhs: ImVec2): ImVec2
function IM_VEC2.__mul(lhs, rhs)
    if     type(lhs) == "table" and type(rhs) == "number" then return ImVec2(lhs[1] * rhs, lhs[2] * rhs)
    elseif type(lhs) == "table" and type(rhs) == "table"  then return ImVec2(lhs[1] * rhs[1], lhs[2] * rhs[2])
    end
end

--- @overload fun(lhs: ImVec2, rhs: number): ImVec2
--- @overload fun(lhs: ImVec2, rhs: ImVec2): ImVec2
function IM_VEC2.__div(lhs, rhs)
    if     type(lhs) == "table" and type(rhs) == "number" then return ImVec2(lhs[1] / rhs, lhs[2] / rhs)
    elseif type(lhs) == "table" and type(rhs) == "table"  then return ImVec2(lhs[1] / rhs[1], lhs[2] / rhs[2])
    end
end

function IM_VEC2.__eq(lhs, rhs) return lhs[1] == rhs[1] and lhs[2] == rhs[2] end

function IM_VEC2:__tostring() return string.format("ImVec2(%g, %g)", self.x, self.y) end

--- @param dest ImVec2
--- @param src  ImVec2
function ImVec2_Copy(dest, src) dest[1] = src[1]; dest[2] = src[2] end

--- @param dest  ImVec2
--- @param src_x number
--- @param src_y number
function ImVec2_CopyV(dest, src_x, src_y) dest[1] = src_x; dest[2] = src_y end

--- @param v     ImVec2
--- @param add_x number
--- @param add_y number
function ImVec2_AddVA(v, add_x, add_y) return v[1] + add_x, v[2] + add_y end

--- @param v     ImVec2
--- @param sub_x number
--- @param sub_y number
function ImVec2_SubVA(v, sub_x, sub_y) return v[1] - sub_x, v[2] - sub_y end

--- @param a      ImVec2
--- @param scalar number
function ImVec2_MulVX(a, scalar)
    return a[1] * scalar, a[2] * scalar
end

--- An inlined version of `ImVec2_Copy` currently for use in certain ImVector<ImVec2> `push_back`
--- @param t ImVec2[]
--- @param k int
--- @param v ImVec2
local function ImVec2_TCopy(t, k, v) local dest = t[k]; dest[1] = v[1]; dest[2] = v[2]; end

-- This structure supports indexing on string keys `x`, `y`, `z`, `w` and number keys 1, 2, 3, 4.
-- But note that the former is likely to be more expensive.
--- @class ImVec4
--- @operator add(ImVec4): ImVec4
--- @operator sub(ImVec4): ImVec4
--- @operator mul(number): ImVec4
--- @field [1] number
--- @field [2] number
--- @field [3] number
--- @field [4] number
--- @field x number
--- @field y number
--- @field z number
--- @field w number
local IM_VEC4 = {}

--- @param t ImVec4
--- @param k string
IM_VEC4.__index = function(t, k)
    if     k == "x" then return rawget(t, 1)
    elseif k == "y" then return rawget(t, 2)
    elseif k == "z" then return rawget(t, 3)
    elseif k == "w" then return rawget(t, 4)
    end
    return IM_VEC4[k]
end

--- @param t ImVec4
--- @param k string
--- @param v number
IM_VEC4.__newindex = function(t, k, v)
    if     k == "x" then rawset(t, 1, v)
    elseif k == "y" then rawset(t, 2, v)
    elseif k == "z" then rawset(t, 3, v)
    elseif k == "w" then rawset(t, 4, v)
    else IM_ASSERT(false)
    end
end

--- @param x? number
--- @param y? number
--- @param z? number
--- @param w? number
--- @return ImVec4
--- @nodiscard
function ImVec4(x, y, z, w) return setmetatable({x or 0, y or 0, z or 0, w or 0}, IM_VEC4) end

function IM_VEC4.__add(lhs, rhs) return ImVec4(lhs[1] + rhs[1], lhs[2] + rhs[2], lhs[3] + rhs[3], lhs[4] + rhs[4]) end
function IM_VEC4.__sub(lhs, rhs) return ImVec4(lhs[1] - rhs[1], lhs[2] - rhs[2], lhs[3] - rhs[3], lhs[4] - rhs[4]) end
function IM_VEC4.__mul(lhs, rhs) return ImVec4(lhs[1] * rhs, lhs[2] * rhs, lhs[3] * rhs, lhs[4] * rhs) end
function IM_VEC4.__eq(lhs, rhs) return lhs[1] == rhs[1] and lhs[2] == rhs[2] and lhs[3] == rhs[3] and lhs[4] == rhs[4] end

function IM_VEC4:__tostring() return string.format("ImVec4(%g, %g, %g, %g)", self.x, self.y, self.z, self.w) end

--- @return ImRect
--- @nodiscard
function IM_VEC4:ToRect() return ImRect(self[1], self[2], self[3], self[4]) end

--- @param dest ImVec4
--- @param src  ImVec4
function ImVec4_Copy(dest, src) dest[1] = src[1]; dest[2] = src[2]; dest[3] = src[3]; dest[4] = src[4] end

--- Similar to `ImVec2_TCopy`
--- @param t ImVec4[]
--- @param k int
--- @param v ImVec4
local function ImVec4_TCopy(t, k, v) local dest = t[k]; dest[1] = v[1]; dest[2] = v[2]; dest[3] = v[3]; dest[4] = v[4]; end

--- @class ImTextureRect
--- @field x   unsigned_short
--- @field y   unsigned_short
--- @field w   unsigned_short
--- @field h   unsigned_short
--- @field [1] unsigned_short # x
--- @field [2] unsigned_short # y
--- @field [3] unsigned_short # w
--- @field [4] unsigned_short # h
local IM_TEXTURE_RECT = {}

--- @param t ImTextureRect
--- @param k string|integer
IM_TEXTURE_RECT.__index = function(t, k)
    if     k == "x" then return rawget(t, 1)
    elseif k == "y" then return rawget(t, 2)
    elseif k == "w" then return rawget(t, 3)
    elseif k == "h" then return rawget(t, 4)
    end
end

--- @param t ImTextureRect
--- @param k string|integer
--- @param v unsigned_short
IM_TEXTURE_RECT.__newindex = function(t, k, v)
    if     k == "x" then rawset(t, 1, v)
    elseif k == "y" then rawset(t, 2, v)
    elseif k == "w" then rawset(t, 3, v)
    elseif k == "h" then rawset(t, 4, v)
    else IM_ASSERT(false)
    end
end

--- @param x? unsigned_short
--- @param y? unsigned_short
--- @param w? unsigned_short
--- @param h? unsigned_short
--- @return ImTextureRect
--- @nodiscard
function ImTextureRect(x, y, w, h) return setmetatable({x or 0, y or 0, w or 0, h or 0}, IM_TEXTURE_RECT) end

--- NOTE: This struct is expensive to create
--- @class ImSmallStack_<T>
--- @field LocalData T[]
--- @field Size      int

--- @param CAPACITY int
--- @return ImSmallStack_
--- @nodiscard
function ImSmallStack_(CAPACITY)
    local this = { LocalData = {}, Size = 0 }

    this.clear = function(self) self.Size = 0 end
    this.back = function(self) IM_ASSERT(self.Size > 0); return self.LocalData[self.Size] end
    this.push_back = function(self, value) IM_ASSERT(self.Size < CAPACITY); self.Size = self.Size + 1; self.LocalData[self.Size] = value end
    this.pop_back = function(self) IM_ASSERT(self.Size > 0); self.Size = self.Size - 1 end
    this.capacity = function() return CAPACITY end

    return this
end

--- A compact ImVector clone
--- @class ImVector<T>
--- @field Data          T[] # 1-based table
--- @field Size          int # >= 0
--- @field _Constructor  function
--- @field _CopyFunc     function
local IM_VECTOR = {}

-- Support 1-based number key indexing while keep method accessing speed
--- @param t ImVector
--- @param k string|int
--- @return any
IM_VECTOR.__index = function(t, k)
    if k == "Data" then return nil end -- Data has already been discarded
    return IM_VECTOR[k] or t.Data[IM_ASSERT(k >= 1 and k <= t.Size) or k] -- if the mt access turns out nil, the k must be int index into Data
end

--- @param t ImVector
--- @param k int
--- @param v any
IM_VECTOR.__newindex = function(t, k, v)
    if k == "Data" then rawset(t, "Data", v); return; end -- set new Data. old Data is already discarded
    IM_ASSERT(k >= 1 and k <= t.Size)
    t.Data[k] = v
end

local _default_constructor = function() return nil end
local _default_copyfunc = function(t, k, v) t[k] = v end

local function _grow_capacity(v, sz) local new_capacity = (v.Capacity ~= 0) and math.floor(v.Capacity + v.Capacity / 2) or 8; return (new_capacity > sz) and new_capacity or sz; end

--- @param T?         function
--- @param COPY_FUNC? function
--- @return ImVector
--- @nodiscard
function ImVector(T, COPY_FUNC) return setmetatable({Data = nil, Size = 0, Capacity = 0, _Constructor = T or _default_constructor, _CopyFunc = COPY_FUNC or _default_copyfunc}, IM_VECTOR) end

function IM_VECTOR:push_back(value) if self.Size == self.Capacity then self:reserve(_grow_capacity(self, self.Size + 1)) end; self._CopyFunc(self.Data, self.Size + 1, value); self.Size = self.Size + 1; return value end
function IM_VECTOR:pop_back() IM_ASSERT(self.Size > 0); self.Size = self.Size - 1; end
function IM_VECTOR:push_front(value) if self.Size == 0 then self:push_back(value) else self:insert(1, value) end end
function IM_VECTOR:clear() if self.Data then self.Size = 0; self.Capacity = 0; IM_FREE(self, "Data"); self.Data = nil end end
function IM_VECTOR:clear_delete() for i = 1, self.Size do self.Data[i] = nil end self.Size = 0 end
function IM_VECTOR:empty() return self.Size == 0 end
function IM_VECTOR:back()   IM_ASSERT(self.Size > 0) return self.Data[self.Size] end
--- @overload fun(self: ImVector, i: int): bool
--- @param i      int
--- @param i_last int # Exclusive end index
--- @return int # Start index of the erased range
function IM_VECTOR:erase(i, i_last)
    IM_ASSERT(i >= 1 and i <= self.Size)
    if i_last ~= nil then
        IM_ASSERT(i_last >= i and i_last <= self.Size + 1)
        local count = i_last - i
        if count == 0 then return i end
        ImStd.memmove(self.Data, i, self.Data, i_last, self.Size - i_last + 1)
        -- clear old tail slots
        for n = self.Size, self.Size - count + 1, -1 do self.Data[n] = self._Constructor() end
        self.Size = self.Size - count
        return i
    end
    local removed = self.Data[i] ~= nil
    ImStd.memmove(self.Data, i, self.Data, i + 1, self.Size - i)
    self.Data[self.Size] = self._Constructor()
    self.Size = self.Size - 1
    return removed
end
local function _iter(v, i) i = i + 1 if i <= v.Size then return i, v.Data[i] end end
function IM_VECTOR:iter() return _iter, self, 0 end
function IM_VECTOR:find_index(value) for i = 1, self.Size do if self.Data[i] == value then return i end end return nil end
function IM_VECTOR:erase_unsorted(index) IM_ASSERT(index >= 1 and index <= self.Size) local last_idx = self.Size if index ~= last_idx then self.Data[index] = self.Data[last_idx] end self.Data[last_idx] = self._Constructor() self.Size = self.Size - 1 return true end
function IM_VECTOR:find_erase(value) local idx = self:find_index(value) if idx then return self:erase(idx) end return false end
function IM_VECTOR:find_erase_unsorted(value) local idx = self:find_index(value) if idx then return self:erase_unsorted(idx) end return false end

function IM_VECTOR:reserve(new_capacity)
    if new_capacity <= self.Capacity then return end
    local new_data = IM_ALLOC(self._Constructor, new_capacity)
    if self.Data then
        ImStd.memmove(new_data, 1, self.Data, 1, self.Size)
        IM_FREE(self, "Data")
    end
    self.Data = new_data
    self.Capacity = new_capacity
end

function IM_VECTOR:reserve_discard(new_capacity)
    if new_capacity <= self.Capacity then return end
    if self.Data then IM_FREE(self, "Data") end
    self.Data = IM_ALLOC(self._Constructor, new_capacity)
    self.Capacity = new_capacity
end

function IM_VECTOR:shrink(new_size) IM_ASSERT(new_size <= self.Size) self.Size = new_size end

function IM_VECTOR:resize(new_size, v)
    if new_size > self.Capacity then self:reserve(_grow_capacity(self, new_size)) end
    if v ~= nil and new_size > self.Size then
        local data = self.Data
        for n = self.Size + 1, new_size do data[n] = v end
    end
    self.Size = new_size
end

function IM_VECTOR:swap(other) self.Size, other.Size = other.Size, self.Size; self.Capacity, other.Capacity = other.Capacity, self.Capacity; self.Data, other.Data = other.Data, self.Data end
function IM_VECTOR:contains(v) for i = 1, self.Size do if self.Data[i] == v then return true end end return false end

-- NOTE: This currently does not use type-aware copy!
function IM_VECTOR:insert(pos, value) IM_ASSERT(pos >= 1 and pos <= self.Size + 1); if self.Size == self.Capacity then self:reserve(_grow_capacity(self, self.Size + 1)) end; for i = self.Size, pos, -1 do self.Data[i + 1] = self.Data[i] end self.Data[pos] = value self.Size = self.Size + 1 return value end

--- @param dest ImVector
--- @param src  ImVector
function ImVector_Copy(dest, src)
    dest:clear()
    dest._Constructor = src._Constructor
    dest._CopyFunc = src._CopyFunc
    dest:resize(src.Size)
    for i = 1, src.Size do dest._CopyFunc(dest.Data, i, src.Data[i]) end
end

--- @class ImGuiPayload
--- @field Data           any
--- @field DataSize       int
--- @field SourceId       ImGuiID
--- @field SourceParentId ImGuiID
--- @field DataFrameCount int
--- @field DataType       string
--- @field Preview        bool
--- @field Delivery       bool
local IMGUI_PAYLOAD = {}
IMGUI_PAYLOAD.__index = IMGUI_PAYLOAD

function IMGUI_PAYLOAD:Clear()
    self.SourceId = 0
    self.SourceParentId = 0
    self.Data = nil
    self.DataSize = 0
    self.DataType = "" -- LUA: Store the fixed-size C string as a Lua string
    self.DataFrameCount = -1
    self.Preview = false
    self.Delivery = false
end

--- @param data_type string
--- @return bool
function IMGUI_PAYLOAD:IsDataType(data_type)
    return self.DataFrameCount ~= -1 and data_type == self.DataType
end

--- @return bool
function IMGUI_PAYLOAD:IsPreview() return self.Preview end

--- @return bool
function IMGUI_PAYLOAD:IsDelivery() return self.Delivery end

--- @return ImGuiPayload
function ImGuiPayload()
    local this = setmetatable({}, IMGUI_PAYLOAD)
    this:Clear()
    return this
end

--- @class ImGuiTextBuffer
--- @field Buf ImVector<char>
local IMGUI_TEXT_BUFFER = {}
IMGUI_TEXT_BUFFER.__index = function(t, k)
    if type(k) == "number" then
        return t.Buf.Data[k]
    end
    return IMGUI_TEXT_BUFFER[k]
end

--- @return ImGuiTextBuffer
--- @nodiscard
function ImGuiTextBuffer()
    return setmetatable({ Buf = ImVector() }, IMGUI_TEXT_BUFFER)
end

function IMGUI_TEXT_BUFFER:begin() return 1 end
function IMGUI_TEXT_BUFFER:end_() return self:size() + 1 end
function IMGUI_TEXT_BUFFER:size() return self.Buf.Size > 0 and self.Buf.Size - 1 or 0 end
function IMGUI_TEXT_BUFFER:empty() return self.Buf.Size <= 1 end
function IMGUI_TEXT_BUFFER:clear() self.Buf:clear() end
function IMGUI_TEXT_BUFFER:c_str() return self:empty() and "" or ImBuf2Str(self.Buf.Data) end

--- @param size int
function IMGUI_TEXT_BUFFER:resize(size) if self.Buf.Size > size then self.Buf.Data[size + 1] = 0 end self.Buf:resize(size ~= 0 and size + 1 or 0, 0) end
--- @param capacity int
function IMGUI_TEXT_BUFFER:reserve(capacity) self.Buf:reserve(capacity) end

--- @param str      string
--- @param str_end? int
function IMGUI_TEXT_BUFFER:append(str, str_end)
    local len
    if str_end ~= nil then
        len = str_end - 1
    else
        local zero = string.find(str, "\0", 1, true)
        len = zero and zero - 1 or #str
    end

    local write_off = self.Buf.Size ~= 0 and self.Buf.Size or 1
    local needed_sz = write_off + len
    if write_off + len >= self.Buf.Capacity then
        local new_capacity = self.Buf.Capacity * 2
        self.Buf:reserve(needed_sz > new_capacity and needed_sz or new_capacity)
    end
    self.Buf:resize(needed_sz)
    local _byte = string.byte
    for i = 1, len do
        self.Buf.Data[write_off + i - 1] = _byte(str, i)
    end
    self.Buf.Data[needed_sz] = 0
end

--- @param fmt string
--- @param ... any
function IMGUI_TEXT_BUFFER:appendf(fmt, ...)
    self:appendfv(fmt, ...)
end

--- @param fmt string
--- @param ... any
function IMGUI_TEXT_BUFFER:appendfv(fmt, ...)
    local text = string.format(fmt, ...)
    if #text == 0 then return end
    self:append(text, #text + 1)
end

--- @enum ImGuiListClipperFlags
ImGuiListClipperFlags =
{
    None                  = 0,
    NoSetTableRowCounters = bitLShift(1, 0),
}

-- NOTE: Item indices are 1-based and DisplayEnd remains exclusive
--- @class ImGuiListClipper
--- @field DisplayStart     int
--- @field DisplayEnd       int
--- @field UserIndex        int
--- @field ItemsCount       int
--- @field ItemsHeight      float
--- @field Flags            ImGuiListClipperFlags
--- @field StartPosY        double
--- @field StartSeekOffsetY double
--- @field Ctx              ImGuiContext?
--- @field TempData         ImGuiListClipperData?
IMGUI_LIST_CLIPPER = {}
IMGUI_LIST_CLIPPER.__index = IMGUI_LIST_CLIPPER

--- @return ImGuiListClipper
function ImGuiListClipper()
    return setmetatable({
        DisplayStart     = 0,
        DisplayEnd       = 0,
        UserIndex        = 0,
        ItemsCount       = 0,
        ItemsHeight      = 0.0,
        Flags            = ImGuiListClipperFlags.None,
        StartPosY        = 0.0,
        StartSeekOffsetY = 0.0,
        Ctx              = nil,
        TempData         = nil,
    }, IMGUI_LIST_CLIPPER)
end

--- @alias ImGuiStorage<T> table<ImGuiID, T>

ImGuiStorage =
{
    --- @param storage ImGuiStorage<integer|boolean>
    --- @param key ImGuiID
    --- @param default_val? integer
    --- @return integer
    GetInt = function(storage, key, default_val)
        if default_val == nil then default_val = 0 end

        local value = storage[key]
        if value == nil then return default_val end
        if value == true then return 1 end
        if value == false then return 0 end
        return value
    end,

    --- @param storage ImGuiStorage<integer|boolean>
    --- @param key ImGuiID
    --- @param value integer
    SetInt = function(storage, key, value)
        storage[key] = value
    end
}

--- @class ImDrawCmd
--- @field ClipRect               ImVec4
--- @field TexRef                 ImTextureRef
--- @field VtxOffset              unsigned_int
--- @field IdxOffset              unsigned_int
--- @field ElemCount              unsigned_int
--- @field UserCallback           ImDrawCallback
--- @field UserCallbackData       any
--- @field UserCallbackDataSize   int
--- @field UserCallbackDataOffset int
local IM_DRAWCMD = {}
IM_DRAWCMD.__index = IM_DRAWCMD

--- @return ImDrawCmd
--- @nodiscard
function ImDrawCmd()
    return setmetatable({
        ClipRect               = ImVec4(),
        TexRef                 = ImTextureRef(),
        VtxOffset              = 0,
        IdxOffset              = 0,
        ElemCount              = 0,
        UserCallback           = nil,
        UserCallbackData       = nil,
        UserCallbackDataSize   = 0,
        UserCallbackDataOffset = 0
    }, IM_DRAWCMD)
end

--- @return ImTextureID
function IM_DRAWCMD:GetTexID()
    local tex_id = (self.TexRef._TexData) and self.TexRef._TexData.TexID or self.TexRef._TexID
    if self.TexRef._TexData ~= nil then
        IM_ASSERT(tex_id ~= ImTextureID_Invalid, "ImDrawCmd is referring to ImTextureData that wasn't uploaded to graphics system. Backend must call ImTextureData::SetTexID() after handling ImTextureStatus_WantCreate request!")
    end
    return tex_id
end

--- @class ImDrawVert
--- @field [1] ImVec2 # pos
--- @field [2] ImVec2 # uv
--- @field [3] ImU32  # col

--- @return ImDrawVert
--- @nodiscard
function ImDrawVert() return { ImVec2(), ImVec2(), nil } end

--- @param dst ImDrawVert
--- @param src ImDrawVert
function ImDrawVert_Copy(dst, src)
    ImVec2_Copy(dst[1], src[1])
    ImVec2_Copy(dst[2], src[2])
    dst[3] = src[3]
end

local function ImTextureRef_TCopy(t, k, src)
    ImTextureRef_Copy(t[k], src)
end

--- @class ImDrawCmdHeader
--- @field ClipRect  ImVec4
--- @field TexRef    ImTextureRef
--- @field VtxOffset unsigned_int

--- @return ImDrawCmdHeader
--- @nodiscard
function ImDrawCmdHeader() return { ClipRect = ImVec4(), TexRef = ImTextureRef(), VtxOffset = 0 } end

--- @class ImDrawChannel
--- @field _CmdBuffer ImVector<ImDrawCmd>
--- @field _IdxBuffer ImVector<ImDrawIdx>

--- @return ImDrawChannel
--- @nodiscard
function ImDrawChannel() return { _CmdBuffer = ImVector(), _IdxBuffer = ImVector() } end

--- @class ImDrawListSplitter
--- @field _Current  int
--- @field _Count    int
--- @field _Channels ImVector<ImDrawChannel>
IM_DRAW_LIST_SPLITTER = {}
IM_DRAW_LIST_SPLITTER.__index = IM_DRAW_LIST_SPLITTER

function IM_DRAW_LIST_SPLITTER:Clear()
    self._Current = 0; self._Count = 1
end

--- @return ImDrawListSplitter
--- @nodiscard
function ImDrawListSplitter() return setmetatable({ _Current = 0, _Count = 0, _Channels = ImVector() }, IM_DRAW_LIST_SPLITTER) end

--- @class ImDrawList
--- @field CmdBuffer             ImVector<ImDrawCmd>
--- @field IdxBuffer             ImVector<ImDrawIdx>
--- @field VtxBuffer             ImVector<ImDrawVert>
--- @field Flags                 ImDrawFlags
--- @field _VtxCurrentIdx        unsigned_int               # 1-based, generally == (VtxBuffer.Size + 1)
--- @field _Data                 ImDrawListSharedData       # Pointes to shared draw data
--- @field _VtxWritePtr          unsigned_int               # 1-based, points to the current writing index in VtxBuffer.Data
--- @field _IdxWritePtr          unsigned_int               # 1-based, points to the current writing index in IdxBuffer.Data
--- @field _Path                 ImVector<ImVec2>           # current path building
--- @field _CmdHeader            ImDrawCmdHeader            # template of active commands. Fields should match those of CmdBuffer:back()
--- @field _Splitter             ImDrawListSplitter
--- @field _ClipRectStack        ImVector<ImVec4>
--- @field _TextureStack         ImVector<ImTextureRef>
--- @field _CallbacksDataBuf     any
--- @field _DrawFlagsStack       ImSmallStack_<ImDrawFlags>
--- @field _FringeScale          float
--- @field _InvFringeScale       float
--- @field _FringeScaleIsInteger bool
--- @field _OwnerName            string
IM_DRAW_LIST = {}
IM_DRAW_LIST.__index = IM_DRAW_LIST

--- @param pos ImVec2
--- @param uv  ImVec2
--- @param col ImU32
function IM_DRAW_LIST:PrimWriteVtx(pos, uv, col)
    local vtx = self.VtxBuffer.Data[self._VtxWritePtr]
    ImVec2_Copy(vtx[1], pos)
    ImVec2_Copy(vtx[2], uv)
    vtx[3] = col
    self._VtxWritePtr = self._VtxWritePtr + 1
    self._VtxCurrentIdx = self._VtxCurrentIdx + 1
end

--- @param idx ImDrawIdx
function IM_DRAW_LIST:PrimWriteIdx(idx)
    self.IdxBuffer.Data[self._IdxWritePtr] = idx
    self._IdxWritePtr = self._IdxWritePtr + 1
end

--- @param pos ImVec2
--- @param uv  ImVec2
--- @param col ImU32
function IM_DRAW_LIST:PrimVtx(pos, uv, col)
    self:PrimWriteIdx(self._VtxCurrentIdx)
    self:PrimWriteVtx(pos, uv, col)
end

--- @param data? ImDrawListSharedData
--- @return ImDrawList
--- @nodiscard
function ImDrawList(data)
    --- @type ImDrawList
    local this = setmetatable({
        CmdBuffer = ImVector(),
        IdxBuffer = ImVector(),
        VtxBuffer = ImVector(ImDrawVert),
        Flags     = 0,

        _VtxCurrentIdx = 1,
        _Data          = nil,
        _VtxWritePtr   = 1,
        _IdxWritePtr   = 1,
        _Path          = ImVector(ImVec2, ImVec2_TCopy),
        _CmdHeader     = ImDrawCmdHeader(),
        _Splitter      = ImDrawListSplitter(),
        _ClipRectStack = ImVector(ImVec4, ImVec4_TCopy),
        _TextureStack  = ImVector(ImTextureRef, ImTextureRef_TCopy),
        _CallbacksDataBuf = nil,
        _DrawFlagsStack = ImSmallStack_(3),

        _FringeScale          = 0,
        _InvFringeScale       = 0,
        _FringeScaleIsInteger = false,
        _OwnerName            = nil
    }, IM_DRAW_LIST)

    this:_SetDrawListSharedData(data)

    return this
end

--- @class ImDrawData
--- @field Valid            bool
--- @field FrameCount       int
--- @field TotalIdxCount    int
--- @field TotalVtxCount    int
--- @field CmdLists         ImVector<ImDrawList>
--- @field DisplayPos       ImVec2
--- @field DisplaySize      ImVec2
--- @field FramebufferScale ImVec2
--- @field OwnerViewport    ImGuiViewport
--- @field Textures         ImVector<ImTextureData>
IM_DRAW_DATA = {}
IM_DRAW_DATA.__index = IM_DRAW_DATA

--- @return ImDrawData
function ImDrawData()
    --- @type ImDrawData
    local this = setmetatable({}, IM_DRAW_DATA)

    this.CmdLists = ImVector()
    this:Clear()

    return this
end

--- @class ImTextureData
--- @field UniqueID             int
--- @field Status               ImTextureStatus
--- @field BackendUserData      any
--- @field QueueUserData        any
--- @field TexID                ImTextureID
--- @field Format               ImTextureFormat
--- @field Width                int
--- @field Height               int
--- @field BytesPerPixel        int
--- @field Pixels               unsigned_char[]
--- @field UsedRect             ImTextureRect
--- @field UpdateRect           ImTextureRect
--- @field Updates              ImVector<ImTextureRect>
--- @field UnusedFrames         int
--- @field RefCount             unsigned_short
--- @field UseColors            bool
--- @field WantDestroyNextFrame bool
IM_TEXTURE_DATA = {}
IM_TEXTURE_DATA.__index = IM_TEXTURE_DATA

--- @return ImTextureData
--- @nodiscard
function ImTextureData()
    --- @type ImTextureData
    local this = setmetatable({}, IM_TEXTURE_DATA)

    this.UniqueID             = 0
    this.Status               = ImTextureStatus.Destroyed
    this.BackendUserData      = nil
    this.TexID                = ImTextureID_Invalid
    this.Format               = 0
    this.Width                = 0
    this.Height               = 0
    this.BytesPerPixel        = 0
    this.Pixels               = nil
    this.UsedRect             = ImTextureRect()
    this.UpdateRect           = ImTextureRect()
    this.Updates              = ImVector()
    this.UnusedFrames         = 0
    this.RefCount             = 0
    this.UseColors            = false
    this.WantDestroyNextFrame = false

    return this
end

--- @param x int
--- @param y int
function IM_TEXTURE_DATA:GetPixelsAt(x, y)
    return self.Pixels, (x + y * self.Width) * self.BytesPerPixel + 1
end

function IM_TEXTURE_DATA:GetPitch() return self.Width * self.BytesPerPixel end
function IM_TEXTURE_DATA:GetTexID() return self.TexID end

--- @param tex_id ImTextureID
function IM_TEXTURE_DATA:SetTexID(tex_id) self.TexID = tex_id end

--- @param status ImTextureStatus
function IM_TEXTURE_DATA:SetStatus(status) self.Status = status if (status == ImTextureStatus.Destroyed and not self.WantDestroyNextFrame and self.Pixels ~= nil) then self.Status = ImTextureStatus.WantCreate end end

--- @class ImTextureRef
--- @field _TexData? ImTextureData
--- @field _TexID    ImTextureID
local IM_TEXTURE_REF = {}
IM_TEXTURE_REF.__index = IM_TEXTURE_REF

function IM_TEXTURE_REF.__eq(lhs, rhs)
    return lhs._TexData == rhs._TexData and lhs._TexID == rhs._TexID
end

--- @return ImTextureRef
--- @nodiscard
function ImTextureRef(tex_id)
    return setmetatable({
        _TexData = nil,
        _TexID   = tex_id or ImTextureID_Invalid
    }, IM_TEXTURE_REF)
end

--- @param dst ImTextureRef
--- @param src ImTextureRef
function ImTextureRef_Copy(dst, src)
    dst._TexData = src._TexData
    dst._TexID = src._TexID
end

--- @class ImFontBaked
--- @field IndexAdvanceX        ImVector<float>       # Glyphs->AdvanceX in a directly indexable way. Note that codepoint starts from 0, so IndexAdvanceX.Data[0 + 1] holds the advanceX of glyph at codepoint 0
--- @field FallbackAdvanceX     float
--- @field Size                 float
--- @field RasterizerDensity    float
--- @field IndexLookup          ImVector<ImU16>       # Index glyphs by Unicode codepoint. use IndexLookup.Data[codepoint + 1] for codepoint. Stores 1-based index!
--- @field Glyphs               ImVector<ImFontGlyph>
--- @field FallbackGlyphIndex   int                   # Initial value = -1, then becomes 1-based index if fallback char is set
--- @field Ascent               float
--- @field Descent              float
--- @field MetricsTotalSurface  unsigned_int
--- @field WantDestroy          bool
--- @field LoadNoFallback       bool
--- @field LoadNoRenderOnLayout bool
--- @field LastUsedFrame        int
--- @field BakedId              ImGuiID
--- @field OwnerFont            ImFont
--- @field FontLoaderDatas      any
IM_FONT_BAKED = {}
IM_FONT_BAKED.__index = IM_FONT_BAKED

--- @return ImFontBaked
--- @nodiscard
function ImFontBaked()
    --- @type ImFontBaked
    local this = setmetatable({}, IM_FONT_BAKED)

    this.IndexAdvanceX     = ImVector()
    this.FallbackAdvanceX  = 0
    this.Size              = 0
    this.RasterizerDensity = 0

    this.IndexLookup        = ImVector()
    this.Glyphs             = ImVector()
    this.FallbackGlyphIndex = -1

    this.Ascent               = 0
    this.Descent              = 0
    this.MetricsTotalSurface  = 0
    this.WantDestroy          = false
    this.LoadNoFallback       = false
    this.LoadNoRenderOnLayout = false
    this.LastUsedFrame        = 0
    this.BakedId              = 0
    this.OwnerFont            = nil
    this.FontLoaderDatas      = nil

    return this
end

--- @class ImFont
--- @field LastBaked                ImFontBaked
--- @field OwnerAtlas               ImFontAtlas
--- @field Flags                    ImFontFlags
--- @field CurrentRasterizerDensity float
--- @field FontId                   ImGuiID
--- @field LegacySize               float
--- @field Sources                  ImVector<ImFontConfig>
--- @field EllipsisChar             ImWchar
--- @field FallbackChar             ImWchar
--- @field Used8kPagesMap           ImU8[]                 # 1-based table
--- @field EllipsisAutoBake         bool
--- @field RemapPairs               ImGuiStorage<int>
--- @field Scale                    float
IM_FONT = {}
IM_FONT.__index = IM_FONT

function IM_FONT:IsLoaded() return self.OwnerAtlas ~= nil end
function IM_FONT:GetDebugName() if self.Sources.Size > 0 then return self.Sources[1].Name else return "<unknown>" end end

--- @return ImFont
--- @nodiscard
function ImFont()
    --- @type ImFont
    local this = setmetatable({}, IM_FONT)

    this.LastBaked                = nil
    this.OwnerAtlas               = nil
    this.Flags                    = 0
    this.CurrentRasterizerDensity = 0
    this.FontId           = 0
    this.LegacySize       = 0
    this.Sources          = ImVector()
    this.EllipsisChar     = 0
    this.FallbackChar     = 0
    this.Used8kPagesMap   = {}
    this.EllipsisAutoBake = false
    this.RemapPairs       = {}
    this.Scale            = 0

    return this
end

--- @class ImFontConfig
--- @field Name                 string
--- @field FontData             table
--- @field FontDataSize         int
--- @field FontDataOwnedByAtlas bool
--- @field MergeMode            bool
--- @field PixelSnapH           bool
--- @field OversampleH          ImS8
--- @field OversampleV          ImS8
--- @field EllipsisChar         ImWchar
--- @field SizePixels           float
--- @field GlyphRanges          ImWchar[]
--- @field GlyphExcludeRanges   ImWchar[]
--- @field GlyphOffset          ImVec2
--- @field GlyphMinAdvanceX     float
--- @field GlyphMaxAdvanceX     float
--- @field GlyphExtraAdvanceX   float
--- @field FontNo               ImU32
--- @field FontLoaderFlags      unsigned_int
--- @field RasterizerMultiply   float
--- @field RasterizerDensity    float
--- @field ExtraSizeScale       float
--- @field Flags                ImFontFlags
--- @field DstFont              ImFont
--- @field FontLoader           ImFontLoader
--- @field FontLoaderData       any
local IM_FONT_CONFIG = {}
IM_FONT_CONFIG.__index = IM_FONT_CONFIG

--- @return ImFontConfig
--- @nodiscard
function ImFontConfig()
    --- @type ImFontConfig
    local this = setmetatable({}, IM_FONT_CONFIG)

    this.Name                 = nil
    this.FontData             = nil
    this.FontDataSize         = 0
    this.FontDataOwnedByAtlas = true

    this.MergeMode          = false
    this.PixelSnapH         = false
    this.OversampleH        = 0
    this.OversampleV        = 0
    this.EllipsisChar       = 0
    this.SizePixels         = 0
    this.GlyphRanges        = nil
    this.GlyphExcludeRanges = nil
    this.GlyphOffset        = ImVec2()
    this.GlyphMinAdvanceX   = 0
    this.GlyphMaxAdvanceX   = FLT_MAX
    this.GlyphExtraAdvanceX = 0
    this.FontNo             = 0
    this.FontLoaderFlags    = 0
    this.RasterizerMultiply = 1.0
    this.RasterizerDensity  = 1.0
    this.ExtraSizeScale     = 1.0

    this.Flags          = 0
    this.DstFont        = nil
    this.FontLoader     = nil
    this.FontLoaderData = nil

    return this
end

--- @class ImFontAtlas
--- @field Flags               ImFontAtlasFlags
--- @field TexDesiredFormat    ImTextureFormat
--- @field TexGlyphPadding     int
--- @field TexMinWidth         int
--- @field TexMinHeight        int
--- @field TexMaxWidth         int
--- @field TexMaxHeight        int
--- @field TexRef              ImTextureRef
--- @field TexData             ImTextureData
--- @field TexList             ImVector<ImTextureData>
--- @field Locked              bool
--- @field RendererHasTextures bool
--- @field TexPixelsUseColors  bool
--- @field TexUvScale          ImVec2
--- @field TexUvWhitePixel     ImVec2
--- @field Fonts               ImVector<ImFont>
--- @field Sources             ImVector<ImFontConfig>
--- @field TexNextUniqueID     int
--- @field FontNextUniqueID    int
--- @field DrawListSharedDatas ImVector<ImDrawListSharedData>
--- @field Builder             ImFontAtlasBuilder
--- @field FontLoader          ImFontLoader
--- @field FontLoaderName      string
--- @field FontLoaderData      any
--- @field FontLoaderFlags     unsigned_int
--- @field RefCount            int
--- @field OwnerContext        ImGuiContext
IM_FONT_ATLAS = {}
IM_FONT_ATLAS.__index = IM_FONT_ATLAS

--- @return ImFontAtlas
--- @nodiscard
function ImFontAtlas()
    --- @type ImFontAtlas
    local this = setmetatable({}, IM_FONT_ATLAS)

    this.Flags               = 0
    this.TexDesiredFormat    = ImTextureFormat.RGBA32
    this.TexGlyphPadding     = 1
    this.TexMinWidth         = 512
    this.TexMinHeight        = 128
    this.TexMaxWidth         = 8192
    this.TexMaxHeight        = 8192

    this.TexRef              = ImTextureRef()

    this.TexData             = nil

    this.TexList             = ImVector()
    this.Locked              = false
    this.RendererHasTextures = false
    this.TexPixelsUseColors  = nil
    this.TexUvScale          = nil
    this.TexUvWhitePixel     = nil
    this.Fonts               = ImVector()
    this.Sources             = ImVector()
    this.TexNextUniqueID     = 1
    this.FontNextUniqueID    = 1
    this.DrawListSharedDatas = ImVector()
    this.Builder             = nil
    this.FontLoader          = nil
    this.FontLoaderName      = nil
    this.FontLoaderData      = nil
    this.FontLoaderFlags     = nil
    this.RefCount            = 0
    this.OwnerContext        = nil

    return this
end

--- @class ImFontAtlasRect
--- @field x   unsigned_short
--- @field y   unsigned_short
--- @field w   unsigned_short
--- @field h   unsigned_short
--- @field uv0 ImVec2
--- @field uv1 ImVec2

--- @alias ImFontAtlasRectId int

ImFontAtlasRectId_Invalid = -1

--- @return ImFontAtlasRect
--- @nodiscard
function ImFontAtlasRect()
    return {
        x = nil, y = nil,
        w = nil, h = nil,
        uv0 = ImVec2(),
        uv1 = ImVec2()
    }
end

--- @class ImFontGlyph
--- @field Colored   boolean
--- @field Visible   boolean
--- @field SourceIdx unsigned_int # 1-based source index
--- @field Codepoint unsigned_int
--- @field AdvanceX  float
--- @field X0        float
--- @field Y0        float
--- @field X1        float
--- @field Y1        float
--- @field U0        float
--- @field V0        float
--- @field U1        float
--- @field V1        float
--- @field PackId    int

--- @return ImFontGlyph
--- @nodiscard
function ImFontGlyph()
    return {
        Colored   = false,
        Visible   = false,
        SourceIdx = 0,
        Codepoint = 0,
        AdvanceX  = 0,

        X0 = 0, Y0 = 0, X1 = 0, Y1 = 0,
        U0 = 0, V0 = 0, U1 = 0, V1 = 0,

        PackId = -1
    }
end

--- @class ImGuiKeyData
--- @field Down             bool
--- @field DownDuration     float
--- @field DownDurationPrev float
--- @field AnalogValue      float

--- @return ImGuiKeyData
--- @nodiscard
function ImGuiKeyData() return { Down = false, DownDuration = -1.0, DownDurationPrev = -1.0, AnalogValue = 0.0 } end

--- @enum ImGuiConfigFlags
ImGuiConfigFlags = {
    None                = 0,
    NavEnableKeyboard   = bitLShift(1, 0),
    NavEnableGamepad    = bitLShift(1, 1),
    NoMouse             = bitLShift(1, 4),
    NoMouseCursorChange = bitLShift(1, 5),
    NoKeyboard          = bitLShift(1, 6),
    ViewportsEnable     = bitLShift(1, 10),
    IsSRGB              = bitLShift(1, 20),
    IsTouchScreen       = bitLShift(1, 21)
}

--- @class ImGuiIO
--- @field IniSavingRate float
IMGUI_IO = {}
IMGUI_IO.__index = IMGUI_IO

--- @return ImGuiIO
function ImGuiIO()
    local this = {
        Ctx = nil,

        KeyCtrl  = false,
        KeyShift = false,
        KeyAlt   = false,
        KeySuper = false,

        KeyMods  = nil,

        BackendFlags = ImGuiBackendFlags.None,
        ConfigFlags  = ImGuiConfigFlags.None,
        DisplaySize = ImVec2(-1.0, -1.0),

        DeltaTime = 1.0 / 60.0,
        IniSavingRate = 5.0,

        DisplayFramebufferScale = ImVec2(1.0, 1.0),

        MousePos = ImVec2(-FLT_MAX, -FLT_MAX),
        MousePosPrev = ImVec2(-FLT_MAX, -FLT_MAX),

        WantSetMousePos = false,

        MouseDelta = ImVec2(),

        MouseDown = {[0] = false, [1] = false, [2] = false},

        MouseWheel = 0,
        MouseWheelH = 0,

        MouseCtrlLeftAsRightClick = false,

        MouseWheelRequestAxisSwap = false,

        ConfigColorEditFlags = ImGuiColorEditFlags.DefaultOptions_,

        ConfigMacOSXBehaviors = false,
        ConfigNavSwapGamepadButtons = false,
        ConfigNavCaptureKeyboard = true,
        ConfigNavCursorVisibleAuto = true,
        ConfigNavCursorVisibleAlways = false,
        ConfigInputTrickleEventQueue = true,
        ConfigInputTextCursorBlink = true,
        ConfigWindowsResizeFromEdges = true,

        ConfigDebugIniSettings = false,
        ConfigDebugDrawListDefaultsToStrokeLegacy = false,

        ConfigViewportsNoAutoMerge = false,
        ConfigViewportsNoTaskBarIcon = false,
        ConfigViewportsNoDecoration = true,
        ConfigViewportsNoDefaultParent = true,
        ConfigViewportsPlatformFocusSetsImGuiFocus = true,

        ConfigMemoryCompactTimer = 60.0,

        MouseDrawCursor = false,

        MouseClicked          = {[0] = false, [1] = false, [2] = false},
        MouseReleased         = {[0] = false, [1] = false, [2] = false},
        MouseClickedCount     = {[0] =  0, [1] =  0, [2] =  0},
        MouseClickedLastCount = {[0] =  0, [1] =  0, [2] =  0},
        MouseDownDuration     = {[0] = -1, [1] = -1, [2] = -1},
        MouseDownDurationPrev = {[0] = -1, [1] = -1, [2] = -1},

        MouseDragMaxDistanceAbs = {[0] = ImVec2(), [1] = ImVec2(), [2] = ImVec2()},
        MouseDragMaxDistanceSqr = {[0] = 0, [1] = 0, [2] = 0},

        MouseDownOwned    = {[0] = nil, [1] = nil, [2] = nil},
        MouseDownOwnedUnlessPopupClose = {[0] = nil, [1] = nil, [2] = nil},
        MouseClickedTime  = {[0] = 0, [1] = 0, [2] = 0},
        MouseReleasedTime = {[0] = 0, [1] = 0, [2] = 0},
        MouseClickedPos   = {[0] = ImVec2(), [1] = ImVec2(), [2] = ImVec2()},

        MouseDoubleClicked = {[0] = false, [1] = false, [2] = false},

        MouseDoubleClickTime    = 0.30,
        MouseDoubleClickMaxDist = 6.0,
        MouseDragThreshold      = 6.0,
        KeyRepeatDelay          = 0.275,
        KeyRepeatRate           = 0.050,

        KeysData = {}, -- size = ImGuiKey.NamedKey_COUNT

        WantCaptureMouse    = nil,
        WantCaptureKeyboard = nil,
        WantTextInput       = nil,

        Framerate = 0,

        NavActive = false,
        NavVisible = false,

        MetricsRenderWindows = 0,

        Fonts = nil,
        FontDefault = nil,

        BackendPlatformUserData = nil,
        BackendRendererUserData = nil,

        InputQueueCharacters = ImVector(),

        AppAcceptingEvents = true,
        InputQueueSurrogate = 0
    }

    for i = 0, ImGuiKey.NamedKey_COUNT - 1 do
        this.KeysData[i] = ImGuiKeyData()
    end

    return setmetatable(this, IMGUI_IO)
end

--- @class ImGuiPlatformImeData
--- @field WantVisible     bool
--- @field WantTextInput   bool
--- @field InputPos        ImVec2
--- @field InputLineHeight float
--- @field ViewportId      ImGuiID

--- @return ImGuiPlatformImeData
--- @nodiscard
function ImGuiPlatformImeData()
    return {
        WantVisible     = false,
        WantTextInput   = false,
        InputPos        = ImVec2(),
        InputLineHeight = 0.0,
        ViewportId      = 0
    }
end

--- @param dest ImGuiPlatformImeData
--- @param src  ImGuiPlatformImeData
function ImGuiPlatformImeData_Copy(dest, src)
    dest.WantVisible = src.WantVisible
    dest.WantTextInput = src.WantTextInput
    ImVec2_Copy(dest.InputPos, src.InputPos)
    dest.InputLineHeight = src.InputLineHeight
    dest.ViewportId = src.ViewportId
end

--- @param data1 ImGuiPlatformImeData
--- @param data2 ImGuiPlatformImeData
function ImGuiPlatformImeData_Compare(data1, data2)
    if data1.WantVisible ~= data2.WantVisible or
        data1.WantTextInput ~= data2.WantTextInput or
        data1.InputPos ~= data2.InputPos or
        data1.InputLineHeight ~= data2.InputLineHeight or
        data1.ViewportId ~= data2.ViewportId then
        return false
    end

    return true
end

--- @enum ImGuiViewportFlags
ImGuiViewportFlags = {
    None                = 0,
    IsPlatformWindow    = bitLShift(1, 0),
    IsPlatformMonitor   = bitLShift(1, 1),
    OwnedByApp          = bitLShift(1, 2),
    NoDecoration        = bitLShift(1, 3),
    NoTaskBarIcon       = bitLShift(1, 4),
    NoFocusOnAppearing  = bitLShift(1, 5),
    NoFocusOnClick      = bitLShift(1, 6),
    NoInputs            = bitLShift(1, 7),
    NoRendererClear     = bitLShift(1, 8),
    NoAutoMerge         = bitLShift(1, 9),
    TopMost             = bitLShift(1, 10),
    CanHostOtherWindows = bitLShift(1, 11),

    IsMinimized = bitLShift(1, 12),
    IsFocused   = bitLShift(1, 13)
}

--- @class ImGuiViewport
--- @field ID                    ImGuiID
--- @field Flags                 ImGuiViewportFlags
--- @field Pos                   ImVec2
--- @field Size                  ImVec2
--- @field FramebufferScale      ImVec2
--- @field WorkPos               ImVec2
--- @field WorkSize              ImVec2
--- @field DpiScale              float
--- @field ParentViewportId      ImGuiID
--- @field ParentViewport        ImGuiViewport
--- @field DrawData              ImDrawData
--- @field RendererUserData      any
--- @field PlatformUserData      any
--- @field PlatformHandle        any
--- @field PlatformHandleRaw     any
--- @field PlatformWindowCreated bool
--- @field PlatformRequestMove   bool
--- @field PlatformRequestResize bool
--- @field PlatformRequestClose  bool
IMGUI_VIEWPORT = {}
IMGUI_VIEWPORT.__index = IMGUI_VIEWPORT

function IMGUI_VIEWPORT:GetCenter()
    return ImVec2(self.Pos.x + self.Size.x * 0.5, self.Pos.y + self.Size.y * 0.5)
end

function IMGUI_VIEWPORT:GetWorkCenter()
    return ImVec2(self.WorkPos.x + self.WorkSize.x * 0.5, self.WorkPos.y + self.WorkSize.y * 0.5)
end

--- @return ImGuiViewport
--- @nodiscard
function ImGuiViewport()
    return setmetatable({
        ID       = 0,
        Flags    = 0,
        Pos      = ImVec2(),
        Size     = ImVec2(),
        FramebufferScale = ImVec2(),
        WorkPos  = ImVec2(),
        WorkSize = ImVec2(),
        DpiScale = 0,

        PlatformHandle = nil,
        PlatformHandleRaw = nil,
        PlatformWindowCreated = false
    }, IMGUI_VIEWPORT)
end

--- @class ImGuiPlatformIO
--- @field Platform_GetClipboardTextFn fun(ctx?: ImGuiContext): string
--- @field Platform_CreateWindow       fun(vp: ImGuiViewport)
--- @field Platform_OnChangedViewport  fun(vp: ImGuiViewport)
--- @field Platform_SessionDate        int
--- @field Monitors                    ImVector<ImGuiPlatformMonitor>
--- @field Textures                    ImVector<ImTextureData>
--- @field Viewports                   ImVector<ImGuiViewport>
IMGUI_PLATFORM_IO = {}
IMGUI_PLATFORM_IO.__index = IMGUI_PLATFORM_IO

--- @return ImGuiPlatformIO
--- @nodiscard
function ImGuiPlatformIO()
    local this = {
        Platform_GetClipboardTextFn = nil,
        Platform_SetClipboardTextFn = nil,

        Platform_OpenInShellFn = nil,
        Platform_OpenInShellUserData = nil,

        Platform_SessionDate = 0,

        Renderer_TextureMaxWidth = 0,
        Renderer_TextureMaxHeight = 0,

        Renderer_RenderState = nil,

        Monitors = ImVector(),
        Textures = ImVector(),
        Viewports = ImVector(),

        Platform_LocaleDecimalPoint = 46, -- '.'

        Platform_OnChangedViewport = nil,
    }

    return setmetatable(this, IMGUI_PLATFORM_IO)
end

--- @class ImGuiPlatformMonitor
--- @field MainPos        ImVec2
--- @field MainSize       ImVec2
--- @field WorkPos        ImVec2
--- @field WorkSize       ImVec2
--- @field DpiScale       float
--- @field PlatformHandle any

--- @return ImGuiPlatformMonitor
--- @nodiscard
function ImGuiPlatformMonitor()
    return {
        MainPos  = ImVec2(0, 0),
        MainSize = ImVec2(0, 0),
        WorkPos  = ImVec2(0, 0),
        WorkSize = ImVec2(0, 0),
        DpiScale = 1.0,

        PlatformHandle = nil
    }
end

--- @param dst ImGuiPlatformMonitor
--- @param src ImGuiPlatformMonitor
function ImGuiPlatformMonitor_Copy(dst, src)
    ImVec2_Copy(dst.MainPos, src.MainPos)
    ImVec2_Copy(dst.MainSize, src.MainSize)
    ImVec2_Copy(dst.WorkPos, src.WorkPos)
    ImVec2_Copy(dst.WorkSize, src.WorkSize)
    dst.DpiScale = src.DpiScale
    dst.PlatformHandle = src.PlatformHandle
end

--- @enum ImGuiWindowFlags
ImGuiWindowFlags = {
    None                      = 0,
    NoTitleBar                = bitLShift(1, 0),
    NoResize                  = bitLShift(1, 1),
    NoMove                    = bitLShift(1, 2),
    NoScrollbar               = bitLShift(1, 3),
    NoScrollWithMouse         = bitLShift(1, 4),
    NoCollapse                = bitLShift(1, 5),
    AlwaysAutoResize          = bitLShift(1, 6),
    NoBackground              = bitLShift(1, 7),
    NoSavedSettings           = bitLShift(1, 8),
    NoMouseInputs             = bitLShift(1, 9),
    MenuBar                   = bitLShift(1, 10),
    HorizontalScrollbar       = bitLShift(1, 11),
    NoFocusOnAppearing        = bitLShift(1, 12),
    NoBringToFrontOnFocus     = bitLShift(1, 13),
    AlwaysVerticalScrollbar   = bitLShift(1, 14),
    AlwaysHorizontalScrollbar = bitLShift(1, 15),
    NoNavInputs               = bitLShift(1, 16),
    NoNavFocus                = bitLShift(1, 17),
    UnsavedDocument           = bitLShift(1, 18),
    NoDocking                 = bitLShift(1, 19),
    DockNodeHost              = bitLShift(1, 23),
    ChildWindow               = bitLShift(1, 24),
    Tooltip                   = bitLShift(1, 25),
    Popup                     = bitLShift(1, 26),
    Modal                     = bitLShift(1, 27),
    ChildMenu                 = bitLShift(1, 28)
}

-- [Internal]
ImGuiWindowFlags.NoNav        = bitOr(ImGuiWindowFlags.NoNavInputs, ImGuiWindowFlags.NoNavFocus)
ImGuiWindowFlags.NoDecoration = bitOr(ImGuiWindowFlags.NoTitleBar, ImGuiWindowFlags.NoResize, ImGuiWindowFlags.NoScrollbar, ImGuiWindowFlags.NoCollapse)
ImGuiWindowFlags.NoInputs     = bitOr(ImGuiWindowFlags.NoMouseInputs, ImGuiWindowFlags.NoNavInputs, ImGuiWindowFlags.NoNavFocus)

--- @enum ImGuiItemFlags
ImGuiItemFlags = {
    None                  = 0,
    NoTabStop             = bitLShift(1, 0),
    NoNav                 = bitLShift(1, 1),
    NoNavDefaultFocus     = bitLShift(1, 2),
    ButtonRepeat          = bitLShift(1, 3),
    AutoClosePopups       = bitLShift(1, 4),
    AllowDuplicateId      = bitLShift(1, 5),
    Disabled              = bitLShift(1, 6),
    LiveEditOnInputText   = bitLShift(1, 7),
    LiveEditOnInputScalar = bitLShift(1, 8),
    MixedValue            = bitLShift(1, 9)
}

ImGuiItemFlags.LiveEditOnInput = bitOr(ImGuiItemFlags.LiveEditOnInputText, ImGuiItemFlags.LiveEditOnInputScalar)

--- @enum ImGuiItemStatusFlags
ImGuiItemStatusFlags = {
    None             = 0,
    HoveredRect      = bitLShift(1, 0),
    HasDisplayRect   = bitLShift(1, 1),
    Edited           = bitLShift(1, 2),
    ToggledSelection = bitLShift(1, 3),
    ToggledOpen      = bitLShift(1, 4),
    HasDeactivated   = bitLShift(1, 5),
    Deactivated      = bitLShift(1, 6),
    HoveredWindow    = bitLShift(1, 7),
    Visible          = bitLShift(1, 8),
    HasClipRect      = bitLShift(1, 9),
    HasShortcut      = bitLShift(1, 10),
    EditedInternal   = bitLShift(1, 11)
}

--- @enum ImGuiChildFlags
ImGuiChildFlags = {
    None                   = 0,
    Borders                = bitLShift(1, 0),
    AlwaysUseWindowPadding = bitLShift(1, 1),
    ResizeX                = bitLShift(1, 2),
    ResizeY                = bitLShift(1, 3),
    AutoResizeX            = bitLShift(1, 4),
    AutoResizeY            = bitLShift(1, 5),
    AlwaysAutoResize       = bitLShift(1, 6),
    FrameStyle             = bitLShift(1, 7),
    NavFlattened           = bitLShift(1, 8)
}

ImGuiChildFlags.ResizeBoth = bitOr(ImGuiChildFlags.ResizeX, ImGuiChildFlags.ResizeY)

--- @enum ImGuiNextItemDataFlags
ImGuiNextItemDataFlags = {
    None           = 0,
    HasWidth       = bitLShift(1, 0),
    HasOpen        = bitLShift(1, 1),
    HasShortcut    = bitLShift(1, 2),
    HasRefVal      = bitLShift(1, 3),
    HasStorageID   = bitLShift(1, 4),
    HasColorMarker = bitLShift(1, 5)
}

--- @enum ImDrawFlags
ImDrawFlags = {
    None                     = 0,
    RoundTopLeft             = bitLShift(1, 4),
    RoundTopRight            = bitLShift(1, 5),
    RoundBottomLeft          = bitLShift(1, 6),
    RoundBottomRight         = bitLShift(1, 7),
    RoundNone                = bitLShift(1, 8),
    Closed                   = bitLShift(1, 9),
    JoinMiter                = bitLShift(1, 10),
    CapSquare                = bitLShift(1, 11),
    AAFill                   = bitLShift(1, 12),
    AALines                  = bitLShift(1, 13),
    AALineEnds               = bitLShift(1, 14),
    StrokeInside             = bitLShift(1, 17),
    StrokeCenter             = bitLShift(2, 17),
    StrokeCenterBiased       = bitLShift(3, 17),
    StrokeOutside            = bitLShift(4, 17),
    StrokeLegacy             = bitLShift(7, 17),
    TextNoPixelSnap          = bitLShift(1, 20),
    UseTexForRoundCorners    = bitLShift(1, 21),
    UseVtxOffset             = bitLShift(1, 22),
    AllowTexForRoundCorners_ = bitLShift(1, 23)
}

ImDrawFlags.RoundTop    = bitOr(ImDrawFlags.RoundTopLeft, ImDrawFlags.RoundTopRight)
ImDrawFlags.RoundBottom = bitOr(ImDrawFlags.RoundBottomLeft, ImDrawFlags.RoundBottomRight)
ImDrawFlags.RoundLeft   = bitOr(ImDrawFlags.RoundBottomLeft, ImDrawFlags.RoundTopLeft)
ImDrawFlags.RoundRight  = bitOr(ImDrawFlags.RoundBottomRight, ImDrawFlags.RoundTopRight)
ImDrawFlags.RoundAll    = bitOr(ImDrawFlags.RoundTopLeft, ImDrawFlags.RoundTopRight, ImDrawFlags.RoundBottomLeft, ImDrawFlags.RoundBottomRight)

ImDrawFlags.RoundMask_         = bitOr(ImDrawFlags.RoundAll, ImDrawFlags.RoundNone)
ImDrawFlags.AllowInPushScope_  = bitOr(ImDrawFlags.AAFill, ImDrawFlags.AALines, ImDrawFlags.AALineEnds, ImDrawFlags.StrokeLegacy, ImDrawFlags.TextNoPixelSnap, ImDrawFlags.UseTexForRoundCorners, ImDrawFlags.UseVtxOffset, ImDrawFlags.RoundMask_)
ImDrawFlags.AllowInFrameScope_ = bitOr(ImDrawFlags.AllowInPushScope_, ImDrawFlags.AllowTexForRoundCorners_)
ImDrawFlags.StrokeMask_        = bitLShift(0x07, 17)
ImDrawFlags.InvalidMask_       = 0x8000000F

--- @enum ImFontFlags
ImFontFlags = {
    None            = 0,
    NoLoadError     = bitLShift(1, 1),
    NoLoadGlyphs    = bitLShift(1, 2),
    LockBakedSizes  = bitLShift(1, 3),
    ImplicitRefSize = bitLShift(1, 4)
}

--- @enum ImGuiMouseSource
ImGuiMouseSource = {
    Mouse       = 0,
    TouchScreen = 1,
    Pen         = 2,
    COUNT       = 3
}

--- @enum ImGuiCond
ImGuiCond = {
    None          = 0,
    Always        = bitLShift(1, 0),
    Once          = bitLShift(1, 1),
    FirstUseEver  = bitLShift(1, 2),
    Appearing     = bitLShift(1, 3)
}

--- @enum ImGuiInputFlags
ImGuiInputFlags = {
    None                 = 0,
    Repeat               = bitLShift(1, 0),
    RouteActive          = bitLShift(1, 10),
    RouteFocused         = bitLShift(1, 11),
    RouteGlobal          = bitLShift(1, 12),
    RouteAlways          = bitLShift(1, 13),
    RouteOverFocused     = bitLShift(1, 14),
    RouteOverActive      = bitLShift(1, 15),
    RouteUnlessBgFocused = bitLShift(1, 16),
    RouteFromRootWindow  = bitLShift(1, 17),
    Tooltip              = bitLShift(1, 18)
}

--- @enum ImGuiButtonFlags
ImGuiButtonFlags = {
    None                          = 0,
    MouseButtonLeft               = bitLShift(1, 0),
    MouseButtonRight              = bitLShift(1, 1),
    MouseButtonMiddle             = bitLShift(1, 2),
    EnableNav                     = bitLShift(1, 3),
    PressedOnClick                = bitLShift(1, 4),
    PressedOnClickRelease         = bitLShift(1, 5),
    PressedOnClickReleaseAnywhere = bitLShift(1, 6),
    PressedOnRelease              = bitLShift(1, 7),
    PressedOnDoubleClick          = bitLShift(1, 8),
    PressedOnDragDropHold         = bitLShift(1, 9),
    FlattenChildren               = bitLShift(1, 11),
    AllowOverlap                  = bitLShift(1, 12),
    AlignTextBaseLine             = bitLShift(1, 15),
    NoKeyModsAllowed              = bitLShift(1, 16),
    NoHoldingActiveId             = bitLShift(1, 17),
    NoNavFocus                    = bitLShift(1, 18),
    NoHoveredOnFocus              = bitLShift(1, 19),
    NoSetKeyOwner                 = bitLShift(1, 20),
    NoTestKeyOwner                = bitLShift(1, 21),
    NoFocus                       = bitLShift(1, 22)
}

ImGuiButtonFlags.MouseButtonMask_  = bitOr(ImGuiButtonFlags.MouseButtonLeft, ImGuiButtonFlags.MouseButtonRight, ImGuiButtonFlags.MouseButtonMiddle)
ImGuiButtonFlags.PressedOnMask_    = bitOr(ImGuiButtonFlags.PressedOnClick, ImGuiButtonFlags.PressedOnClickRelease, ImGuiButtonFlags.PressedOnClickReleaseAnywhere, ImGuiButtonFlags.PressedOnRelease, ImGuiButtonFlags.PressedOnDoubleClick, ImGuiButtonFlags.PressedOnDragDropHold)
ImGuiButtonFlags.PressedOnDefault_ = ImGuiButtonFlags.PressedOnClickRelease

--- @enum ImGuiStyleVar
ImGuiStyleVar = {
    Alpha                       = 0,
    DisabledAlpha               = 1,
    WindowPadding               = 2,
    WindowRounding              = 3,
    WindowBorderSize            = 4,
    WindowMinSize               = 5,
    WindowTitleAlign            = 6,
    ChildRounding               = 7,
    ChildBorderSize             = 8,
    PopupRounding               = 9,
    PopupBorderSize             = 10,
    FramePadding                = 11,
    FrameRounding               = 12,
    FrameBorderSize             = 13,
    ItemSpacing                 = 14,
    ItemInnerSpacing            = 15,
    IndentSpacing               = 16,
    CellPadding                 = 17,
    ScrollbarSize               = 18,
    ScrollbarRounding           = 19,
    ScrollbarPadding            = 20,
    GrabMinSize                 = 21,
    GrabRounding                = 22,
    ImageRounding               = 23,
    ImageBorderSize             = 24,
    TabRounding                 = 25,
    TabBorderSize               = 26,
    TabMinWidthBase             = 27,
    TabMinWidthShrink           = 28,
    TabBarBorderSize            = 29,
    TabBarOverlineSize          = 30,
    TableAngledHeadersAngle     = 31,
    TableAngledHeadersTextAlign = 32,
    TreeLinesSize               = 33,
    TreeLinesRounding           = 34,
    MenuItemRounding            = 35,
    SelectableRounding          = 36,
    DragDropTargetRounding      = 37,
    ButtonTextAlign             = 38,
    SelectableTextAlign         = 39,
    SeparatorTextBorderSize     = 40,
    SeparatorTextAlign          = 41,
    SeparatorTextPadding        = 42,
    COUNT                       = 43
}

--- @enum ImGuiHoveredFlags
ImGuiHoveredFlags = {
    None                         = 0,
    ChildWindows                 = bitLShift(1, 0),
    RootWindow                   = bitLShift(1, 1),
    AnyWindow                    = bitLShift(1, 2),
    NoPopupHierarchy             = bitLShift(1, 3),
    AllowWhenBlockedByPopup      = bitLShift(1, 5),
    AllowWhenBlockedByActiveItem = bitLShift(1, 7),
    AllowWhenOverlappedByItem    = bitLShift(1, 8),
    AllowWhenOverlappedByWindow  = bitLShift(1, 9),
    AllowWhenDisabled            = bitLShift(1, 10),
    NoNavOverride                = bitLShift(1, 11),
    ForTooltip                   = bitLShift(1, 12),
    Stationary                   = bitLShift(1, 13),
    DelayNone                    = bitLShift(1, 14),
    DelayShort                   = bitLShift(1, 15),
    DelayNormal                  = bitLShift(1, 16),
    NoSharedDelay                = bitLShift(1, 17)
}

ImGuiHoveredFlags.AllowWhenOverlapped = bitOr(ImGuiHoveredFlags.AllowWhenOverlappedByItem, ImGuiHoveredFlags.AllowWhenOverlappedByWindow)
ImGuiHoveredFlags.RectOnly            = bitOr(ImGuiHoveredFlags.AllowWhenBlockedByPopup, ImGuiHoveredFlags.AllowWhenBlockedByActiveItem, ImGuiHoveredFlags.AllowWhenOverlapped)
ImGuiHoveredFlags.RootAndChildWindows = bitOr(ImGuiHoveredFlags.RootWindow, ImGuiHoveredFlags.ChildWindows)
ImGuiHoveredFlags.DelayMask_ = bitOr(ImGuiHoveredFlags.DelayNone, ImGuiHoveredFlags.DelayShort, ImGuiHoveredFlags.DelayNormal, ImGuiHoveredFlags.NoSharedDelay)
ImGuiHoveredFlags.AllowedMaskForIsWindowHovered = bitOr(ImGuiHoveredFlags.ChildWindows, ImGuiHoveredFlags.RootWindow, ImGuiHoveredFlags.AnyWindow, ImGuiHoveredFlags.NoPopupHierarchy, ImGuiHoveredFlags.AllowWhenBlockedByPopup, ImGuiHoveredFlags.AllowWhenBlockedByActiveItem, ImGuiHoveredFlags.ForTooltip, ImGuiHoveredFlags.Stationary)
ImGuiHoveredFlags.AllowedMaskForIsItemHovered = bitOr(ImGuiHoveredFlags.AllowWhenBlockedByPopup, ImGuiHoveredFlags.AllowWhenBlockedByActiveItem, ImGuiHoveredFlags.AllowWhenOverlapped, ImGuiHoveredFlags.AllowWhenDisabled, ImGuiHoveredFlags.NoNavOverride, ImGuiHoveredFlags.ForTooltip, ImGuiHoveredFlags.Stationary, ImGuiHoveredFlags.DelayMask_)

--- @enum ImGuiKey
ImGuiKey = {
    None = 0,

    NamedKey_BEGIN = 512,

    Tab        = 512,
    LeftArrow  = 513,
    RightArrow = 514,
    UpArrow    = 515,
    DownArrow  = 516,
    PageUp     = 517,
    PageDown   = 518,
    Home       = 519,
    End        = 520,
    Insert     = 521,
    Delete     = 522,
    Backspace  = 523,
    Space      = 524,
    Enter      = 525,
    Escape     = 526,
    LeftCtrl   = 527, LeftShift  = 528, LeftAlt  = 529, LeftSuper  = 530,
    RightCtrl  = 531, RightShift = 532, RightAlt = 533, RightSuper = 534,
    Menu       = 535,

    -- 1 ~ 9
    K0 = 536, K1 = 537, K2 = 538, K3 = 539, K4 = 540, K5 = 541, K6 = 542, K7 = 543, K8 = 544, K9 = 545,

    A = 546, B = 547, C = 548, D = 549, E = 550, F = 551, G = 552, H = 553, I = 554, J = 555,
    K = 556, L = 557, M = 558, N = 559, O = 560, P = 561, Q = 562, R = 563, S = 564, T = 565,
    U = 566, V = 567, W = 568, X = 569, Y = 570, Z = 571,

    F1  = 572, F2  = 573, F3  = 574, F4  = 575, F5  = 576, F6  = 577,
    F7  = 578, F8  = 579, F9  = 580, F10 = 581, F11 = 582, F12 = 583,
    F13 = 584, F14 = 585, F15 = 586, F16 = 587, F17 = 588, F18 = 589,
    F19 = 590, F20 = 591, F21 = 592, F22 = 593, F23 = 594, F24 = 595,

    Apostrophe = 596, Comma      = 597, Minus   = 598, Period      = 599, Slash = 600, Semicolon = 601, Equal = 602, LeftBracket = 603, Backslash = 604, RightBracket = 605, GraveAccent = 606,
    CapsLock   = 607, ScrollLock = 608, NumLock = 609, PrintScreen = 610, Pause = 611,

    Keypad0       = 612, Keypad1      = 613, Keypad2        = 614, Keypad3        = 615, Keypad4   = 616, Keypad5     = 617, Keypad6     = 618, Keypad7 = 619, Keypad8 = 620, Keypad9 = 621,
    KeypadDecimal = 622, KeypadDivide = 623, KeypadMultiply = 624, KeypadSubtract = 625, KeypadAdd = 626, KeypadEnter = 627, KeypadEqual = 628,

    AppBack        = 629,
    AppForward     = 630,
    Oem102         = 631,

    GamepadStart      = 632, GamepadBack        = 633,
    GamepadFaceLeft   = 634, GamepadFaceRight   = 635, GamepadFaceUp   = 636, GamepadFaceDown   = 637,
    GamepadDpadLeft   = 638, GamepadDpadRight   = 639, GamepadDpadUp   = 640, GamepadDpadDown   = 641,
    GamepadL1         = 642, GamepadR1          = 643,
    GamepadL2         = 644, GamepadR2          = 645,
    GamepadL3         = 646, GamepadR3          = 647,
    GamepadLStickLeft = 648, GamepadLStickRight = 649, GamepadLStickUp = 650, GamepadLStickDown = 651,
    GamepadRStickLeft = 652, GamepadRStickRight = 653, GamepadRStickUp = 654, GamepadRStickDown = 655,

    MouseLeft = 656, MouseRight = 657, MouseMiddle = 658, MouseX1 = 659, MouseX2 = 660, MouseWheelX = 661, MouseWheelY = 662,

    ReservedForModCtrl = 663, ReservedForModShift = 664, ReservedForModAlt = 665, ReservedForModSuper = 666,

    NamedKey_END = 667
}

ImGuiKey.NamedKey_COUNT = ImGuiKey.NamedKey_END - ImGuiKey.NamedKey_BEGIN

ImGuiMod_None  = 0
ImGuiMod_Ctrl  = bitLShift(1, 12)
ImGuiMod_Shift = bitLShift(1, 13)
ImGuiMod_Alt   = bitLShift(1, 14)
ImGuiMod_Super = bitLShift(1, 15)
ImGuiMod_Mask_ = 0xF000

--- @enum ImGuiCol
ImGuiCol = {
    Text                      = 0,
    TextDisabled              = 1,
    WindowBg                  = 2,
    ChildBg                   = 3,
    PopupBg                   = 4,
    Border                    = 5,
    BorderShadow              = 6,
    FrameBg                   = 7,
    FrameBgHovered            = 8,
    FrameBgActive             = 9,
    TitleBg                   = 10,
    TitleBgActive             = 11,
    TitleBgCollapsed          = 12,
    MenuBarBg                 = 13,
    ScrollbarBg               = 14,
    ScrollbarGrab             = 15,
    ScrollbarGrabHovered      = 16,
    ScrollbarGrabActive       = 17,
    CheckMark                 = 18,
    CheckboxSelectedBg        = 19,
    SliderGrab                = 20,
    SliderGrabActive          = 21,
    Button                    = 22,
    ButtonHovered             = 23,
    ButtonActive              = 24,
    Header                    = 25,
    HeaderHovered             = 26,
    HeaderActive              = 27,
    Separator                 = 28,
    SeparatorHovered          = 29,
    SeparatorActive           = 30,
    ResizeGrip                = 31,
    ResizeGripHovered         = 32,
    ResizeGripActive          = 33,
    InputTextCursor           = 34,
    TabHovered                = 35,
    Tab                       = 36,
    TabSelected               = 37,
    TabSelectedOverline       = 38,
    TabDimmed                 = 39,
    TabDimmedSelected         = 40,
    TabDimmedSelectedOverline = 41,
    PlotLines                 = 42,
    PlotLinesHovered          = 43,
    PlotHistogram             = 44,
    PlotHistogramHovered      = 45,
    TableHeaderBg             = 46,
    TableBorderStrong         = 47,
    TableBorderLight          = 48,
    TableRowBg                = 49,
    TableRowBgAlt             = 50,
    TextLink                  = 51,
    TextSelectedBg            = 52,
    TreeLines                 = 53,
    DragDropTarget            = 54,
    DragDropTargetBg          = 55,
    UnsavedMarker             = 56,
    NavCursor                 = 57,
    NavWindowingHighlight     = 58,
    NavWindowingDimBg         = 59,
    ModalWindowDimBg          = 60,
    COUNT                     = 61
}

--- @enum ImGuiBackendFlags
ImGuiBackendFlags = {
    None                  = 0,
    HasGamepad            = bitLShift(1, 0),
    HasMouseCursors       = bitLShift(1, 1),
    HasSetMousePos        = bitLShift(1, 2),
    RendererHasVtxOffset  = bitLShift(1, 3),
    RendererHasTextures   = bitLShift(1, 4),

    -- [BETA] Multi-Viewports
    RendererHasViewports    = bitLShift(1, 10),
    PlatformHasViewports    = bitLShift(1, 11),
    HasMouseHoveredViewport = bitLShift(1, 12),
    HasParentViewport       = bitLShift(1, 13)
}

--- @enum ImGuiDockNodeFlags
ImGuiDockNodeFlags = {
    None                     = 0,
    KeepAliveOnly            = bitLShift(1, 0),
    NoDockingOverCentralNode = bitLShift(1, 2),
    PassthruCentralNode      = bitLShift(1, 3),
    NoDockingSplit           = bitLShift(1, 4),
    NoResize                 = bitLShift(1, 5),
    AutoHideTabBar           = bitLShift(1, 6),
    NoUndocking              = bitLShift(1, 7),
}

--- @enum ImGuiDragDropFlags
ImGuiDragDropFlags = {
    None                     = 0,
    SourceNoPreviewTooltip   = bitLShift(1, 0),
    SourceNoDisableHover     = bitLShift(1, 1),
    SourceNoHoldToOpenOthers = bitLShift(1, 2),
    SourceAllowNullID        = bitLShift(1, 3),
    SourceExtern             = bitLShift(1, 4),
    PayloadAutoExpire        = bitLShift(1, 5),
    PayloadNoCrossContext    = bitLShift(1, 6),
    PayloadNoCrossProcess    = bitLShift(1, 7),
    AcceptBeforeDelivery     = bitLShift(1, 10),
    AcceptNoDrawDefaultRect  = bitLShift(1, 11),
    AcceptNoPreviewTooltip   = bitLShift(1, 12),
    AcceptDrawAsHovered      = bitLShift(1, 13)
}

ImGuiDragDropFlags.AcceptPeekOnly = bitOr(ImGuiDragDropFlags.AcceptBeforeDelivery, ImGuiDragDropFlags.AcceptNoDrawDefaultRect)

IM_COL32_R_SHIFT = 0
IM_COL32_G_SHIFT = 8
IM_COL32_B_SHIFT = 16
IM_COL32_A_SHIFT = 24
IM_COL32_A_MASK  = 0xFF000000

--- @param R ImU32
--- @param G ImU32
--- @param B ImU32
--- @param A ImU32
IM_COL32             = function(R, G, B, A) return (bitOr(bitLShift(A, IM_COL32_A_SHIFT), bitLShift(B, IM_COL32_B_SHIFT), bitLShift(G, IM_COL32_G_SHIFT), bitLShift(R, IM_COL32_R_SHIFT))) end
IM_COL32_WHITE       = IM_COL32(255, 255, 255, 255)
IM_COL32_BLACK       = IM_COL32(0, 0, 0, 255)
IM_COL32_BLACK_TRANS = IM_COL32(0, 0, 0, 0)

--- @enum ImGuiPopupFlags
ImGuiPopupFlags = {
    None                    = 0,
    MouseButtonLeft         = bitLShift(1, 2),
    MouseButtonRight        = bitLShift(2, 2),
    MouseButtonMiddle       = bitLShift(3, 2),
    NoReopen                = bitLShift(1, 5),
    NoOpenOverExistingPopup = bitLShift(1, 7),
    NoOpenOverItems         = bitLShift(1, 8),
    AnyPopupId              = bitLShift(1, 10),
    AnyPopupLevel           = bitLShift(1, 11)
}

ImGuiPopupFlags.AnyPopup          = bitOr(ImGuiPopupFlags.AnyPopupId, ImGuiPopupFlags.AnyPopupLevel)
ImGuiPopupFlags.MouseButtonShift_ = 2
ImGuiPopupFlags.MouseButtonMask_  = 0x0C
ImGuiPopupFlags.InvalidMask_      = 0x03

--- @enum ImGuiComboFlags
ImGuiComboFlags = {
    None            = 0,
    PopupAlignLeft  = bitLShift(1, 0),
    HeightSmall     = bitLShift(1, 1),
    HeightRegular   = bitLShift(1, 2),
    HeightLarge     = bitLShift(1, 3),
    HeightLargest   = bitLShift(1, 4),
    NoArrowButton   = bitLShift(1, 5),
    NoPreview       = bitLShift(1, 6),
    WidthFitPreview = bitLShift(1, 7)
}

ImGuiComboFlags.HeightMask_ = bitOr(ImGuiComboFlags.HeightSmall, ImGuiComboFlags.HeightRegular, ImGuiComboFlags.HeightLarge, ImGuiComboFlags.HeightLargest)

--- @enum ImGuiTabBarFlags
ImGuiTabBarFlags = {
    None                         = 0,
    Reorderable                  = bitLShift(1, 0),
    AutoSelectNewTabs            = bitLShift(1, 1),
    TabListPopupButton           = bitLShift(1, 2),
    NoCloseWithMiddleMouseButton = bitLShift(1, 3),
    NoTabListScrollingButtons    = bitLShift(1, 4),
    NoTooltip                    = bitLShift(1, 5),
    DrawSelectedOverline         = bitLShift(1, 6),
    FittingPolicyMixed           = bitLShift(1, 7),
    FittingPolicyShrink          = bitLShift(1, 8),
    FittingPolicyScroll          = bitLShift(1, 9),
}

ImGuiTabBarFlags.FittingPolicyMask_    = bitOr(ImGuiTabBarFlags.FittingPolicyMixed, ImGuiTabBarFlags.FittingPolicyShrink, ImGuiTabBarFlags.FittingPolicyScroll)
ImGuiTabBarFlags.FittingPolicyDefault_ = ImGuiTabBarFlags.FittingPolicyMixed

--- @enum ImGuiTabItemFlags
ImGuiTabItemFlags = {
    None                         = 0,
    UnsavedDocument              = bitLShift(1, 0),
    SetSelected                  = bitLShift(1, 1),
    NoCloseWithMiddleMouseButton = bitLShift(1, 2),
    NoPushId                     = bitLShift(1, 3),
    NoTooltip                    = bitLShift(1, 4),
    NoReorder                    = bitLShift(1, 5),
    Leading                      = bitLShift(1, 6),
    Trailing                     = bitLShift(1, 7),
    NoAssumedClosure             = bitLShift(1, 8),
}

--- @enum ImGuiSelectableFlags
ImGuiSelectableFlags = {
    None              = 0,
    NoAutoClosePopups = bitLShift(1, 0),
    SpanAllColumns    = bitLShift(1, 1),
    AllowDoubleClick  = bitLShift(1, 2),
    Disabled          = bitLShift(1, 3),
    AllowOverlap      = bitLShift(1, 4),
    Highlight         = bitLShift(1, 5),
    SelectOnNav       = bitLShift(1, 6),

    NoHoldingActiveID    = bitLShift(1, 20),
    SelectOnClick        = bitLShift(1, 22),
    SelectOnRelease      = bitLShift(1, 23),
    SpanAvailWidth       = bitLShift(1, 24),
    SetNavIdOnHover      = bitLShift(1, 25),
    NoPadWithHalfSpacing = bitLShift(1, 26),
    NoSetKeyOwner        = bitLShift(1, 27),
}

--- @enum ImGuiColorEditFlags
ImGuiColorEditFlags = {
    None           = 0,
    NoAlpha        = bitLShift(1, 1),
    NoPicker       = bitLShift(1, 2),
    NoOptions      = bitLShift(1, 3),
    NoSmallPreview = bitLShift(1, 4),
    NoInputs       = bitLShift(1, 5),
    NoTooltip      = bitLShift(1, 6),
    NoLabel        = bitLShift(1, 7),
    NoSidePreview  = bitLShift(1, 8),
    NoDragDrop     = bitLShift(1, 9),
    NoBorder       = bitLShift(1, 10),
    NoColorMarkers = bitLShift(1, 11),

    -- Alpha preview
    AlphaOpaque      = bitLShift(1, 12),
    AlphaNoBg        = bitLShift(1, 13),
    AlphaPreviewHalf = bitLShift(1, 14),

    -- User Options (right-click on widget to change some of them)
    AlphaBar       = bitLShift(1, 18),
    HDR            = bitLShift(1, 19),
    DisplayRGB     = bitLShift(1, 20),
    DisplayHSV     = bitLShift(1, 21),
    DisplayHex     = bitLShift(1, 22),
    Uint8          = bitLShift(1, 23),
    Float          = bitLShift(1, 24),
    PickerHueBar   = bitLShift(1, 25),
    PickerHueWheel = bitLShift(1, 26),
    PickerNoRotate = bitLShift(1, 27),
    InputRGB       = bitLShift(1, 28),
    InputHSV       = bitLShift(1, 29)
}

ImGuiColorEditFlags.DefaultOptions_ = bitOr(ImGuiColorEditFlags.Uint8, ImGuiColorEditFlags.DisplayRGB, ImGuiColorEditFlags.InputRGB, ImGuiColorEditFlags.PickerHueBar)
ImGuiColorEditFlags.AlphaMask_ = bitOr( ImGuiColorEditFlags.NoAlpha, ImGuiColorEditFlags.AlphaOpaque, ImGuiColorEditFlags.AlphaNoBg, ImGuiColorEditFlags.AlphaPreviewHalf )
ImGuiColorEditFlags.DisplayMask_ = bitOr( ImGuiColorEditFlags.DisplayRGB, ImGuiColorEditFlags.DisplayHSV, ImGuiColorEditFlags.DisplayHex )
ImGuiColorEditFlags.DataTypeMask_ = bitOr( ImGuiColorEditFlags.Uint8, ImGuiColorEditFlags.Float )
ImGuiColorEditFlags.PickerMask_ = bitOr( ImGuiColorEditFlags.PickerHueWheel, ImGuiColorEditFlags.PickerHueBar )
ImGuiColorEditFlags.InputMask_ = bitOr( ImGuiColorEditFlags.InputRGB, ImGuiColorEditFlags.InputHSV )

--- @enum ImGuiSliderFlags
ImGuiSliderFlags = {
    None            = 0,
    Logarithmic     = bitLShift(1, 5),
    NoRoundToFormat = bitLShift(1, 6),
    NoInput         = bitLShift(1, 7),
    WrapAround      = bitLShift(1, 8),
    ClampOnInput    = bitLShift(1, 9),
    ClampZeroRange  = bitLShift(1, 10),
    NoSpeedTweaks   = bitLShift(1, 11),
    ColorMarkers    = bitLShift(1, 12),
    InvalidMask_    = 0x7000000F,
}

ImGuiSliderFlags.AlwaysClamp = bitOr(ImGuiSliderFlags.ClampOnInput, ImGuiSliderFlags.ClampZeroRange)

ImGuiSliderFlags.Vertical = bitLShift(1, 20)
ImGuiSliderFlags.ReadOnly = bitLShift(1, 21)

--- @class ImGuiWindowClass
--- @field ClassId                    ImGuiID
--- @field ParentViewportId           ImGuiID
--- @field FocusRouteParentWindowId   ImGuiID
--- @field ViewportFlagsOverrideSet   ImGuiViewportFlags
--- @field ViewportFlagsOverrideClear ImGuiViewportFlags

--- @return ImGuiWindowClass
--- @nodiscard
function ImGuiWindowClass()
    return {
        ClassId                    = 0,
        ParentViewportId           = 0xFFFFFFFF,
        FocusRouteParentWindowId   = 0,
        ViewportFlagsOverrideSet   = 0,
        ViewportFlagsOverrideClear = 0,

        TabItemFlagsOverrideSet  = 0,
        DockNodeFlagsOverrideSet = 0,
        DockingAlwaysTabBar      = false,
        DockingAllowUnclassed    = true
    }
end

--- @enum ImGuiInputTextFlags
ImGuiInputTextFlags = {
    None = 0,

    -- Basic filters (also see ImGuiInputTextFlags.CallbackCharFilter)
    CharsDecimal     = bitLShift(1, 0),
    CharsHexadecimal = bitLShift(1, 1),
    CharsScientific  = bitLShift(1, 2),
    CharsUppercase   = bitLShift(1, 3),
    CharsNoBlank     = bitLShift(1, 4),

    -- Inputs
    AllowTabInput       = bitLShift(1, 5),
    EnterReturnsTrue    = bitLShift(1, 6),
    EscapeClearsAll     = bitLShift(1, 7),
    CtrlEnterForNewLine = bitLShift(1, 8),

    -- Other options
    ReadOnly           = bitLShift(1, 9),
    Password           = bitLShift(1, 10),
    AlwaysOverwrite    = bitLShift(1, 11),
    AutoSelectAll      = bitLShift(1, 12),
    ParseEmptyRefVal   = bitLShift(1, 13),
    DisplayEmptyRefVal = bitLShift(1, 14),
    NoHorizontalScroll = bitLShift(1, 15),
    NoUndoRedo         = bitLShift(1, 16),

    -- Elide display / Alignment
    ElideLeft = bitLShift(1, 17),

    -- Callback features
    CallbackCompletion = bitLShift(1, 18),
    CallbackHistory    = bitLShift(1, 19),
    CallbackAlways     = bitLShift(1, 20),
    CallbackCharFilter = bitLShift(1, 21),
    CallbackResize     = bitLShift(1, 22),
    CallbackEdit       = bitLShift(1, 23),

    -- Multi-line Word-Wrapping [BETA]
    WordWrap = bitLShift(1, 24),

    -- [Internal]
    Multiline            = bitLShift(1, 26),
    TempInput            = bitLShift(1, 27),
    LocalizeDecimalPoint = bitLShift(1, 28),
}

--- @class ImGuiInputTextCallbackData

--- @return ImGuiInputTextCallbackData
function ImGuiInputTextCallbackData()
    return {}
end

--- @alias ImGuiInputTextCallback fun(data: ImGuiInputTextCallbackData)

--- @alias ImGuiMemAllocFunc fun(T: function, start_idx: int, end_idx: int, userdata: any): table
--- @alias ImGuiMemFreeFunc fun(owner: table, field: string, userdata: any)

--- @alias ImDrawCallback fun(parent_list: ImDrawList, cmd: ImDrawCmd)

--- @enum ImGuiTreeNodeFlags
ImGuiTreeNodeFlags = {
    None                 = 0,
    Selected             = bitLShift(1, 0),
    Framed               = bitLShift(1, 1),
    AllowOverlap         = bitLShift(1, 2),
    NoTreePushOnOpen     = bitLShift(1, 3),
    NoAutoOpenOnLog      = bitLShift(1, 4),
    DefaultOpen          = bitLShift(1, 5),
    OpenOnDoubleClick    = bitLShift(1, 6),
    OpenOnArrow          = bitLShift(1, 7),
    Leaf                 = bitLShift(1, 8),
    Bullet               = bitLShift(1, 9),
    FramePadding         = bitLShift(1, 10),
    SpanAvailWidth       = bitLShift(1, 11),
    SpanFullWidth        = bitLShift(1, 12),
    SpanLabelWidth       = bitLShift(1, 13),
    SpanAllColumns       = bitLShift(1, 14),
    LabelSpanAllColumns  = bitLShift(1, 15),
    NavLeftJumpsToParent = bitLShift(1, 17),
    DrawLinesNone        = bitLShift(1, 18),
    DrawLinesFull        = bitLShift(1, 19),
    DrawLinesToNodes     = bitLShift(1, 20),

    NoNavFocus                 = bitLShift(1, 27),
    ClipLabelForTrailingButton = bitLShift(1, 28),
    UpsideDownArrow            = bitLShift(1, 29),
}

ImGuiTreeNodeFlags.CollapsingHeader = bitOr(ImGuiTreeNodeFlags.Framed, ImGuiTreeNodeFlags.NoTreePushOnOpen, ImGuiTreeNodeFlags.NoAutoOpenOnLog)

ImGuiTreeNodeFlags.OpenOnMask_ = bitOr(ImGuiTreeNodeFlags.OpenOnDoubleClick, ImGuiTreeNodeFlags.OpenOnArrow)
ImGuiTreeNodeFlags.DrawLinesMask_ = bitOr(ImGuiTreeNodeFlags.DrawLinesNone, ImGuiTreeNodeFlags.DrawLinesFull, ImGuiTreeNodeFlags.DrawLinesToNodes)

--- @enum ImGuiSortDirection
ImGuiSortDirection = {
    None       = 0,
    Ascending  = 1,
    Descending = 2,
}

--- @enum ImGuiTableFlags
ImGuiTableFlags = {
    -- Features
    None                      = 0,
    Resizable                 = bitLShift(1, 0),
    Reorderable               = bitLShift(1, 1),
    Hideable                  = bitLShift(1, 2),
    Sortable                  = bitLShift(1, 3),
    NoSavedSettings           = bitLShift(1, 4),
    ContextMenuInBody         = bitLShift(1, 5),
    -- Decorations
    RowBg                     = bitLShift(1, 6),
    BordersInnerH             = bitLShift(1, 7),
    BordersOuterH             = bitLShift(1, 8),
    BordersInnerV             = bitLShift(1, 9),
    BordersOuterV             = bitLShift(1, 10),
    NoBordersInBody           = bitLShift(1, 11),
    NoBordersInBodyUntilResize = bitLShift(1, 12),
    -- Sizing Policy
    SizingFixedFit            = bitLShift(1, 13),
    SizingFixedSame           = bitLShift(2, 13),
    SizingStretchProp         = bitLShift(3, 13),
    SizingStretchSame         = bitLShift(4, 13),
    -- Sizing Extra Options
    NoHostExtendX             = bitLShift(1, 16),
    NoHostExtendY             = bitLShift(1, 17),
    NoKeepColumnsVisible      = bitLShift(1, 18),
    PreciseWidths             = bitLShift(1, 19),
    -- Clipping
    NoClip                    = bitLShift(1, 20),
    -- Padding
    PadOuterX                 = bitLShift(1, 21),
    NoPadOuterX               = bitLShift(1, 22),
    NoPadInnerX               = bitLShift(1, 23),
    -- Scrolling
    ScrollX                   = bitLShift(1, 24),
    ScrollY                   = bitLShift(1, 25),
    -- Sorting
    SortMulti                 = bitLShift(1, 26),
    SortTristate              = bitLShift(1, 27),
    -- Miscellaneous
    HighlightHoveredColumn    = bitLShift(1, 28),
}

ImGuiTableFlags.BordersH = bitOr(ImGuiTableFlags.BordersInnerH, ImGuiTableFlags.BordersOuterH)
ImGuiTableFlags.BordersV = bitOr(ImGuiTableFlags.BordersInnerV, ImGuiTableFlags.BordersOuterV)
ImGuiTableFlags.BordersInner = bitOr(ImGuiTableFlags.BordersInnerV, ImGuiTableFlags.BordersInnerH)
ImGuiTableFlags.BordersOuter = bitOr(ImGuiTableFlags.BordersOuterV, ImGuiTableFlags.BordersOuterH)
ImGuiTableFlags.Borders = bitOr(ImGuiTableFlags.BordersInner, ImGuiTableFlags.BordersOuter)

ImGuiTableFlags.SizingMask_ = bitOr(ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.SizingFixedSame, ImGuiTableFlags.SizingStretchProp, ImGuiTableFlags.SizingStretchSame)

--- @enum ImGuiTableColumnFlags
ImGuiTableColumnFlags = {
    -- Input configuration flags
    None                 = 0,
    Disabled             = bitLShift(1, 0),
    DefaultHide          = bitLShift(1, 1),
    DefaultSort          = bitLShift(1, 2),
    WidthStretch         = bitLShift(1, 3),
    WidthFixed           = bitLShift(1, 4),
    NoResize             = bitLShift(1, 5),
    NoReorder            = bitLShift(1, 6),
    NoHide               = bitLShift(1, 7),
    NoClip               = bitLShift(1, 8),
    NoSort               = bitLShift(1, 9),
    NoSortAscending      = bitLShift(1, 10),
    NoSortDescending     = bitLShift(1, 11),
    NoHeaderLabel        = bitLShift(1, 12),
    NoHeaderWidth        = bitLShift(1, 13),
    PreferSortAscending  = bitLShift(1, 14),
    PreferSortDescending = bitLShift(1, 15),
    IndentEnable         = bitLShift(1, 16),
    IndentDisable        = bitLShift(1, 17),
    AngledHeader         = bitLShift(1, 18),

    -- Output status flags, read-only via TableGetColumnFlags()
    IsEnabled            = bitLShift(1, 24),
    IsVisible            = bitLShift(1, 25),
    IsSorted             = bitLShift(1, 26),
    IsHovered            = bitLShift(1, 27),

    NoDirectResize_      = bitLShift(1, 30),
}

ImGuiTableColumnFlags.WidthMask_ = bitOr(ImGuiTableColumnFlags.WidthStretch, ImGuiTableColumnFlags.WidthFixed)
ImGuiTableColumnFlags.IndentMask_ = bitOr(ImGuiTableColumnFlags.IndentEnable, ImGuiTableColumnFlags.IndentDisable)
ImGuiTableColumnFlags.StatusMask_ = bitOr(ImGuiTableColumnFlags.IsEnabled, ImGuiTableColumnFlags.IsVisible, ImGuiTableColumnFlags.IsSorted, ImGuiTableColumnFlags.IsHovered)

--- @enum ImGuiTableRowFlags
ImGuiTableRowFlags = {
    None    = 0,
    Headers = bitLShift(1, 0),
}

--- @enum ImGuiTableBgTarget
ImGuiTableBgTarget = {
    None   = 0,
    RowBg0 = 1,
    RowBg1 = 2,
    CellBg = 3,
}

--- @class (exact) ImGuiTableSortSpecs
--- @field Specs      ImGuiTableColumnSortSpecs[]?
--- @field SpecsCount int
--- @field SpecsDirty bool

--- @return ImGuiTableSortSpecs
function ImGuiTableSortSpecs()
    return {
        Specs      = nil,
        SpecsCount = 0,
        SpecsDirty = false,
    }
end

--- @class (exact) ImGuiTableColumnSortSpecs
--- @field ColumnUserID  ImGuiID
--- @field ColumnIndex   ImS16
--- @field SortOrder     ImS16
--- @field SortDirection ImGuiSortDirection

--- @return ImGuiTableColumnSortSpecs
function ImGuiTableColumnSortSpecs()
    return {
        ColumnUserID  = 0,
        ColumnIndex   = 0,
        SortOrder     = 0,
        SortDirection = ImGuiSortDirection.None,
    }
end
