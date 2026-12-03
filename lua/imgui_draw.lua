--- ImGui Sincerely WIP
-- (Draw Code)

local GImGui

-- This is currently only used in main code `ImGui.SetCurrentContext()`
--- @param ctx ImGuiContext?
function ImGui._SetCurrentContext_Draw(ctx)
    GImGui = ctx
end

-- LUA: Single reusable temporary for immediate value-copy operations only.
-- Do _NOT_ do anything like this: `foo(_ImVec2(a, b), _ImVec2(c, d))`
local _ImVec2, _ImVec4 do
local _v = ImVec2()
local _vx = ImVec4()
--- @param x number
--- @param y number
--- @return ImVec2
function _ImVec2(x, y) _v[1] = x; _v[2] = y; return _v end
--- @param x number
--- @param y number
--- @param z number
--- @param w number
--- @return ImVec4
function _ImVec4(x, y, z, w) _vx[1] = x; _vx[2] = y; _vx[3] = z; _vx[4] = w; return _vx end
end

FONT_ATLAS_DEFAULT_TEX_DATA_W = 122
FONT_ATLAS_DEFAULT_TEX_DATA_H = 27

local IM_DRAWLIST_TEX_LINES_WIDTH_MAX            = 32
local IM_DRAWLIST_TEX_LINES_DETAILED_WIDTH       = 4
local IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT         = 4
local IM_DRAWLIST_TEX_LINES_DETAILED_WIDTH_COUNT = (IM_DRAWLIST_TEX_LINES_DETAILED_WIDTH - 1) * IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT + 1
local IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX       = 16
local IM_DRAWLIST_TEX_CORNERS_THICKNESS_MAX      = 4

local IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC

local IM_FONTGLYPH_INDEX_UNUSED    = 0xFFFF
local IM_FONTGLYPH_INDEX_NOT_FOUND = 0xFFFE

--- @param buf  char[] # 1-based
--- @param base int    # 1-based start index
--- @param u32  ImU32
local function IM_BUF_WRITE_U32(buf, base, u32)
    buf[base + 0] = bit.band(u32, 0xFF)
    buf[base + 1] = bit.band(bit.rshift(u32, 8), 0xFF)
    buf[base + 2] = bit.band(bit.rshift(u32, 16), 0xFF)
    buf[base + 3] = bit.band(bit.rshift(u32, 24), 0xFF)
end

--- Original ImGui pixel art!
local FONT_ATLAS_DEFAULT_TEX_DATA_PIXELS = ImStr2Buf(
    "..-         -XXXXXXX-    X    -           X           -XXXXXXX          -          XXXXXXX-     XX          - XX       XX " ..
    "..-         -X.....X-   X.X   -          X.X          -X.....X          -          X.....X-    X..X         -X..X     X..X" ..
    "---         -XXX.XXX-  X...X  -         X...X         -X....X           -           X....X-    X..X         -X...X   X...X" ..
    "X           -  X.X  - X.....X -        X.....X        -X...X            -            X...X-    X..X         - X...X X...X " ..
    "XX          -  X.X  -X.......X-       X.......X       -X..X.X           -           X.X..X-    X..X         -  X...X...X  " ..
    "X.X         -  X.X  -XXXX.XXXX-       XXXX.XXXX       -X.X X.X          -          X.X X.X-    X..XXX       -   X.....X   " ..
    "X..X        -  X.X  -   X.X   -          X.X          -XX   X.X         -         X.X   XX-    X..X..XXX    -    X...X    " ..
    "X...X       -  X.X  -   X.X   -    XX    X.X    XX    -      X.X        -        X.X      -    X..X..X..XX  -     X.X     " ..
    "X....X      -  X.X  -   X.X   -   X.X    X.X    X.X   -       X.X       -       X.X       -    X..X..X..X.X -    X...X    " ..
    "X.....X     -  X.X  -   X.X   -  X..X    X.X    X..X  -        X.X      -      X.X        -XXX X..X..X..X..X-   X.....X   " ..
    "X......X    -  X.X  -   X.X   - X...XXXXXX.XXXXXX...X -         X.X   XX-XX   X.X         -X..XX........X..X-  X...X...X  " ..
    "X.......X   -  X.X  -   X.X   -X.....................X-          X.X X.X-X.X X.X          -X...X...........X- X...X X...X " ..
    "X........X  -  X.X  -   X.X   - X...XXXXXX.XXXXXX...X -           X.X..X-X..X.X           - X..............X-X...X   X...X" ..
    "X.........X -XXX.XXX-   X.X   -  X..X    X.X    X..X  -            X...X-X...X            -  X.............X-X..X     X..X" ..
    "X..........X-X.....X-   X.X   -   X.X    X.X    X.X   -           X....X-X....X           -  X.............X- XX       XX " ..
    "X......XXXXX-XXXXXXX-   X.X   -    XX    X.X    XX    -          X.....X-X.....X          -   X............X--------------" ..
    "X...X..X    ---------   X.X   -          X.X          -          XXXXXXX-XXXXXXX          -   X...........X -             " ..
    "X..X X..X   -       -XXXX.XXXX-       XXXX.XXXX       -------------------------------------    X..........X -             " ..
    "X.X  X..X   -       -X.......X-       X.......X       -    XX           XX    -           -    X..........X -             " ..
    "XX    X..X  -       - X.....X -        X.....X        -   X.X           X.X   -           -     X........X  -             " ..
    "      X..X  -       -  X...X  -         X...X         -  X..X           X..X  -           -     X........X  -             " ..
    "       XX   -       -   X.X   -          X.X          - X...XXXXXXXXXXXXX...X -           -     XXXXXXXXXX  -             " ..
    "-------------       -    X    -           X           -X.....................X-           -------------------             " ..
    "                    ----------------------------------- X...XXXXXXXXXXXXX...X -                                           " ..
    "                                                      -  X..X           X..X  -                                           " ..
    "                                                      -   X.X           X.X   -                                           " ..
    "                                                      -    XX           XX    -                                           ",
    FONT_ATLAS_DEFAULT_TEX_DATA_W * FONT_ATLAS_DEFAULT_TEX_DATA_H + 1
)

local FONT_ATLAS_DEFAULT_TEX_CURSOR_DATA = {
    -- Pos ..........  Size .........  Offset .......
    { ImVec2(  0,  3), ImVec2(12, 19), ImVec2( 0,  0) }, -- ImGuiMouseCursor.Arrow
    { ImVec2( 13,  0), ImVec2( 7, 16), ImVec2( 1,  8) }, -- ImGuiMouseCursor.TextInput
    { ImVec2( 31,  0), ImVec2(23, 23), ImVec2(11, 11) }, -- ImGuiMouseCursor.ResizeAll
    { ImVec2( 21,  0), ImVec2( 9, 23), ImVec2( 4, 11) }, -- ImGuiMouseCursor.ResizeNS
    { ImVec2( 55, 18), ImVec2(23,  9), ImVec2(11,  4) }, -- ImGuiMouseCursor.ResizeEW
    { ImVec2( 73,  0), ImVec2(17, 17), ImVec2( 8,  8) }, -- ImGuiMouseCursor.ResizeNESW
    { ImVec2( 55,  0), ImVec2(17, 17), ImVec2( 8,  8) }, -- ImGuiMouseCursor.ResizeNWSE
    { ImVec2( 91,  0), ImVec2(17, 22), ImVec2( 5,  0) }, -- ImGuiMouseCursor.Hand
    { ImVec2(  0,  3), ImVec2(12, 19), ImVec2( 0,  0) }, -- ImGuiMouseCursor.Wait     -- Arrow + custom code in ImGui.RenderMouseCursor()
    { ImVec2(  0,  3), ImVec2(12, 19), ImVec2( 0,  0) }, -- ImGuiMouseCursor.Progress -- Arrow + custom code in ImGui.RenderMouseCursor()
    { ImVec2(109,  0), ImVec2(13, 15), ImVec2( 6,  7) }, -- ImGuiMouseCursor.NotAllowed
}

--- @module "imstb_rectpack"
local stbrp = IM_INCLUDE("imstb_rectpack.lua")

--- @module "imstb_truetype"
local stbtt = IM_INCLUDE("imstb_truetype.lua")

---------------------------------------------------------------------------------------
-- [SECTION] STYLE FUNCTIONS
---------------------------------------------------------------------------------------

--- @param a ImVec4
--- @param b ImVec4
--- @param t float
local function ImLerpV4V4F(a, b, t) return ImVec4(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, a.w + (b.w - a.w) * t) end

--- @param dst? ImGuiStyle
function ImGui.StyleColorsDark(dst)
    local style = dst and dst or ImGui.GetStyle()
    local colors = style.Colors

    colors[ImGuiCol.Text]                      = ImVec4(1.00, 1.00, 1.00, 1.00)
    colors[ImGuiCol.TextDisabled]              = ImVec4(0.58, 0.58, 0.58, 1.00)
    colors[ImGuiCol.WindowBg]                  = ImVec4(0.15, 0.15, 0.15, 1.00)
    colors[ImGuiCol.ChildBg]                   = ImVec4(0.17, 0.17, 0.17, 0.00)
    colors[ImGuiCol.PopupBg]                   = ImVec4(0.14, 0.14, 0.14, 0.94)
    colors[ImGuiCol.Border]                    = ImVec4(0.43, 0.43, 0.50, 0.50)
    colors[ImGuiCol.BorderShadow]              = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.FrameBg]                   = ImVec4(0.10, 0.10, 0.10, 1.00)
    colors[ImGuiCol.FrameBgHovered]            = ImVec4(0.19, 0.25, 0.31, 1.00)
    colors[ImGuiCol.FrameBgActive]             = ImVec4(0.21, 0.33, 0.47, 1.00)
    colors[ImGuiCol.TitleBg]                   = ImVec4(0.04, 0.04, 0.04, 1.00)
    colors[ImGuiCol.TitleBgActive]             = ImVec4(0.16, 0.29, 0.48, 1.00)
    colors[ImGuiCol.TitleBgCollapsed]          = ImVec4(0.00, 0.00, 0.00, 0.51)
    colors[ImGuiCol.MenuBarBg]                 = ImVec4(0.14, 0.14, 0.14, 1.00)
    colors[ImGuiCol.ScrollbarBg]               = ImVec4(0.02, 0.02, 0.02, 0.53)
    colors[ImGuiCol.ScrollbarGrab]             = ImVec4(0.31, 0.31, 0.31, 1.00)
    colors[ImGuiCol.ScrollbarGrabHovered]      = ImVec4(0.41, 0.41, 0.41, 1.00)
    colors[ImGuiCol.ScrollbarGrabActive]       = ImVec4(0.51, 0.51, 0.51, 1.00)
    colors[ImGuiCol.CheckMark]                 = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.CheckboxSelectedBg]        = ImLerpV4V4F(colors[ImGuiCol.FrameBg], colors[ImGuiCol.FrameBgHovered], 0.65)
    colors[ImGuiCol.SliderGrab]                = ImVec4(0.24, 0.52, 0.88, 1.00)
    colors[ImGuiCol.SliderGrabActive]          = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.Button]                    = ImVec4(0.26, 0.59, 0.98, 0.40)
    colors[ImGuiCol.ButtonHovered]             = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.ButtonActive]              = ImVec4(0.06, 0.53, 0.98, 1.00)
    colors[ImGuiCol.Header]                    = ImVec4(0.26, 0.59, 0.98, 0.31)
    colors[ImGuiCol.HeaderHovered]             = ImVec4(0.26, 0.59, 0.98, 0.80)
    colors[ImGuiCol.HeaderActive]              = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.Separator]                 = colors[ImGuiCol.Border]
    colors[ImGuiCol.SeparatorHovered]          = ImVec4(0.10, 0.40, 0.75, 0.78)
    colors[ImGuiCol.SeparatorActive]           = ImVec4(0.10, 0.40, 0.75, 1.00)
    colors[ImGuiCol.ResizeGrip]                = ImVec4(0.26, 0.59, 0.98, 0.20)
    colors[ImGuiCol.ResizeGripHovered]         = ImVec4(0.26, 0.59, 0.98, 0.67)
    colors[ImGuiCol.ResizeGripActive]          = ImVec4(0.26, 0.59, 0.98, 0.95)
    colors[ImGuiCol.InputTextCursor]           = colors[ImGuiCol.Text]
    colors[ImGuiCol.TabHovered]                = colors[ImGuiCol.HeaderHovered]
    colors[ImGuiCol.Tab]                       = ImLerpV4V4F(colors[ImGuiCol.Header],       colors[ImGuiCol.TitleBgActive], 0.80)
    colors[ImGuiCol.TabSelected]               = ImLerpV4V4F(colors[ImGuiCol.HeaderActive], colors[ImGuiCol.TitleBgActive], 0.60)
    colors[ImGuiCol.TabSelectedOverline]       = colors[ImGuiCol.HeaderActive]
    colors[ImGuiCol.TabDimmed]                 = ImLerpV4V4F(colors[ImGuiCol.Tab],          colors[ImGuiCol.TitleBg], 0.80)
    colors[ImGuiCol.TabDimmedSelected]         = ImLerpV4V4F(colors[ImGuiCol.TabSelected],  colors[ImGuiCol.TitleBg], 0.40)
    colors[ImGuiCol.TabDimmedSelectedOverline] = ImVec4(0.50, 0.50, 0.50, 0.00)
    colors[ImGuiCol.PlotLines]                 = ImVec4(0.61, 0.61, 0.61, 1.00)
    colors[ImGuiCol.PlotLinesHovered]          = ImVec4(1.00, 0.43, 0.35, 1.00)
    colors[ImGuiCol.PlotHistogram]             = ImVec4(0.90, 0.70, 0.00, 1.00)
    colors[ImGuiCol.PlotHistogramHovered]      = ImVec4(1.00, 0.60, 0.00, 1.00)
    colors[ImGuiCol.TableHeaderBg]             = ImVec4(0.28, 0.28, 0.29, 1.00)
    colors[ImGuiCol.TableBorderStrong]         = ImVec4(0.40, 0.40, 0.45, 1.00)
    colors[ImGuiCol.TableBorderLight]          = ImVec4(0.32, 0.32, 0.34, 1.00)
    colors[ImGuiCol.TableRowBg]                = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.TableRowBgAlt]             = ImVec4(1.00, 1.00, 1.00, 0.06)
    colors[ImGuiCol.TextLink]                  = colors[ImGuiCol.HeaderActive]
    colors[ImGuiCol.TextSelectedBg]            = ImVec4(0.26, 0.59, 0.98, 0.35)
    colors[ImGuiCol.TreeLines]                 = colors[ImGuiCol.Border]
    colors[ImGuiCol.DragDropTarget]            = ImVec4(1.00, 1.00, 0.00, 0.90)
    colors[ImGuiCol.DragDropTargetBg]          = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.UnsavedMarker]             = ImVec4(1.00, 1.00, 1.00, 1.00)
    colors[ImGuiCol.NavCursor]                 = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.NavWindowingHighlight]     = ImVec4(1.00, 1.00, 1.00, 0.70)
    colors[ImGuiCol.NavWindowingDimBg]         = ImVec4(0.80, 0.80, 0.80, 0.20)
    colors[ImGuiCol.ModalWindowDimBg]          = ImVec4(0.80, 0.80, 0.80, 0.35)
end

--- @param dst? ImGuiStyle
function ImGui.StyleColorsClassic(dst)
    local style = dst and dst or ImGui.GetStyle()
    local colors = style.Colors

    colors[ImGuiCol.Text]                      = ImVec4(0.90, 0.90, 0.90, 1.00)
    colors[ImGuiCol.TextDisabled]              = ImVec4(0.60, 0.60, 0.60, 1.00)
    colors[ImGuiCol.WindowBg]                  = ImVec4(0.00, 0.00, 0.00, 0.85)
    colors[ImGuiCol.ChildBg]                   = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.PopupBg]                   = ImVec4(0.11, 0.11, 0.14, 0.92)
    colors[ImGuiCol.Border]                    = ImVec4(0.50, 0.50, 0.50, 0.50)
    colors[ImGuiCol.BorderShadow]              = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.FrameBg]                   = ImVec4(0.43, 0.43, 0.43, 0.39)
    colors[ImGuiCol.FrameBgHovered]            = ImVec4(0.47, 0.47, 0.69, 0.40)
    colors[ImGuiCol.FrameBgActive]             = ImVec4(0.42, 0.41, 0.64, 0.69)
    colors[ImGuiCol.TitleBg]                   = ImVec4(0.27, 0.27, 0.54, 0.83)
    colors[ImGuiCol.TitleBgActive]             = ImVec4(0.32, 0.32, 0.63, 0.87)
    colors[ImGuiCol.TitleBgCollapsed]          = ImVec4(0.40, 0.40, 0.80, 0.20)
    colors[ImGuiCol.MenuBarBg]                 = ImVec4(0.40, 0.40, 0.55, 0.80)
    colors[ImGuiCol.ScrollbarBg]               = ImVec4(0.20, 0.25, 0.30, 0.60)
    colors[ImGuiCol.ScrollbarGrab]             = ImVec4(0.40, 0.40, 0.80, 0.30)
    colors[ImGuiCol.ScrollbarGrabHovered]      = ImVec4(0.40, 0.40, 0.80, 0.40)
    colors[ImGuiCol.ScrollbarGrabActive]       = ImVec4(0.41, 0.39, 0.80, 0.60)
    colors[ImGuiCol.CheckMark]                 = ImVec4(0.90, 0.90, 0.90, 0.50)
    colors[ImGuiCol.CheckboxSelectedBg]        = ImLerpV4V4F(colors[ImGuiCol.FrameBg], colors[ImGuiCol.FrameBgActive], 0.65)
    colors[ImGuiCol.SliderGrab]                = ImVec4(1.00, 1.00, 1.00, 0.30)
    colors[ImGuiCol.SliderGrabActive]          = ImVec4(0.41, 0.39, 0.80, 0.60)
    colors[ImGuiCol.Button]                    = ImVec4(0.35, 0.40, 0.61, 0.62)
    colors[ImGuiCol.ButtonHovered]             = ImVec4(0.40, 0.48, 0.71, 0.79)
    colors[ImGuiCol.ButtonActive]              = ImVec4(0.46, 0.54, 0.80, 1.00)
    colors[ImGuiCol.Header]                    = ImVec4(0.40, 0.40, 0.90, 0.45)
    colors[ImGuiCol.HeaderHovered]             = ImVec4(0.45, 0.45, 0.90, 0.80)
    colors[ImGuiCol.HeaderActive]              = ImVec4(0.53, 0.53, 0.87, 0.80)
    colors[ImGuiCol.Separator]                 = ImVec4(0.50, 0.50, 0.50, 0.60)
    colors[ImGuiCol.SeparatorHovered]          = ImVec4(0.60, 0.60, 0.70, 1.00)
    colors[ImGuiCol.SeparatorActive]           = ImVec4(0.70, 0.70, 0.90, 1.00)
    colors[ImGuiCol.ResizeGrip]                = ImVec4(1.00, 1.00, 1.00, 0.10)
    colors[ImGuiCol.ResizeGripHovered]         = ImVec4(0.78, 0.82, 1.00, 0.60)
    colors[ImGuiCol.ResizeGripActive]          = ImVec4(0.78, 0.82, 1.00, 0.90)
    colors[ImGuiCol.InputTextCursor]           = colors[ImGuiCol.Text]
    colors[ImGuiCol.TabHovered]                = colors[ImGuiCol.HeaderHovered]
    colors[ImGuiCol.Tab]                       = ImLerpV4V4F(colors[ImGuiCol.Header],       colors[ImGuiCol.TitleBgActive], 0.80)
    colors[ImGuiCol.TabSelected]               = ImLerpV4V4F(colors[ImGuiCol.HeaderActive], colors[ImGuiCol.TitleBgActive], 0.60)
    colors[ImGuiCol.TabSelectedOverline]       = colors[ImGuiCol.HeaderActive]
    colors[ImGuiCol.TabDimmed]                 = ImLerpV4V4F(colors[ImGuiCol.Tab],          colors[ImGuiCol.TitleBg], 0.80)
    colors[ImGuiCol.TabDimmedSelected]         = ImLerpV4V4F(colors[ImGuiCol.TabSelected],  colors[ImGuiCol.TitleBg], 0.40)
    colors[ImGuiCol.TabDimmedSelectedOverline] = ImVec4(0.53, 0.53, 0.87, 0.00)
    colors[ImGuiCol.PlotLines]                 = ImVec4(1.00, 1.00, 1.00, 1.00)
    colors[ImGuiCol.PlotLinesHovered]          = ImVec4(0.90, 0.70, 0.00, 1.00)
    colors[ImGuiCol.PlotHistogram]             = ImVec4(0.90, 0.70, 0.00, 1.00)
    colors[ImGuiCol.PlotHistogramHovered]      = ImVec4(1.00, 0.60, 0.00, 1.00)
    colors[ImGuiCol.TableHeaderBg]             = ImVec4(0.27, 0.27, 0.38, 1.00)
    colors[ImGuiCol.TableBorderStrong]         = ImVec4(0.31, 0.31, 0.45, 1.00)
    colors[ImGuiCol.TableBorderLight]          = ImVec4(0.26, 0.26, 0.28, 1.00)
    colors[ImGuiCol.TableRowBg]                = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.TableRowBgAlt]             = ImVec4(1.00, 1.00, 1.00, 0.07)
    colors[ImGuiCol.TextLink]                  = colors[ImGuiCol.HeaderActive]
    colors[ImGuiCol.TextSelectedBg]            = ImVec4(0.00, 0.00, 1.00, 0.35)
    colors[ImGuiCol.TreeLines]                 = colors[ImGuiCol.Border]
    colors[ImGuiCol.DragDropTarget]            = ImVec4(1.00, 1.00, 0.00, 0.90)
    colors[ImGuiCol.DragDropTargetBg]          = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.UnsavedMarker]             = ImVec4(0.90, 0.90, 0.90, 1.00)
    colors[ImGuiCol.NavCursor]                 = colors[ImGuiCol.HeaderHovered]
    colors[ImGuiCol.NavWindowingHighlight]     = ImVec4(1.00, 1.00, 1.00, 0.70)
    colors[ImGuiCol.NavWindowingDimBg]         = ImVec4(0.80, 0.80, 0.80, 0.20)
    colors[ImGuiCol.ModalWindowDimBg]          = ImVec4(0.20, 0.20, 0.20, 0.35)
end

-- Those light colors are better suited with a thicker font than the default one + FrameBorder
--- @param dst? ImGuiStyle
function ImGui.StyleColorsLight(dst)
    local style = dst and dst or ImGui.GetStyle()
    local colors = style.Colors

    colors[ImGuiCol.Text]                      = ImVec4(0.00, 0.00, 0.00, 1.00)
    colors[ImGuiCol.TextDisabled]              = ImVec4(0.60, 0.60, 0.60, 1.00)
    colors[ImGuiCol.WindowBg]                  = ImVec4(0.94, 0.94, 0.94, 1.00)
    colors[ImGuiCol.ChildBg]                   = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.PopupBg]                   = ImVec4(1.00, 1.00, 1.00, 0.98)
    colors[ImGuiCol.Border]                    = ImVec4(0.00, 0.00, 0.00, 0.30)
    colors[ImGuiCol.BorderShadow]              = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.FrameBg]                   = ImVec4(1.00, 1.00, 1.00, 1.00)
    colors[ImGuiCol.FrameBgHovered]            = ImVec4(0.26, 0.59, 0.98, 0.40)
    colors[ImGuiCol.FrameBgActive]             = ImVec4(0.26, 0.59, 0.98, 0.67)
    colors[ImGuiCol.TitleBg]                   = ImVec4(0.82, 0.82, 0.82, 1.00)
    colors[ImGuiCol.TitleBgActive]             = ImVec4(1.00, 1.00, 1.00, 1.00)
    colors[ImGuiCol.TitleBgCollapsed]          = ImVec4(1.00, 1.00, 1.00, 0.43)
    colors[ImGuiCol.MenuBarBg]                 = ImVec4(0.86, 0.86, 0.86, 1.00)
    colors[ImGuiCol.ScrollbarBg]               = ImVec4(0.98, 0.98, 0.98, 0.53)
    colors[ImGuiCol.ScrollbarGrab]             = ImVec4(0.69, 0.69, 0.69, 0.80)
    colors[ImGuiCol.ScrollbarGrabHovered]      = ImVec4(0.49, 0.49, 0.49, 0.80)
    colors[ImGuiCol.ScrollbarGrabActive]       = ImVec4(0.49, 0.49, 0.49, 1.00)
    colors[ImGuiCol.CheckMark]                 = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.CheckboxSelectedBg]        = ImVec4(0.95, 0.97, 1.00, 1.00)
    colors[ImGuiCol.SliderGrab]                = ImVec4(0.26, 0.59, 0.98, 0.78)
    colors[ImGuiCol.SliderGrabActive]          = ImVec4(0.46, 0.54, 0.80, 0.60)
    colors[ImGuiCol.Button]                    = ImVec4(0.26, 0.59, 0.98, 0.40)
    colors[ImGuiCol.ButtonHovered]             = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.ButtonActive]              = ImVec4(0.06, 0.53, 0.98, 1.00)
    colors[ImGuiCol.Header]                    = ImVec4(0.26, 0.59, 0.98, 0.31)
    colors[ImGuiCol.HeaderHovered]             = ImVec4(0.26, 0.59, 0.98, 0.80)
    colors[ImGuiCol.HeaderActive]              = ImVec4(0.26, 0.59, 0.98, 1.00)
    colors[ImGuiCol.Separator]                 = ImVec4(0.39, 0.39, 0.39, 0.62)
    colors[ImGuiCol.SeparatorHovered]          = ImVec4(0.14, 0.44, 0.80, 0.78)
    colors[ImGuiCol.SeparatorActive]           = ImVec4(0.14, 0.44, 0.80, 1.00)
    colors[ImGuiCol.ResizeGrip]                = ImVec4(0.35, 0.35, 0.35, 0.17)
    colors[ImGuiCol.ResizeGripHovered]         = ImVec4(0.26, 0.59, 0.98, 0.67)
    colors[ImGuiCol.ResizeGripActive]          = ImVec4(0.26, 0.59, 0.98, 0.95)
    colors[ImGuiCol.InputTextCursor]           = colors[ImGuiCol.Text]
    colors[ImGuiCol.TabHovered]                = colors[ImGuiCol.HeaderHovered]
    colors[ImGuiCol.Tab]                       = ImLerpV4V4F(colors[ImGuiCol.Header],       colors[ImGuiCol.TitleBgActive], 0.90)
    colors[ImGuiCol.TabSelected]               = ImLerpV4V4F(colors[ImGuiCol.HeaderActive], colors[ImGuiCol.TitleBgActive], 0.60)
    colors[ImGuiCol.TabSelectedOverline]       = colors[ImGuiCol.HeaderActive]
    colors[ImGuiCol.TabDimmed]                 = ImLerpV4V4F(colors[ImGuiCol.Tab],          colors[ImGuiCol.TitleBg], 0.80)
    colors[ImGuiCol.TabDimmedSelected]         = ImLerpV4V4F(colors[ImGuiCol.TabSelected],  colors[ImGuiCol.TitleBg], 0.40)
    colors[ImGuiCol.TabDimmedSelectedOverline] = ImVec4(0.26, 0.59, 1.00, 0.00)
    colors[ImGuiCol.PlotLines]                 = ImVec4(0.39, 0.39, 0.39, 1.00)
    colors[ImGuiCol.PlotLinesHovered]          = ImVec4(1.00, 0.43, 0.35, 1.00)
    colors[ImGuiCol.PlotHistogram]             = ImVec4(0.90, 0.70, 0.00, 1.00)
    colors[ImGuiCol.PlotHistogramHovered]      = ImVec4(1.00, 0.45, 0.00, 1.00)
    colors[ImGuiCol.TableHeaderBg]             = ImVec4(0.78, 0.87, 0.98, 1.00)
    colors[ImGuiCol.TableBorderStrong]         = ImVec4(0.57, 0.57, 0.64, 1.00)
    colors[ImGuiCol.TableBorderLight]          = ImVec4(0.68, 0.68, 0.74, 1.00)
    colors[ImGuiCol.TableRowBg]                = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.TableRowBgAlt]             = ImVec4(0.30, 0.30, 0.30, 0.09)
    colors[ImGuiCol.TextLink]                  = colors[ImGuiCol.HeaderActive]
    colors[ImGuiCol.TextSelectedBg]            = ImVec4(0.26, 0.59, 0.98, 0.35)
    colors[ImGuiCol.TreeLines]                 = colors[ImGuiCol.Border]
    colors[ImGuiCol.DragDropTarget]            = ImVec4(0.26, 0.59, 0.98, 0.95)
    colors[ImGuiCol.DragDropTargetBg]          = ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[ImGuiCol.UnsavedMarker]             = ImVec4(0.00, 0.00, 0.00, 1.00)
    colors[ImGuiCol.NavCursor]                 = colors[ImGuiCol.HeaderHovered]
    colors[ImGuiCol.NavWindowingHighlight]     = ImVec4(0.70, 0.70, 0.70, 0.70)
    colors[ImGuiCol.NavWindowingDimBg]         = ImVec4(0.20, 0.20, 0.20, 0.20)
    colors[ImGuiCol.ModalWindowDimBg]          = ImVec4(0.20, 0.20, 0.20, 0.35)
end

--- @param draw_list      ImDrawList
--- @param vert_start_idx int
--- @param vert_end_idx   int
--- @param gradient_p0    ImVec2
--- @param gradient_p1    ImVec2
--- @param col0           ImU32
--- @param col1           ImU32
function ImGui.ShadeVertsLinearColorGradientKeepAlpha(draw_list, vert_start_idx, vert_end_idx, gradient_p0, gradient_p1, col0, col1)
    local gradient_p0_x, gradient_p0_y = gradient_p0[1], gradient_p0[2]
    local gradient_x, gradient_y = ImVec2_SubVA(gradient_p1, gradient_p0_x, gradient_p0_y)
    local gradient_inv_length2 = 1.0 / (gradient_x * gradient_x + gradient_y * gradient_y)

    local col0_r = bit.band(bit.rshift(col0, IM_COL32_R_SHIFT), 0xFF)
    local col0_g = bit.band(bit.rshift(col0, IM_COL32_G_SHIFT), 0xFF)
    local col0_b = bit.band(bit.rshift(col0, IM_COL32_B_SHIFT), 0xFF)

    local col_delta_r = bit.band(bit.rshift(col1, IM_COL32_R_SHIFT), 0xFF) - col0_r
    local col_delta_g = bit.band(bit.rshift(col1, IM_COL32_G_SHIFT), 0xFF) - col0_g
    local col_delta_b = bit.band(bit.rshift(col1, IM_COL32_B_SHIFT), 0xFF) - col0_b

    for vert_idx = vert_start_idx, vert_end_idx - 1 do
        local vert = draw_list.VtxBuffer.Data[vert_idx]

        local pos_x, pos_y = ImVec2_SubVA(vert[1], gradient_p0_x, gradient_p0_y)
        local d = pos_x * gradient_x + pos_y * gradient_y
        local t = ImClamp(d * gradient_inv_length2, 0.0, 1.0)

        local r = math.floor(col0_r + col_delta_r * t)
        local g = math.floor(col0_g + col_delta_g * t)
        local b = math.floor(col0_b + col_delta_b * t)

        vert[3] = bit.bor(bit.lshift(r, IM_COL32_R_SHIFT), bit.lshift(g, IM_COL32_G_SHIFT), bit.lshift(b, IM_COL32_B_SHIFT), bit.band(vert[3], IM_COL32_A_MASK))
    end
end

-- Distribute UV over (a, b) rectangle
--- @param draw_list      ImDrawList
--- @param vert_start_idx int
--- @param vert_end_idx   int
--- @param a              ImVec2
--- @param b              ImVec2
--- @param uv_a           ImVec2
--- @param uv_b           ImVec2
--- @param clamp          bool
function ImGui.ShadeVertsLinearUV(draw_list, vert_start_idx, vert_end_idx, a, b, uv_a, uv_b, clamp)
    local size = b - a
    local uv_size = uv_b - uv_a
    local scale = ImVec2(
        (size.x ~= 0.0) and (uv_size.x / size.x) or 0.0,
        (size.y ~= 0.0) and (uv_size.y / size.y) or 0.0
    )

    local vertex
    local verts = draw_list.VtxBuffer.Data
    if clamp then
        local min = ImMin(uv_a, uv_b)
        local max = ImMax(uv_a, uv_b)
        for vert_idx = vert_start_idx, vert_end_idx - 1 do
            vertex = verts[vert_idx]
            ImVec2_Copy(vertex[2], ImClamp(uv_a + ImMul(vertex[1] - a, scale), min, max))
        end
    else
        for vert_idx = vert_start_idx, vert_end_idx - 1 do
            vertex = verts[vert_idx]
            ImVec2_Copy(vertex[2], uv_a + ImMul(vertex[1] - a, scale))
        end
    end
end

--- Forward Declarations
local ImFontAtlasTextureAdd
local ImFontAtlasTextureGrow
local ImFontAtlasTextureGetSizeEstimate
local ImFontAtlasTextureBlockCopy
local ImFontAtlasTextureBlockConvert
local ImFontAtlasTextureBlockPostProcess
local ImFontAtlasTextureBlockPostProcessMultiply
local ImFontAtlasTextureBlockQueueUpload
local ImFontAtlasTextureCompact
local ImFontAtlasPackInit
local ImFontAtlasPackAddRect
local ImFontAtlasPackGetRect
local ImFontAtlasPackGetRectSafe
local ImFontAtlasBakedAdd
local ImFontAtlasBakedAddFontGlyph
local ImFontAtlasBakedAddFontGlyphAdvancedX
local ImFontAtlasBakedDiscard
local ImFontAtlasBakedGetOrAdd
local ImFontAtlasBakedGetId
local ImFontAtlasBakedGetClosestMatch
local ImFontAtlasBuildInit
local ImFontAtlasBuildSetTexture
local ImFontAtlasBuildUpdateTexDataLines
local ImFontAtlasBuildUpdateTexDataBasic
local ImFontAtlasBuildSetupFontLoader
local ImFontAtlasBuildSetupFontSpecialGlyphs
local ImFontAtlasBuildSetupFontBakedBlanks
local ImFontAtlasBuildSetupFontBakedEllipsis
local ImFontAtlasBuildSetupFontBakedFallback
local ImFontAtlasBuildDestroy
local ImFontAtlasBuildAcceptCodepointForSource
local ImFontAtlasBuildNotifySetFont
local ImFontAtlasBuildRenderBitmapFromString
local ImFontAtlasFontSourceInit
local ImFontAtlasFontSourceAddToFont
local ImFontAtlasFontDestroySourceData
local ImFontAtlasFontDestroyOutput

local ImFontBaked_BuildGrowIndex
local ImFontBaked_BuildLoadGlyph

local ImTextInitClassifiers
local ImTextClassifierGet
local ImTextClassifierClear
local ImTextClassifierSetCharClass
local ImTextClassifierSetCharClassFromStr

local ImTextureDataGetFormatBytesPerPixel

function IM_FONT_ATLAS:Clear()
    IMGUI_DEBUG_LOG_FONT("[font] ImFontAtlas:Clear()")
    local backup_renderer_has_textures = self.RendererHasTextures
    self.RendererHasTextures = false
    self:ClearFonts()
    self:ClearTexData()
    self.RendererHasTextures = backup_renderer_has_textures
end

function IM_FONT_ATLAS:SetFontLoader(font_loader)
    ImFontAtlasBuildSetupFontLoader(self, font_loader)
end

function IM_FONT_ATLAS:ClearInputData()
    IM_ASSERT(not self.Locked, "Cannot modify a locked ImFontAtlas!")

    for _, font in self.Fonts:iter() do
        ImFontAtlasFontDestroyOutput(self, font)
    end
    for _, font_cfg in self.Sources:iter() do
        ImFontAtlasFontDestroySourceData(self, font_cfg)
    end
    for _, font in self.Fonts:iter() do
        font.Sources:clear()
        font.Flags = bit.bor(font.Flags, ImFontFlags.NoLoadGlyphs)
    end
    self.Sources:clear()
end

function IM_FONT_ATLAS:ClearTexData()
    IM_ASSERT(not self.Locked, "Cannot modify a locked ImFontAtlas!")
    IM_ASSERT(self.RendererHasTextures == false, "Not supported for dynamic atlases, but you may call Clear().")

    for _, tex in self.TexList:iter() do
        tex:DestroyPixels()
    end
end

function IM_FONT_ATLAS:CompactCache()
    ImFontAtlasTextureCompact(self)
end

function IM_FONT_ATLAS:ClearFonts()
    IMGUI_DEBUG_LOG_FONT("[font] ImFontAtlas:ClearFonts()")
    IM_ASSERT(not self.Locked, "Cannot modify a locked ImFontAtlas!")

    for _, font in self.Fonts:iter() do
        ImFontAtlasBuildNotifySetFont(self, font, nil)
    end

    ImFontAtlasBuildDestroy(self)
    self:ClearInputData()
    self.Fonts:clear_delete()
    self.TexIsBuilt = false

    for _, shared_data in self.DrawListSharedDatas:iter() do
        if shared_data.FontAtlas == self then
            shared_data.Font = nil
            shared_data.FontSize = 0.0
            shared_data.FontScale = 0.0
        end
    end
end

--- @param tex ImTextureData
function ImTextureDataUpdateNewFrame(tex)
    local remove_from_list = false
    if tex.Status == ImTextureStatus.OK then
        tex.Updates:resize(0)
        tex.UpdateRect.x = 65535 tex.UpdateRect.y = 65535
        tex.UpdateRect.w = 0     tex.UpdateRect.h = 0
    end

    if (tex.WantDestroyNextFrame and tex.Status ~= ImTextureStatus.Destroyed and tex.Status ~= ImTextureStatus.WantDestroy) then
        IM_ASSERT(tex.Status == ImTextureStatus.OK or tex.Status == ImTextureStatus.WantCreate or tex.Status == ImTextureStatus.WantUpdates)
        tex.Status = ImTextureStatus.WantDestroy
    end

    if (tex.Status == ImTextureStatus.WantDestroy and tex.TexID == ImTextureID_Invalid and tex.BackendUserData == nil and tex.QueueUserData == nil) then
        tex.Status = ImTextureStatus.Destroyed
    end

    if (tex.Status == ImTextureStatus.Destroyed) then
        IM_ASSERT(tex.TexID == ImTextureID_Invalid and tex.BackendUserData == nil, "Backend set texture Status to Destroyed but did not clear TexID/BackendUserData!")
        IM_ASSERT(tex.QueueUserData == nil, "Texture queue set Status to Destroyed but did not clear QueueUserData!")
        if (tex.WantDestroyNextFrame) then
            remove_from_list = true
        else
            tex.Status = ImTextureStatus.WantCreate
        end
    end

    if (tex.Status == ImTextureStatus.WantDestroy) then
        tex.UnusedFrames = tex.UnusedFrames + 1
    end

    return remove_from_list
end

--- @param atlas                 ImFontAtlas
--- @param frame_count           int
--- @param renderer_has_textures any
function ImFontAtlasUpdateNewFrame(atlas, frame_count, renderer_has_textures)
    IM_ASSERT(atlas.Builder == nil or atlas.Builder.FrameCount < frame_count)
    atlas.RendererHasTextures = renderer_has_textures

    local tex_n = 1
    while tex_n <= atlas.TexList.Size do
        local tex = atlas.TexList.Data[tex_n]

        if (tex.Status == ImTextureStatus.WantCreate and atlas.RendererHasTextures) then
            IM_ASSERT(tex.TexID == ImTextureID_Invalid and tex.BackendUserData == nil, "Backend set texture's TexID/BackendUserData but did not update Status to OK.")
        end

        local remove_from_list = ImTextureDataUpdateNewFrame(tex)

        if remove_from_list then
            IM_ASSERT(atlas.TexData ~= tex)
            tex:DestroyPixels()
            atlas.TexList:erase(tex_n)
            tex_n = tex_n - 1
        end

        tex_n = tex_n + 1
    end

    if (atlas.RendererHasTextures) then
        atlas.TexIsBuilt = true
        if (atlas.Builder == nil) then
            ImFontAtlasBuildMain(atlas)
        end
    end

    if (not atlas.RendererHasTextures) then
        IM_ASSERT_USER_ERROR(atlas.TexIsBuilt, "Backend does not support ImGuiBackendFlags.RendererHasTextures, and font atlas is not built! Update backend OR make sure you called ImGui_ImplXXXX_NewFrame() function for renderer backend, which should call io.Fonts->GetTexDataAsRGBA32() / GetTexDataAsAlpha8().")
    end
    if (atlas.TexIsBuilt and atlas.Builder.PreloadedAllGlyphsRanges) then
        IM_ASSERT_USER_ERROR(atlas.RendererHasTextures == false, "Called ImFontAtlas::Build() before ImGuiBackendFlags.RendererHasTextures got set! With new backends: you don't need to call Build().")
    end

    local builder = atlas.Builder
    builder.FrameCount = frame_count
    for _, font in atlas.Fonts:iter() do
        font.LastBaked = nil
    end

    if builder.BakedDiscardedCount > 0 then
        local dst_n = 1

        for src_n = 1, builder.BakedPool.Size do
            local p_src = builder.BakedPool.Data[src_n]
            if p_src.WantDestroy then
                goto __CONTINUE__
            end

            local p_dst = builder.BakedPool.Data[dst_n]
            dst_n = dst_n + 1
            if p_dst == p_src then
                goto __CONTINUE__
            end

            builder.BakedPool.Data[dst_n - 1] = p_src
            builder.BakedMap[p_src.BakedId] = p_src

            :: __CONTINUE__ ::
        end

        IM_ASSERT(dst_n - 1 + builder.BakedDiscardedCount == builder.BakedPool.Size)

        builder.BakedPool.Size = builder.BakedPool.Size - builder.BakedDiscardedCount
        builder.BakedDiscardedCount = 0
    end
end

--- @param src_pixels      unsigned_char[]
--- @param src_fmt         ImTextureFormat
--- @param src_pitch       int
--- @param dst_pixels      unsigned_char[]
--- @param dst_pixels_base int
--- @param dst_fmt         ImTextureFormat
--- @param dst_pitch       int
--- @param w               int
--- @param h               int
function ImFontAtlasTextureBlockConvert(src_pixels, src_fmt, src_pitch, dst_pixels, dst_pixels_base, dst_fmt, dst_pitch, w, h)
    IM_ASSERT(src_pixels ~= nil and dst_pixels ~= nil)
    local src_pixels_base = 1
    if src_fmt == dst_fmt then
        local line_sz = w * ImTextureDataGetFormatBytesPerPixel(src_fmt)
        for ny = h, 1, -1 do
            ImStd.memmove(dst_pixels, dst_pixels_base, src_pixels, src_pixels_base, line_sz)

            src_pixels_base = src_pixels_base + src_pitch
            dst_pixels_base = dst_pixels_base + dst_pitch
        end
    elseif src_fmt == ImTextureFormat.Alpha8 and dst_fmt == ImTextureFormat.RGBA32 then
        for ny = h, 1, -1 do
            for nx = w, 1, -1 do
                local alpha = src_pixels[src_pixels_base + 0]
                src_pixels_base = src_pixels_base + 1

                IM_BUF_WRITE_U32(dst_pixels, dst_pixels_base, IM_COL32(255, 255, 255, alpha))
                dst_pixels_base = dst_pixels_base + 4
            end

            src_pixels_base = src_pixels_base + (src_pitch - w)
            dst_pixels_base = dst_pixels_base + (dst_pitch - w * 4)
        end
    elseif src_fmt == ImTextureFormat.RGBA32 and dst_fmt == ImTextureFormat.Alpha8 then
        for ny = h, 1, -1 do
            for nx = w, 1, -1 do
                local alpha = src_pixels[src_pixels_base + 3]
                src_pixels_base = src_pixels_base + 4

                dst_pixels[dst_pixels_base + 0] = alpha
                dst_pixels_base = dst_pixels_base + 1
            end

            src_pixels_base = src_pixels_base + (src_pitch - w * 4)
            dst_pixels_base = dst_pixels_base + (dst_pitch - w)
        end
    else
        IM_ASSERT(false)
    end
end

--- @param data ImFontAtlasPostProcessData
function ImFontAtlasTextureBlockPostProcess(data)
    if data.FontSrc.RasterizerMultiply ~= 1.0 then
        ImFontAtlasTextureBlockPostProcessMultiply(data, data.FontSrc.RasterizerMultiply)
    end
end

--- @param data            ImFontAtlasPostProcessData
--- @param multiply_factor float
function ImFontAtlasTextureBlockPostProcessMultiply(data, multiply_factor)
    local pixels, pixels_base = data.Pixels, data._PixelsBase
    local pitch = data.Pitch
    if data.Format == ImTextureFormat.Alpha8 then
        for ny = data.Height, 1, -1 do
            local p = pixels_base
            for nx = data.Width, 1, -1 do
                local v = ImMin(ImFloor(pixels[p + 0] * multiply_factor), 255)
                pixels[p + 0] = v

                p = p + 1
            end

            pixels_base = pixels_base + pitch
        end
    elseif data.Format == ImTextureFormat.RGBA32 then
        for ny = data.Height, 1, -1 do
            local p = pixels_base
            for nx = data.Width, 1, -1 do
                local a = ImMin(ImFloor(pixels[p + 3] * multiply_factor), 255)

                IM_BUF_WRITE_U32(pixels, p, IM_COL32(pixels[p + 0], pixels[p + 1], pixels[p + 2], a))

                p = p + 4
            end

            pixels_base = pixels_base + pitch
        end
    else
        IM_ASSERT(false)
    end
end

--- @param src_tex ImTextureData
--- @param src_x   int
--- @param src_y   int
--- @param dst_tex ImTextureData
--- @param dst_x   int
--- @param dst_y   int
--- @param w       int
--- @param h       int
function ImFontAtlasTextureBlockCopy(src_tex, src_x, src_y, dst_tex, dst_x, dst_y, w, h)
    IM_ASSERT(src_tex.Pixels ~= nil and dst_tex.Pixels ~= nil)
    IM_ASSERT(src_tex.Format == dst_tex.Format)
    IM_ASSERT(src_x >= 0 and src_x + w <= src_tex.Width)
    IM_ASSERT(src_y >= 0 and src_y + h <= src_tex.Height)
    IM_ASSERT(dst_x >= 0 and dst_x + w <= dst_tex.Width)
    IM_ASSERT(dst_y >= 0 and dst_y + h <= dst_tex.Height)
    for y = 0, h - 1 do
        local dst, dst_base = dst_tex:GetPixelsAt(dst_x, dst_y + y)
        local src, src_base = src_tex:GetPixelsAt(src_x, src_y + y)
        ImStd.memmove(dst, dst_base, src, src_base, w * dst_tex.BytesPerPixel)
    end
end

--- @param tex   ImTextureData
--- @param x     int
--- @param y     int
--- @param w     int
--- @param h     int
local function ImTextureDataQueueUpload(tex, x, y, w, h)
    IM_ASSERT(tex.Status ~= ImTextureStatus.WantDestroy and tex.Status ~= ImTextureStatus.Destroyed)
    IM_ASSERT(x >= 0 and x <= 0xFFFF and y >= 0 and y <= 0xFFFF and w >= 0 and x + w <= 0x10000 and h >= 0 and y + h <= 0x10000)

    local req = ImTextureRect(x, y, w, h) -- (unsigned short)
    local new_x1 = ImMax(tex.UpdateRect.w == 0 and 0 or tex.UpdateRect.x + tex.UpdateRect.w, req.x + req.w)
    local new_y1 = ImMax(tex.UpdateRect.h == 0 and 0 or tex.UpdateRect.y + tex.UpdateRect.h, req.y + req.h)
    tex.UpdateRect.x = ImMin(tex.UpdateRect.x, req.x)
    tex.UpdateRect.y = ImMin(tex.UpdateRect.y, req.y)
    tex.UpdateRect.w = (new_x1 - tex.UpdateRect.x) -- (unsigned short)
    tex.UpdateRect.h = (new_y1 - tex.UpdateRect.y) -- (unsigned short)
    tex.UsedRect.x = ImMin(tex.UsedRect.x, req.x)
    tex.UsedRect.y = ImMin(tex.UsedRect.y, req.y)
    tex.UsedRect.w = (ImMax(tex.UsedRect.x + tex.UsedRect.w, req.x + req.w) - tex.UsedRect.x) -- (unsigned short)
    tex.UsedRect.h = (ImMax(tex.UsedRect.y + tex.UsedRect.h, req.y + req.h) - tex.UsedRect.y) -- (unsigned short)

    if (tex.Status == ImTextureStatus.OK or tex.Status == ImTextureStatus.WantUpdates) then
        tex.Status = ImTextureStatus.WantUpdates
        tex.Updates:push_back(req)
    end
end

--- @param atlas ImFontAtlas
--- @param tex   ImTextureData
--- @param x     int
--- @param y     int
--- @param w     int
--- @param h     int
function ImFontAtlasTextureBlockQueueUpload(atlas, tex, x, y, w, h)
    ImTextureDataQueueUpload(tex, x, y, w, h)
    atlas.TexIsBuilt = false
end

--- @param atlas      ImFontAtlas
--- @param baked      ImFontBaked
--- @param src        ImFontConfig
--- @param glyph      ImFontGlyph
--- @param r          ImTextureRect
--- @param src_pixels unsigned_char[]
--- @param src_fmt    ImTextureFormat
--- @param src_pitch  int
local function ImFontAtlasBakedSetFontGlyphBitmap(atlas, baked, src, glyph, r, src_pixels, src_fmt, src_pitch)
    local tex = atlas.TexData
    IM_ASSERT(r.x + r.w <= tex.Width and r.y + r.h <= tex.Height)
    local out_p, out_p_base = tex:GetPixelsAt(r.x, r.y)
    IM_ASSERT(out_p ~= nil)
    ImFontAtlasTextureBlockConvert(src_pixels, src_fmt, src_pitch, out_p, out_p_base, tex.Format, tex:GetPitch(), r.w, r.h)
    local pp_data = ImFontAtlasPostProcessData(atlas, baked.OwnerFont, src, baked, glyph, out_p, out_p_base, tex.Format, tex:GetPitch(), r.w, r.h)
    ImFontAtlasTextureBlockPostProcess(pp_data)
    ImFontAtlasTextureBlockQueueUpload(atlas, tex, r.x, r.y, r.w, r.h)
end

local function ImFontAtlasBuildGetOversampleFactors(src, baked)
    local raster_size = baked.Size * baked.RasterizerDensity * src.RasterizerDensity
    local out_oversample_h
    if src.OversampleH ~= 0 then
        out_oversample_h = src.OversampleH
    elseif raster_size > 36.0 or src.PixelSnapH then
        out_oversample_h = 1
    else
        out_oversample_h = 2
    end
    local out_oversample_v = (src.OversampleV ~= 0) and src.OversampleV or 1
    return out_oversample_h, out_oversample_v
end

local function ImFontAtlasBuildDiscardBakes(atlas, unused_frames)
    local builder = atlas.Builder

    for baked_n = 1, builder.BakedPool.Size do
        local baked = builder.BakedPool[baked_n]
        if (baked.LastUsedFrame + unused_frames > atlas.Builder.FrameCount) then
            goto __CONTINUE__
        end

        if (baked.WantDestroy or (bit.band(baked.OwnerFont.Flags, ImFontFlags.LockBakedSizes) ~= 0)) then
            goto __CONTINUE__
        end

        ImFontAtlasBakedDiscard(atlas, baked.OwnerFont, baked)

        :: __CONTINUE__ ::
    end
end

--- @param atlas ImFontAtlas
--- @param data  ImDrawListSharedData
function ImFontAtlasAddDrawListSharedData(atlas, data)
    IM_ASSERT(not atlas.DrawListSharedDatas:contains(data))
    atlas.DrawListSharedDatas:push_back(data)
end

--- @param atlas ImFontAtlas
--- @param data  ImDrawListSharedData
function ImFontAtlasRemoveDrawListSharedData(atlas, data)
    IM_ASSERT(atlas.DrawListSharedDatas:contains(data))
    atlas.DrawListSharedDatas:find_erase(data)
end

--- @param atlas ImFontAtlas
--- @param w     int
--- @param h     int
local function ImFontAtlasTextureRepack(atlas, w, h)
    local builder = atlas.Builder
    builder.LockDisableResize = true

    local old_tex = atlas.TexData
    local new_tex = ImFontAtlasTextureAdd(atlas, w, h)
    new_tex.UseColors = old_tex.UseColors

    IMGUI_DEBUG_LOG_FONT("[font] Texture #%03d: resize+repack %dx%d => Texture #%03d: %dx%d", old_tex.UniqueID, old_tex.Width, old_tex.Height, new_tex.UniqueID, new_tex.Width, new_tex.Height)

    ImFontAtlasPackInit(atlas)
    local old_rects = ImVector()
    local old_index = ImVector()
    ImVector_Copy(old_index, builder.RectsIndex)
    old_rects:swap(builder.Rects)

    for index_n, index_entry in builder.RectsIndex:iter() do
        if index_entry.IsUsed == false then
            goto __CONTINUE__
        end

        local old_r = old_rects[index_entry.TargetIndex + 1]
        if (old_r.w == 0 and old_r.h == 0) then
            goto __CONTINUE__
        end

        local new_r_id = ImFontAtlasPackAddRect(atlas, old_r.w, old_r.h, index_n)
        if new_r_id == ImFontAtlasRectId_Invalid then
            IMGUI_DEBUG_LOG_FONT("[font] Texture #%03d: resize failed. Will grow.", new_tex.UniqueID)

            new_tex.WantDestroyNextFrame = true
            builder.Rects:swap(old_rects)
            builder.RectsIndex = old_index
            ImFontAtlasBuildSetTexture(atlas, old_tex)
            ImFontAtlasTextureGrow(atlas, w, h)

            return
        end

        IM_ASSERT(ImFontAtlasRectId_GetIndex(new_r_id) == index_n - 1)

        local new_r = ImFontAtlasPackGetRect(atlas, new_r_id)
        ImFontAtlasTextureBlockCopy(old_tex, old_r.x, old_r.y, new_tex, new_r.x, new_r.y, new_r.w, new_r.h)

        :: __CONTINUE__ ::
    end
    IM_ASSERT(old_rects.Size == builder.Rects.Size + builder.RectsDiscardedCount)
    builder.RectsDiscardedCount = 0
    builder.RectsDiscardedSurface = 0

    for baked_n = 1, builder.BakedPool.Size do
        for _, glyph in builder.BakedPool[baked_n].Glyphs:iter() do
            if (glyph.PackId ~= ImFontAtlasRectId_Invalid) then
                local r = ImFontAtlasPackGetRect(atlas, glyph.PackId)
                glyph.U0 = (r.x) * atlas.TexUvScale.x
                glyph.V0 = (r.y) * atlas.TexUvScale.y
                glyph.U1 = (r.x + r.w) * atlas.TexUvScale.x
                glyph.V1 = (r.y + r.h) * atlas.TexUvScale.y
            end
        end
    end

    ImFontAtlasBuildUpdateTexData(atlas)

    builder.LockDisableResize = false
    ImFontAtlasUpdateDrawListsSharedData(atlas)
    -- ImFontAtlasDebugWriteTexToDisk(new_tex, "After Pack");
end

function ImFontAtlasTextureGrow(atlas, old_tex_w, old_tex_h)
    local builder = atlas.Builder

    old_tex_w = old_tex_w or -1
    old_tex_h = old_tex_h or -1

    if (old_tex_w == -1) then
        old_tex_w = atlas.TexData.Width
    end
    if (old_tex_h == -1) then
        old_tex_h = atlas.TexData.Height
    end

    IM_ASSERT(ImIsPowerOfTwo(old_tex_w) and ImIsPowerOfTwo(old_tex_h))
    IM_ASSERT(ImIsPowerOfTwo(atlas.TexMinWidth) and ImIsPowerOfTwo(atlas.TexMaxWidth) and ImIsPowerOfTwo(atlas.TexMinHeight) and ImIsPowerOfTwo(atlas.TexMaxHeight))

    local new_tex_w = (old_tex_h <= old_tex_w) and old_tex_w or old_tex_w * 2
    local new_tex_h = (old_tex_h <= old_tex_w) and old_tex_h * 2 or old_tex_h

    local pack_padding = atlas.TexGlyphPadding
    new_tex_w = ImMax(new_tex_w, ImUpperPowerOfTwo(builder.MaxRectSize.x + pack_padding))
    new_tex_h = ImMax(new_tex_h, ImUpperPowerOfTwo(builder.MaxRectSize.y + pack_padding))
    new_tex_w = ImClamp(new_tex_w, atlas.TexMinWidth, atlas.TexMaxWidth)
    new_tex_h = ImClamp(new_tex_h, atlas.TexMinHeight, atlas.TexMaxHeight)
    if (new_tex_w == old_tex_w and new_tex_h == old_tex_h) then
        return
    end

    ImFontAtlasTextureRepack(atlas, new_tex_w, new_tex_h)
end

--- @param atlas ImFontAtlas
local function ImFontAtlasTextureMakeSpace(atlas)
    local builder = atlas.Builder
    ImFontAtlasBuildDiscardBakes(atlas, 2)

    if (builder.RectsDiscardedSurface < builder.RectsPackedSurface * 0.20) then
        ImFontAtlasTextureGrow(atlas)
    else
        ImFontAtlasTextureRepack(atlas, atlas.TexData.Width, atlas.TexData.Height)
    end
end

--- @param atlas    ImFontAtlas
--- @param rect_idx ImFontAtlasRectId
local function ImFontAtlasPackAllocRectEntry(atlas, rect_idx)
    local builder = atlas.Builder
    local index_idx, index_entry
    if builder.RectsIndexFreeListStart < 0 then
        builder.RectsIndex:resize(builder.RectsIndex.Size + 1)
        index_idx = builder.RectsIndex.Size - 1
        index_entry = ImFontAtlasRectEntry()
        builder.RectsIndex.Data[builder.RectsIndex.Size] = index_entry
    else
        index_idx = builder.RectsIndexFreeListStart
        index_entry = builder.RectsIndex[index_idx + 1]
        IM_ASSERT(index_entry.IsUsed == false and index_entry.Generation > 0)
        builder.RectsIndexFreeListStart = index_entry.TargetIndex
    end

    index_entry.TargetIndex = rect_idx
    index_entry.IsUsed = true

    return ImFontAtlasRectId_Make(index_idx, index_entry.Generation)
end

--- @param atlas   ImFontAtlas
--- @param index_n int # 1-based entry index
local function ImFontAtlasPackReuseRectEntry(atlas, index_n)
    local index_entry = atlas.Builder.RectsIndex.Data[index_n]
    IM_ASSERT(index_entry.IsUsed)
    index_entry.TargetIndex = atlas.Builder.Rects.Size - 1
    return ImFontAtlasRectId_Make(index_n - 1, index_entry.Generation)
end

--- @param atlas ImFontAtlas
--- @param id    ImFontAtlasRectId
function ImFontAtlasPackDiscardRect(atlas, id)
    IM_ASSERT(id ~= ImFontAtlasRectId_Invalid)

    local rect = ImFontAtlasPackGetRect(atlas, id)
    if (rect == nil) then
        return
    end

    local builder = atlas.Builder
    local index_idx = ImFontAtlasRectId_GetIndex(id)
    local index_entry = builder.RectsIndex.Data[index_idx + 1]
    IM_ASSERT(index_entry.IsUsed and index_entry.TargetIndex >= 0)
    index_entry.IsUsed = false
    index_entry.TargetIndex = builder.RectsIndexFreeListStart
    index_entry.Generation = bit.band(index_entry.Generation + 1, 0x3FF) -- LUA: 10-bit overflow
    if (index_entry.Generation == 0) then
        index_entry.Generation = index_entry.Generation + 1
    end

    local pack_padding = atlas.TexGlyphPadding
    builder.RectsIndexFreeListStart = index_idx
    builder.RectsDiscardedCount = builder.RectsDiscardedCount + 1
    builder.RectsDiscardedSurface = builder.RectsDiscardedSurface + ((rect.w + pack_padding) * (rect.h + pack_padding))
    rect.w = 0 rect.h = 0
end

--- @param overwrite_entry_idx? int # 1-based entry index
function ImFontAtlasPackAddRect(atlas, w, h, overwrite_entry_idx)
    IM_ASSERT(w > 0 and w <= 0xFFFF)
    IM_ASSERT(h > 0 and h <= 0xFFFF)

    local builder = atlas.Builder
    local pack_padding = atlas.TexGlyphPadding
    builder.MaxRectSize.x = ImMax(builder.MaxRectSize.x, w)
    builder.MaxRectSize.y = ImMax(builder.MaxRectSize.y, h)

    local r = ImTextureRect(0, 0, w, h)
    for attempts_remaining = 3, 0, -1 do
        local pack_r = stbrp.rect()
        pack_r.w = w + pack_padding
        pack_r.h = h + pack_padding
        stbrp.pack_rects(builder.PackContext, {pack_r}, 1)
        r.x = pack_r.x -- (unsigned short)
        r.y = pack_r.y -- (unsigned short)
        if pack_r.was_packed == 1 then
            break
        end

        if (attempts_remaining == 0 or builder.LockDisableResize) then
            IMGUI_DEBUG_LOG_FONT("[font] Failed packing %dx%d rectangle. Returning fallback.", w, h)

            return ImFontAtlasRectId_Invalid
        end

        ImFontAtlasTextureMakeSpace(atlas)
    end

    builder.MaxRectBounds.x = ImMax(builder.MaxRectBounds.x, r.x + r.w + pack_padding)
    builder.MaxRectBounds.y = ImMax(builder.MaxRectBounds.y, r.y + r.h + pack_padding)
    builder.RectsPackedCount = builder.RectsPackedCount + 1
    builder.RectsPackedSurface = builder.RectsPackedSurface + (w + pack_padding) * (h + pack_padding)

    builder.Rects:push_back(r)
    if (overwrite_entry_idx ~= nil) then
        return ImFontAtlasPackReuseRectEntry(atlas, overwrite_entry_idx)
    else
        return ImFontAtlasPackAllocRectEntry(atlas, builder.Rects.Size - 1)
    end
end

--- @param atlas ImFontAtlas
--- @param id    ImFontAtlasRectId
--- @return ImTextureRect
function ImFontAtlasPackGetRect(atlas, id)
    IM_ASSERT(id ~= ImFontAtlasRectId_Invalid)
    local index_idx = ImFontAtlasRectId_GetIndex(id)
    local builder = atlas.Builder
    local index_entry = builder.RectsIndex.Data[index_idx + 1]
    IM_ASSERT(index_entry.Generation == ImFontAtlasRectId_GetGeneration(id))
    IM_ASSERT(index_entry.IsUsed)
    --- @type ImTextureRect
    return builder.Rects.Data[index_entry.TargetIndex + 1]
end

--- @param atlas ImFontAtlas
--- @param id    ImFontAtlasRectId
function ImFontAtlasPackGetRectSafe(atlas, id)
    if id == ImFontAtlasRectId_Invalid then
        return nil
    end

    local index_idx = ImFontAtlasRectId_GetIndex(id)
    if atlas.Builder == nil then
        ImFontAtlasBuildInit(atlas)
    end
    local builder = atlas.Builder
    if index_idx >= builder.RectsIndex.Size then
        return nil
    end
    local index_entry = builder.RectsIndex.Data[index_idx + 1]
    if (index_entry.Generation ~= ImFontAtlasRectId_GetGeneration(id) or not index_entry.IsUsed) then
        return nil
    end
    return builder.Rects.Data[index_entry.TargetIndex + 1]
end

--- @param src       ImFontConfig
--- @param codepoint ImWchar
--- @return bool
function ImFontAtlasBuildAcceptCodepointForSource(src, codepoint)
    local exclude_list = src.GlyphExcludeRanges
    if exclude_list then
        local i = 1
        while exclude_list[i] ~= 0 do
            if codepoint >= exclude_list[i] and codepoint <= exclude_list[i + 1] then
                return false
            end

            i = i + 2
        end
    end

    return true
end

--- @param baked    ImFontBaked
--- @param new_size int
function ImFontBaked_BuildGrowIndex(baked, new_size)
    IM_ASSERT(baked.IndexAdvanceX.Size == baked.IndexLookup.Size)
    if (new_size <= baked.IndexLookup.Size) then
        return
    end
    baked.IndexAdvanceX:resize(new_size, -1.0)
    baked.IndexLookup:resize(new_size, IM_FONTGLYPH_INDEX_UNUSED)
end

--- @class ImGui_ImplStbTrueType_FontSrcData
--- @field FontInfo    stbtt_fontinfo
--- @field ScaleFactor float

--- @return ImGui_ImplStbTrueType_FontSrcData
--- @nodiscard
local function ImGui_ImplStbTrueType_FontSrcData()
    return {
        FontInfo    = stbtt.fontinfo(),
        ScaleFactor = nil
    }
end

-- Need this in Lua since I don't want to include 'stbrp' just for context constructor
-- in ImFontAtlasBuilder def code. The cpp code has 'stbrp_context_opaque' which I don't/can't have here
--- @param atlas ImFontAtlas
local function ImGui_ImplStbTrueType_LoaderInit(atlas)
    atlas.Builder.PackContext = atlas.Builder.PackContext or stbrp.context()
end

local function ImGui_ImplStbTrueType_FontSrcInit(atlas, src)
    -- IM_UNUSED(atlas)

    --- @type ImGui_ImplStbTrueType_FontSrcData?
    local bd_font_data = ImGui_ImplStbTrueType_FontSrcData()
    IM_ASSERT(src.FontLoaderData == nil)

    local font_offset = stbtt.GetFontOffsetForIndex(src.FontData, src.FontNo)
    if font_offset < 0 then
        bd_font_data = nil
        IM_ASSERT_USER_ERROR(0, "stbtt_GetFontOffsetForIndex(): FontData is incorrect, or FontNo cannot be found.")
        return false
    end
    if (not stbtt.InitFont(bd_font_data.FontInfo, src.FontData, font_offset)) then
        bd_font_data = nil
        IM_ASSERT_USER_ERROR(0, "stbtt_InitFont(): failed to parse FontData. It is correct and complete? Check FontDataSize.")
        return false
    end
    src.FontLoaderData = bd_font_data

    local ref_size = src.DstFont.Sources[1].SizePixels
    if (src.MergeMode and src.SizePixels == 0.0) then
        src.SizePixels = ref_size
    end

    bd_font_data.ScaleFactor = stbtt.ScaleForPixelHeight(bd_font_data.FontInfo, 1.0)
    if (src.MergeMode and src.SizePixels ~= 0.0 and ref_size ~= 0.0) then
        bd_font_data.ScaleFactor = bd_font_data.ScaleFactor * (src.SizePixels / ref_size)
    end
    bd_font_data.ScaleFactor = bd_font_data.ScaleFactor * src.ExtraSizeScale

    return true
end

local function ImGui_ImplStbTrueType_FontSrcDestroy(atlas, src)
    -- IM_UNUSED(atlas)
    src.FontLoaderData = nil
end

local function ImGui_ImplStbTrueType_FontSrcGetGlyphIndexFromCodepoint(atlas, src, codepoint)
    -- IM_UNUSED(atlas)
    local bd_font_data = src.FontLoaderData
    return stbtt.FindGlyphIndex(bd_font_data.FontInfo, codepoint)
end

local function ImGui_ImplStbTrueType_FontSrcContainsGlyph(atlas, src, glyph_index)
    -- IM_UNUSED(atlas)
    local bd_font_data = src.FontLoaderData
    return glyph_index > 0 and glyph_index < bd_font_data.FontInfo.numGlyphs
end

local function ImGui_ImplStbTrueType_FontBakedInit(atlas, src, baked)
    -- IM_UNUSED(atlas)

    local bd_font_data = src.FontLoaderData
    if (src.MergeMode == false) then
        local scale_for_layout = bd_font_data.ScaleFactor * baked.Size / src.ExtraSizeScale
        local unscaled_ascent, unscaled_descent, unscaled_line_gap = stbtt.GetFontVMetrics(bd_font_data.FontInfo)

        baked.Ascent = ImCeil(unscaled_ascent * scale_for_layout)
        baked.Descent = ImFloor(unscaled_descent * scale_for_layout)
    end

    return true
end

--- @param atlas      ImFontAtlas
--- @param src        ImFontConfig
--- @param baked      ImFontBaked
--- @param _          any
--- @param glyph_index int
--- @param out_glyph  ImFontGlyph
--- @param advance_x? float
--- @return bool
--- @return float? out_advance_x # Updated `advance_x`
local function ImGui_ImplStbTrueType_FontBakedLoadGlyph(atlas, src, baked, _, glyph_index, out_glyph, advance_x)
    local bd_font_data = src.FontLoaderData
    IM_ASSERT(bd_font_data ~= nil)
    IM_ASSERT(glyph_index ~= 0)

    local oversample_h, oversample_v = ImFontAtlasBuildGetOversampleFactors(src, baked)
    local scale_for_layout = bd_font_data.ScaleFactor * baked.Size
    local rasterizer_density = src.RasterizerDensity * baked.RasterizerDensity
    local scale_for_raster_x = bd_font_data.ScaleFactor * baked.Size * rasterizer_density * oversample_h
    local scale_for_raster_y = bd_font_data.ScaleFactor * baked.Size * rasterizer_density * oversample_v

    local x0, y0, x1, y1 = stbtt.GetGlyphBitmapBoxSubpixel(bd_font_data.FontInfo, glyph_index, scale_for_raster_x, scale_for_raster_y, 0, 0)
    local advance, lsb = stbtt.GetGlyphHMetrics(bd_font_data.FontInfo, glyph_index)

    if (advance_x ~= nil) then
        IM_ASSERT(out_glyph == nil)
        advance_x = advance * scale_for_layout

        return true, advance_x
    end

    out_glyph.AdvanceX = advance * scale_for_layout

    local is_visible = (x0 ~= x1 and y0 ~= y1)
    if is_visible then
        local w = (x1 - x0 + oversample_h - 1)
        local h = (y1 - y0 + oversample_v - 1)
        local pack_id = ImFontAtlasPackAddRect(atlas, w, h)
        if (pack_id == ImFontAtlasRectId_Invalid) then
            -- Pathological out of memory case (TexMaxWidth/TexMaxHeight set too small?)
            IM_ASSERT(pack_id ~= ImFontAtlasRectId_Invalid, "Out of texture memory.")
            return false, advance_x
        end

        local r = ImFontAtlasPackGetRect(atlas, pack_id)

        x0, y0, x1, y1 = stbtt.GetGlyphBitmapBox(bd_font_data.FontInfo, glyph_index, scale_for_raster_x, scale_for_raster_y)
        local builder = atlas.Builder
        builder.TempBuffer:resize(w * h * 1)
        local bitmap_pixels = builder.TempBuffer.Data
        ImStd.memset(bitmap_pixels, 0, w * h * 1)
        local sub_x, sub_y = stbtt.MakeGlyphBitmapSubpixelPrefilter(bd_font_data.FontInfo, bitmap_pixels, w, h, w,
            scale_for_raster_x, scale_for_raster_y, 0, 0, oversample_h, oversample_v, glyph_index)

        local ref_size = baked.OwnerFont.Sources[1].SizePixels
        local offsets_scale = (ref_size ~= 0.0) and (baked.Size / ref_size) or 1.0
        local font_off_x = ImFloor(src.GlyphOffset.x * offsets_scale + 0.5)
        local font_off_y = ImFloor(src.GlyphOffset.y * offsets_scale + 0.5)
        font_off_x = font_off_x + sub_x
        font_off_y = font_off_y + (sub_y + IM_ROUND(baked.Ascent))
        local recip_h = 1.0 / (oversample_h * rasterizer_density)
        local recip_v = 1.0 / (oversample_v * rasterizer_density)

        out_glyph.X0 = x0 * recip_h + font_off_x
        out_glyph.Y0 = y0 * recip_v + font_off_y
        out_glyph.X1 = (x0 + r.w) * recip_h + font_off_x
        out_glyph.Y1 = (y0 + r.h) * recip_v + font_off_y
        out_glyph.Visible = true
        out_glyph.PackId = pack_id

        ImFontAtlasBakedSetFontGlyphBitmap(atlas, baked, src, out_glyph, r, bitmap_pixels, ImTextureFormat.Alpha8, w)
    end

    return true, advance_x
end

local function ImFontAtlasGetFontLoaderForStbTruetype()
    local loader = ImFontLoader()

    loader.Name                 = "stb_truetype"
    loader.LoaderInit           = ImGui_ImplStbTrueType_LoaderInit
    loader.FontSrcInit          = ImGui_ImplStbTrueType_FontSrcInit
    loader.FontSrcDestroy                    = ImGui_ImplStbTrueType_FontSrcDestroy
    loader.FontSrcGetGlyphIndexFromCodepoint = ImGui_ImplStbTrueType_FontSrcGetGlyphIndexFromCodepoint
    loader.FontSrcContainsGlyph              = ImGui_ImplStbTrueType_FontSrcContainsGlyph
    loader.FontBakedInit        = ImGui_ImplStbTrueType_FontBakedInit
    loader.FontBakedDestroy     = nil
    loader.FontBakedLoadGlyph   = ImGui_ImplStbTrueType_FontBakedLoadGlyph

    return loader
end

--- @param atlas ImFontAtlas
--- @param baked ImFontBaked
function ImFontAtlasBuildSetupFontBakedBlanks(atlas, baked)
    local space_glyph = baked:FindGlyphNoFallback(32)
    if space_glyph ~= nil then
        space_glyph.Visible = false
    end

    if baked:FindGlyphNoFallback(9) == nil and space_glyph ~= nil then
        local tab_glyph = ImFontGlyph()
        tab_glyph.Codepoint = 9
        tab_glyph.AdvanceX = space_glyph.AdvanceX * IM_TABSIZE
        ImFontAtlasBakedAddFontGlyph(atlas, baked, nil, tab_glyph)
    end
end

--- @param atlas                   ImFontAtlas
--- @param font                    ImFont
--- @param font_size               float
--- @param font_rasterizer_density float
--- @param baked_id                ImGuiID
--- @return ImFontBaked?
function ImFontAtlasBakedAdd(atlas, font, font_size, font_rasterizer_density, baked_id)
    IMGUI_DEBUG_LOG_FONT("[font] Created baked %.2fpx", font_size)

    local baked = atlas.Builder.BakedPool:push_back(ImFontBaked())

    baked.Size              = font_size
    baked.RasterizerDensity = font_rasterizer_density
    baked.BakedId           = baked_id
    baked.OwnerFont         = font
    baked.LastUsedFrame     = atlas.Builder.FrameCount

    local loader_data_size = 0
    for _, src in font.Sources:iter() do
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        loader_data_size = loader_data_size + loader.FontBakedSrcLoaderDataSize
    end
    -- baked.FontLoaderDatas = (loader_data_size > 0) and IM_ALLOC(loader_data_size) or nil
    -- local loader_data_p = baked->FontLoaderDatas
    for _, src in font.Sources:iter() do
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        if (loader.FontBakedInit) then
            loader.FontBakedInit(atlas, src, baked--[[, loader_data_p--]])
        end
        -- loader_data_p += loader->FontBakedSrcLoaderDataSize
    end

    ImFontAtlasBuildSetupFontBakedBlanks(atlas, baked)
    return baked
end

--- @param atlas                   ImFontAtlas
--- @param font                    ImFont
--- @param font_size               float
--- @param font_rasterizer_density float
--- @return ImFontBaked?
function ImFontAtlasBakedGetClosestMatch(atlas, font, font_size, font_rasterizer_density)
    local builder = atlas.Builder

    for step_n = 0, 1 do
        local closest_larger_match
        local closest_smaller_match
        for baked_n = 1, builder.BakedPool.Size do
            local baked = builder.BakedPool[baked_n]
            if (baked.OwnerFont ~= font or baked.WantDestroy) then
                goto __CONTINUE__
            end

            if (step_n == 0 and baked.RasterizerDensity ~= font_rasterizer_density) then
                goto __CONTINUE__
            end

            if (baked.Size > font_size and (closest_larger_match == nil or baked.Size < closest_larger_match.Size)) then
                closest_larger_match = baked
            end
            if (baked.Size < font_size and (closest_smaller_match == nil or baked.Size > closest_smaller_match.Size)) then
                closest_smaller_match = baked
            end

            :: __CONTINUE__ ::
        end
        if (closest_larger_match) then
            if (closest_smaller_match == nil or (closest_larger_match.Size >= font_size * 2.0 and closest_smaller_match.Size > font_size * 0.5)) then
                return closest_larger_match
            end
        end
        if (closest_smaller_match) then
            return closest_smaller_match
        end
    end

    return nil
end

--- @param atlas ImFontAtlas
--- @param font  ImFont
--- @param baked ImFontBaked
function ImFontAtlasBakedDiscard(atlas, font, baked)
    local builder = atlas.Builder

    for _, glyph in baked.Glyphs:iter() do
        if glyph.PackId ~= ImFontAtlasRectId_Invalid then
            ImFontAtlasPackDiscardRect(atlas, glyph.PackId)
        end
    end

    -- char* loader_data_p = (char*)baked->FontLoaderDatas
    for _, src in font.Sources:iter() do
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        if loader.FontBakedDestroy then
            loader.FontBakedDestroy(atlas, src, baked)
        end
    end

    if baked.FontLoaderDatas then
        baked.FontLoaderDatas = nil
    end

    builder.BakedMap[baked.BakedId] = nil
    builder.BakedDiscardedCount = builder.BakedDiscardedCount + 1
    baked:ClearOutputData()
    baked.WantDestroy = true
    font.LastBaked = nil
end

local function ImFontAtlasFontDiscardBakes(atlas, font, unused_frames)
    local builder = atlas.Builder
    if builder then
        for baked_n = 1, builder.BakedPool.Size do
            local baked = builder.BakedPool[baked_n]
            if baked.LastUsedFrame + unused_frames > atlas.Builder.FrameCount then
                goto __CONTINUE__
            end

            if (baked.OwnerFont ~= font) or baked.WantDestroy then
                goto __CONTINUE__
            end

            ImFontAtlasBakedDiscard(atlas, font, baked)

            :: __CONTINUE__ ::
        end
    end
end

function ImFontAtlasFontInitOutput(atlas, font)
    local ret = true
    for _, src in font.Sources:iter() do
        if not ImFontAtlasFontSourceInit(atlas, src) then
            ret = false
        end
    end
    IM_ASSERT(ret)
    return ret
end

function ImFontAtlasFontDestroyOutput(atlas, font)
    font:ClearOutputData()
    for _, src in font.Sources:iter() do
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        if loader and loader.FontSrcDestroy ~= nil then
            loader.FontSrcDestroy(atlas, src)
        end
    end
end

--- @param atlas ImFontAtlas
--- @param src ImFontConfig
--- @return boolean
function ImFontAtlasFontSourceInit(atlas, src)
    local loader = (src.FontLoader) and src.FontLoader or atlas.FontLoader
    if (loader.FontSrcInit ~= nil and not loader.FontSrcInit(atlas, src)) then
        return false
    end
    return true
end

--- @param atlas ImFontAtlas
--- @param font ImFont
--- @param src ImFontConfig
function ImFontAtlasFontSourceAddToFont(atlas, font, src)
    if src.MergeMode == false then
        font:ClearOutputData()
        font.OwnerAtlas = atlas
        IM_ASSERT(font.Sources[1] == src)
    end
    atlas.TexIsBuilt = false
    ImFontAtlasBuildSetupFontSpecialGlyphs(atlas, font, src)
end

--- @param atlas ImFontAtlas
--- @param src ImFontConfig
function ImFontAtlasFontDestroySourceData(atlas, src)
    -- IM_UNUSED(atlas)

    -- if src.FontDataOwnedByAtlas then
    --     IM_FREE(src.FontData)
    -- end
    src.FontData = nil
    -- if src.GlyphExcludeRanges then
    --     IM_FREE(src.GlyphExcludeRanges)
    -- end
    src.GlyphExcludeRanges = nil
end

--- @param atlas ImFontAtlas
--- @param font ImFont
--- @param src ImFontConfig
function ImFontAtlasBuildSetupFontSpecialGlyphs(atlas, font, src)
    -- IM_UNUSED(atlas)
    IM_ASSERT(font.Sources:contains(src))

    --- @type ImWchar[]
    local fallback_chars = {font.FallbackChar, IM_UNICODE_CODEPOINT_INVALID, 63, 32}
    if font.FallbackChar == 0 then
        for _, candidate_char in ipairs(fallback_chars) do
            if candidate_char ~= 0 and font:IsGlyphInFont(candidate_char) then
                font.FallbackChar = candidate_char

                break
            end
        end
    end

    --- @type ImWchar[]
    local ellipsis_chars = {src.EllipsisChar, 0x2026, 0x0085}
    if font.EllipsisChar == 0 then
        for _, candidate_char in ipairs(ellipsis_chars) do
            if candidate_char ~= 0 and font:IsGlyphInFont(candidate_char) then
                font.EllipsisChar = candidate_char

                break
            end
        end
    end

    if font.EllipsisChar == 0 then
        font.EllipsisChar = 0x0085
        font.EllipsisAutoBake = true
    end
end

--- @param atlas ImFontAtlas
--- @param baked ImFontBaked
--- @return ImFontGlyph?
function ImFontAtlasBuildSetupFontBakedEllipsis(atlas, baked)
    local font = baked.OwnerFont
    IM_ASSERT(font.EllipsisChar ~= 0)

    local dot_glyph = baked:FindGlyphNoFallback(46) -- '.'
    if (dot_glyph == nil) then
        dot_glyph = baked:FindGlyphNoFallback(0xFF0E)
    end
    if (dot_glyph == nil) then
        return nil
    end
    local dot_r_id = dot_glyph.PackId
    local dot_r = ImFontAtlasPackGetRect(atlas, dot_r_id)
    local dot_spacing = 1
    local dot_step = (dot_glyph.X1 - dot_glyph.X0) + dot_spacing

    local pack_id = ImFontAtlasPackAddRect(atlas, (dot_r.w * 3 + dot_spacing * 2), dot_r.h)
    local r = ImFontAtlasPackGetRect(atlas, pack_id)

    local glyph = ImFontGlyph()
    glyph.Codepoint = font.EllipsisChar
    glyph.AdvanceX = ImMax(dot_glyph.AdvanceX, dot_glyph.X0 + dot_step * 3.0 - dot_spacing)
    glyph.X0 = dot_glyph.X0
    glyph.Y0 = dot_glyph.Y0
    glyph.X1 = dot_glyph.X0 + dot_step * 3 - dot_spacing
    glyph.Y1 = dot_glyph.Y1
    glyph.Visible = true
    glyph.PackId = pack_id
    glyph = ImFontAtlasBakedAddFontGlyph(atlas, baked, nil, glyph)
    dot_glyph = nil

    dot_r = ImFontAtlasPackGetRect(atlas, dot_r_id)
    local tex = atlas.TexData
    for n = 0, 2 do
        ImFontAtlasTextureBlockCopy(tex, dot_r.x, dot_r.y, tex, r.x + (dot_r.w + dot_spacing) * n, r.y, dot_r.w, dot_r.h)
    end
    ImFontAtlasTextureBlockQueueUpload(atlas, tex, r.x, r.y, r.w, r.h)

    return glyph
end

--- @param baked ImFontBaked
function ImFontAtlasBuildSetupFontBakedFallback(baked)
    IM_ASSERT(baked.FallbackGlyphIndex == -1)
    IM_ASSERT(baked.FallbackAdvanceX == 0.0)
    local font = baked.OwnerFont
    local fallback_glyph
    if (font.FallbackChar ~= 0) then
        fallback_glyph = baked:FindGlyphNoFallback(font.FallbackChar)
    end
    if (fallback_glyph == nil) then
        local space_glyph = baked:FindGlyphNoFallback(32) -- ' '
        local glyph = ImFontGlyph()
        glyph.Codepoint = 0
        glyph.AdvanceX = space_glyph and space_glyph.AdvanceX or IM_ROUND(baked.Size * 0.40)
        fallback_glyph = ImFontAtlasBakedAddFontGlyph(font.OwnerAtlas, baked, nil, glyph)
    end
    baked.FallbackGlyphIndex = baked.IndexLookup.Data[fallback_glyph.Codepoint + 1]
    baked.FallbackAdvanceX = fallback_glyph.AdvanceX
end

function ImFontAtlasBuildSetupFontLoader(atlas, font_loader)
    if atlas.FontLoader == font_loader then
        return
    end
    IM_ASSERT(not atlas.Locked, "Cannot modify a locked ImFontAtlas!")

    for _, font in atlas.Fonts:iter() do
        ImFontAtlasFontDestroyOutput(atlas, font)
    end
    if atlas.Builder and atlas.FontLoader and atlas.FontLoader.LoaderShutdown then
        atlas.FontLoader.LoaderShutdown(atlas)
    end

    atlas.FontLoader = font_loader
    atlas.FontLoaderName = font_loader and font_loader.Name or "NULL"
    IM_ASSERT(atlas.FontLoaderData == nil)

    if atlas.Builder and atlas.FontLoader and atlas.FontLoader.LoaderInit then
        atlas.FontLoader.LoaderInit(atlas)
    end
    for _, font in atlas.Fonts:iter() do
        ImFontAtlasFontInitOutput(atlas, font)
    end
    for _, font in atlas.Fonts:iter() do
        for _, src in font.Sources:iter() do
            ImFontAtlasFontSourceAddToFont(atlas, font, src)
        end
    end
end

local function ImFontAtlasBuildUpdateRendererHasTexturesFromContext(atlas)
    for _, shared_data in atlas.DrawListSharedDatas:iter() do
        local imgui_ctx = shared_data.Context
        if (imgui_ctx) then
            atlas.RendererHasTextures = bit.band(imgui_ctx.IO.BackendFlags, ImGuiBackendFlags.RendererHasTextures) ~= 0

            break
        end
    end
end

local function ImFontAtlasBuildUpdatePointers(atlas)
    -- for _, font in atlas.Fonts:iter() do
    --     font.Sources:resize(0)
    -- end
    -- for _, src in atlas.Sources:iter() do
    --     src.DstFont.Sources:push_back(src)
    -- end
end

--- @param atlas   ImFontAtlas
--- @param old_tex ImTextureRef
--- @param new_tex ImTextureRef
local function ImFontAtlasUpdateDrawListsTextures(atlas, old_tex, new_tex)
    for _, shared_data in atlas.DrawListSharedDatas:iter() do
        if (shared_data.Context and not shared_data.Context.WithinFrameScope) then
            goto __CONTINUE__
        end

        for draw_list in pairs(shared_data.DrawLists) do
            if (draw_list.CmdBuffer.Size > 0 and draw_list._CmdHeader.TexRef == old_tex) then
                draw_list:_SetTexture(new_tex)
            end

            for _, stacked_tex in draw_list._TextureStack:iter() do
                if (stacked_tex == old_tex) then
                    ImTextureRef_Copy(stacked_tex, new_tex)
                end
            end
        end

        :: __CONTINUE__ ::
    end
end

function ImFontAtlasBuildSetTexture(atlas, tex)
    local old_tex_ref = ImTextureRef()
    ImTextureRef_Copy(old_tex_ref, atlas.TexRef)
    atlas.TexData = tex
    atlas.TexUvScale = ImVec2(1.0 / tex.Width, 1.0 / tex.Height)
    atlas.TexRef._TexData = tex
    -- atlas->TexRef._TexID = tex->TexID; <-- We intentionally don't do that. It would be misleading and betray promise that both fields aren't set.
    ImFontAtlasUpdateDrawListsTextures(atlas, old_tex_ref, atlas.TexRef)
end

--- @param atlas ImFontAtlas
function ImFontAtlasBuildUpdateTexData(atlas)
    ImFontAtlasBuildUpdateTexDataBasic(atlas)
    ImFontAtlasBuildUpdateTexDataLines(atlas)
    ImFontAtlasBuildUpdateTexDataCorners(atlas)
end

function ImFontAtlasTextureAdd(atlas, w, h)
    local old_tex = atlas.TexData
    local new_tex

    -- FIXME: Cannot reuse texture because old UV may have been used already (unless we remap UV).
    new_tex = ImTextureData()
    new_tex.UniqueID = atlas.TexNextUniqueID
    atlas.TexNextUniqueID = atlas.TexNextUniqueID + 1
    atlas.TexList:push_back(new_tex)

    if old_tex ~= nil then
        old_tex.WantDestroyNextFrame = true
        IM_ASSERT(old_tex.Status == ImTextureStatus.OK or old_tex.Status == ImTextureStatus.WantCreate or old_tex.Status == ImTextureStatus.WantUpdates)
    end

    new_tex:Create(atlas.TexDesiredFormat, w, h)
    atlas.TexIsBuilt = false

    ImFontAtlasBuildSetTexture(atlas, new_tex)

    return new_tex
end

--- @param atlas ImFontAtlas
--- @return ImVec2
function ImFontAtlasTextureGetSizeEstimate(atlas)
    local min_w = ImUpperPowerOfTwo(atlas.TexMinWidth)
    local min_h = ImUpperPowerOfTwo(atlas.TexMinHeight)
    if (atlas.Builder == nil or atlas.TexData == nil or atlas.TexData.Status == ImTextureStatus.WantDestroy) then
        return ImVec2(min_w, min_h) -- ImVec2i
    end

    local builder = atlas.Builder
    min_w = ImMax(ImUpperPowerOfTwo(builder.MaxRectSize.x), min_w)
    min_h = ImMax(ImUpperPowerOfTwo(builder.MaxRectSize.y), min_h)
    local surface_approx = builder.RectsPackedSurface - builder.RectsDiscardedSurface
    local surface_sqrt = ImFloor(ImSqrt(surface_approx))

    local new_tex_w
    local new_tex_h
    if (min_w >= min_h) then
        new_tex_w = ImMax(min_w, ImUpperPowerOfTwo(surface_sqrt))
        new_tex_h = ImMax(min_h, ImFloor((surface_approx + new_tex_w - 1) / new_tex_w))
        if (bit.band(atlas.Flags, ImFontAtlasFlags.NoPowerOfTwoHeight) == 0) then
            new_tex_h = ImUpperPowerOfTwo(new_tex_h)
        end
    else
        new_tex_h = ImMax(min_h, ImUpperPowerOfTwo(surface_sqrt))
        if (bit.band(atlas.Flags, ImFontAtlasFlags.NoPowerOfTwoHeight) == 0) then
            new_tex_h = ImUpperPowerOfTwo(new_tex_h)
        end
        new_tex_w = ImMax(min_w, ImFloor((surface_approx + new_tex_h - 1) / new_tex_h))
    end

    IM_ASSERT(ImIsPowerOfTwo(new_tex_w) and ImIsPowerOfTwo(new_tex_h))
    return ImVec2(new_tex_w, new_tex_h) -- ImVec2i
end

--- @param atlas ImFontAtlas
local function ImFontAtlasBuildClear(atlas)
    local new_tex_size = ImFontAtlasTextureGetSizeEstimate(atlas) -- ImVec2i
    ImFontAtlasBuildDestroy(atlas)
    ImFontAtlasTextureAdd(atlas, new_tex_size.x, new_tex_size.y)
    ImFontAtlasBuildInit(atlas)
    for _, src in atlas.Sources:iter() do
        ImFontAtlasFontSourceInit(atlas, src)
    end
    for _, font in atlas.Fonts:iter() do
        for _, src in font.Sources:iter() do
            ImFontAtlasFontSourceAddToFont(atlas, font, src)
        end
    end
end

--- @param atlas ImFontAtlas
function ImFontAtlasTextureCompact(atlas)
    local builder = atlas.Builder
    ImFontAtlasBuildDiscardBakes(atlas, 1)

    local old_tex = atlas.TexData
    local old_tex_size = ImVec2(old_tex.Width, old_tex.Height)
    local new_tex_size = ImFontAtlasTextureGetSizeEstimate(atlas)
    if (builder.RectsDiscardedCount == 0 and new_tex_size.x == old_tex_size.x and new_tex_size.y == old_tex_size.y) then
        return
    end

    ImFontAtlasTextureRepack(atlas, new_tex_size.x, new_tex_size.y)
end

--- @param atlas ImFontAtlas
function ImFontAtlasPackInit(atlas)
    local tex = atlas.TexData
    local builder = atlas.Builder

    local pack_node_count = ImFloor(tex.Width / 2)
    builder.PackNodes:resize(pack_node_count)
    for i = 1, builder.PackNodes.Size do builder.PackNodes.Data[i] = stbrp.node() end

    stbrp.init_target(builder.PackContext, tex.Width, tex.Height, builder.PackNodes.Data, builder.PackNodes.Size)
    builder.RectsPackedCount = 0
    builder.RectsPackedSurface = 0
    builder.MaxRectSize = ImVec2(0, 0) -- ImVec2i
    builder.MaxRectBounds = ImVec2(0, 0) -- ImVec2i
end

--- @param atlas ImFontAtlas
function ImFontAtlasBuildUpdateTexDataLines(atlas)
    if bit.band(atlas.Flags, ImFontAtlasFlags.NoBakedLines) ~= 0 then
        return
    end

    local tex = atlas.TexData
    local builder = atlas.Builder

    local r = ImFontAtlasRect()
    local add_and_draw = (atlas:GetCustomRect(builder.PackIdLinesTexData, r) == false)
    if add_and_draw then
        local pack_size = ImVec2(IM_DRAWLIST_TEX_LINES_WIDTH_MAX + 2, IM_DRAWLIST_TEX_LINES_WIDTH_MAX + 1 + IM_DRAWLIST_TEX_LINES_DETAILED_WIDTH_COUNT) -- ImVec2i
        builder.PackIdLinesTexData = atlas:AddCustomRect(pack_size.x, pack_size.y, r)
        IM_ASSERT(builder.PackIdLinesTexData ~= ImFontAtlasRectId_Invalid)
    end

    for n = 0, IM_DRAWLIST_TEX_LINES_WIDTH_MAX do
        local y = n
        local line_width = n

        --- @type int # If not floored, will cause black and purple horizontal stripes appearing on the right of the arrow(triangle) in the upper-left most area of the atlas
        local pad_left = math.floor((r.w - line_width) / 2)
        --- @type int
        local pad_right = r.w - (pad_left + line_width)

        IM_ASSERT(pad_left + line_width + pad_right == r.w and y < r.h)

        if (add_and_draw and tex.Format == ImTextureFormat.Alpha8) then
            local write_ptr, write_ptr_base = tex:GetPixelsAt(r.x, r.y + y)

            for i = 0, pad_left - 1 do
                write_ptr[write_ptr_base + i] = 0x00
            end

            for i = 0, line_width - 1 do
                write_ptr[write_ptr_base + pad_left + i] = 0xFF
            end

            for i = 0, pad_right - 1 do
                write_ptr[write_ptr_base + pad_left + line_width + i] = 0x00
            end
        elseif (add_and_draw and tex.Format == ImTextureFormat.RGBA32) then
            local write_ptr, write_ptr_base = tex:GetPixelsAt(r.x, r.y + y)

            for i = 0, pad_left - 1 do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + i * 4, IM_COL32(255, 255, 255, 0))
            end

            for i = 0, line_width - 1 do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + (pad_left + i) * 4, IM_COL32_WHITE)
            end

            for i = 0, pad_right - 1 do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + (pad_left + line_width + i) * 4, IM_COL32(255, 255, 255, 0))
            end
        end

        local uv0 = ImVec2(r.x + pad_left - 0.5, r.y + y) * atlas.TexUvScale
        local uv1 = ImVec2(r.x + pad_left + line_width + 0.5, r.y + y + 1) * atlas.TexUvScale
        local half_v = (uv0.y + uv1.y) * 0.5
        local inv_line_width = line_width > 0 and 1.0 / line_width or 0.0
        builder.TexUvLines[n] = ImVec4(uv0.x, uv1.x, half_v, inv_line_width)
    end

    local ramp = {}
    for n = 0, IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT - 1 do
        ramp[n] = ImTrunc((n / IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT) * 255.0)
    end

    for n = 0, IM_DRAWLIST_TEX_LINES_DETAILED_WIDTH_COUNT - 1 do
        local y = IM_DRAWLIST_TEX_LINES_WIDTH_MAX + 1 + n
        local line_width = 1 + n
        IM_ASSERT(IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT + line_width + IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT <= r.w and y < r.h)

        if add_and_draw and tex.Format == ImTextureFormat.Alpha8 then
            local write_ptr, write_ptr_base = tex:GetPixelsAt(r.x, r.y + y)
            local idx = 0

            for i = 0, IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT - 1 do
                write_ptr[write_ptr_base + idx] = ramp[i]
                idx = idx + 1
            end

            for _ = 0, line_width - 1 do
                write_ptr[write_ptr_base + idx] = 0xFF
                idx = idx + 1
            end

            for i = IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT - 1, 0, -1 do
                write_ptr[write_ptr_base + idx] = ramp[i]
                idx = idx + 1
            end

            while idx < r.w do
                write_ptr[write_ptr_base + idx] = 0x00
                idx = idx + 1
            end
        elseif add_and_draw and tex.Format == ImTextureFormat.RGBA32 then
            local write_ptr, write_ptr_base = tex:GetPixelsAt(r.x, r.y + y)
            local idx = 0

            for i = 0, IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT - 1 do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + idx * 4, IM_COL32(255, 255, 255, ramp[i]))
                idx = idx + 1
            end

            for _ = 0, line_width - 1 do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + idx * 4, IM_COL32_WHITE)
                idx = idx + 1
            end

            for i = IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT - 1, 0, -1 do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + idx * 4, IM_COL32(255, 255, 255, ramp[i]))
                idx = idx + 1
            end

            while idx < r.w do
                IM_BUF_WRITE_U32(write_ptr, write_ptr_base + idx * 4, IM_COL32(255, 255, 255, 0))
                idx = idx + 1
            end
        end

        local uv0 = ImVec2(r.x + 0.5, r.y + y) * atlas.TexUvScale
        local uv1 = ImVec2(r.x - 0.5 + IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT * 2 + line_width, r.y + y + 1) * atlas.TexUvScale
        local half_v = (uv0.y + uv1.y) * 0.5
        local inv_line_width = 1.0 / (1.0 + n / IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT)
        builder.TexUvLines[IM_DRAWLIST_TEX_LINES_WIDTH_MAX + 1 + n] = ImVec4(uv0.x, uv1.x, half_v, inv_line_width)
    end
end

--- @param atlas          ImFontAtlas
--- @param x              int
--- @param y              int
--- @param w              int
--- @param h              int
--- @param in_str         char[]
--- @param in_marker_char char
function ImFontAtlasBuildRenderBitmapFromString(atlas, x, y, w, h, in_str, in_marker_char)
    local tex = atlas.TexData
    IM_ASSERT(x >= 0 and x + w <= tex.Width)
    IM_ASSERT(y >= 0 and y + h <= tex.Height)

    if tex.Format == ImTextureFormat.Alpha8 then
        local out_p, out_p_base = tex:GetPixelsAt(x, y)
        local str_base = 1
        for off_y = 0, h - 1 do
            for off_x = 0, w - 1 do
                out_p[out_p_base + off_x] = (in_str[str_base + off_x] == in_marker_char) and 0xFF or 0x00
            end

            out_p_base = out_p_base + tex.Width
            str_base = str_base + w
        end
    elseif tex.Format == ImTextureFormat.RGBA32 then
        local out_p, out_p_base = tex:GetPixelsAt(x, y)
        local str_base = 1
        for off_y = 0, h - 1 do
            for off_x = 0, w - 1 do
                IM_BUF_WRITE_U32(out_p, out_p_base + off_x * 4, (in_str[str_base + off_x] == in_marker_char) and IM_COL32_WHITE or IM_COL32_BLACK_TRANS)
            end

            out_p_base = out_p_base + tex.Width * 4
            str_base = str_base + w
        end
    end
end

--- @param atlas ImFontAtlas
function ImFontAtlasBuildUpdateTexDataBasic(atlas)
    local builder = atlas.Builder
    local pack_size = (bit.band(atlas.Flags, ImFontAtlasFlags.NoMouseCursors) ~= 0) and ImVec2(2, 2) or ImVec2(FONT_ATLAS_DEFAULT_TEX_DATA_W * 2 + 1, FONT_ATLAS_DEFAULT_TEX_DATA_H)

    local r = ImFontAtlasRect()
    local add_and_draw = (atlas:GetCustomRect(builder.PackIdMouseCursors, r) == false)
    if (add_and_draw) then
        builder.PackIdMouseCursors = atlas:AddCustomRect(pack_size.x, pack_size.y, r)
        IM_ASSERT(builder.PackIdMouseCursors ~= ImFontAtlasRectId_Invalid)

        if bit.band(atlas.Flags, ImFontAtlasFlags.NoMouseCursors) ~= 0 then
            ImFontAtlasBuildRenderBitmapFromString(atlas, r.x, r.y, 2, 2, ImStr2Buf("XXXX", 5), string.byte("X"))
        else
            local x_for_white = r.x
            local x_for_black = r.x + FONT_ATLAS_DEFAULT_TEX_DATA_W + 1
            ImFontAtlasBuildRenderBitmapFromString(atlas, x_for_white, r.y, FONT_ATLAS_DEFAULT_TEX_DATA_W, FONT_ATLAS_DEFAULT_TEX_DATA_H, FONT_ATLAS_DEFAULT_TEX_DATA_PIXELS, string.byte("."))
            ImFontAtlasBuildRenderBitmapFromString(atlas, x_for_black, r.y, FONT_ATLAS_DEFAULT_TEX_DATA_W, FONT_ATLAS_DEFAULT_TEX_DATA_H, FONT_ATLAS_DEFAULT_TEX_DATA_PIXELS, string.byte("X"))
        end
    end

    atlas.TexUvWhitePixel = ImVec2((r.x + 0.5) * atlas.TexUvScale.x, (r.y + 0.5) * atlas.TexUvScale.y)
end

local function CalcCornerArcStepAndCount(segment_count)
    local quarter_table_size = math.floor(IM_DRAWLIST_ARCFAST_TABLE_SIZE / 4)
    local arc_step = ImClamp(math.floor(IM_DRAWLIST_ARCFAST_SAMPLE_MAX / segment_count), 1, quarter_table_size)
    local arc_step_count = math.floor(quarter_table_size / arc_step)
    if arc_step * arc_step_count ~= quarter_table_size then
        arc_step = math.floor(quarter_table_size / arc_step_count)
    end
    return arc_step, arc_step_count
end

local function InitCornerGeometry(cx, cy, rounding, circle_segment_max_error, line_normals, line_distances)
    local auto_seg_count = IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC(rounding, circle_segment_max_error)
    local arc_step, arc_step_count = CalcCornerArcStepAndCount(auto_seg_count)
    local arc_point_count = arc_step_count + 1

    -- LUA: Stream adjacent points instead of allocating temp array
    local prev_x = cx - rounding
    local prev_y = cy + 1.0
    local da = (arc_step / IM_DRAWLIST_ARCFAST_TABLE_SIZE) * IM_PI * 2.0
    local a = IM_PI

    local num_lines = arc_point_count + 1
    for i = 1, num_lines do
        local next_x, next_y
        if i <= arc_point_count then
            next_x = cx + ImCos(a) * rounding
            next_y = cy + ImSin(a) * rounding
            a = a + da
        else
            next_x = cx + 1.0
            next_y = cy - rounding
        end

        local diff_x = next_x - prev_x
        local diff_y = next_y - prev_y
        local inv_d = ImRsqrtPrecise(diff_x * diff_x + diff_y * diff_y)
        local normal = line_normals[i] or ImVec2()
        normal.x = diff_y * inv_d
        normal.y = -diff_x * inv_d
        line_normals[i] = normal
        line_distances[i] = -(prev_x * normal.x + prev_y * normal.y)

        prev_x = next_x
        prev_y = next_y
    end

    return num_lines
end

local function SampleConvex(x, y, line_normals, line_distances, num_lines)
    local result = -FLT_MAX
    for i = 1, num_lines do
        local normal = line_normals[i]
        local d = normal.x * x + normal.y * y + line_distances[i]
        if d > result then
            result = d
        end
    end
    return result
end

local function SampleCornerFillOrStroke(x, y, thickness, line_normals, line_distances, num_lines)
    local d = SampleConvex(x, y, line_normals, line_distances, num_lines)
    local aa_width = 1.0
    if thickness == 0.0 then
        return ImFloor(ImClamp(1.0 - (d + aa_width * 0.5) / aa_width, 0.0, 1.0) * 255.0)
    else
        local outer = 1.0 - (d + aa_width * 0.5) / aa_width
        local inner = (d + thickness + aa_width * 0.5) / aa_width
        return ImFloor(ImClamp(ImMin(inner, outer), 0.0, 1.0) * 255.0)
    end
end

--- @param atlas ImFontAtlas
function ImFontAtlasBuildUpdateTexDataCorners(atlas)
    if bit.band(atlas.Flags, ImFontAtlasFlags.NoBakedRoundCorners) ~= 0 then
        return
    end

    local tex = atlas.TexData
    local builder = atlas.Builder
    local circle_segment_max_error = 0.30

    local r = ImFontAtlasRect()
    local add_and_draw = (atlas:GetCustomRect(builder.PackIdCornersTexData, r) == false)
    if add_and_draw then
        local pack_size = ImVec2(0, 0)
        for thickness = 0, IM_DRAWLIST_TEX_CORNERS_THICKNESS_MAX - 1 do
            local is_filled = thickness == 0
            local row_width = 0
            local row_height = 0
            for n = 0, IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX - 1 do
                local rounding = n + 1
                local size = is_filled and (rounding + 1) or ImMax(rounding, thickness)
                row_width = row_width + size + 2
                row_height = ImMax(row_height, size + 2)
            end
            pack_size.x = ImMax(pack_size.x, row_width)
            pack_size.y = pack_size.y + row_height
        end

        builder.PackIdCornersTexData = atlas:AddCustomRect(pack_size.x, pack_size.y, r)
        IM_ASSERT(builder.PackIdCornersTexData ~= ImFontAtlasRectId_Invalid)
    end

    local y = r.y
    local line_normals = {}
    local line_distances = {}
    for thickness = 0, IM_DRAWLIST_TEX_CORNERS_THICKNESS_MAX - 1 do
        local is_filled = thickness == 0
        local x = r.x
        local row_height = 0
        for n = 0, IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX - 1 do
            local rounding = n + 1
            local size = is_filled and (rounding + 1) or ImMax(rounding, thickness)
            local w = size + 2
            local h = size + 2
            local cx = 1.0 + n + 1
            local cy = 1.0 + n + 1
            IM_ASSERT((x + w) <= (r.x + r.w) and (y + h) <= (r.y + r.h))

            local num_lines = InitCornerGeometry(cx, cy, rounding, circle_segment_max_error, line_normals, line_distances)

            if add_and_draw and tex.Format == ImTextureFormat.Alpha8 then
                local write_ptr, write_ptr_base = tex:GetPixelsAt(x, y)
                local pitch = tex.Width
                for ly = 0, h - 1 do
                    for lx = 0, w - 1 do
                        write_ptr[write_ptr_base + lx] = SampleCornerFillOrStroke(lx + 0.5, ly + 0.5, thickness, line_normals, line_distances, num_lines)
                    end
                    write_ptr_base = write_ptr_base + pitch
                end
            elseif add_and_draw and tex.Format == ImTextureFormat.RGBA32 then
                local write_ptr, write_ptr_base = tex:GetPixelsAt(x, y)
                local pitch = tex.Width * 4
                for ly = 0, h - 1 do
                    for lx = 0, w - 1 do
                        IM_BUF_WRITE_U32(write_ptr, write_ptr_base + lx * 4, IM_COL32(255, 255, 255, SampleCornerFillOrStroke(lx + 0.5, ly + 0.5, thickness, line_normals, line_distances, num_lines)))
                    end
                    write_ptr_base = write_ptr_base + pitch
                end
            end

            local uv0 = ImVec2(x + 1, y + 1) * atlas.TexUvScale
            local uv1 = ImVec2(x + 1 + size, y + 1 + size) * atlas.TexUvScale
            builder.TexUvCorners[n + thickness * IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX + 1] = ImVec4(uv0.x, uv0.y, uv1.x, uv1.y)

            x = x + w
            row_height = ImMax(row_height, h)
        end
        y = y + row_height
    end
end

function ImFontAtlasUpdateDrawListsSharedData(atlas)
    for _, shared_data in atlas.DrawListSharedDatas:iter() do
        if (shared_data.FontAtlas == atlas) then
            shared_data.TexUvWhitePixel = atlas.TexUvWhitePixel
            shared_data.TexUvLines = atlas.Builder.TexUvLines
            shared_data.TexUvCorners = atlas.Builder.TexUvCorners
        end
    end
end

function ImFontAtlasBuildInit(atlas)
    if atlas.FontLoader == nil then
        -- IMGUI_ENABLE_STB_TRUETYPE
        atlas:SetFontLoader(ImFontAtlasGetFontLoaderForStbTruetype())
    end

    if atlas.TexData == nil or atlas.TexData.Pixels == nil then
        ImFontAtlasTextureAdd(atlas, ImUpperPowerOfTwo(atlas.TexMinWidth), ImUpperPowerOfTwo(atlas.TexMinHeight))
    end
    atlas.Builder = ImFontAtlasBuilder()
    if atlas.FontLoader.LoaderInit then
        atlas.FontLoader.LoaderInit(atlas)
    end

    ImFontAtlasBuildUpdateRendererHasTexturesFromContext(atlas)

    ImFontAtlasPackInit(atlas)

    ImFontAtlasBuildUpdateTexData(atlas)

    ImFontAtlasBuildUpdatePointers(atlas)

    ImFontAtlasUpdateDrawListsSharedData(atlas)

    ImTextInitClassifiers()
end

--- @param atlas ImFontAtlas
function ImFontAtlasBuildDestroy(atlas)
    for _, font in atlas.Fonts:iter() do
        ImFontAtlasFontDestroyOutput(atlas, font)
    end
    if atlas.Builder and atlas.FontLoader and atlas.FontLoader.LoaderShutdown then
        atlas.FontLoader.LoaderShutdown(atlas)
        IM_ASSERT(atlas.FontLoaderData == nil)
    end
    atlas.Builder = nil
end

--- @param atlas    ImFontAtlas
--- @param old_font ImFont?
--- @param new_font ImFont?
function ImFontAtlasBuildNotifySetFont(atlas, old_font, new_font)
    for _, shared_data in atlas.DrawListSharedDatas:iter() do
        if shared_data.Font == old_font then
            shared_data.Font = new_font
        end
        local ctx = shared_data.Context
        if ctx then
            if old_font == nil and ctx.Font == nil and ctx.FontSizeBase == 0.0 then
                -- While this should work either way, we save ourselves the bother / debugging confusion of running ImGui code so early when it is not needed.
                -- Also fixes erroneously rewriting style.FontSizeBase during init if adding default fonts.

                goto __CONTINUE__
            end

            if ctx.IO.FontDefault == old_font then
                ctx.IO.FontDefault = new_font
            end
            if ctx.Font == old_font then
                local curr_ctx = ImGui.GetCurrentContext()
                local need_bind_ctx = ctx ~= curr_ctx
                if need_bind_ctx then
                    ImGui.SetCurrentContext(ctx)
                end
                ImGui.SetCurrentFont(new_font, ctx.FontSizeBase, ctx.FontSize)
                if need_bind_ctx then
                    ImGui.SetCurrentContext(curr_ctx)
                end
            end
            for _, font_stack_data in ctx.FontStack:iter() do
                if font_stack_data.Font == old_font then
                    font_stack_data.Font = new_font
                end
            end

            :: __CONTINUE__ ::
        end
    end
end

--- @param atlas ImFontAtlas
function ImFontAtlasBuildMain(atlas)
    IM_ASSERT(not atlas.Locked, "Cannot modify a locked ImFontAtlas!")
    if (atlas.TexData and atlas.TexData.Format ~= atlas.TexDesiredFormat) then
        ImFontAtlasBuildClear(atlas)
    end

    if atlas.Builder == nil then
        ImFontAtlasBuildInit(atlas)
    end

    -- Default font is none are specified
    if atlas.Sources.Size == 0 then
        atlas:AddFontDefault()
    end

    -- [LEGACY] For backends not supporting RendererHasTextures: preload all glyphs
    -- ImFontAtlasBuildUpdateRendererHasTexturesFromContext(atlas);
    -- if atlas.RendererHasTextures == false then
    --     ImFontAtlasBuildLegacyPreloadAllGlyphRanges(atlas)
    -- end

    atlas.TexIsBuilt = true
end

function IM_TEXTURE_DATA:DestroyPixels()
    self.Pixels = nil
    self.UseColors = false
end

function ImTextureDataGetFormatBytesPerPixel(format)
    if format == ImTextureFormat.Alpha8 then
        return 1
    elseif format == ImTextureFormat.RGBA32 then
        return 4
    end
    IM_ASSERT(false)
    return 0
end

function IM_TEXTURE_DATA:Create(format, w, h)
    IM_ASSERT(self.Status == ImTextureStatus.Destroyed)
    self:DestroyPixels()
    self.Format = format
    self.Status = ImTextureStatus.WantCreate
    self.Width = w
    self.Height = h
    self.BytesPerPixel = ImTextureDataGetFormatBytesPerPixel(format)
    self.UseColors = false
    self.Pixels = {}
    ImStd.memset(self.Pixels, 0, self.Width * self.Height * self.BytesPerPixel)
    self.UsedRect.x = 0
    self.UsedRect.y = 0
    self.UsedRect.w = 0
    self.UsedRect.h = 0
    self.UpdateRect.x = 65535
    self.UpdateRect.y = 65535
    self.UpdateRect.w = 0
    self.UpdateRect.h = 0
end

function IM_FONT_BAKED:ClearOutputData()
    self.FallbackAdvanceX = 0.0
    self.Glyphs:clear()
    self.IndexAdvanceX:clear()
    self.IndexLookup:clear()
    self.FallbackGlyphIndex = -1
    self.Ascent = 0.0
    self.Descent = 0.0
    self.MetricsTotalSurface = 0
end

--- @param c ImWchar
--- @return ImFontGlyph? glyph
--- @return int          glyph_idx # 1-based index, or -1 when no fallback exists
function IM_FONT_BAKED:FindGlyph(c)
    if c < self.IndexLookup.Size then
        local i = self.IndexLookup.Data[c + 1]
        if i == IM_FONTGLYPH_INDEX_NOT_FOUND then
            return self.Glyphs.Data[self.FallbackGlyphIndex], self.FallbackGlyphIndex
        end
        if i ~= IM_FONTGLYPH_INDEX_UNUSED then
            return self.Glyphs.Data[i], i
        end
    end

    local glyph = ImFontBaked_BuildLoadGlyph(self, c, nil)
    if glyph then
        return glyph, self.IndexLookup.Data[c + 1]
    end
    return self.Glyphs.Data[self.FallbackGlyphIndex], self.FallbackGlyphIndex
end

--- @param c ImWchar
--- @return ImFontGlyph?
function IM_FONT_BAKED:FindGlyphNoFallback(c)
    if c < self.IndexLookup.Size then -- IM_LIKELY
        local i = self.IndexLookup.Data[c + 1]
        if i == IM_FONTGLYPH_INDEX_NOT_FOUND then
            return nil
        end
        if i ~= IM_FONTGLYPH_INDEX_UNUSED then
            return self.Glyphs.Data[i]
        end
    end

    self.LoadNoFallback = true
    local glyph = ImFontBaked_BuildLoadGlyph(self, c, nil)
    self.LoadNoFallback = false
    return glyph
end

function IM_FONT:ClearOutputData()
    local atlas = self.OwnerAtlas
    if atlas ~= nil then
        ImFontAtlasFontDiscardBakes(atlas, self, 0)
    end

    for i = 1, (IM_UNICODE_CODEPOINT_MAX + 1) / 8192 / 8 do self.Used8kPagesMap[i] = 0 end
    self.LastBaked = nil
end

--- @param font_id            ImGuiID
--- @param baked_size         float
--- @param rasterizer_density float
--- @return ImGuiID
function ImFontAtlasBakedGetId(font_id, baked_size, rasterizer_density)
    local hashed_data = {font_id, baked_size, rasterizer_density}
    return ImHashData(hashed_data)
end

--- @param atlas                   ImFontAtlas
--- @param font                    ImFont
--- @param font_size               float
--- @param font_rasterizer_density float
--- @return ImFontBaked?
function ImFontAtlasBakedGetOrAdd(atlas, font, font_size, font_rasterizer_density)
    IM_ASSERT(font_size > 0.0 and font_rasterizer_density > 0.0)
    local baked_id = ImFontAtlasBakedGetId(font.FontId, font_size, font_rasterizer_density)
    local builder = atlas.Builder
    local baked = builder.BakedMap[baked_id]
    if baked ~= nil then
        IM_ASSERT(baked.Size == font_size and baked.OwnerFont == font and baked.BakedId == baked_id)

        return baked
    end

    if (bit.band(font.Flags, ImFontFlags.LockBakedSizes) ~= 0 or atlas.Locked) then
        baked = ImFontAtlasBakedGetClosestMatch(atlas, font, font_size, font_rasterizer_density)
        if baked ~= nil then
            return baked
        end
        if atlas.Locked then
            IM_ASSERT(not atlas.Locked, "Cannot use dynamic font size with a locked ImFontAtlas!")
            return nil
        end
    end

    baked = ImFontAtlasBakedAdd(atlas, font, font_size, font_rasterizer_density, baked_id)
    builder.BakedMap[baked_id] = baked

    return baked
end

--- @param atlas    ImFontAtlas
--- @param baked    ImFontBaked
--- @param src?     ImFontConfig
--- @param in_glyph ImFontGlyph
--- @return ImFontGlyph
function ImFontAtlasBakedAddFontGlyph(atlas, baked, src, in_glyph)
    local glyph_idx = baked.Glyphs.Size + 1
    baked.Glyphs:push_back(in_glyph)
    local glyph = baked.Glyphs.Data[glyph_idx]
    IM_ASSERT(baked.Glyphs.Size < 0xFFFE)

    if (glyph.PackId ~= ImFontAtlasRectId_Invalid) then
        local r = ImFontAtlasPackGetRect(atlas, glyph.PackId)
        IM_ASSERT(glyph.U0 == 0.0 and glyph.V0 == 0.0 and glyph.U1 == 0.0 and glyph.V1 == 0.0)
        glyph.U0 = (r.x) * atlas.TexUvScale.x
        glyph.V0 = (r.y) * atlas.TexUvScale.y
        glyph.U1 = (r.x + r.w) * atlas.TexUvScale.x
        glyph.V1 = (r.y + r.h) * atlas.TexUvScale.y
        baked.MetricsTotalSurface = baked.MetricsTotalSurface + r.w * r.h
    end

    if (src ~= nil) then
        local ref_size = baked.OwnerFont.Sources[1].SizePixels
        local offsets_scale = (ref_size ~= 0.0) and (baked.Size / ref_size) or 1.0
        local advance_x = ImClamp(glyph.AdvanceX, src.GlyphMinAdvanceX * offsets_scale, src.GlyphMaxAdvanceX * offsets_scale)
        if (advance_x ~= glyph.AdvanceX) then
            local char_off_x = src.PixelSnapH and ImTrunc((advance_x - glyph.AdvanceX) * 0.5) or (advance_x - glyph.AdvanceX) * 0.5
            glyph.X0 = glyph.X0 + char_off_x
            glyph.X1 = glyph.X1 + char_off_x
        end

        if (src.PixelSnapH) then
            advance_x = IM_ROUND(advance_x)
        end

        glyph.AdvanceX = advance_x + src.GlyphExtraAdvanceX
    end
    if (glyph.Colored) then
        atlas.TexData.UseColors  = true
        atlas.TexPixelsUseColors = true
    end

    local codepoint = glyph.Codepoint
    ImFontBaked_BuildGrowIndex(baked, codepoint + 1)
    baked.IndexAdvanceX.Data[codepoint + 1] = glyph.AdvanceX
    baked.IndexLookup.Data[codepoint + 1] = glyph_idx -- (ImU16)
    local page_n = math.floor(codepoint / 8192)
    baked.OwnerFont.Used8kPagesMap[bit.rshift(page_n, 3) + 1] = bit.bor(baked.OwnerFont.Used8kPagesMap[bit.rshift(page_n, 3) + 1], bit.lshift(1, bit.band(page_n, 7)))

    return glyph
end

--- @param atlas     ImFontAtlas
--- @param baked     ImFontBaked
--- @param src?      ImFontConfig
--- @param codepoint ImWchar
--- @param advance_x float
function ImFontAtlasBakedAddFontGlyphAdvancedX(atlas, baked, src, codepoint, advance_x)
    -- IM_UNUSED(atlas)
    if (src ~= nil) then
        local ref_size = baked.OwnerFont.Sources[1].SizePixels
        local offsets_scale = (ref_size ~= 0.0) and (baked.Size / ref_size) or 1.0
        advance_x = ImClamp(advance_x, src.GlyphMinAdvanceX * offsets_scale, src.GlyphMaxAdvanceX * offsets_scale)

        if (src.PixelSnapH) then
            advance_x = IM_ROUND(advance_x)
        end

        advance_x = advance_x + src.GlyphExtraAdvanceX
    end

    ImFontBaked_BuildGrowIndex(baked, codepoint + 1)
    baked.IndexAdvanceX.Data[codepoint + 1] = advance_x
end

--- @param size    float
--- @param density float?
--- @return ImFontBaked?
function IM_FONT:GetFontBaked(size, density)
    if not density then density = -1.0 end

    --- @type ImFontBaked?
    local baked = self.LastBaked

    size = ImGui.GetRoundedFontSize(size)

    if density < 0.0 then
        density = self.CurrentRasterizerDensity
    end
    if baked and baked.Size == size and baked.RasterizerDensity == density then
        return baked
    end

    local atlas = self.OwnerAtlas
    local builder = atlas.Builder
    baked = ImFontAtlasBakedGetOrAdd(atlas, self, size, density)
    if baked == nil then
        return nil
    end
    baked.LastUsedFrame = builder.FrameCount
    self.LastBaked = baked

    return baked
end

--- @param from_codepoint ImWchar
--- @param to_codepoint   ImWchar
function IM_FONT:AddRemapCodepoint(from_codepoint, to_codepoint)
    IM_ASSERT(to_codepoint >= 0 and to_codepoint <= IM_UNICODE_CODEPOINT_MAX)
    ImGuiStorage.SetInt(self.RemapPairs, from_codepoint, to_codepoint)
end

local IMFONT_REMAPVALUE_GLYPHIDX_SHIFT   = 0
local IMFONT_REMAPVALUE_GLYPHIDX_MASK    = 0xFFFF
local IMFONT_REMAPVALUE_FONTSRCIDX_SHIFT = 16
local IMFONT_REMAPVALUE_FONTSRCIDX_MASK  = 0xFF0000

--- @param from_codepoint ImWchar
--- @param font_src_idx   int # 1-based source index, or -1 for last added source
--- @param glyph_idx      int # Raw glyph index in TTF/OTF file
function IM_FONT:AddRemapCodepointToGlyphIndex(from_codepoint, font_src_idx, glyph_idx)
    if font_src_idx == -1 then
        font_src_idx = self.Sources.Size
    end
    IM_ASSERT(font_src_idx >= 1 and font_src_idx <= self.Sources.Size and bit.band(bit.lshift(font_src_idx - 1, IMFONT_REMAPVALUE_FONTSRCIDX_SHIFT), bit.bnot(IMFONT_REMAPVALUE_FONTSRCIDX_MASK)) == 0)
    IM_ASSERT(glyph_idx >= 0 and bit.band(bit.lshift(glyph_idx, IMFONT_REMAPVALUE_GLYPHIDX_SHIFT), bit.bnot(IMFONT_REMAPVALUE_GLYPHIDX_MASK)) == 0)
    local data = bit.bor(bit.lshift(1, 31), bit.lshift(font_src_idx - 1, IMFONT_REMAPVALUE_FONTSRCIDX_SHIFT), bit.lshift(glyph_idx, IMFONT_REMAPVALUE_GLYPHIDX_SHIFT))
    ImGuiStorage.SetInt(self.RemapPairs, from_codepoint, data)
end

--- @param atlas     ImFontAtlas
--- @param font      ImFont
--- @param codepoint ImWchar
--- @return ImWchar src_codepoint
--- @return int     src_font_idx
--- @return int     src_glyph_idx
--- @nodiscard
local function ImFontAtlas_FontHookRemapCodepoint(atlas, font, codepoint)
    -- IM_UNUSED(atlas)
    local data = ImGuiStorage.GetInt(font.RemapPairs, codepoint, codepoint)
    if bit.band(data, bit.lshift(1, 31)) ~= 0 then
        local font_src_idx = bit.rshift(bit.band(data, IMFONT_REMAPVALUE_FONTSRCIDX_MASK), IMFONT_REMAPVALUE_FONTSRCIDX_SHIFT) + 1
        local glyph_idx = bit.rshift(bit.band(data, IMFONT_REMAPVALUE_GLYPHIDX_MASK), IMFONT_REMAPVALUE_GLYPHIDX_SHIFT)
        return -1, font_src_idx, glyph_idx
    end
    return data, -1, -1
end

--- @param baked                ImFontBaked
--- @param codepoint            ImWchar
--- @param only_load_advance_x? float
--- @return ImFontGlyph?
--- @return float?       # Updated `only_load_advance_x`
function ImFontBaked_BuildLoadGlyph(baked, codepoint, only_load_advance_x)
    local font = baked.OwnerFont
    local atlas = font.OwnerAtlas
    if atlas.Locked or bit.band(font.Flags, ImFontFlags.NoLoadGlyphs) ~= 0 then
        if baked.FallbackGlyphIndex == -1 and baked.LoadNoFallback == false then
            ImFontAtlasBuildSetupFontBakedFallback(baked)
        end

        return nil, only_load_advance_x
    end

    local src_codepoint, src_font_idx, src_glyph_idx = ImFontAtlas_FontHookRemapCodepoint(atlas, font, codepoint)

    if (codepoint == font.EllipsisChar and font.EllipsisAutoBake) then
        local glyph = ImFontAtlasBuildSetupFontBakedEllipsis(atlas, baked)
        if (glyph) then
            return glyph, only_load_advance_x
        end
    end

    local loader_user_data_p = baked.FontLoaderDatas
    for src_n = 1, font.Sources.Size do
        local src = font.Sources[src_n]
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        local glyph_index
        local glyph_buf
        local ret

        if src_codepoint ~= -1 then
            if src.GlyphExcludeRanges and not ImFontAtlasBuildAcceptCodepointForSource(src, src_codepoint) then
                goto __CONTINUE__
            end
            glyph_index = loader.FontSrcGetGlyphIndexFromCodepoint(atlas, src, src_codepoint)
        else
            if src_n ~= src_font_idx then
                goto __CONTINUE__
            end
            glyph_index = src_glyph_idx
        end
        if glyph_index == 0 then
            goto __CONTINUE__
        end

        if only_load_advance_x == nil then
            glyph_buf = ImFontGlyph()
            glyph_buf.Codepoint = codepoint
            if loader.FontBakedLoadGlyph(atlas, src, baked, loader_user_data_p, glyph_index, glyph_buf, nil) then
                glyph_buf.SourceIdx = src_n
                return ImFontAtlasBakedAddFontGlyph(atlas, baked, src, glyph_buf)
            end
        else
            ret, only_load_advance_x = loader.FontBakedLoadGlyph(atlas, src, baked, loader_user_data_p, glyph_index, nil, only_load_advance_x)
            if ret then
                --- @cast only_load_advance_x float
                ImFontAtlasBakedAddFontGlyphAdvancedX(atlas, baked, src, codepoint, only_load_advance_x)
                return nil, only_load_advance_x
            end
        end

        :: __CONTINUE__ ::
        -- loader_user_data_p = loader_user_data_p + loader.FontBakedSrcLoaderDataSize
    end

    if (baked.LoadNoFallback) then
        return nil, only_load_advance_x
    end
    if (baked.FallbackGlyphIndex == -1) then
        ImFontAtlasBuildSetupFontBakedFallback(baked)
    end

    ImFontBaked_BuildGrowIndex(baked, codepoint + 1);
    baked.IndexAdvanceX.Data[codepoint + 1] = baked.FallbackAdvanceX
    baked.IndexLookup.Data[codepoint + 1] = IM_FONTGLYPH_INDEX_NOT_FOUND

    return nil, only_load_advance_x
end

--- @param baked ImFontBaked
--- @param codepoint ImWchar
--- @return float
function ImFontBaked_BuildLoadGlyphAdvanceX(baked, codepoint)
    if (baked.Size >= IMGUI_FONT_SIZE_THRESHOLD_FOR_LOADADVANCEXONLYMODE) or baked.LoadNoRenderOnLayout then
        local only_advance_x = 0.0
        local glyph
        glyph, only_advance_x = ImFontBaked_BuildLoadGlyph(baked, codepoint, only_advance_x)
        --- @cast only_advance_x float
        return glyph and glyph.AdvanceX or only_advance_x
    else
        local glyph = ImFontBaked_BuildLoadGlyph(baked, codepoint, nil)
        return glyph and glyph.AdvanceX or baked.FallbackAdvanceX
    end
end

--- @param c ImWchar
--- @return bool
function IM_FONT:IsGlyphInFont(c)
    local atlas = self.OwnerAtlas
    local _, src_font_idx, src_glyph_idx = ImFontAtlas_FontHookRemapCodepoint(atlas, self, c)
    if src_font_idx ~= -1 then
        local src = self.Sources[src_font_idx]
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        return loader.FontSrcContainsGlyph ~= nil and loader.FontSrcContainsGlyph(atlas, src, src_glyph_idx)
    end
    for _, src in self.Sources:iter() do
        local loader = src.FontLoader and src.FontLoader or atlas.FontLoader
        if loader.FontSrcGetGlyphIndexFromCodepoint(atlas, src, c) ~= 0 then
            return true
        end
    end

    return false
end

--- @param c ImWchar
--- @return float
function IM_FONT_BAKED:GetCharAdvance(c)
    if c < self.IndexAdvanceX.Size then
        local x = self.IndexAdvanceX.Data[c + 1]
        if x >= 0.0 then
            return x
        end
    end
    return ImFontBaked_BuildLoadGlyphAdvanceX(self, c)
end

function BuildLoadGlyphGetAdvanceOrFallback(baked, codepoint)
    return ImFontBaked_BuildLoadGlyphAdvanceX(baked, codepoint)
end

--- @param text       ImString
--- @param text_begin int
--- @param text_end   int
--- @param flags      ImDrawTextFlags
--- @return int
local function ImTextCalcWordWrapNextLineStart(text, text_begin, text_end, flags)
    local pos = text_begin

    if bit.band(flags, ImDrawTextFlags.WrapKeepBlanks) == 0 then
        while pos < text_end and ImCharIsBlankA(ImStrByte(text, pos)) do
            pos = pos + 1
        end
    end

    if pos < text_end and ImStrByte(text, pos) == 10 then -- '\n'
        pos = pos + 1
    end

    return pos
end

--- @param bits          ImU32[]
--- @param codepoint_min unsigned_int
--- @param codepoint_end unsigned_int
--- @param char_class    ImWcharClass
function ImTextClassifierClear(bits, codepoint_min, codepoint_end, char_class)
    for c = codepoint_min, codepoint_end - 1 do
        ImTextClassifierSetCharClass(bits, codepoint_min, codepoint_end, char_class, c)
    end
end

--- @param bits          ImU32[]
--- @param codepoint_min unsigned_int
--- @param codepoint_end unsigned_int
--- @param char_class    ImWcharClass
--- @param c             unsigned_int
function ImTextClassifierSetCharClass(bits, codepoint_min, codepoint_end, char_class, c)
    IM_ASSERT(c >= codepoint_min and c < codepoint_end)
    -- IM_UNUSED(codepoint_end)
    c = c - codepoint_min
    local shift = bit.lshift(bit.band(c, 15), 1)
    bits[bit.rshift(c, 4) + 1] = bit.bor(bit.band(bits[bit.rshift(c, 4) + 1], bit.bnot(bit.lshift(0x03, shift))), bit.lshift(char_class, shift))
end

function ImTextClassifierSetCharClassFromStr(bits, codepoint_min, codepoint_end, char_class, s)
    local s_end = #s + 1
    local pos = 1
    while (pos < s_end) do
        local wanted, c = ImStd.ImTextCharFromUtf8(s, pos, s_end)
        pos = pos + wanted
        ImTextClassifierSetCharClass(bits, codepoint_min, codepoint_end, char_class, c)
    end
end

function ImTextClassifierGet(_BITS, _CHAR_OFFSET)
    return bit.band(bit.rshift(_BITS[bit.rshift(_CHAR_OFFSET, 4) + 1], bit.lshift(bit.band(_CHAR_OFFSET, 15), 1)), 0x03)
end

local g_CharClassifierIsSeparator_0000_007f = {} for i = 1, 128 / 16 do g_CharClassifierIsSeparator_0000_007f[i] = 0 end
local g_CharClassifierIsSeparator_3000_300f = {} for i = 1, 16 / 16 do g_CharClassifierIsSeparator_3000_300f[i] = 0 end

function ImTextInitClassifiers()
    if (ImTextClassifierGet(g_CharClassifierIsSeparator_0000_007f, 44) ~= 0) then
        return
    end

    ImTextClassifierClear(g_CharClassifierIsSeparator_0000_007f, 0, 128, ImWcharClass.Other)
    ImTextClassifierSetCharClassFromStr(g_CharClassifierIsSeparator_0000_007f, 0, 128, ImWcharClass.Blank, " \t")
    ImTextClassifierSetCharClassFromStr(g_CharClassifierIsSeparator_0000_007f, 0, 128, ImWcharClass.Punct, ".,;!?\"")

    ImTextClassifierClear(g_CharClassifierIsSeparator_3000_300f, 0x3000, 0x300F, ImWcharClass.Other)
    ImTextClassifierSetCharClass(g_CharClassifierIsSeparator_3000_300f, 0x3000, 0x300F, ImWcharClass.Blank, 0x3000)
    ImTextClassifierSetCharClass(g_CharClassifierIsSeparator_3000_300f, 0x3000, 0x300F, ImWcharClass.Punct, 0x3001)
    ImTextClassifierSetCharClass(g_CharClassifierIsSeparator_3000_300f, 0x3000, 0x300F, ImWcharClass.Punct, 0x3002)
end

--- @param font       ImFont
--- @param size       float
--- @param text       ImString
--- @param pos        int
--- @param text_end   int
--- @param wrap_width float
--- @param flags      ImDrawTextFlags
--- @return int
function ImFontCalcWordWrapPositionEx(font, size, text, pos, text_end, wrap_width, flags)
    local baked = font:GetFontBaked(size)
    local scale = size / baked.Size

    local line_width = 0.0
    local blank_width = 0.0
    wrap_width = wrap_width / scale

    local s = pos
    IM_ASSERT(text_end ~= nil)

    local prev_type = ImWcharClass.Other
    local keep_blanks = bit.band(flags, ImDrawTextFlags.WrapKeepBlanks) ~= 0

    local span_end = s
    local span_width = 0.0

    while s < text_end do
        --- @type unsigned_int
        local c = ImStrByte(text, s)
        local next_s
        if c < 0x80 then
            next_s = s + 1
        else
            local wanted, out_char = ImStd.ImTextCharFromUtf8(text, s, text_end)
            c = out_char
            next_s = s + wanted
        end

        if c < 32 then
            if c == 10 then -- '\n'
                return s
            end
            if c == 13 then -- '\r'
                s = next_s

                goto __CONTINUE__
            end
        end

        local char_width = (c < baked.IndexAdvanceX.Size) and baked.IndexAdvanceX.Data[c + 1] or -1.0
        if char_width < 0.0 then
            char_width = BuildLoadGlyphGetAdvanceOrFallback(baked, c)
        end

        local curr_type
        if c < 128 then
            curr_type = ImTextClassifierGet(g_CharClassifierIsSeparator_0000_007f, c)
        elseif (c >= 0x3000 and c < 0x3010) then
            curr_type = ImTextClassifierGet(g_CharClassifierIsSeparator_3000_300f, bit.band(c, 15))
        else
            curr_type = ImWcharClass.Other
        end

        if curr_type == ImWcharClass.Blank then
            if (prev_type ~= ImWcharClass.Blank and not keep_blanks) then
                span_end = s
                line_width = line_width + span_width
                span_width = 0.0
            end

            blank_width = blank_width + char_width
        else
            if (prev_type == ImWcharClass.Punct and curr_type ~= ImWcharClass.Punct and not (c >= 48 and c <= 57)) then
                span_end = s
                line_width = line_width + (span_width + blank_width)
                blank_width = 0.0
                span_width = 0.0
            elseif (prev_type == ImWcharClass.Blank and keep_blanks) then
                span_end = s
                line_width = line_width + (span_width + blank_width)
                blank_width = 0.0
                span_width = 0.0
            end

            span_width = span_width + char_width
        end

        if (span_width + blank_width + line_width > wrap_width) then
            if span_width + blank_width > wrap_width then
                break
            end

            return span_end
        end

        prev_type = curr_type
        s = next_s

        :: __CONTINUE__ ::
    end

    if s == pos and s < text_end then
        local bytes = ImStd.ImTextCountUtf8BytesFromChar(text, s, text_end)

        return s + bytes
    end

    return s
end

--- @param font              ImFont
--- @param size              float
--- @param max_width         float
--- @param wrap_width        float
--- @param text              ImString
--- @param text_begin        int
--- @param text_end_display? int
--- @param text_end?         int
--- @param out_offset?       ImVec2
--- @param flags             ImDrawTextFlags
--- @return ImVec2 text_size
--- @return int    remaining
function ImFontCalcTextSizeEx(font, size, max_width, wrap_width, text, text_begin, text_end_display, text_end, out_offset, flags)
    if not text_end then
        text_end = #text + 1
    end
    if not text_end_display then
        text_end_display = text_end
    end

    local baked = font:GetFontBaked(size)
    local line_height = size
    local scale = line_height / baked.Size

    local text_size = ImVec2()
    local line_width = 0.0

    local word_wrap_enabled = (wrap_width > 0.0)
    local word_wrap_eol

    local s = text_begin
    while s < text_end_display do
        if word_wrap_enabled then
            if not word_wrap_eol then
                word_wrap_eol = ImFontCalcWordWrapPositionEx(font, size, text, s, text_end, wrap_width - line_width, flags)
            end

            if s >= word_wrap_eol then
                if text_size.x < line_width then
                    text_size.x = line_width
                end
                text_size.y = text_size.y + line_height
                line_width = 0.0
                s = ImTextCalcWordWrapNextLineStart(text, s, text_end, flags)
                if bit.band(flags, ImDrawTextFlags.StopOnNewLine) ~= 0 then
                    break
                end
                word_wrap_eol = nil

                goto __CONTINUE__
            end
        end

        local prev_s = s
        local c = ImStrByte(text, s)
        if c < 0x80 then
            s = s + 1
        else
            local wanted, out_char = ImStd.ImTextCharFromUtf8(text, s, text_end)
            c = out_char
            s = s + wanted
        end

        if c == 10 then -- '\n'
            text_size.x = ImMax(text_size.x, line_width)
            text_size.y = text_size.y + line_height
            line_width = 0.0
            if bit.band(flags, ImDrawTextFlags.StopOnNewLine) ~= 0 then
                break
            end

            goto __CONTINUE__
        end

        if c == 13 then -- '\r'
            goto __CONTINUE__
        end

        local char_width = (c < baked.IndexAdvanceX.Size) and baked.IndexAdvanceX.Data[c + 1] or -1.0
        if (char_width < 0.0) then
            char_width = BuildLoadGlyphGetAdvanceOrFallback(baked, c)
        end
        char_width = char_width * scale

        if (line_width + char_width >= max_width) then
            s = prev_s
            break
        end

        line_width = line_width + char_width

        :: __CONTINUE__ ::
    end

    if (text_size.x < line_width) then
        text_size.x = line_width
    end

    if out_offset then
        out_offset.x = line_width
        out_offset.y = text_size.y + line_height
    end

    if (line_width > 0 or text_size.y == 0.0) then
        text_size.y = text_size.y + line_height
    end

    local out_remaining = s

    return text_size, out_remaining
end

--- @param size       float
--- @param max_width  float
--- @param wrap_width float
--- @param text       ImString
--- @param text_begin int
--- @param text_end?  int
function IM_FONT:CalcTextSizeA(size, max_width, wrap_width, text, text_begin, text_end)
    return ImFontCalcTextSizeEx(self, size, max_width, wrap_width, text, text_begin, text_end, text_end, nil, ImDrawTextFlags.None)
end

--- Note: as with every ImDrawList drawing function, this expects that the font atlas texture is bound.
--- @param draw_list     ImDrawList
--- @param size          float
--- @param pos           ImVec2
--- @param col           ImU32
--- @param c             ImWchar
--- @param cpu_fine_clip ImVec4
function IM_FONT:RenderChar(draw_list, size, pos, col, c, cpu_fine_clip)
    local baked = self:GetFontBaked(size)
    local glyph = baked:FindGlyph(c)
    if not glyph or not glyph.Visible then
        return
    end
    if glyph.Colored then
        col = bit.bor(col, bit.bnot(IM_COL32_A_MASK))
    end

    local scale
    if size >= 0.0 then
        scale = size / baked.Size
    else
        scale = 1.0
    end

    local x = pos.x
    local y = pos.y
    if bit.band(draw_list.Flags, ImDrawFlags.TextNoPixelSnap) == 0 then
        x = IM_TRUNC(x)
        y = IM_TRUNC(y)
    end

    local x1 = x + glyph.X0 * scale
    local x2 = x + glyph.X1 * scale
    if cpu_fine_clip and (x1 > cpu_fine_clip.z or x2 < cpu_fine_clip.x) then
        return
    end

    local y1 = y + glyph.Y0 * scale
    local y2 = y + glyph.Y1 * scale
    local u1 = glyph.U0
    local v1 = glyph.V0
    local u2 = glyph.U1
    local v2 = glyph.V1

    -- Always CPU fine clip. Code extracted from RenderText().
    -- CPU side clipping used to fit text in their frame when the frame is too small. Only does clipping for axis aligned quads.
    if cpu_fine_clip then
        if x1 < cpu_fine_clip.x then u1 = u1 + (1.0 - (x2 - cpu_fine_clip.x) / (x2 - x1)) * (u2 - u1); x1 = cpu_fine_clip.x end
        if y1 < cpu_fine_clip.y then v1 = v1 + (1.0 - (y2 - cpu_fine_clip.y) / (y2 - y1)) * (v2 - v1); y1 = cpu_fine_clip.y end
        if x2 > cpu_fine_clip.z then u2 = u1 + ((cpu_fine_clip.z - x1) / (x2 - x1)) * (u2 - u1); x2 = cpu_fine_clip.z end
        if y2 > cpu_fine_clip.w then v2 = v1 + ((cpu_fine_clip.w - y1) / (y2 - y1)) * (v2 - v1); y2 = cpu_fine_clip.w end
        if y1 >= y2 then return end
    end
    draw_list:PrimReserve(6, 4)
    draw_list:PrimRectUV(ImVec2(x1, y1), ImVec2(x2, y2), ImVec2(u1, v1), ImVec2(u2, v2), col)
end

function IM_FONT_ATLAS:AddFont(font_cfg_in)
    IM_ASSERT(not self.Locked, "Cannot modify a locked ImFontAtlas!")
    IM_ASSERT((font_cfg_in.FontData ~= nil and font_cfg_in.FontDataSize > 0) or (font_cfg_in.FontLoader ~= nil))
    IM_ASSERT(font_cfg_in.SizePixels > 0.0, "Is ImFontConfig struct correctly initialized?")
    IM_ASSERT(font_cfg_in.RasterizerDensity > 0.0, "Is ImFontConfig struct correctly initialized?")

    if font_cfg_in.GlyphOffset.x ~= 0.0 or font_cfg_in.GlyphOffset.y ~= 0.0 or
        font_cfg_in.GlyphMinAdvanceX ~= 0.0 or font_cfg_in.GlyphMaxAdvanceX ~= FLT_MAX then
        IM_ASSERT(font_cfg_in.SizePixels ~= 0.0,
            "Specifying glyph offset/advances requires a reference size to base it on.")
    end

    if self.Builder == nil then
        ImFontAtlasBuildInit(self)
    end

    local is_first_font = (self.Fonts.Size == 0)
    local font
    if not font_cfg_in.MergeMode then
        font = ImFont()
        font.FontId = self.FontNextUniqueID
        self.FontNextUniqueID = self.FontNextUniqueID + 1
        font.Flags = font_cfg_in.Flags
        font.LegacySize = font_cfg_in.SizePixels
        font.CurrentRasterizerDensity = font_cfg_in.RasterizerDensity
        self.Fonts:push_back(font)
    else
        IM_ASSERT(self.Fonts.Size > 0, "Cannot use MergeMode for the first font!")
        font = (font_cfg_in.DstFont ~= nil) and font_cfg_in.DstFont or self.Fonts:back()
        ImFontAtlasFontDiscardBakes(self, font, 0)
    end

    self.Sources:push_back(font_cfg_in)
    local font_cfg = self.Sources:back()
    if (font_cfg.DstFont == nil) then
        font_cfg.DstFont = font
    end
    font.Sources:push_back(font_cfg)
    ImFontAtlasBuildUpdatePointers(self)

    if font_cfg.GlyphExcludeRanges ~= nil then
        local size = 0
        for _, v in ipairs(font_cfg.GlyphExcludeRanges) do if v == 0 then break end size = size + 1 end
        IM_ASSERT(bit.band(size, 1) == 0, "GlyphExcludeRanges[] size must be multiple of two!")
        IM_ASSERT(size <= 64, "GlyphExcludeRanges[] size must be small!")
    end

    if font_cfg.FontLoader ~= nil then
        IM_ASSERT(font_cfg.FontLoader.FontSrcGetGlyphIndexFromCodepoint ~= nil and font_cfg.FontLoader.FontBakedLoadGlyph ~= nil)
        IM_ASSERT(font_cfg.FontLoader.LoaderInit == nil and font_cfg.FontLoader.LoaderShutdown == nil)
    end
    if font_cfg_in.MergeMode and font_cfg_in.SizePixels > 0 then
        IM_ASSERT(bit.band(font.Flags, ImFontFlags.ImplicitRefSize) == 0, "Cannot use MergeMode with an explicit reference size when the destination font used an implicit reference size!")
    end
    IM_ASSERT(font_cfg.FontLoaderData == nil)

    if not ImFontAtlasFontSourceInit(self, font_cfg) then
        ImFontAtlasFontDestroySourceData(self, font_cfg)
        self.Sources:pop_back()
        font.Sources:pop_back()
        if not font_cfg.MergeMode then
            font = nil
            self.Fonts:pop_back()
        end
        return nil
    end
    ImFontAtlasFontSourceAddToFont(self, font, font_cfg)

    if (is_first_font) then
        ImFontAtlasBuildNotifySetFont(self, nil, font)
        self.Builder.LoadedFontDefaultAsVector = -1
    end

    return font
end

--- @param atlas ImFontAtlas
--- @return bool
function ImFontAtlasHeuristicShouldUseDefaultVectorFont(atlas)
    local ctx = atlas.OwnerContext
    if ctx == nil then
        return true
    end
    local fb_scale = (ctx.IO.DisplayFramebufferScale.x ~= 0.0) and ctx.IO.DisplayFramebufferScale.x or 1.0
    if ctx.IO.DisplayFramebufferScale.x == 1.0 and ctx.IO.DisplaySize.x <= 0.0 and ctx.IO.ConfigMacOSXBehaviors then
        fb_scale = 2.0
    end
    local scale = ctx.Style.FontScaleMain * ctx.Style.FontScaleDpi * fb_scale
    local expected_font_size = ((ctx.Style.FontSizeBase > 0.0) and ctx.Style.FontSizeBase or 13.0) * scale
    return expected_font_size >= 15.0
end

--- @param font_cfg? ImFontConfig
function IM_FONT_ATLAS:AddFontDefault(font_cfg)
    local use_vector_font = ImFontAtlasHeuristicShouldUseDefaultVectorFont(self)
    local font
    if use_vector_font then
        font = self:AddFontDefaultVector(font_cfg)
    else
        font = self:AddFontDefaultBitmap(font_cfg)
    end
    if self.Fonts.Size == 1 then
        self.Builder.LoadedFontDefaultAsVector = use_vector_font and 1 or 0
    end
    return font
end

function IM_FONT_ATLAS:AddFontFromMemoryTTF(font_data, font_data_size, size_pixels, font_cfg_template, glyph_ranges)
    IM_ASSERT(not self.Locked, "Cannot modify a locked ImFontAtlas!")
    local font_cfg = font_cfg_template and font_cfg_template or ImFontConfig()
    IM_ASSERT(font_cfg.FontData == nil)
    IM_ASSERT(font_data_size > 100, "Incorrect value for font_data_size!")
    font_cfg.FontData = font_data
    font_cfg.FontDataSize = font_data_size
    font_cfg.SizePixels = (size_pixels > 0.0) and size_pixels or font_cfg.SizePixels
    if glyph_ranges then
        font_cfg.GlyphRanges = glyph_ranges
    end
    return self:AddFont(font_cfg)
end

-- TODO: GetDefaultCompressedFontDataProggyClean, GetDefaultCompressedFontDataProggyForever
function IM_FONT_ATLAS:AddFontFromMemoryCompressedTTF()
    -- TODO:
end

function IM_FONT_ATLAS:AddFontFromFileTTF(filename, size_pixels, font_cfg_template, glyph_ranges)
    IM_ASSERT(not self.Locked, "Cannot modify a locked ImFontAtlas!")

    local data, data_size = ImStd.ImFileLoadToMemory(filename, "rb")
    if not data then
        if (font_cfg_template == nil or (bit.band(font_cfg_template.Flags, ImFontFlags.NoLoadError) == 0)) then
            -- IMGUI_DEBUG_LOG("While loading '%s'\n", filename)
            IM_ASSERT_USER_ERROR(0, "Could not load font file!")
        end

        return nil
    end

    local font_cfg = font_cfg_template and font_cfg_template or ImFontConfig()
    if not font_cfg.Name or font_cfg.Name == "" then
        for i = #filename, 1, -1 do
            local c = string.byte(filename, i, i)
            if (c == 47 or c == 92) then -- '/' or '\\'
                font_cfg.Name = string.sub(filename, i + 1)
                break
            end
        end
    end

    return self:AddFontFromMemoryTTF(data, data_size, size_pixels, font_cfg, glyph_ranges)
end

function ImGui_GetDefaultFontDataProggyClean()
    return ImStd.ImFileLoadToMemory("resource/fonts/ProggyClean.ttf", "rb")
end

function ImGui_GetDefaultFontDataProggyForever()
    return ImStd.ImFileLoadToMemory("resource/fonts/ProggyForever.ttf", "rb")
end

-- TODO: IMGUI_DISABLE_DEFAULT_FONT, IMGUI_DISABLE_DEFAULT_FONT_BITMAP
--- @param font_cfg_template ImFontConfig
function IM_FONT_ATLAS:AddFontDefaultBitmap(font_cfg_template)
    local font_cfg = font_cfg_template and font_cfg_template or ImFontConfig()
    if not font_cfg_template then
        font_cfg.PixelSnapH = true
    end
    if font_cfg.SizePixels <= 0.0 then
        font_cfg.SizePixels = 13.0
        font_cfg.Flags = bit.bor(font_cfg.Flags, ImFontFlags.ImplicitRefSize)
    end
    if not font_cfg.Name or font_cfg.Name == "" then
        font_cfg.Name = "ProggyClean.ttf"
    end
    font_cfg.EllipsisChar = 0x0085
    font_cfg.GlyphOffset.y = font_cfg.GlyphOffset.y +  1.0 * (font_cfg.SizePixels / 13.0)

    local ttf_data, ttf_data_size = ImGui_GetDefaultFontDataProggyClean()
    return self:AddFontFromMemoryTTF(ttf_data, ttf_data_size, font_cfg.SizePixels, font_cfg)
end

--- @param font_cfg_template ImFontConfig
function IM_FONT_ATLAS:AddFontDefaultVector(font_cfg_template)
    local font_cfg = font_cfg_template and font_cfg_template or ImFontConfig()
    if not font_cfg_template then
        font_cfg.PixelSnapH = true
    end
    if font_cfg.SizePixels <= 0.0 then
        font_cfg.SizePixels = 13.0
        font_cfg.Flags = bit.bor(font_cfg.Flags, ImFontFlags.ImplicitRefSize)
    end
    if not font_cfg.Name or font_cfg.Name == "" then
        font_cfg.Name = "ProggyForever.ttf"
    end
    font_cfg.ExtraSizeScale = font_cfg.ExtraSizeScale * 1.015
    font_cfg.GlyphOffset.y = font_cfg.GlyphOffset.y + 0.5 * (font_cfg.SizePixels / 16.0)

    local ttf_data, ttf_data_size = ImGui_GetDefaultFontDataProggyForever()
    return self:AddFontFromMemoryTTF(ttf_data, ttf_data_size, font_cfg.SizePixels, font_cfg)
end

function IM_FONT_ATLAS:GetCustomRect(id, out_r)
    local r = ImFontAtlasPackGetRectSafe(self, id)
    if r == nil then
        return false
    end
    IM_ASSERT(self.TexData.Width > 0 and self.TexData.Height > 0)
    if out_r == nil then
        return true
    end
    out_r.x = r.x
    out_r.y = r.y
    out_r.w = r.w
    out_r.h = r.h
    ImVec2_Copy(out_r.uv0, ImVec2((r.x), (r.y)) * self.TexUvScale)
    ImVec2_Copy(out_r.uv1, ImVec2((r.x + r.w), (r.y + r.h)) * self.TexUvScale)

    return true
end

--- @param atlas         ImFontAtlas
--- @param cursor_type   ImGuiMouseCursor
--- @param out_offset    ImVec2
--- @param out_size      ImVec2
--- @param out_uv_border ImVec2[]
--- @param out_uv_fill   ImVec2[]
function ImFontAtlasGetMouseCursorTexData(atlas, cursor_type, out_offset, out_size, out_uv_border, out_uv_fill)
    if cursor_type <= ImGuiMouseCursor.None or cursor_type >= ImGuiMouseCursor.COUNT then
        return false
    end
    if bit.band(atlas.Flags, ImFontAtlasFlags.NoMouseCursors) ~= 0 then
        return false
    end

    local r = ImFontAtlasPackGetRect(atlas, atlas.Builder.PackIdMouseCursors)
    local pos = FONT_ATLAS_DEFAULT_TEX_CURSOR_DATA[cursor_type + 1][1] + ImVec2(r.x, r.y)
    local size = FONT_ATLAS_DEFAULT_TEX_CURSOR_DATA[cursor_type + 1][2]
    ImVec2_Copy(out_size, size)
    ImVec2_Copy(out_offset, FONT_ATLAS_DEFAULT_TEX_CURSOR_DATA[cursor_type + 1][3])
    ImVec2_Copy(out_uv_border[1], (pos) * atlas.TexUvScale)
    ImVec2_Copy(out_uv_border[2], (pos + size) * atlas.TexUvScale)
    pos.x = pos.x + (FONT_ATLAS_DEFAULT_TEX_DATA_W + 1)
    ImVec2_Copy(out_uv_fill[1], (pos) * atlas.TexUvScale)
    ImVec2_Copy(out_uv_fill[2], (pos + size) * atlas.TexUvScale)

    return true
end

function IM_FONT_ATLAS:AddCustomRect(width, height, out_r)
    IM_ASSERT(width > 0 and width <= 0xFFFF)
    IM_ASSERT(height > 0 and height <= 0xFFFF)

    if (self.Builder == nil) then
        ImFontAtlasBuildInit(self)
    end

    local r_id = ImFontAtlasPackAddRect(self, width, height)
    if (r_id == ImFontAtlasRectId_Invalid) then
        return ImFontAtlasRectId_Invalid
    end
    if (out_r ~= nil) then
        self:GetCustomRect(r_id, out_r)
    end

    if (self.RendererHasTextures) then
        local r = ImFontAtlasPackGetRect(self, r_id)
        ImFontAtlasTextureBlockQueueUpload(self, self.TexData, r.x, r.y, r.w, r.h)
    end

    return r_id
end

local function IM_NORMALIZE2F_OVER_ZERO(VX, VY)
    local d2 = VX * VX + VY * VY
    if d2 > 0.0 then
        local inv_len = ImRsqrt(d2)
        VX = VX * inv_len
        VY = VY * inv_len
    end
    return VX, VY
end

local function IM_FIXNORMAL2F(VX, VY)
    local IM_FIXNORMAL2F_MAX_INVLEN2 = 100

    local d2 = VX * VX + VY * VY
    if d2 > 0.000001 then
        local inv_len2 = 1.0 / d2
        if inv_len2 > IM_FIXNORMAL2F_MAX_INVLEN2 then
            inv_len2 = IM_FIXNORMAL2F_MAX_INVLEN2
        end
        VX = VX * inv_len2
        VY = VY * inv_len2
    end
    return VX, VY
end

function IM_DRAW_DATA:Clear()
    self.Valid = false
    self.FrameCount = 0; self.TotalIdxCount = 0; self.TotalVtxCount = 0
    self.CmdLists:resize(0)
    self.DisplayPos       = ImVec2(0.0, 0.0)
    self.DisplaySize      = ImVec2(0.0, 0.0)
    self.FramebufferScale = ImVec2(0.0, 0.0)
    self.OwnerViewport    = nil
    self.Textures         = nil
end

function ImGui.AddDrawListToDrawDataEx(draw_data, out_list, draw_list)
    if draw_list.CmdBuffer.Size == 0 then
        return
    end
    if draw_list.CmdBuffer.Size == 1 and draw_list.CmdBuffer.Data[1].ElemCount == 0 and draw_list.CmdBuffer.Data[1].UserCallback == nil then
        return
    end

    IM_ASSERT(draw_list.VtxBuffer.Size == 0 or draw_list._VtxWritePtr == draw_list.VtxBuffer.Size + 1)
    IM_ASSERT(draw_list.IdxBuffer.Size == 0 or draw_list._IdxWritePtr == draw_list.IdxBuffer.Size + 1)
    if bit.band(draw_list.Flags, ImDrawFlags.UseVtxOffset) == 0 then
        IM_ASSERT(draw_list._VtxCurrentIdx == draw_list.VtxBuffer.Size + 1)
    end

    out_list:push_back(draw_list)
    draw_data.TotalVtxCount = draw_data.TotalVtxCount + draw_list.VtxBuffer.Size
    draw_data.TotalIdxCount = draw_data.TotalIdxCount + draw_list.IdxBuffer.Size
end

function IM_DRAW_DATA:AddDrawList(draw_list)
    draw_list:_PopUnusedDrawCmd()
    ImGui.AddDrawListToDrawDataEx(self, self.CmdLists, draw_list)
end

local IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_MIN = 4
local IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_MAX = 512

IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC = function(_RAD, _MAXERROR) return ImClamp(IM_ROUNDUP_TO_EVEN(ImCeil(IM_PI / ImAcos(1 - ImMin(_MAXERROR, _RAD) / _RAD))), IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_MIN, IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_MAX) end
local function IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC_R(_N, _MAXERROR) return (_MAXERROR / (1 - ImCos(IM_PI / ImMax(_N, IM_PI)))) end
local function IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC_ERROR(_N, _RAD)  return ((1 - ImCos(IM_PI / ImMax(_N, IM_PI))) / _RAD) end

function IM_DRAW_LIST_SHARED_DATA:SetCircleTessellationMaxError(max_error)
    if self.CircleTessellationMaxError == max_error then
        return
    end

    IM_ASSERT(max_error > 0)

    self.CircleTessellationMaxError = max_error
    for i = 1, 64 do -- IM_COUNTOF(CircleSegmentCounts)
        local radius = (i - 1)
        self.CircleSegmentCounts[i] = (i > 1) and IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC(radius, self.CircleTessellationMaxError) or IM_DRAWLIST_ARCFAST_SAMPLE_MAX
    end

    self.ArcFastRadiusCutoff = IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC_R(IM_DRAWLIST_ARCFAST_SAMPLE_MAX, self.CircleTessellationMaxError)
end

--- @param data ImDrawListSharedData
function IM_DRAW_LIST:_SetDrawListSharedData(data)
    if self._Data ~= nil then
        self._Data.DrawLists[self] = nil
    end
    self._Data = data
    if self._Data ~= nil then
        self._Data.DrawLists[self] = true
    end
end

function IM_DRAW_LIST:_ResetForNewFrame()
    if self._Splitter._Count > 1 then
        self._Splitter:Merge(self)
    end
    self.CmdBuffer:resize(0)
    self.IdxBuffer:resize(0)
    self.VtxBuffer:resize(0)
    self.Flags = self._Data.InitialDrawFlags
    IM_ASSERT(bit.band(self.Flags, bit.bnot(ImDrawFlags.AllowInFrameScope_)) == 0)

    self._CmdHeader = ImDrawCmdHeader() -- memset(&_CmdHeader, 0, sizeof(_CmdHeader))

    self._VtxCurrentIdx = 1
    self._VtxWritePtr = 1
    self._IdxWritePtr = 1
    self._ClipRectStack:resize(0)
    self._TextureStack:resize(0)
    self._DrawFlagsStack:clear()
    self._Path:resize(0)
    self._Splitter:Clear()

    self.CmdBuffer:push_back(ImDrawCmd())
end

function IM_DRAW_LIST:_ClearFreeMemory()
    self.CmdBuffer:clear()
    self.IdxBuffer:clear()
    self.VtxBuffer:clear()

    self.Flags = ImDrawFlags.None

    self._VtxCurrentIdx = 1
    self._VtxWritePtr = 1
    self._IdxWritePtr = 1

    self._ClipRectStack:clear()
    self._TextureStack:clear()
    -- self._CallbacksDataBuf:clear()
    self._DrawFlagsStack:clear()
    self._Path:clear()
    self._Splitter:ClearFreeMemory()
end

function IM_DRAW_LIST:AddDrawCmd()
    local draw_cmd = ImDrawCmd()

    ImVec4_Copy(draw_cmd.ClipRect, self._CmdHeader.ClipRect) -- Same as calling ImDrawCmd_HeaderCopy()?
    ImTextureRef_Copy(draw_cmd.TexRef, self._CmdHeader.TexRef)
    draw_cmd.VtxOffset = self._CmdHeader.VtxOffset
    draw_cmd.IdxOffset = self.IdxBuffer.Size

    IM_ASSERT(draw_cmd.ClipRect.x <= draw_cmd.ClipRect.z and draw_cmd.ClipRect.y <= draw_cmd.ClipRect.w)
    self.CmdBuffer:push_back(draw_cmd)
end

function IM_DRAW_LIST:_PopUnusedDrawCmd()
    while self.CmdBuffer.Size > 0 do
        local curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
        if curr_cmd.ElemCount ~= 0 or curr_cmd.UserCallback ~= nil then
            break
        end

        self.CmdBuffer:pop_back()
    end
end

--- @param callback       ImDrawCallback
--- @param userdata       any
--- @param userdata_size? size_t
function IM_DRAW_LIST:AddCallback(callback, userdata, userdata_size)
    if userdata_size == nil then userdata_size = 0 end

    IM_ASSERT(callback ~= nil)
    IM_ASSERT_PARANOID(self.CmdBuffer.Size > 0)

    local curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    IM_ASSERT(curr_cmd.UserCallback == nil)
    if curr_cmd.ElemCount ~= 0 then
        self:AddDrawCmd()
        curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    end
    curr_cmd.UserCallback = callback
    -- TODO: _CallbacksDataBuf?
    if userdata_size == 0 then
        curr_cmd.UserCallbackData = userdata

    else
        IM_ASSERT(userdata ~= nil)
        IM_ASSERT(userdata_size < bit.lshift(1, 31))

    end

    self:AddDrawCmd()
end

--- Compare ClipRect, TexRef, VtxOffset
--- @param CMD_LHS ImDrawCmd|ImDrawCmdHeader
--- @param CMD_RHS ImDrawCmd|ImDrawCmdHeader
--- @return bool
local function ImDrawCmd_HeaderCompare(CMD_LHS, CMD_RHS)
    if CMD_LHS.ClipRect.x ~= CMD_RHS.ClipRect.x or
        CMD_LHS.ClipRect.y ~= CMD_RHS.ClipRect.y or
        CMD_LHS.ClipRect.z ~= CMD_RHS.ClipRect.z or
        CMD_LHS.ClipRect.w ~= CMD_RHS.ClipRect.w then
        return false
    end

    if CMD_LHS.TexRef._TexData ~= CMD_RHS.TexRef._TexData or
        CMD_LHS.TexRef._TexID ~= CMD_RHS.TexRef._TexID then
        return false
    end

    if CMD_LHS.VtxOffset ~= CMD_RHS.VtxOffset then
        return false
    end

    return true
end

--- Copy ClipRect, TexRef, VtxOffset
--- @param CMD_DST ImDrawCmd|ImDrawCmdHeader
--- @param CMD_SRC ImDrawCmd|ImDrawCmdHeader
local function ImDrawCmd_HeaderCopy(CMD_DST, CMD_SRC)
    CMD_DST.ClipRect.x = CMD_SRC.ClipRect.x
    CMD_DST.ClipRect.y = CMD_SRC.ClipRect.y
    CMD_DST.ClipRect.z = CMD_SRC.ClipRect.z
    CMD_DST.ClipRect.w = CMD_SRC.ClipRect.w

    ImTextureRef_Copy(CMD_DST.TexRef, CMD_SRC.TexRef)

    CMD_DST.VtxOffset = CMD_SRC.VtxOffset
end

--- @param CMD_0 ImDrawCmd
--- @param CMD_1 ImDrawCmd
local function ImDrawCmd_AreSequentialIdxOffset(CMD_0, CMD_1)
    return CMD_0.IdxOffset + CMD_0.ElemCount == CMD_1.IdxOffset
end

function IM_DRAW_LIST_SPLITTER:ClearFreeMemory()
    for i = 1, self._Channels.Size do
        self._Channels.Data[i]._CmdBuffer:clear()
        self._Channels.Data[i]._IdxBuffer:clear()
    end
    self._Current = 0
    self._Count = 1
    self._Channels:clear()
end

function IM_DRAW_LIST_SPLITTER:Split(draw_list, channels_count)
    IM_ASSERT(self._Current == 0 and self._Count <= 1, "Nested channel splitting is not supported. Please use separate instances of ImDrawListSplitter.")
    IM_ASSERT(channels_count >= 1)

    local old_channels_count = self._Channels.Size
    if old_channels_count < channels_count then
        self._Channels:resize(channels_count)
    end
    self._Count = channels_count

    self._Channels.Data[1] = ImDrawChannel()
    for i = 2, channels_count do
        local channel = self._Channels.Data[i]
        if i > old_channels_count or channel == nil then
            self._Channels.Data[i] = ImDrawChannel()
        else
            channel._CmdBuffer:resize(0)
            channel._IdxBuffer:resize(0)
        end
    end
end

function IM_DRAW_LIST_SPLITTER:SetCurrentChannel(draw_list, idx)
    IM_ASSERT(idx >= 0 and idx < self._Count)
    if self._Current == idx then
        return
    end

    local current_channel = self._Channels.Data[self._Current + 1]
    current_channel._CmdBuffer:swap(draw_list.CmdBuffer)
    current_channel._IdxBuffer:swap(draw_list.IdxBuffer)

    self._Current = idx
    local next_channel = self._Channels.Data[idx + 1]
    next_channel._CmdBuffer:swap(draw_list.CmdBuffer)
    next_channel._IdxBuffer:swap(draw_list.IdxBuffer)
    draw_list._IdxWritePtr = draw_list.IdxBuffer.Size + 1

    -- LUA: No "Ternary Operator"
    local curr_cmd
    if draw_list.CmdBuffer.Size > 0 then
        curr_cmd = draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size]
    end
    if curr_cmd == nil then
        draw_list:AddDrawCmd()
    elseif curr_cmd.ElemCount == 0 then
        ImDrawCmd_HeaderCopy(curr_cmd, draw_list._CmdHeader)
    elseif not ImDrawCmd_HeaderCompare(curr_cmd, draw_list._CmdHeader) then
        draw_list:AddDrawCmd()
    end
end

function IM_DRAW_LIST_SPLITTER:Merge(draw_list)
    if self._Count <= 1 then
        return
    end

    self:SetCurrentChannel(draw_list, 0)
    draw_list:_PopUnusedDrawCmd()

    local new_cmd_buffer_count = 0
    local new_idx_buffer_count = 0
    local last_cmd = draw_list.CmdBuffer.Size > 0 and draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size] or nil
    local idx_offset = last_cmd ~= nil and last_cmd.IdxOffset + last_cmd.ElemCount or 0

    for i = 2, self._Count do
        local channel = self._Channels.Data[i]
        local channel_last_cmd = channel._CmdBuffer.Size > 0 and channel._CmdBuffer.Data[channel._CmdBuffer.Size] or nil
        if channel_last_cmd ~= nil and channel_last_cmd.ElemCount == 0 and channel_last_cmd.UserCallback == nil then
            channel._CmdBuffer:pop_back()
        end

        if channel._CmdBuffer.Size > 0 and last_cmd ~= nil then
            local next_cmd = channel._CmdBuffer.Data[1]
            if ImDrawCmd_HeaderCompare(last_cmd, next_cmd) and last_cmd.UserCallback == nil and next_cmd.UserCallback == nil then
                last_cmd.ElemCount = last_cmd.ElemCount + next_cmd.ElemCount
                idx_offset = idx_offset + next_cmd.ElemCount
                channel._CmdBuffer:erase(1)
            end
        end
        if channel._CmdBuffer.Size > 0 then
            last_cmd = channel._CmdBuffer.Data[channel._CmdBuffer.Size]
        end

        new_cmd_buffer_count = new_cmd_buffer_count + channel._CmdBuffer.Size
        new_idx_buffer_count = new_idx_buffer_count + channel._IdxBuffer.Size
        for cmd_n = 1, channel._CmdBuffer.Size do
            channel._CmdBuffer.Data[cmd_n].IdxOffset = idx_offset
            idx_offset = idx_offset + channel._CmdBuffer.Data[cmd_n].ElemCount
        end
    end

    local cmd_write = draw_list.CmdBuffer.Size + 1
    local idx_write = draw_list.IdxBuffer.Size + 1
    draw_list.CmdBuffer:resize(draw_list.CmdBuffer.Size + new_cmd_buffer_count)
    draw_list.IdxBuffer:resize(draw_list.IdxBuffer.Size + new_idx_buffer_count)
    for i = 2, self._Count do
        local channel = self._Channels.Data[i]
        -- LUA: Transfer ownership; channel contents are discarded after merge
        for cmd_n = 1, channel._CmdBuffer.Size do
            draw_list.CmdBuffer.Data[cmd_write] = channel._CmdBuffer.Data[cmd_n]
            channel._CmdBuffer.Data[cmd_n] = nil
            cmd_write = cmd_write + 1
        end
        for idx_n = 1, channel._IdxBuffer.Size do
            draw_list.IdxBuffer.Data[idx_write] = channel._IdxBuffer.Data[idx_n]
            idx_write = idx_write + 1
        end
    end
    draw_list._IdxWritePtr = idx_write

    if draw_list.CmdBuffer.Size == 0 or draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size].UserCallback ~= nil then
        draw_list:AddDrawCmd()
    end

    local curr_cmd = draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size]
    if curr_cmd.ElemCount == 0 then
        ImDrawCmd_HeaderCopy(curr_cmd, draw_list._CmdHeader)
    elseif not ImDrawCmd_HeaderCompare(curr_cmd, draw_list._CmdHeader) then
        draw_list:AddDrawCmd()
    end

    self._Count = 1
end

function IM_DRAW_LIST:ChannelsSplit(count)
    self._Splitter:Split(self, count)
end

function IM_DRAW_LIST:ChannelsMerge()
    self._Splitter:Merge(self)
end

function IM_DRAW_LIST:ChannelsSetCurrent(n)
    self._Splitter:SetCurrentChannel(self, n)
end

function IM_DRAW_LIST:_TryMergeDrawCmds()
    IM_ASSERT_PARANOID(self.CmdBuffer.Size > 0)
    local curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    local prev_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size - 1]
    if ImDrawCmd_HeaderCompare(curr_cmd, prev_cmd) and ImDrawCmd_AreSequentialIdxOffset(prev_cmd, curr_cmd) and curr_cmd.UserCallback == nil and prev_cmd.UserCallback == nil then
        prev_cmd.ElemCount = prev_cmd.ElemCount + curr_cmd.ElemCount
        self.CmdBuffer:pop_back()
    end
end

function IM_DRAW_LIST:_OnChangedClipRect()
    IM_ASSERT_PARANOID(self.CmdBuffer.Size > 0)
    local curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    if (curr_cmd.ElemCount ~= 0 and self._CmdHeader.ClipRect ~= curr_cmd.ClipRect) then
        self:AddDrawCmd()

        return
    end

    IM_ASSERT(curr_cmd.UserCallback == nil)

    local prev_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size - 1]
    if (curr_cmd.ElemCount == 0 and self.CmdBuffer.Size > 1 and ImDrawCmd_HeaderCompare(self._CmdHeader, prev_cmd) and ImDrawCmd_AreSequentialIdxOffset(prev_cmd, curr_cmd) and prev_cmd.UserCallback == nil) then
        self.CmdBuffer:pop_back()

        return
    end

    ImVec4_Copy(curr_cmd.ClipRect, self._CmdHeader.ClipRect)
end

function IM_DRAW_LIST:_OnChangedTexture()
    IM_ASSERT_PARANOID(self.CmdBuffer.Size > 0)
    local curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    if curr_cmd.ElemCount ~= 0 and curr_cmd.TexRef ~= self._CmdHeader.TexRef then
        self:AddDrawCmd()

        return
    end

    if curr_cmd.UserCallback ~= nil then
        return
    end

    local prev_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size - 1]
    if curr_cmd.ElemCount == 0 and self.CmdBuffer.Size > 1 and ImDrawCmd_HeaderCompare(self._CmdHeader, prev_cmd) and ImDrawCmd_AreSequentialIdxOffset(prev_cmd, curr_cmd) and prev_cmd.UserCallback == nil then
        self.CmdBuffer:pop_back()

        return
    end

    ImTextureRef_Copy(curr_cmd.TexRef, self._CmdHeader.TexRef)
end

function IM_DRAW_LIST:_OnChangedVtxOffset()
    self._VtxCurrentIdx = 1
    IM_ASSERT_PARANOID(self.CmdBuffer.Size > 0)

    local curr_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    if curr_cmd.ElemCount ~= 0 then
        self:AddDrawCmd()
        return
    end
    IM_ASSERT(curr_cmd.UserCallback == nil)
    curr_cmd.VtxOffset = self._CmdHeader.VtxOffset
end

local IM_POLYLINE_MITER_ANGLE_LIMIT = -0.9999619
local IM_POLYLINE_MITER_LIMIT = 4.0
local IM_POLYLINE_CONVEX_POLY_MAX_BEVELS = 2

local function IM_APPEND_VTX(draw_list, x, y, uv, col)
    local vtx = draw_list.VtxBuffer.Data[draw_list._VtxWritePtr]
    vtx[1][1], vtx[1][2] = x, y
    vtx[2][1], vtx[2][2] = uv[1], uv[2]
    vtx[3] = col
    draw_list._VtxWritePtr = draw_list._VtxWritePtr + 1
    draw_list._VtxCurrentIdx = draw_list._VtxCurrentIdx + 1
end

-- Scalar version of `IM_APPEND_VTX()`
local function IM_APPEND_VTX_S(draw_list, x, y, uv_x, uv_y, col)
    local vtx = draw_list.VtxBuffer.Data[draw_list._VtxWritePtr]
    vtx[1][1], vtx[1][2] = x, y
    vtx[2][1], vtx[2][2] = uv_x, uv_y
    vtx[3] = col
    draw_list._VtxWritePtr = draw_list._VtxWritePtr + 1
    draw_list._VtxCurrentIdx = draw_list._VtxCurrentIdx + 1
end

local function IM_APPEND_TRI(draw_list, a, b, c)
    local idx_data = draw_list.IdxBuffer.Data
    local idx_write_ptr = draw_list._IdxWritePtr
    idx_data[idx_write_ptr + 0] = a
    idx_data[idx_write_ptr + 1] = b
    idx_data[idx_write_ptr + 2] = c
    draw_list._IdxWritePtr = idx_write_ptr + 3
end

--- @param points       ImVec2[]
--- @param points_count int
--- @param col          ImU32
--- @param flags?       ImDrawFlags
function IM_DRAW_LIST:AddConvexPolyFilled(points, points_count, col, flags)
    if flags == nil then flags = 0 end

    if points_count < 3 or bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local uv = self._Data.TexUvWhitePixel
    flags = bit.bor(flags, self.Flags)
    if bit.band(flags, ImDrawFlags.AAFill) == 0 then
        local idx_count = (points_count - 2) * 3
        local vtx_count = points_count
        self:PrimReserve(idx_count, vtx_count)

        local base_idx = self._VtxCurrentIdx
        for i = 1, vtx_count do
            IM_APPEND_VTX(self, points[i][1], points[i][2], uv, col)
        end
        for i = 3, points_count do
            IM_APPEND_TRI(self, base_idx, base_idx + i - 2, base_idx + i - 1)
        end
        return
    end

    local half_aa = self._FringeScale * 0.5
    local col_trans = bit.band(col, bit.bnot(IM_COL32_A_MASK))
    local miters_only = bit.band(flags, ImDrawFlags.JoinMiter) ~= 0
    local miter_distance_limit_sqr = IM_POLYLINE_MITER_LIMIT * IM_POLYLINE_MITER_LIMIT

    local idx_count = ((points_count - 2) + points_count * 2 + IM_POLYLINE_CONVEX_POLY_MAX_BEVELS) * 3
    local vtx_count = points_count * 2 + IM_POLYLINE_CONVEX_POLY_MAX_BEVELS
    self:PrimReserve(idx_count, vtx_count)
    local start_vtx_ptr = self._VtxWritePtr
    local start_idx_ptr = self._IdxWritePtr

    self._Data.TempBuffer:reserve_discard(points_count * 2)
    local temp_buffer = self._Data.TempBuffer.Data
    local i0 = points_count
    for i1 = 1, points_count do
        local p0 = points[i0]
        local p1 = points[i1]
        local dx = p1[1] - p0[1]
        local dy = p1[2] - p0[2]
        local d2 = dx * dx + dy * dy
        if d2 > 0.0 then
            local inv_len = ImRsqrtPrecise(d2)
            dx = dx * inv_len
            dy = dy * inv_len
        end
        temp_buffer[i0][1] = dy
        temp_buffer[i0][2] = -dx
        temp_buffer[points_count + i0][1] = d2
        i0 = i1
    end

    local vtx_inner_idx = self._VtxCurrentIdx
    local inner_vtx_ptr = self._VtxWritePtr
    self._VtxWritePtr = self._VtxWritePtr + points_count
    self._VtxCurrentIdx = self._VtxCurrentIdx + points_count

    local prev_outer_idx = 0
    local vtx_data = self.VtxBuffer.Data
    local idx_data = self.IdxBuffer.Data

    if miters_only then
        i0 = points_count
        for i1 = 1, points_count do
            local p1 = points[i1]
            local n0 = temp_buffer[i0]
            local n1 = temp_buffer[i1]
            local cos_theta = n0[1] * n1[1] + n0[2] * n1[2]
            local cos_theta_clamped = ImMax(IM_POLYLINE_MITER_ANGLE_LIMIT, cos_theta)
            local miter_scale_factor = ImMin(1000.0, 1.0 / (1.0 + cos_theta_clamped))
            local miter_offset_x = (n0[1] + n1[1]) * miter_scale_factor * half_aa
            local miter_offset_y = (n0[2] + n1[2]) * miter_scale_factor * half_aa

            local inner_vtx = vtx_data[inner_vtx_ptr]
            inner_vtx[1][1] = p1[1] - miter_offset_x
            inner_vtx[1][2] = p1[2] - miter_offset_y
            ImVec2_Copy(inner_vtx[2], uv)
            inner_vtx[3] = col
            inner_vtx_ptr = inner_vtx_ptr + 1

            local prev_inner_idx = vtx_inner_idx + i0 - 1
            local inner_idx = vtx_inner_idx + i1 - 1
            local outer_idx = self._VtxCurrentIdx

            IM_APPEND_VTX(self, p1[1] + miter_offset_x, p1[2] + miter_offset_y, uv, col_trans)
            IM_APPEND_TRI(self, prev_outer_idx, outer_idx, inner_idx)
            IM_APPEND_TRI(self, prev_outer_idx, inner_idx, prev_inner_idx)

            prev_outer_idx = outer_idx
            i0 = i1
        end
    else
        local bevel_count = 0
        i0 = points_count
        for i1 = 1, points_count do
            local p1 = points[i1]
            local n0 = temp_buffer[i0]
            local n1 = temp_buffer[i1]
            local cos_theta = n0[1] * n1[1] + n0[2] * n1[2]
            local cos_theta_clamped = ImMax(IM_POLYLINE_MITER_ANGLE_LIMIT, cos_theta)
            local miter_scale_factor = ImMin(1000.0, 1.0 / (1.0 + cos_theta_clamped))
            local miter_offset_x = (n0[1] + n1[1]) * miter_scale_factor
            local miter_offset_y = (n0[2] + n1[2]) * miter_scale_factor

            local miter_distance_sqr = miter_offset_x * miter_offset_x + miter_offset_y * miter_offset_y
            local bevel = miter_distance_sqr > miter_distance_limit_sqr
            if bevel then
                local ref_thickness_sqr = half_aa * half_aa
                local limit_sqr = ImMax(temp_buffer[points_count + i0][1], temp_buffer[points_count + i1][1])
                local ref_miter_dist_sqr = miter_distance_sqr * ref_thickness_sqr
                if ref_miter_dist_sqr > limit_sqr then
                    local scale = ImSqrt(limit_sqr / ref_miter_dist_sqr)
                    miter_offset_x = miter_offset_x * scale
                    miter_offset_y = miter_offset_y * scale
                end
            end

            miter_offset_x = miter_offset_x * half_aa
            miter_offset_y = miter_offset_y * half_aa

            local inner_vtx = vtx_data[inner_vtx_ptr]
            inner_vtx[1][1] = p1[1] - miter_offset_x
            inner_vtx[1][2] = p1[2] - miter_offset_y
            ImVec2_Copy(inner_vtx[2], uv)
            inner_vtx[3] = col
            inner_vtx_ptr = inner_vtx_ptr + 1

            local prev_inner_idx = vtx_inner_idx + i0 - 1
            local inner_idx = vtx_inner_idx + i1 - 1
            local outer_idx = self._VtxCurrentIdx

            if bevel and bevel_count < IM_POLYLINE_CONVEX_POLY_MAX_BEVELS then
                bevel_count = bevel_count + 1

                IM_APPEND_VTX(self, p1[1] + n0[1] * half_aa, p1[2] + n0[2] * half_aa, uv, col_trans)
                IM_APPEND_VTX(self, p1[1] + n1[1] * half_aa, p1[2] + n1[2] * half_aa, uv, col_trans)
                IM_APPEND_TRI(self, prev_outer_idx, outer_idx, inner_idx)
                IM_APPEND_TRI(self, prev_outer_idx, inner_idx, prev_inner_idx)
                IM_APPEND_TRI(self, outer_idx, outer_idx + 1, inner_idx)
                outer_idx = outer_idx + 1
            else
                IM_APPEND_VTX(self, p1[1] + miter_offset_x, p1[2] + miter_offset_y, uv, col_trans)
                IM_APPEND_TRI(self, prev_outer_idx, outer_idx, inner_idx)
                IM_APPEND_TRI(self, prev_outer_idx, inner_idx, prev_inner_idx)
            end

            prev_outer_idx = outer_idx
            i0 = i1
        end
    end

    idx_data[start_idx_ptr + 0] = prev_outer_idx
    idx_data[start_idx_ptr + 3] = prev_outer_idx

    for i = 3, points_count do
        IM_APPEND_TRI(self, vtx_inner_idx, vtx_inner_idx + i - 2, vtx_inner_idx + i - 1)
    end

    local idx_used = self._IdxWritePtr - start_idx_ptr
    local vtx_used = self._VtxWritePtr - start_vtx_ptr
    IM_ASSERT(idx_used <= idx_count and vtx_used <= vtx_count)
    if idx_used < idx_count or vtx_used < vtx_count then
        self:PrimUnreserve(idx_count - idx_used, vtx_count - vtx_used)
    end
end

local function ImTriangleIsClockwise(a, b, c)
    return ((b[1] - a[1]) * (c[2] - b[2])) - ((c[1] - b[1]) * (b[2] - a[2])) > 0.0
end

--- @enum ImTriangulatorNodeType
local ImTriangulatorNodeType = {
    Convex = 0,
    Ear    = 1,
    Reflex = 2
}

--- @class ImTriangulatorNode
--- @field Type  int
--- @field Index int
--- @field Pos   ImVec2
--- @field Next  int
--- @field Prev  int
local IM_TRIANGULATOR_NODE = {}
IM_TRIANGULATOR_NODE.__index = IM_TRIANGULATOR_NODE

--- @return ImTriangulatorNode
local function ImTriangulatorNode()
    return setmetatable({ Type = ImTriangulatorNodeType.Convex, Index = 0, Pos = ImVec2(), Next = 0, Prev = 0 }, IM_TRIANGULATOR_NODE)
end

--- @param nodes ImTriangulatorNode[]
function IM_TRIANGULATOR_NODE:Unlink(nodes)
    nodes[self.Next].Prev = self.Prev
    nodes[self.Prev].Next = self.Next
end

--- @class ImTriangulatorNodeSpan
--- @field _Offset int
--- @field Size    int
local IM_TRIANGULATOR_NODE_SPAN = {}
IM_TRIANGULATOR_NODE_SPAN.__index = IM_TRIANGULATOR_NODE_SPAN

--- @return ImTriangulatorNodeSpan
local function ImTriangulatorNodeSpan()
    return setmetatable({ _Offset = 0, Size = 0 }, IM_TRIANGULATOR_NODE_SPAN)
end

--- @param nodes table
--- @param node  int
function IM_TRIANGULATOR_NODE_SPAN:push_back(nodes, node)
    self.Size = self.Size + 1
    nodes[self._Offset - self.Size] = node
end

--- @param nodes table
--- @param idx   int
function IM_TRIANGULATOR_NODE_SPAN:find_erase_unsorted(nodes, idx)
    for i = self.Size, 1, -1 do
        local data_i = self._Offset - i
        if nodes[nodes[data_i]].Index == idx then
            nodes[data_i] = nodes[self._Offset - self.Size]
            self.Size = self.Size - 1
            return
        end
    end
end

--- @class ImTriangulator
--- @field _TrianglesLeft int
--- @field _Head          int
--- @field _Data          table # LUA: positive node slots and negative span slots
--- @field _Ears          ImTriangulatorNodeSpan
--- @field _Reflexes      ImTriangulatorNodeSpan
local IM_TRIANGULATOR = {}
IM_TRIANGULATOR.__index = IM_TRIANGULATOR

--- @return ImTriangulator
local function ImTriangulator()
    return setmetatable({
        _TrianglesLeft = 0,
        _Head          = 0,
        _Data          = nil,
        _Ears          = ImTriangulatorNodeSpan(),
        _Reflexes      = ImTriangulatorNodeSpan()
    }, IM_TRIANGULATOR)
end

--- @param points_count int
--- @return int
function IM_TRIANGULATOR.EstimateTriangleCount(points_count)
    return points_count < 3 and 0 or points_count - 2
end

--- @param points         ImVec2[]
--- @param points_count   int
--- @param scratch_buffer table
function IM_TRIANGULATOR:Init(points, points_count, scratch_buffer)
    IM_ASSERT(scratch_buffer ~= nil and points_count >= 3)
    self._TrianglesLeft = IM_TRIANGULATOR.EstimateTriangleCount(points_count)
    self._Head = 1
    self._Data = scratch_buffer
    self._Ears._Offset = 0
    self._Ears.Size = 0
    self._Reflexes._Offset = -points_count
    self._Reflexes.Size = 0
    self:BuildNodes(points, points_count)
    self:BuildReflexes()
    self:BuildEars()
end

--- @param points       ImVec2[]
--- @param points_count int
function IM_TRIANGULATOR:BuildNodes(points, points_count)
    local nodes = self._Data
    for i = #nodes + 1, points_count do
        nodes[i] = ImTriangulatorNode()
    end
    for i = 1, points_count do
        local node = nodes[i]
        node.Type = ImTriangulatorNodeType.Convex
        node.Index = i
        ImVec2_Copy(node.Pos, points[i])
        node.Next = i + 1
        node.Prev = i - 1
    end
    nodes[1].Prev = points_count
    nodes[points_count].Next = 1
end

function IM_TRIANGULATOR:BuildReflexes()
    local nodes = self._Data
    local n1_idx = self._Head
    for _ = self._TrianglesLeft, 0, -1 do
        local n1 = nodes[n1_idx]
        if not ImTriangleIsClockwise(nodes[n1.Prev].Pos, n1.Pos, nodes[n1.Next].Pos) then
            n1.Type = ImTriangulatorNodeType.Reflex
            self._Reflexes:push_back(nodes, n1_idx)
        end
        n1_idx = n1.Next
    end
end

function IM_TRIANGULATOR:BuildEars()
    local nodes = self._Data
    local n1_idx = self._Head
    for _ = self._TrianglesLeft, 0, -1 do
        local n1 = nodes[n1_idx]
        if n1.Type == ImTriangulatorNodeType.Convex and self:IsEar(nodes[n1.Prev].Index, n1.Index, nodes[n1.Next].Index, nodes[n1.Prev].Pos, n1.Pos, nodes[n1.Next].Pos) then
            n1.Type = ImTriangulatorNodeType.Ear
            self._Ears:push_back(nodes, n1_idx)
        end
        n1_idx = n1.Next
    end
end

--- @param out_triangle int[]
function IM_TRIANGULATOR:GetNextTriangle(out_triangle)
    local nodes = self._Data
    if self._Ears.Size == 0 then
        self:FlipNodeList()

        local node_idx = self._Head
        for _ = self._TrianglesLeft, 0, -1 do
            local node = nodes[node_idx]
            node.Type = ImTriangulatorNodeType.Convex
            node_idx = node.Next
        end
        self._Reflexes.Size = 0
        self:BuildReflexes()
        self:BuildEars()

        if self._Ears.Size == 0 then
            IM_ASSERT(self._TrianglesLeft > 0)
            nodes[self._Ears._Offset - 1] = self._Head
            self._Ears.Size = 1
        end
    end

    local ear_idx = nodes[self._Ears._Offset - self._Ears.Size]
    self._Ears.Size = self._Ears.Size - 1
    local ear = nodes[ear_idx]
    out_triangle[1] = nodes[ear.Prev].Index
    out_triangle[2] = ear.Index
    out_triangle[3] = nodes[ear.Next].Index

    ear:Unlink(nodes)
    if ear_idx == self._Head then
        self._Head = ear.Next
    end

    self:ReclassifyNode(ear.Prev)
    self:ReclassifyNode(ear.Next)
    self._TrianglesLeft = self._TrianglesLeft - 1
end

function IM_TRIANGULATOR:FlipNodeList()
    local nodes = self._Data
    local prev = self._Head
    local temp = self._Head
    local current = nodes[self._Head].Next
    nodes[prev].Next = prev
    nodes[prev].Prev = prev
    while current ~= self._Head do
        temp = nodes[current].Next

        nodes[current].Next = prev
        nodes[prev].Prev = current
        nodes[self._Head].Next = current
        nodes[current].Prev = self._Head

        prev = current
        current = temp
    end
    self._Head = prev
end

--- @param i0 int
--- @param i1 int
--- @param i2 int
--- @param v0 ImVec2
--- @param v1 ImVec2
--- @param v2 ImVec2
--- @return bool
function IM_TRIANGULATOR:IsEar(i0, i1, i2, v0, v1, v2)
    local reflexes = self._Reflexes
    local nodes = self._Data
    for i = 1, reflexes.Size do
        local reflex = nodes[nodes[reflexes._Offset - i]]
        if reflex.Index ~= i0 and reflex.Index ~= i1 and reflex.Index ~= i2 and ImStd.ImTriangleContainsPoint(v0, v1, v2, reflex.Pos) then
            return false
        end
    end
    return true
end

--- @param n1_idx int
function IM_TRIANGULATOR:ReclassifyNode(n1_idx)
    local nodes = self._Data
    local n1 = nodes[n1_idx]
    local n0 = nodes[n1.Prev]
    local n2 = nodes[n1.Next]
    local type
    if not ImTriangleIsClockwise(n0.Pos, n1.Pos, n2.Pos) then
        type = ImTriangulatorNodeType.Reflex
    elseif self:IsEar(n0.Index, n1.Index, n2.Index, n0.Pos, n1.Pos, n2.Pos) then
        type = ImTriangulatorNodeType.Ear
    else
        type = ImTriangulatorNodeType.Convex
    end

    if type == n1.Type then
        return
    end
    if n1.Type == ImTriangulatorNodeType.Reflex then
        self._Reflexes:find_erase_unsorted(nodes, n1.Index)
    elseif n1.Type == ImTriangulatorNodeType.Ear then
        self._Ears:find_erase_unsorted(nodes, n1.Index)
    end
    if type == ImTriangulatorNodeType.Reflex then
        self._Reflexes:push_back(nodes, n1_idx)
    elseif type == ImTriangulatorNodeType.Ear then
        self._Ears:push_back(nodes, n1_idx)
    end
    n1.Type = type
end

--- @param points       ImVec2[]
--- @param points_count int
--- @param col          ImU32
function IM_DRAW_LIST:AddConcavePolyFilled(points, points_count, col)
    if points_count < 3 or bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local uv = self._Data.TexUvWhitePixel
    local triangulator = ImTriangulator()
    local triangle = {}
    if bit.band(self.Flags, ImDrawFlags.AAFill) ~= 0 then
        local AA_SIZE = self._FringeScale
        local col_trans = bit.band(col, bit.bnot(IM_COL32_A_MASK))
        local idx_count = (points_count - 2) * 3 + points_count * 6
        local vtx_count = points_count * 2
        self:PrimReserve(idx_count, vtx_count)

        local vtx_inner_idx = self._VtxCurrentIdx
        local vtx_outer_idx = self._VtxCurrentIdx + 1
        local idx_data = self.IdxBuffer.Data
        triangulator:Init(points, points_count, self._Data._TempBuffer)
        while triangulator._TrianglesLeft > 0 do
            triangulator:GetNextTriangle(triangle)
            local idx_write_ptr = self._IdxWritePtr
            idx_data[idx_write_ptr + 0] = vtx_inner_idx + (triangle[1] - 1) * 2
            idx_data[idx_write_ptr + 1] = vtx_inner_idx + (triangle[2] - 1) * 2
            idx_data[idx_write_ptr + 2] = vtx_inner_idx + (triangle[3] - 1) * 2
            self._IdxWritePtr = idx_write_ptr + 3
        end

        self._Data.TempBuffer:reserve_discard(points_count)
        local temp_normals = self._Data.TempBuffer.Data
        local i0 = points_count
        for i1 = 1, points_count do
            local p0 = points[i0]
            local p1 = points[i1]
            local dx = p1[1] - p0[1]
            local dy = p1[2] - p0[2]
            dx, dy = IM_NORMALIZE2F_OVER_ZERO(dx, dy)
            temp_normals[i0][1] = dy
            temp_normals[i0][2] = -dx
            i0 = i1
        end

        local vtx_data = self.VtxBuffer.Data
        i0 = points_count
        for i1 = 1, points_count do
            local n0 = temp_normals[i0]
            local n1 = temp_normals[i1]
            local dm_x = (n0[1] + n1[1]) * 0.5
            local dm_y = (n0[2] + n1[2]) * 0.5
            dm_x, dm_y = IM_FIXNORMAL2F(dm_x, dm_y)
            dm_x = dm_x * AA_SIZE * 0.5
            dm_y = dm_y * AA_SIZE * 0.5

            local vtx_write_ptr = self._VtxWritePtr
            vtx_data[vtx_write_ptr + 0][1][1] = points[i1][1] - dm_x; vtx_data[vtx_write_ptr + 0][1][2] = points[i1][2] - dm_y; ImVec2_Copy(vtx_data[vtx_write_ptr + 0][2], uv); vtx_data[vtx_write_ptr + 0][3] = col
            vtx_data[vtx_write_ptr + 1][1][1] = points[i1][1] + dm_x; vtx_data[vtx_write_ptr + 1][1][2] = points[i1][2] + dm_y; ImVec2_Copy(vtx_data[vtx_write_ptr + 1][2], uv); vtx_data[vtx_write_ptr + 1][3] = col_trans
            self._VtxWritePtr = vtx_write_ptr + 2

            local idx_write_ptr = self._IdxWritePtr
            idx_data[idx_write_ptr + 0] = vtx_inner_idx + (i1 - 1) * 2; idx_data[idx_write_ptr + 1] = vtx_inner_idx + (i0 - 1) * 2; idx_data[idx_write_ptr + 2] = vtx_outer_idx + (i0 - 1) * 2
            idx_data[idx_write_ptr + 3] = vtx_outer_idx + (i0 - 1) * 2; idx_data[idx_write_ptr + 4] = vtx_outer_idx + (i1 - 1) * 2; idx_data[idx_write_ptr + 5] = vtx_inner_idx + (i1 - 1) * 2
            self._IdxWritePtr = idx_write_ptr + 6
            i0 = i1
        end
        self._VtxCurrentIdx = self._VtxCurrentIdx + vtx_count
    else
        local idx_count = (points_count - 2) * 3
        local vtx_count = points_count
        self:PrimReserve(idx_count, vtx_count)

        local vtx_data = self.VtxBuffer.Data
        for i = 1, vtx_count do
            local vtx_write_ptr = self._VtxWritePtr
            ImVec2_Copy(vtx_data[vtx_write_ptr][1], points[i])
            ImVec2_Copy(vtx_data[vtx_write_ptr][2], uv)
            vtx_data[vtx_write_ptr][3] = col
            self._VtxWritePtr = vtx_write_ptr + 1
        end

        local idx_data = self.IdxBuffer.Data
        triangulator:Init(points, points_count, self._Data._TempBuffer)
        while triangulator._TrianglesLeft > 0 do
            triangulator:GetNextTriangle(triangle)
            local idx_write_ptr = self._IdxWritePtr
            idx_data[idx_write_ptr + 0] = self._VtxCurrentIdx + triangle[1] - 1
            idx_data[idx_write_ptr + 1] = self._VtxCurrentIdx + triangle[2] - 1
            idx_data[idx_write_ptr + 2] = self._VtxCurrentIdx + triangle[3] - 1
            self._IdxWritePtr = idx_write_ptr + 3
        end
        self._VtxCurrentIdx = self._VtxCurrentIdx + vtx_count
    end
end

function IM_DRAW_LIST:PushTexture(tex_ref)
    self._TextureStack:push_back(tex_ref)
    ImTextureRef_Copy(self._CmdHeader.TexRef, tex_ref)
    if (tex_ref._TexData ~= nil) then
        IM_ASSERT(tex_ref._TexData.Status ~= ImTextureStatus.WantDestroy and tex_ref._TexData.Status ~= ImTextureStatus.Destroyed)
    end
    self:_OnChangedTexture()
end

function IM_DRAW_LIST:PopTexture()
    self._TextureStack:pop_back()
    if self._TextureStack.Size == 0 then
        self._CmdHeader.TexRef._TexData = nil
        self._CmdHeader.TexRef._TexID = ImTextureID_Invalid
    else
        ImTextureRef_Copy(self._CmdHeader.TexRef, self._TextureStack.Data[self._TextureStack.Size])
    end
    self:_OnChangedTexture()
end

--- @param flags   ImDrawFlags
--- @param enabled bool
function IM_DRAW_LIST:PushDrawFlag(flags, enabled)
    IM_ASSERT(bit.band(flags, bit.bnot(ImDrawFlags.AllowInPushScope_)) == 0)
    IM_ASSERT(bit.band(flags, ImDrawFlags.StrokeMask_) == 0 or bit.band(flags, ImDrawFlags.StrokeMask_) == ImDrawFlags.StrokeLegacy)
    local stack = self._DrawFlagsStack
    IM_ASSERT_USER_ERROR_RET(stack.Size < stack:capacity(), "PushDrawFlag() has a depth limit. Contact us.")
    stack:push_back(self.Flags)
    if enabled then
        self.Flags = bit.bor(self.Flags, flags)
    else
        self.Flags = bit.band(self.Flags, bit.bnot(flags))
    end
end

function IM_DRAW_LIST:PopDrawFlag()
    local stack = self._DrawFlagsStack
    IM_ASSERT_USER_ERROR_RET(stack.Size > 0, "Calling PopDrawFlag() too many times!")
    self.Flags = stack:back()
    stack:pop_back()
end

function IM_DRAW_LIST:_SetTexture(tex_ref)
    if (self._CmdHeader.TexRef == tex_ref) then
        return
    end
    ImTextureRef_Copy(self._CmdHeader.TexRef, tex_ref)
    ImTextureRef_Copy(self._TextureStack.Data[self._TextureStack.Size], tex_ref)
    self:_OnChangedTexture()
end

function IM_DRAW_LIST:_SetPixelDensity(pixel_density)
    IM_ASSERT(pixel_density > 0.0)
    self._FringeScale = 1.0 / pixel_density
    self._InvFringeScale = pixel_density
    self._FringeScaleIsInteger = ImIsTruncated(self._InvFringeScale)
end

function IM_DRAW_LIST:PrimReserve(idx_count, vtx_count)
    IM_ASSERT_PARANOID(idx_count >= 0 and vtx_count >= 0)

    if (self._VtxCurrentIdx + vtx_count > bit.lshift(1, 16)) and (bit.band(self.Flags, ImDrawFlags.UseVtxOffset) ~= 0) then
        self._CmdHeader.VtxOffset = self.VtxBuffer.Size
        self:_OnChangedVtxOffset()
    end

    local draw_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    draw_cmd.ElemCount = draw_cmd.ElemCount + idx_count

    local vtx_buffer_old_size = self.VtxBuffer.Size
    self.VtxBuffer:resize(vtx_buffer_old_size + vtx_count)
    self._VtxWritePtr = vtx_buffer_old_size + 1

    local idx_buffer_old_size = self.IdxBuffer.Size
    self.IdxBuffer:resize(idx_buffer_old_size + idx_count)
    self._IdxWritePtr = idx_buffer_old_size + 1
end

function IM_DRAW_LIST:PrimUnreserve(idx_count, vtx_count)
    IM_ASSERT_PARANOID(idx_count >= 0 and vtx_count >= 0)

    local draw_cmd = self.CmdBuffer.Data[self.CmdBuffer.Size]
    draw_cmd.ElemCount = draw_cmd.ElemCount - idx_count

    self.VtxBuffer:shrink(self.VtxBuffer.Size - vtx_count)
    self.IdxBuffer:shrink(self.IdxBuffer.Size - idx_count)

    self._VtxWritePtr = self.VtxBuffer.Size + 1
    self._IdxWritePtr = self.IdxBuffer.Size + 1
end

--- @param a   ImVec2
--- @param c   ImVec2
--- @param col ImU32
function IM_DRAW_LIST:PrimRect(a, c, col)
    local uv = self._Data.TexUvWhitePixel

    local idx = self._VtxCurrentIdx
    local idx_data = self.IdxBuffer.Data; local vtx_data = self.VtxBuffer.Data

    local idx_write_ptr = self._IdxWritePtr
    idx_data[idx_write_ptr + 0] = idx
    idx_data[idx_write_ptr + 1] = idx + 1
    idx_data[idx_write_ptr + 2] = idx + 2

    idx_data[idx_write_ptr + 3] = idx
    idx_data[idx_write_ptr + 4] = idx + 2
    idx_data[idx_write_ptr + 5] = idx + 3

    local vtx_write_ptr = self._VtxWritePtr
    ImVec2_Copy(vtx_data[vtx_write_ptr + 0][1], a)
    ImVec2_Copy(vtx_data[vtx_write_ptr + 0][2], uv)
    vtx_data[vtx_write_ptr + 0][3] = col

    ImVec2_CopyV(vtx_data[vtx_write_ptr + 1][1], c[1], a[2])
    ImVec2_Copy(vtx_data[vtx_write_ptr + 1][2], uv)
    vtx_data[vtx_write_ptr + 1][3] = col

    ImVec2_Copy(vtx_data[vtx_write_ptr + 2][1], c)
    ImVec2_Copy(vtx_data[vtx_write_ptr + 2][2], uv)
    vtx_data[vtx_write_ptr + 2][3] = col

    ImVec2_CopyV(vtx_data[vtx_write_ptr + 3][1], a[1], c[2])
    ImVec2_Copy(vtx_data[vtx_write_ptr + 3][2], uv)
    vtx_data[vtx_write_ptr + 3][3] = col

    self._VtxWritePtr = vtx_write_ptr + 4
    self._VtxCurrentIdx = idx + 4
    self._IdxWritePtr = idx_write_ptr + 6
end

--- @param a    ImVec2
--- @param c    ImVec2
--- @param uv_a ImVec2
--- @param uv_c ImVec2
--- @param col  any
function IM_DRAW_LIST:PrimRectUV(a, c, uv_a, uv_c, col)
    local idx = self._VtxCurrentIdx
    local idx_data = self.IdxBuffer.Data; local vtx_data = self.VtxBuffer.Data

    local idx_write_ptr = self._IdxWritePtr
    idx_data[idx_write_ptr + 0] = idx
    idx_data[idx_write_ptr + 1] = idx + 1
    idx_data[idx_write_ptr + 2] = idx + 2

    idx_data[idx_write_ptr + 3] = idx
    idx_data[idx_write_ptr + 4] = idx + 2
    idx_data[idx_write_ptr + 5] = idx + 3

    local vtx_write_ptr = self._VtxWritePtr
    ImVec2_Copy(vtx_data[vtx_write_ptr + 0][1], a)
    ImVec2_Copy(vtx_data[vtx_write_ptr + 0][2], uv_a)
    vtx_data[vtx_write_ptr + 0][3] = col

    ImVec2_CopyV(vtx_data[vtx_write_ptr + 1][1], c[1], a[2])
    ImVec2_CopyV(vtx_data[vtx_write_ptr + 1][2], uv_c[1], uv_a[2])
    vtx_data[vtx_write_ptr + 1][3] = col

    ImVec2_Copy(vtx_data[vtx_write_ptr + 2][1], c)
    ImVec2_Copy(vtx_data[vtx_write_ptr + 2][2], uv_c)
    vtx_data[vtx_write_ptr + 2][3] = col

    ImVec2_CopyV(vtx_data[vtx_write_ptr + 3][1], a[1], c[2])
    ImVec2_CopyV(vtx_data[vtx_write_ptr + 3][2], uv_a[1], uv_c[2])
    vtx_data[vtx_write_ptr + 3][3] = col

    self._VtxWritePtr   = vtx_write_ptr + 4
    self._VtxCurrentIdx = idx + 4
    self._IdxWritePtr   = idx_write_ptr + 6
end

function IM_DRAW_LIST:_CalculateCenterBiasedOffset(thickness)
    local screen_thickness = thickness * self._InvFringeScale
    local s_thickness = ImTrunc(screen_thickness)
    return (ImTrunc(s_thickness / 2) + bit.band(s_thickness, 1) * (screen_thickness - s_thickness)) * self._FringeScale
end

local function IM_HAS_ROUNDING(draw_list, radius)
    return radius >= 0.25 * draw_list._FringeScale
end

local function ImAlphaMultiply(col, alpha_mul)
    IM_ASSERT_PARANOID(alpha_mul >= 0.0 and alpha_mul < 1.0)
    local a = bit.rshift(bit.band(col, IM_COL32_A_MASK), IM_COL32_A_SHIFT)
    a = ImTrunc(a * alpha_mul)
    return bit.bor(bit.band(col, bit.bnot(IM_COL32_A_MASK)), bit.lshift(a, IM_COL32_A_SHIFT))
end

--- @return float uv0_x, float uv0_y, float uv1_x, float uv1_y, float fringe
function IM_DRAW_LIST:_SelectLineTexture(screen_thickness, flags)
    IM_ASSERT_PARANOID(screen_thickness >= 1.0)

    if bit.band(flags, ImDrawFlags.AALines) ~= 0 then
        local texture_idx
        if screen_thickness <= IM_DRAWLIST_TEX_LINES_DETAILED_WIDTH then
            texture_idx = ImTrunc((screen_thickness - 1.0) * IM_DRAWLIST_TEX_LINES_SAMPLE_COUNT + 0.5) + IM_DRAWLIST_TEX_LINES_WIDTH_MAX + 1
        elseif screen_thickness < IM_DRAWLIST_TEX_LINES_WIDTH_MAX - 1.5 then
            texture_idx = ImTrunc(screen_thickness + 0.5)
        else
            texture_idx = IM_DRAWLIST_TEX_LINES_WIDTH_MAX - 1
        end

        local tex_uvs = self._Data.TexUvLines[texture_idx]
        local fringe = self._FringeScale * screen_thickness * tex_uvs[4]
        return tex_uvs[1], tex_uvs[3], tex_uvs[2], tex_uvs[3], fringe
    else
        local opaque_uv = self._Data.TexUvWhitePixel
        return opaque_uv[1], opaque_uv[2], opaque_uv[1], opaque_uv[2], 0.0
    end
end

local function GetStrokePos(flags, default_stroke_pos)
    local stroke_pos = bit.band(flags, ImDrawFlags.StrokeMask_)
    if stroke_pos ~= 0 then
        return stroke_pos
    end
    return default_stroke_pos
end

--- @param points       ImVec2[]
--- @param points_count int
--- @param col          ImU32
--- @param thickness    float
--- @param flags?       ImDrawFlags
function IM_DRAW_LIST:AddPolyline(points, points_count, col, thickness, flags)
    if flags == nil then flags = 0 end

    self:_AddPolyline(points, points_count, col, thickness, flags, FLT_MAX)
end

function IM_DRAW_LIST:_AddPolyline(points, points_count, col, thickness, flags, max_inner_offset)
    if points_count < 2 or bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local screen_thickness = thickness * self._InvFringeScale
    if screen_thickness < 1.0 then
        if screen_thickness < 1.0 / 255.0 then
            return
        end
        col = ImAlphaMultiply(col, screen_thickness)
        screen_thickness = 1.0
        thickness = self._FringeScale
    end

    flags = bit.bor(flags, self.Flags)
    IM_ASSERT_USER_ERROR_RET(bit.band(flags, ImDrawFlags.InvalidMask_) == 0, "Incorrect parameter. Did you swap 'thickness' and 'flags'?")

    self._Data.TempBuffer:reserve_discard(points_count * 2)
    local normals = self._Data.TempBuffer.Data
    local sqr_lengths_start = points_count + 1
    for i = 1, points_count - 1 do
        local dx = points[i + 1][1] - points[i][1]
        local dy = points[i + 1][2] - points[i][2]
        local d2 = dx * dx + dy * dy
        local inv_len = d2 > 0.0 and ImRsqrtPrecise(d2) or 0.0
        normals[i][1] = -dy * inv_len
        normals[i][2] = dx * inv_len
        normals[sqr_lengths_start + i - 1][1] = d2
    end
    if bit.band(flags, ImDrawFlags.Closed) ~= 0 then
        local dx = points[1][1] - points[points_count][1]
        local dy = points[1][2] - points[points_count][2]
        local d2 = dx * dx + dy * dy
        local inv_len = d2 > 0.0 and ImRsqrtPrecise(d2) or 0.0
        normals[points_count][1] = -dy * inv_len
        normals[points_count][2] = dx * inv_len
        normals[sqr_lengths_start + points_count - 1][1] = d2
    else
        ImVec2_Copy(normals[points_count], normals[points_count - 1])
        normals[sqr_lengths_start + points_count - 1][1] = 0.0
    end

    local uv0_x, uv0_y,
        uv1_x, uv1_y, fringe = self:_SelectLineTexture(screen_thickness, flags)

    local col_trans = bit.band(col, bit.bnot(IM_COL32_A_MASK))

    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeCenter)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        flags = bit.band(bit.bor(flags, ImDrawFlags.JoinMiter), bit.bnot(ImDrawFlags.AALineEnds))
    end

    local closed = bit.band(flags, ImDrawFlags.Closed) ~= 0
    local miters_only = bit.band(flags, ImDrawFlags.JoinMiter) ~= 0
    local miter_distance_limit_sqr = IM_POLYLINE_MITER_LIMIT * IM_POLYLINE_MITER_LIMIT

    local thickness0 = (thickness + fringe) * 0.5
    if stroke_pos == ImDrawFlags.StrokeOutside then
        thickness0 = thickness + fringe * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
        thickness0 = self:_CalculateCenterBiasedOffset(thickness) + fringe * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeInside then
        thickness0 = fringe * 0.5
    end
    local thickness1 = (thickness + fringe) - thickness0

    local max_verts_per_point = miters_only and 2 or 4
    local max_tris_per_point = miters_only and 2 or 5
    local idx_count
    local vtx_count
    if closed then
        vtx_count = points_count * max_verts_per_point + 2
        idx_count = (points_count * max_tris_per_point + 2) * 3
    else
        vtx_count = (points_count - 2) * max_verts_per_point + 4 * 2
        idx_count = ((points_count - 2) * max_tris_per_point + 2 + 2 * 2) * 3
    end

    self:PrimReserve(idx_count, vtx_count)
    local first_vtx_ptr = self._VtxWritePtr
    local base_idx = self._VtxCurrentIdx

    local p1
    local n1
    local len_sqr1

    local ratio = thickness0 / (thickness0 + thickness1)
    local uv2_x, uv2_y = uv0_x + (uv1_x - uv0_x) * ratio, uv0_y

    if thickness1 > max_inner_offset then
        thickness1 = max_inner_offset
        local s = (thickness0 + thickness1) / (thickness + fringe)
        local du = uv1_x - uv0_x
        uv1_x = uv0_x + du * s
    end

    local half_aa = self._FringeScale * 0.5
    local half_thickness = thickness * 0.5
    local aa_end_flags = bit.bor(ImDrawFlags.AALines, ImDrawFlags.AALineEnds)
    local use_aa_ends = bit.band(flags, aa_end_flags) == aa_end_flags

    local point_idx = 1
    local point_end = points_count + 1
    if not closed then
        point_idx = point_idx + 1
        point_end = point_end - 1
        p1 = points[1]
        n1 = normals[1]
        len_sqr1 = normals[sqr_lengths_start][1]

        local p1_x, p1_y = p1[1], p1[2]
        local dir_x, dir_y = n1[2], -n1[1]
        if bit.band(flags, ImDrawFlags.CapSquare) ~= 0 then
            p1_x = p1_x - dir_x * half_thickness
            p1_y = p1_y - dir_y * half_thickness
        end

        if not use_aa_ends then
            base_idx = self._VtxCurrentIdx
            IM_APPEND_VTX_S(self, p1_x - n1[1] * thickness0, p1_y - n1[2] * thickness0, uv0_x, uv0_y, col)
            IM_APPEND_VTX_S(self, p1_x + n1[1] * thickness1, p1_y + n1[2] * thickness1, uv1_x, uv1_y, col)
        else
            local pa_x, pa_y = p1_x - dir_x * half_aa, p1_y - dir_y * half_aa
            local pb_x, pb_y = p1_x + dir_x * half_aa, p1_y + dir_y * half_aa

            base_idx = self._VtxCurrentIdx
            IM_APPEND_VTX_S(self, pa_x - n1[1] * thickness0, pa_y - n1[2] * thickness0, uv0_x, uv0_y, col_trans)
            IM_APPEND_VTX_S(self, pa_x + n1[1] * thickness1, pa_y + n1[2] * thickness1, uv1_x, uv1_y, col_trans)

            local next_base_idx = self._VtxCurrentIdx
            IM_APPEND_VTX_S(self, pb_x - n1[1] * thickness0, pb_y - n1[2] * thickness0, uv0_x, uv0_y, col)
            IM_APPEND_VTX_S(self, pb_x + n1[1] * thickness1, pb_y + n1[2] * thickness1, uv1_x, uv1_y, col)

            IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
            IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
            base_idx = next_base_idx
        end
    else
        p1 = points[points_count]
        n1 = normals[points_count]
        len_sqr1 = normals[sqr_lengths_start + points_count - 1][1]

        base_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, 0, 0, uv0_x, uv0_y, col)
        IM_APPEND_VTX_S(self, 0, 0, uv1_x, uv1_y, col)
    end

    if miters_only then
        while point_idx < point_end do
            local n0 = n1
            p1 = points[point_idx]
            n1 = normals[point_idx]

            local cos_theta = n0[1] * n1[1] + n0[2] * n1[2]
            local cos_theta_clamped = math.max(IM_POLYLINE_MITER_ANGLE_LIMIT, cos_theta)
            local miter_scale_factor = math.min(1000.0, 1.0 / (1.0 + cos_theta_clamped))
            local miter_offset_x = (n0[1] + n1[1]) * miter_scale_factor
            local miter_offset_y = (n0[2] + n1[2]) * miter_scale_factor

            local next_base_idx = self._VtxCurrentIdx
            IM_APPEND_VTX_S(self, p1[1] - miter_offset_x * thickness0, p1[2] - miter_offset_y * thickness0, uv0_x, uv0_y, col)
            IM_APPEND_VTX_S(self, p1[1] + miter_offset_x * thickness1, p1[2] + miter_offset_y * thickness1, uv1_x, uv1_y, col)

            IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
            IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
            base_idx = next_base_idx
            point_idx = point_idx + 1
        end
    else
        while point_idx < point_end do
            local n0 = n1
            local len_sqr0 = len_sqr1
            p1 = points[point_idx]
            n1 = normals[point_idx]
            len_sqr1 = normals[sqr_lengths_start + point_idx - 1][1]

            local cos_theta = n0[1] * n1[1] + n0[2] * n1[2]
            local sin_theta = n0[2] * n1[1] - n0[1] * n1[2]
            local cos_theta_clamped = math.max(IM_POLYLINE_MITER_ANGLE_LIMIT, cos_theta)
            local miter_scale_factor = math.min(1000.0, 1.0 / (1.0 + cos_theta_clamped))
            local miter_offset_x = (n0[1] + n1[1]) * miter_scale_factor
            local miter_offset_y = (n0[2] + n1[2]) * miter_scale_factor
            local miter_distance_sqr = miter_offset_x * miter_offset_x + miter_offset_y * miter_offset_y

            if miter_distance_sqr > miter_distance_limit_sqr then
                local ref_thickness = sin_theta < 0.0 and thickness1 or thickness0
                local ref_thickness_sqr = ref_thickness * ref_thickness
                local limit_sqr = math.max(math.max(len_sqr0, len_sqr1), ref_thickness_sqr)
                local ref_miter_dist_sqr = miter_distance_sqr * ref_thickness_sqr
                if ref_miter_dist_sqr > limit_sqr then
                    local scale = ImSqrt(limit_sqr / ref_miter_dist_sqr)
                    miter_offset_x = miter_offset_x * scale
                    miter_offset_y = miter_offset_y * scale
                end

                local bn_x, bn_y = IM_NORMALIZE2F_OVER_ZERO(n0[1] + n1[1], n0[2] + n1[2])
                local side_offset = ((n0[1] * bn_x + n0[2] * bn_y) - 1.0) / (n0[2] * bn_x - n0[1] * bn_y)
                local sd_x = bn_y * side_offset
                local sd_y = -bn_x * side_offset

                if sin_theta < 0.0 then
                    IM_APPEND_VTX_S(self, p1[1] - (bn_x + sd_x) * thickness0, p1[2] - (bn_y + sd_y) * thickness0, uv0_x, uv0_y, col)
                    IM_APPEND_VTX_S(self, p1[1], p1[2], uv2_x, uv2_y, col)
                    local next_base_idx = self._VtxCurrentIdx
                    IM_APPEND_VTX_S(self, p1[1] - (bn_x - sd_x) * thickness0, p1[2] - (bn_y - sd_y) * thickness0, uv0_x, uv0_y, col)
                    IM_APPEND_VTX_S(self, p1[1] + miter_offset_x * thickness1, p1[2] + miter_offset_y * thickness1, uv1_x, uv1_y, col)

                    IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 5)
                    IM_APPEND_TRI(self, base_idx + 0, base_idx + 5, base_idx + 1)
                    IM_APPEND_TRI(self, base_idx + 3, base_idx + 5, base_idx + 2)
                    IM_APPEND_TRI(self, base_idx + 3, base_idx + 2, base_idx + 4)
                    IM_APPEND_TRI(self, base_idx + 3, base_idx + 4, base_idx + 5)
                    base_idx = next_base_idx
                else
                    IM_APPEND_VTX_S(self, p1[1] + (bn_x + sd_x) * thickness1, p1[2] + (bn_y + sd_y) * thickness1, uv1_x, uv1_y, col)
                    IM_APPEND_VTX_S(self, p1[1], p1[2], uv2_x, uv2_y, col)
                    local next_base_idx = self._VtxCurrentIdx
                    IM_APPEND_VTX_S(self, p1[1] - miter_offset_x * thickness0, p1[2] - miter_offset_y * thickness0, uv0_x, uv0_y, col)
                    IM_APPEND_VTX_S(self, p1[1] + (bn_x - sd_x) * thickness1, p1[2] + (bn_y - sd_y) * thickness1, uv1_x, uv1_y, col)

                    IM_APPEND_TRI(self, base_idx + 0, base_idx + 4, base_idx + 2)
                    IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 1)
                    IM_APPEND_TRI(self, base_idx + 3, base_idx + 2, base_idx + 4)
                    IM_APPEND_TRI(self, base_idx + 3, base_idx + 4, base_idx + 5)
                    IM_APPEND_TRI(self, base_idx + 3, base_idx + 5, base_idx + 2)
                    base_idx = next_base_idx
                end
            else
                local next_base_idx = self._VtxCurrentIdx
                IM_APPEND_VTX_S(self, p1[1] - miter_offset_x * thickness0, p1[2] - miter_offset_y * thickness0, uv0_x, uv0_y, col)
                IM_APPEND_VTX_S(self, p1[1] + miter_offset_x * thickness1, p1[2] + miter_offset_y * thickness1, uv1_x, uv1_y, col)

                IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
                IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
                base_idx = next_base_idx
            end

            point_idx = point_idx + 1
        end
    end

    if not closed then
        p1 = points[points_count]
        n1 = normals[points_count]

        local p1_x, p1_y = p1[1], p1[2]
        local dir_x, dir_y = n1[2], -n1[1]
        if bit.band(flags, ImDrawFlags.CapSquare) ~= 0 then
            p1_x = p1_x + dir_x * half_thickness
            p1_y = p1_y + dir_y * half_thickness
        end

        if not use_aa_ends then
            IM_APPEND_VTX_S(self, p1_x - n1[1] * thickness0, p1_y - n1[2] * thickness0, uv0_x, uv0_y, col)
            IM_APPEND_VTX_S(self, p1_x + n1[1] * thickness1, p1_y + n1[2] * thickness1, uv1_x, uv1_y, col)

            IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
            IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
        else
            local pa_x, pa_y = p1_x - dir_x * half_aa, p1_y - dir_y * half_aa
            local pb_x, pb_y = p1_x + dir_x * half_aa, p1_y + dir_y * half_aa

            local next_base_idx = self._VtxCurrentIdx
            IM_APPEND_VTX_S(self, pa_x - n1[1] * thickness0, pa_y - n1[2] * thickness0, uv0_x, uv0_y, col)
            IM_APPEND_VTX_S(self, pa_x + n1[1] * thickness1, pa_y + n1[2] * thickness1, uv1_x, uv1_y, col)
            IM_APPEND_VTX_S(self, pb_x - n1[1] * thickness0, pb_y - n1[2] * thickness0, uv0_x, uv0_y, col_trans)
            IM_APPEND_VTX_S(self, pb_x + n1[1] * thickness1, pb_y + n1[2] * thickness1, uv1_x, uv1_y, col_trans)

            IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
            IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
            base_idx = next_base_idx
            IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
            IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
        end
    else
        local vtx_data = self.VtxBuffer.Data
        ImDrawVert_Copy(vtx_data[first_vtx_ptr + 0], vtx_data[self._CmdHeader.VtxOffset + base_idx + 0])
        ImDrawVert_Copy(vtx_data[first_vtx_ptr + 1], vtx_data[self._CmdHeader.VtxOffset + base_idx + 1])
    end

    local cur_idx_offset = self._IdxWritePtr - 1
    local cur_vtx_offset = self._VtxWritePtr - 1
    local remaining_idx_count = self.IdxBuffer.Size - cur_idx_offset
    local remaining_vtx_count = self.VtxBuffer.Size - cur_vtx_offset
    IM_ASSERT_PARANOID(remaining_idx_count >= 0 and remaining_vtx_count >= 0)
    self:PrimUnreserve(remaining_idx_count, remaining_vtx_count)
end

function IM_DRAW_LIST:PathRect(a, b, rounding, flags)
    if not rounding then rounding = 0.0 end
    if not flags    then flags    = 0   end

    local has_rounding = IM_HAS_ROUNDING(self, rounding)
    if has_rounding then
        IM_ASSERT(bit.band(flags, 0x0F) == 0, "Misuse of legacy hardcoded ImDrawCornerFlags values!")
        if bit.band(flags, ImDrawFlags.RoundMask_) == 0 then
            flags = bit.bor(flags, ImDrawFlags.RoundAll)
        end
        rounding = ImMin(rounding, ImAbs(b.x - a.x) * (((bit.band(flags, ImDrawFlags.RoundTop) == ImDrawFlags.RoundTop) or (bit.band(flags, ImDrawFlags.RoundBottom) == ImDrawFlags.RoundBottom)) and 0.5 or 1.0) - 1.0)
        rounding = ImMin(rounding, ImAbs(b.y - a.y) * (((bit.band(flags, ImDrawFlags.RoundLeft) == ImDrawFlags.RoundLeft) or (bit.band(flags, ImDrawFlags.RoundRight) == ImDrawFlags.RoundRight)) and 0.5 or 1.0) - 1.0)
    end
    if not has_rounding or (bit.band(flags, ImDrawFlags.RoundMask_) == ImDrawFlags.RoundNone) then
        self:PathLineTo(a)
        self:PathLineTo(ImVec2(b.x, a.y))
        self:PathLineTo(b)
        self:PathLineTo(ImVec2(a.x, b.y))
    else
        local rounding_tl = (bit.band(flags, ImDrawFlags.RoundTopLeft) ~= 0) and rounding or 0.0
        local rounding_tr = (bit.band(flags, ImDrawFlags.RoundTopRight) ~= 0) and rounding or 0.0
        local rounding_br = (bit.band(flags, ImDrawFlags.RoundBottomRight) ~= 0) and rounding or 0.0
        local rounding_bl = (bit.band(flags, ImDrawFlags.RoundBottomLeft) ~= 0) and rounding or 0.0
        self:PathArcToFast(ImVec2(a.x + rounding_tl, a.y + rounding_tl), rounding_tl, 6, 9)
        self:PathArcToFast(ImVec2(b.x - rounding_tr, a.y + rounding_tr), rounding_tr, 9, 12)
        self:PathArcToFast(ImVec2(b.x - rounding_br, b.y - rounding_br), rounding_br, 0, 3)
        self:PathArcToFast(ImVec2(a.x + rounding_bl, b.y - rounding_bl), rounding_bl, 3, 6)
    end
end

function IM_DRAW_LIST:_AddRectFilledBaked(p_min, p_max, col, r, tex_uvs, flags)
    local uv_tl = ImVec2(tex_uvs.x, tex_uvs.y)
    local uv_tr = ImVec2(tex_uvs.z, tex_uvs.y)
    local uv_br = ImVec2(tex_uvs.z, tex_uvs.w)
    local uv_bl = ImVec2(tex_uvs.x, tex_uvs.w)

    self:PrimReserve(9 * 2 * 3, 4 * 4)

    local r_tl = bit.band(flags, ImDrawFlags.RoundTopLeft) ~= 0 and r or 0.0
    local r_tr = bit.band(flags, ImDrawFlags.RoundTopRight) ~= 0 and r or 0.0
    local r_br = bit.band(flags, ImDrawFlags.RoundBottomRight) ~= 0 and r or 0.0
    local r_bl = bit.band(flags, ImDrawFlags.RoundBottomLeft) ~= 0 and r or 0.0

    local idx = self._VtxCurrentIdx

    IM_APPEND_VTX(self, p_min.x,        p_min.y, uv_tl, col)
    IM_APPEND_VTX(self, p_min.x + r_tl, p_min.y, uv_tr, col)
    IM_APPEND_VTX(self, p_max.x - r_tr, p_min.y, uv_tr, col)
    IM_APPEND_VTX(self, p_max.x,        p_min.y, uv_tl, col)

    IM_APPEND_VTX(self, p_min.x,        p_min.y + r_tl, uv_bl, col)
    IM_APPEND_VTX(self, p_min.x + r_tl, p_min.y + r_tl, uv_br, col)
    IM_APPEND_VTX(self, p_max.x - r_tr, p_min.y + r_tr, uv_br, col)
    IM_APPEND_VTX(self, p_max.x,        p_min.y + r_tr, uv_bl, col)

    IM_APPEND_VTX(self, p_min.x,        p_max.y - r_bl, uv_bl, col)
    IM_APPEND_VTX(self, p_min.x + r_bl, p_max.y - r_bl, uv_br, col)
    IM_APPEND_VTX(self, p_max.x - r_br, p_max.y - r_br, uv_br, col)
    IM_APPEND_VTX(self, p_max.x,        p_max.y - r_br, uv_bl, col)

    IM_APPEND_VTX(self, p_min.x,        p_max.y, uv_tl, col)
    IM_APPEND_VTX(self, p_min.x + r_bl, p_max.y, uv_tr, col)
    IM_APPEND_VTX(self, p_max.x - r_br, p_max.y, uv_tr, col)
    IM_APPEND_VTX(self, p_max.x,        p_max.y, uv_tl, col)

    for _ = 1, 3 do
        for _ = 1, 3 do
            IM_APPEND_TRI(self, idx + 4, idx + 0, idx + 1)
            IM_APPEND_TRI(self, idx + 4, idx + 1, idx + 5)
            idx = idx + 1
        end
        idx = idx + 1
    end
end

function IM_DRAW_LIST:AddRectFilled(p_min, p_max, col, rounding, flags)
    if not rounding then rounding = 0.0 end
    if not flags    then flags    = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then return end

    local width = p_max.x - p_min.x
    local height = p_max.y - p_min.y
    local min_dim = ImMin(width, height)
    flags = bit.bor(flags, self.Flags)

    if bit.band(flags, ImDrawFlags.StrokeMask_) == ImDrawFlags.StrokeLegacy and rounding < 0.5 then
        self:PrimReserve(6, 4)
        self:PrimRect(p_min, p_max, col)
        return
    end

    if min_dim < self._FringeScale then
        if min_dim < (1.0 / 255.0) * self._FringeScale then
            return
        end
        if width < self._FringeScale then
            col = ImAlphaMultiply(col, width * self._InvFringeScale)
            width = self._FringeScale
        end
        if height < self._FringeScale then
            col = ImAlphaMultiply(col, height * self._InvFringeScale)
            height = self._FringeScale
        end
        local points = {p_min, ImVec2(p_min.x + width, p_min.y), ImVec2(p_min.x + width, p_min.y + height), ImVec2(p_min.x, p_min.y + height)}
        self:AddConvexPolyFilled(points, 4, col, ImDrawFlags.JoinMiter)
        return
    end

    local has_rounding = bit.band(flags, ImDrawFlags.RoundMask_) ~= ImDrawFlags.RoundNone and IM_HAS_ROUNDING(self, rounding)
    local is_truncated = ImIsTruncated4(p_min.x, p_min.y, p_max.x, p_max.y) and ImIsTruncated(rounding)

    if self._FringeScaleIsInteger and is_truncated then
        if not has_rounding then
            self:PrimReserve(6, 4)
            self:PrimRect(p_min, p_max, col)
            return
        end

        if bit.band(flags, ImDrawFlags.RoundMask_) == 0 then
            flags = bit.bor(flags, ImDrawFlags.RoundAll)
        end

        rounding = ImMin(rounding, ImAbs(width) * (((bit.band(flags, ImDrawFlags.RoundTop) == ImDrawFlags.RoundTop) or (bit.band(flags, ImDrawFlags.RoundBottom) == ImDrawFlags.RoundBottom)) and 0.5 or 1.0) - 1.0)
        rounding = ImMin(rounding, ImAbs(height) * (((bit.band(flags, ImDrawFlags.RoundLeft) == ImDrawFlags.RoundLeft) or (bit.band(flags, ImDrawFlags.RoundRight) == ImDrawFlags.RoundRight)) and 0.5 or 1.0) - 1.0)

        local s_rounding = ImTrunc(rounding * self._InvFringeScale)
        if s_rounding <= 0 then
            self:PrimReserve(6, 4)
            self:PrimRect(p_min, p_max, col)
            return
        end
        local tex_corner_flags = bit.bor(ImDrawFlags.AAFill, ImDrawFlags.UseTexForRoundCorners, ImDrawFlags.AllowTexForRoundCorners_)
        local allow_tex_corners = bit.band(flags, tex_corner_flags) == tex_corner_flags
        if allow_tex_corners and s_rounding <= IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX then
            IM_ASSERT_PARANOID(bit.band(self._Data.Font.OwnerAtlas.Flags, ImFontAtlasFlags.NoBakedRoundCorners) == 0)
            local corner_size = s_rounding + 1
            if corner_size * 2.0 * self._FringeScale < min_dim then
                local idx = s_rounding
                IM_ASSERT_PARANOID(idx >= 1 and idx <= IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX)
                self:_AddRectFilledBaked(p_min, p_max, col, corner_size * self._FringeScale, self._Data.TexUvCorners[idx], flags)
                return
            end
        end
    end

    if not has_rounding then
        local points = {p_min, ImVec2(p_max.x, p_min.y), p_max, ImVec2(p_min.x, p_max.y)}
        self:AddConvexPolyFilled(points, 4, col, ImDrawFlags.JoinMiter)
    else
        self:PathRect(p_min, p_max, rounding, flags)
        self:PathFillConvex(col, ImDrawFlags.JoinMiter)
    end
end

-- Does not support anti-aliasing when provided non-integer vertices
--- @param p_min         ImVec2
--- @param p_max         ImVec2
--- @param col_upr_left  ImU32
--- @param col_upr_right ImU32
--- @param col_bot_right ImU32
--- @param col_bot_left  ImU32
function IM_DRAW_LIST:AddRectFilledMultiColor(p_min, p_max, col_upr_left, col_upr_right, col_bot_right, col_bot_left)
    if bit.band(bit.bor(col_upr_left, col_upr_right, col_bot_right, col_bot_left), IM_COL32_A_MASK) == 0 then
        return
    end

    local uv = self._Data.TexUvWhitePixel
    self:PrimReserve(6, 4)
    self:PrimWriteIdx(self._VtxCurrentIdx); self:PrimWriteIdx(self._VtxCurrentIdx + 1); self:PrimWriteIdx(self._VtxCurrentIdx + 2)
    self:PrimWriteIdx(self._VtxCurrentIdx); self:PrimWriteIdx(self._VtxCurrentIdx + 2); self:PrimWriteIdx(self._VtxCurrentIdx + 3)
    self:PrimWriteVtx(p_min, uv, col_upr_left)
    self:PrimWriteVtx(ImVec2(p_max.x, p_min.y), uv, col_upr_right)
    self:PrimWriteVtx(p_max, uv, col_bot_right)
    self:PrimWriteVtx(ImVec2(p_min.x, p_max.y), uv, col_bot_left)
end

--- @param p_min   ImVec2
--- @param p_max   ImVec2
--- @param col     ImU32
--- @param r       float
--- @param t       float
--- @param tex_uvs ImVec4
--- @param flags   ImDrawFlags
function IM_DRAW_LIST:_AddRectBaked(p_min, p_max, col, r, t, tex_uvs, flags)
    local uv_tl = ImVec2(tex_uvs.x, tex_uvs.y)
    local uv_tr = ImVec2(tex_uvs.z, tex_uvs.y)
    local uv_br = ImVec2(tex_uvs.z, tex_uvs.w)
    local uv_bl = ImVec2(tex_uvs.x, tex_uvs.w)

    local idx_allocated = 8 * 2 * 3
    local vtx_allocated = 8 * 4
    self:PrimReserve(idx_allocated, vtx_allocated)
    local start_vtx_ptr = self._VtxWritePtr
    local start_idx_ptr = self._IdxWritePtr

    if bit.band(flags, ImDrawFlags.RoundTopLeft) ~= 0 then
        local idx = self._VtxCurrentIdx
        IM_APPEND_VTX(self, p_min.x,     p_min.y,     uv_tl, col)
        IM_APPEND_VTX(self, p_min.x + r, p_min.y,     uv_tr, col)
        IM_APPEND_VTX(self, p_min.x + r, p_min.y + r, uv_br, col)
        IM_APPEND_VTX(self, p_min.x,     p_min.y + r, uv_bl, col)
        IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
        IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)
    end

    if bit.band(flags, ImDrawFlags.RoundTopRight) ~= 0 then
        local idx = self._VtxCurrentIdx
        IM_APPEND_VTX(self, p_max.x - r, p_min.y,     uv_tr, col)
        IM_APPEND_VTX(self, p_max.x,     p_min.y,     uv_tl, col)
        IM_APPEND_VTX(self, p_max.x,     p_min.y + r, uv_bl, col)
        IM_APPEND_VTX(self, p_max.x - r, p_min.y + r, uv_br, col)
        IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
        IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)
    end

    if bit.band(flags, ImDrawFlags.RoundBottomRight) ~= 0 then
        local idx = self._VtxCurrentIdx
        IM_APPEND_VTX(self, p_max.x - r, p_max.y - r, uv_br, col)
        IM_APPEND_VTX(self, p_max.x,     p_max.y - r, uv_bl, col)
        IM_APPEND_VTX(self, p_max.x,     p_max.y,     uv_tl, col)
        IM_APPEND_VTX(self, p_max.x - r, p_max.y,     uv_tr, col)
        IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
        IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)
    end

    if bit.band(flags, ImDrawFlags.RoundBottomLeft) ~= 0 then
        local idx = self._VtxCurrentIdx
        IM_APPEND_VTX(self, p_min.x,     p_max.y - r, uv_bl, col)
        IM_APPEND_VTX(self, p_min.x + r, p_max.y - r, uv_br, col)
        IM_APPEND_VTX(self, p_min.x + r, p_max.y,     uv_tr, col)
        IM_APPEND_VTX(self, p_min.x,     p_max.y,     uv_tl, col)
        IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
        IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)
    end

    local r_tl = bit.band(flags, ImDrawFlags.RoundTopLeft) ~= 0 and r or 0
    local r_tr = bit.band(flags, ImDrawFlags.RoundTopRight) ~= 0 and r or 0
    local r_br = bit.band(flags, ImDrawFlags.RoundBottomRight) ~= 0 and r or 0
    local r_bl = bit.band(flags, ImDrawFlags.RoundBottomLeft) ~= 0 and r or 0
    local opaque_uv = self._Data.TexUvWhitePixel

    local idx = self._VtxCurrentIdx
    local x0 = p_min.x + r_tl
    local x1 = p_max.x - r_tr
    IM_APPEND_VTX(self, x0, p_min.y,     opaque_uv, col)
    IM_APPEND_VTX(self, x1, p_min.y,     opaque_uv, col)
    IM_APPEND_VTX(self, x1, p_min.y + t, opaque_uv, col)
    IM_APPEND_VTX(self, x0, p_min.y + t, opaque_uv, col)
    IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
    IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)

    idx = self._VtxCurrentIdx
    local y0 = p_min.y + ImMax(r_tl, t)
    local y1 = p_max.y - ImMax(r_bl, t)
    IM_APPEND_VTX(self, p_min.x,     y0, opaque_uv, col)
    IM_APPEND_VTX(self, p_min.x + t, y0, opaque_uv, col)
    IM_APPEND_VTX(self, p_min.x + t, y1, opaque_uv, col)
    IM_APPEND_VTX(self, p_min.x,     y1, opaque_uv, col)
    IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
    IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)

    idx = self._VtxCurrentIdx
    y0 = p_min.y + ImMax(r_tr, t)
    y1 = p_max.y - ImMax(r_br, t)
    IM_APPEND_VTX(self, p_max.x - t, y0, opaque_uv, col)
    IM_APPEND_VTX(self, p_max.x,     y0, opaque_uv, col)
    IM_APPEND_VTX(self, p_max.x,     y1, opaque_uv, col)
    IM_APPEND_VTX(self, p_max.x - t, y1, opaque_uv, col)
    IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
    IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)

    idx = self._VtxCurrentIdx
    x0 = p_min.x + r_bl
    x1 = p_max.x - r_br
    IM_APPEND_VTX(self, x0, p_max.y - t, opaque_uv, col)
    IM_APPEND_VTX(self, x1, p_max.y - t, opaque_uv, col)
    IM_APPEND_VTX(self, x1, p_max.y,     opaque_uv, col)
    IM_APPEND_VTX(self, x0, p_max.y,     opaque_uv, col)
    IM_APPEND_TRI(self, idx + 0, idx + 1, idx + 2)
    IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)

    local idx_used = self._IdxWritePtr - start_idx_ptr
    local vtx_used = self._VtxWritePtr - start_vtx_ptr
    IM_ASSERT_PARANOID(idx_used <= idx_allocated and vtx_used <= vtx_allocated)
    if idx_used < idx_allocated or vtx_used < vtx_allocated then
        self:PrimUnreserve(idx_allocated - idx_used, vtx_allocated - vtx_used)
    end
end

function IM_DRAW_LIST:_AddRectTinyRounding(p_min, p_max, col, rounding, thickness, flags)
    local screen_thickness = thickness * self._InvFringeScale
    if screen_thickness < 1.0 then
        if screen_thickness < 1.0 / 255.0 then
            return
        end
        col = ImAlphaMultiply(col, screen_thickness)
        screen_thickness = 1.0
        thickness = self._FringeScale
    end

    flags = bit.bor(flags, self.Flags)
    local outer_uv_x, outer_uv_y,
        inner_uv_x, inner_uv_y, fringe = self:_SelectLineTexture(screen_thickness, flags)

    local auto_seg_count = self:_CalcCircleAutoSegmentCount(rounding)
    local arc_step, arc_step_count = CalcCornerArcStepAndCount(auto_seg_count)
    local arc_point_count = arc_step_count + 1

    local vtx_count = (2 + arc_point_count) * 4 + 3
    local idx_count = (4 + arc_point_count - 1) * 4 * 3

    self:PrimReserve(idx_count, vtx_count)
    local start_vtx_ptr = self._VtxWritePtr
    local start_idx_ptr = self._IdxWritePtr

    local corner_offset = { ImVec2(1, 1), ImVec2(-1, 1), ImVec2(-1, -1), ImVec2(1, -1) }
    local corner_flags = { ImDrawFlags.RoundTopLeft, ImDrawFlags.RoundTopRight, ImDrawFlags.RoundBottomRight, ImDrawFlags.RoundBottomLeft }
    local half_fringe = fringe * 0.5
    local corner_pos = {
        ImVec2(p_min.x - half_fringe, p_min.y - half_fringe),
        ImVec2(p_max.x + half_fringe, p_min.y - half_fringe),
        ImVec2(p_max.x + half_fringe, p_max.y + half_fringe),
        ImVec2(p_min.x - half_fringe, p_max.y + half_fringe)
    }
    thickness = thickness + fringe
    rounding = rounding + half_fringe

    local stem_offset = ImMin(rounding, thickness)

    local ratio = stem_offset / thickness
    local stem_uv_x, stem_uv_y = outer_uv_x + (inner_uv_x - outer_uv_x) * ratio, outer_uv_y

    local base_idx = self._VtxCurrentIdx
    IM_APPEND_VTX_S(self, 0, 0, inner_uv_x, inner_uv_y, col)
    IM_APPEND_VTX_S(self, 0, 0, stem_uv_x, stem_uv_y, col)
    IM_APPEND_VTX_S(self, 0, 0, outer_uv_x, outer_uv_y, col)

    for corner = 1, 4 do
        local outer_x = corner_pos[corner].x
        local outer_y = corner_pos[corner].y
        local stem_x = outer_x + corner_offset[corner].x * stem_offset
        local stem_y = outer_y + corner_offset[corner].y * stem_offset
        local inner_x = outer_x + corner_offset[corner].x * thickness
        local inner_y = outer_y + corner_offset[corner].y * thickness
        local is_rounded = bit.band(flags, corner_flags[corner]) ~= 0

        local arc_idx = self._VtxCurrentIdx
        if is_rounded then
            local center_x = outer_x + corner_offset[corner].x * rounding
            local center_y = outer_y + corner_offset[corner].y * rounding
            local a = math.floor(IM_DRAWLIST_ARCFAST_TABLE_SIZE / 4) * (corner - 1)
            for _ = 1, arc_point_count do
                local dir = self._Data.ArcFastVtx[a + 1]
                IM_APPEND_VTX_S(self, center_x - dir.x * rounding, center_y - dir.y * rounding, outer_uv_x, outer_uv_y, col)
                a = (a + arc_step) % IM_DRAWLIST_ARCFAST_TABLE_SIZE
            end
        else
            IM_APPEND_VTX_S(self, outer_x, outer_y, outer_uv_x, outer_uv_y, col)
        end

        local stem_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, stem_x, stem_y, stem_uv_x, stem_uv_y, col)
        local inner_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, inner_x, inner_y, inner_uv_x, inner_uv_y, col)

        if is_rounded then
            for i = 0, arc_point_count - 2 do
                IM_APPEND_TRI(self, stem_idx, arc_idx + i, arc_idx + i + 1)
            end
        end

        IM_APPEND_TRI(self, base_idx + 0, arc_idx, stem_idx)
        IM_APPEND_TRI(self, base_idx + 0, stem_idx, base_idx + 1)
        IM_APPEND_TRI(self, base_idx + 1, stem_idx, inner_idx)
        IM_APPEND_TRI(self, base_idx + 1, inner_idx, base_idx + 2)

        base_idx = stem_idx - 1
    end

    local vtx_data = self.VtxBuffer.Data
    ImDrawVert_Copy(vtx_data[start_vtx_ptr + 0], vtx_data[self._CmdHeader.VtxOffset + base_idx + 0])
    ImDrawVert_Copy(vtx_data[start_vtx_ptr + 1], vtx_data[self._CmdHeader.VtxOffset + base_idx + 1])
    ImDrawVert_Copy(vtx_data[start_vtx_ptr + 2], vtx_data[self._CmdHeader.VtxOffset + base_idx + 2])

    local idx_used = self._IdxWritePtr - start_idx_ptr
    local vtx_used = self._VtxWritePtr - start_vtx_ptr
    IM_ASSERT_PARANOID(idx_used <= idx_count and vtx_used <= vtx_count)

    if idx_used < idx_count or vtx_used < vtx_count then
        self:PrimUnreserve(idx_count - idx_used, vtx_count - vtx_used)
    end
end

--- @param p_min      ImVec2
--- @param p_max      ImVec2
--- @param col        ImU32
--- @param rounding?  float
--- @param thickness? float
--- @param flags?     ImDrawFlags
function IM_DRAW_LIST:AddRect(p_min, p_max, col, rounding, thickness, flags)
    if rounding  == nil then rounding  = 0.0 end
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    IM_ASSERT_USER_ERROR_RET(bit.band(flags, ImDrawFlags.InvalidMask_) == 0, "Incorrect parameter. Did you swap 'thickness' and 'flags'?")

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    flags = bit.bor(flags, self.Flags)
    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        if bit.band(flags, ImDrawFlags.AALines) ~= 0 then
            self:PathRect(ImVec2(p_min.x + 0.50, p_min.y + 0.50), ImVec2(p_max.x - 0.50, p_max.y - 0.50), rounding, flags)
        else
            self:PathRect(ImVec2(p_min.x + 0.50, p_min.y + 0.50), ImVec2(p_max.x - 0.49, p_max.y - 0.49), rounding, flags)
        end
        self:PathStroke(col, thickness, bit.bor(ImDrawFlags.Closed, ImDrawFlags.JoinMiter, ImDrawFlags.StrokeCenter, bit.band(flags, bit.bnot(ImDrawFlags.StrokeMask_))))
        return
    end

    local has_rounding = IM_HAS_ROUNDING(self, rounding)

    local outer_min = ImVec2(p_min.x, p_min.y)
    local outer_max = ImVec2(p_max.x, p_max.y)
    local outer_rounding = rounding

    local offset = 0.0
    if stroke_pos == ImDrawFlags.StrokeCenter then
        offset = thickness * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
        offset = self:_CalculateCenterBiasedOffset(thickness)
    elseif stroke_pos == ImDrawFlags.StrokeOutside then
        offset = thickness
    end
    outer_min.x = outer_min.x - offset
    outer_min.y = outer_min.y - offset
    outer_max.x = outer_max.x + offset
    outer_max.y = outer_max.y + offset
    if has_rounding then
        outer_rounding = outer_rounding + offset
    end

    local width = outer_max.x - outer_min.x
    local height = outer_max.y - outer_min.y
    local half_min_dim = ImMin(width, height) * 0.5
    if half_min_dim <= thickness then
        self:AddRectFilled(outer_min, outer_max, col, outer_rounding, flags)
        return
    end

    if bit.band(flags, ImDrawFlags.RoundMask_) == 0 then
        flags = bit.bor(flags, ImDrawFlags.RoundAll)
    end
    if has_rounding then
        outer_rounding = ImMin(outer_rounding, ImAbs(width) * (((bit.band(flags, ImDrawFlags.RoundTop) == ImDrawFlags.RoundTop) or (bit.band(flags, ImDrawFlags.RoundBottom) == ImDrawFlags.RoundBottom)) and 0.5 or 1.0) - 1.0)
        outer_rounding = ImMin(outer_rounding, ImAbs(height) * (((bit.band(flags, ImDrawFlags.RoundLeft) == ImDrawFlags.RoundLeft) or (bit.band(flags, ImDrawFlags.RoundRight) == ImDrawFlags.RoundRight)) and 0.5 or 1.0) - 1.0)
    end

    if self._FringeScaleIsInteger and ImIsTruncated4(outer_min.x, outer_min.y, outer_max.x, outer_max.y) and ImIsTruncated4(outer_rounding, thickness, 0.0, 0.0) then
        local s_rounding = ImTrunc(outer_rounding * self._InvFringeScale)
        local s_thickness = ImTrunc(thickness * self._InvFringeScale)
        if s_thickness <= 0 then
            return
        end

        if s_rounding <= 0 or bit.band(flags, ImDrawFlags.RoundMask_) == ImDrawFlags.RoundNone then
            local opaque_uv = self._Data.TexUvWhitePixel
            local t = s_thickness * self._FringeScale

            self:PrimReserve(8 * 3, 8)
            local idx = self._VtxCurrentIdx
            IM_APPEND_VTX(self, outer_min.x,     outer_min.y,     opaque_uv, col)
            IM_APPEND_VTX(self, outer_min.x + t, outer_min.y + t, opaque_uv, col)
            IM_APPEND_VTX(self, outer_max.x,     outer_min.y,     opaque_uv, col)
            IM_APPEND_VTX(self, outer_max.x - t, outer_min.y + t, opaque_uv, col)
            IM_APPEND_VTX(self, outer_max.x,     outer_max.y,     opaque_uv, col)
            IM_APPEND_VTX(self, outer_max.x - t, outer_max.y - t, opaque_uv, col)
            IM_APPEND_VTX(self, outer_min.x,     outer_max.y,     opaque_uv, col)
            IM_APPEND_VTX(self, outer_min.x + t, outer_max.y - t, opaque_uv, col)

            IM_APPEND_TRI(self, idx + 0, idx + 3, idx + 1)
            IM_APPEND_TRI(self, idx + 0, idx + 2, idx + 3)
            IM_APPEND_TRI(self, idx + 2, idx + 5, idx + 3)
            IM_APPEND_TRI(self, idx + 2, idx + 4, idx + 5)
            IM_APPEND_TRI(self, idx + 4, idx + 7, idx + 5)
            IM_APPEND_TRI(self, idx + 4, idx + 6, idx + 7)
            IM_APPEND_TRI(self, idx + 6, idx + 1, idx + 7)
            IM_APPEND_TRI(self, idx + 6, idx + 0, idx + 1)
            return
        end
        local tex_corner_flags = bit.bor(ImDrawFlags.AALines, ImDrawFlags.UseTexForRoundCorners, ImDrawFlags.AllowTexForRoundCorners_)
        local allow_tex_corners = bit.band(flags, tex_corner_flags) == tex_corner_flags
        if allow_tex_corners and s_thickness < IM_DRAWLIST_TEX_CORNERS_THICKNESS_MAX and s_rounding <= IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX then
            IM_ASSERT_PARANOID(s_thickness > 0 and s_rounding > 0)
            IM_ASSERT_PARANOID(bit.band(self._Data.Font.OwnerAtlas.Flags, ImFontAtlasFlags.NoBakedRoundCorners) == 0)
            local size = ImMax(s_rounding, s_thickness)
            local idx = s_thickness * IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX + s_rounding
            IM_ASSERT_PARANOID(idx >= 1 and idx <= IM_DRAWLIST_TEX_CORNERS_ROUNDING_MAX * IM_DRAWLIST_TEX_CORNERS_THICKNESS_MAX)
            local tex_uvs = self._Data.TexUvCorners[idx]
            self:_AddRectBaked(outer_min, outer_max, col, size * self._FringeScale, thickness, tex_uvs, flags)
            return
        end
    end

    if not has_rounding or bit.band(flags, ImDrawFlags.RoundMask_) == ImDrawFlags.RoundNone then
        local points = {outer_min, ImVec2(outer_max.x, outer_min.y), outer_max, ImVec2(outer_min.x, outer_max.y)}
        self:_AddPolyline(points, 4, col, thickness, bit.bor(ImDrawFlags.Closed, ImDrawFlags.JoinMiter, ImDrawFlags.StrokeInside), half_min_dim)
        self._Path.Size = 0
    else
        if thickness + 0.75 * self._FringeScale > outer_rounding then
            self:_AddRectTinyRounding(outer_min, outer_max, col, outer_rounding, thickness, flags)
            return
        end
        local rounding_tl = bit.band(flags, ImDrawFlags.RoundTopLeft) ~= 0 and outer_rounding or 0.0
        local rounding_tr = bit.band(flags, ImDrawFlags.RoundTopRight) ~= 0 and outer_rounding or 0.0
        local rounding_br = bit.band(flags, ImDrawFlags.RoundBottomRight) ~= 0 and outer_rounding or 0.0
        local rounding_bl = bit.band(flags, ImDrawFlags.RoundBottomLeft) ~= 0 and outer_rounding or 0.0
        self:PathArcToFast(ImVec2(outer_min.x + rounding_tl, outer_min.y + rounding_tl), rounding_tl, 6, 9)
        self:PathArcToFast(ImVec2(outer_max.x - rounding_tr, outer_min.y + rounding_tr), rounding_tr, 9, 12)
        self:PathArcToFast(ImVec2(outer_max.x - rounding_br, outer_max.y - rounding_br), rounding_br, 0, 3)
        self:PathArcToFast(ImVec2(outer_min.x + rounding_bl, outer_max.y - rounding_bl), rounding_bl, 3, 6)
        self:_AddPolyline(self._Path.Data, self._Path.Size, col, thickness, bit.bor(ImDrawFlags.Closed, ImDrawFlags.JoinMiter, ImDrawFlags.StrokeInside, bit.band(flags, bit.bnot(ImDrawFlags.StrokeMask_))), half_min_dim)
        self._Path.Size = 0
    end
end

function IM_DRAW_LIST:_AddLine(p1, p2, col, thickness, flags)
    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local screen_thickness = thickness * self._InvFringeScale
    if screen_thickness < 1.0 then
        if screen_thickness < 1.0 / 255.0 then
            return
        end
        col = ImAlphaMultiply(col, screen_thickness)
        screen_thickness = 1.0
        thickness = self._FringeScale
    end

    flags = bit.bor(flags, self.Flags)
    local uv0_x, uv0_y,
        uv1_x, uv1_y, fringe = self:_SelectLineTexture(screen_thickness, flags)

    local dir_x = p2.x - p1.x
    local dir_y = p2.y - p1.y
    local d2 = dir_x * dir_x + dir_y * dir_y
    local inv_len = d2 > 0.0 and ImRsqrtPrecise(d2) or 0.0
    dir_x = dir_x * inv_len
    dir_y = dir_y * inv_len
    local norm_x = -dir_y
    local norm_y = dir_x

    local col_trans = bit.band(col, bit.bnot(IM_COL32_A_MASK))

    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeCenter)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        flags = bit.band(bit.bor(flags, ImDrawFlags.JoinMiter), bit.bnot(ImDrawFlags.AALineEnds))
    end

    local thickness0 = (thickness + fringe) * 0.5
    if stroke_pos == ImDrawFlags.StrokeOutside then
        thickness0 = thickness + fringe * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
        thickness0 = self:_CalculateCenterBiasedOffset(thickness) + fringe * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeInside then
        thickness0 = fringe * 0.5
    end
    local thickness1 = (thickness + fringe) - thickness0

    local ratio = thickness0 / (thickness0 + thickness1)
    local uv2_x, uv2_y = uv0_x + (uv1_x - uv0_x) * ratio, uv0_y

    local half_aa = self._FringeScale * 0.5
    local half_thickness = thickness * 0.5
    local aa_end_flags = bit.bor(ImDrawFlags.AALines, ImDrawFlags.AALineEnds)
    local use_aa_ends = bit.band(flags, aa_end_flags) == aa_end_flags

    if not use_aa_ends then
        self:PrimReserve(2 * 3, 4)
    else
        self:PrimReserve(6 * 3, 8)
    end

    local base_idx = self._VtxCurrentIdx
    local p1_x = p1.x
    local p1_y = p1.y
    local p2_x = p2.x
    local p2_y = p2.y

    if bit.band(flags, ImDrawFlags.CapSquare) ~= 0 then
        p1_x = p1_x - dir_x * half_thickness
        p1_y = p1_y - dir_y * half_thickness
        p2_x = p2_x + dir_x * half_thickness
        p2_y = p2_y + dir_y * half_thickness
    end

    if not use_aa_ends then
        base_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, p1_x - norm_x * thickness0, p1_y - norm_y * thickness0, uv0_x, uv0_y, col)
        IM_APPEND_VTX_S(self, p1_x + norm_x * thickness1, p1_y + norm_y * thickness1, uv1_x, uv1_y, col)
        IM_APPEND_VTX_S(self, p2_x - norm_x * thickness0, p2_y - norm_y * thickness0, uv0_x, uv0_y, col)
        IM_APPEND_VTX_S(self, p2_x + norm_x * thickness1, p2_y + norm_y * thickness1, uv1_x, uv1_y, col)

        IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
        IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
    else
        local pa_x = p1_x - dir_x * half_aa
        local pa_y = p1_y - dir_y * half_aa
        local pb_x = p1_x + dir_x * half_aa
        local pb_y = p1_y + dir_y * half_aa

        base_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, pa_x - norm_x * thickness0, pa_y - norm_y * thickness0, uv0_x, uv0_y, col_trans)
        IM_APPEND_VTX_S(self, pa_x + norm_x * thickness1, pa_y + norm_y * thickness1, uv1_x, uv1_y, col_trans)

        local next_base_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, pb_x - norm_x * thickness0, pb_y - norm_y * thickness0, uv0_x, uv0_y, col)
        IM_APPEND_VTX_S(self, pb_x + norm_x * thickness1, pb_y + norm_y * thickness1, uv1_x, uv1_y, col)

        IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
        IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
        base_idx = next_base_idx

        pa_x = p2_x - dir_x * half_aa
        pa_y = p2_y - dir_y * half_aa
        pb_x = p2_x + dir_x * half_aa
        pb_y = p2_y + dir_y * half_aa

        next_base_idx = self._VtxCurrentIdx
        IM_APPEND_VTX_S(self, pa_x - norm_x * thickness0, pa_y - norm_y * thickness0, uv0_x, uv0_y, col)
        IM_APPEND_VTX_S(self, pa_x + norm_x * thickness1, pa_y + norm_y * thickness1, uv1_x, uv1_y, col)
        IM_APPEND_VTX_S(self, pb_x - norm_x * thickness0, pb_y - norm_y * thickness0, uv0_x, uv0_y, col_trans)
        IM_APPEND_VTX_S(self, pb_x + norm_x * thickness1, pb_y + norm_y * thickness1, uv1_x, uv1_y, col_trans)

        IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
        IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
        base_idx = next_base_idx

        IM_APPEND_TRI(self, base_idx + 0, base_idx + 2, base_idx + 3)
        IM_APPEND_TRI(self, base_idx + 0, base_idx + 3, base_idx + 1)
    end
end

--- @param p1         ImVec2
--- @param p2         ImVec2
--- @param col        ImU32
--- @param thickness? float
--- @param flags?     ImDrawFlags
function IM_DRAW_LIST:AddLine(p1, p2, col, thickness, flags)
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    flags = bit.bor(flags, self.Flags)
    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeCenter)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        self:_AddLine(ImVec2(p1.x + 0.5, p1.y + 0.5), ImVec2(p2.x + 0.5, p2.y + 0.5), col, thickness, flags)
        return
    end

    self:_AddLine(p1, p2, col, thickness, flags)
end

--- @param min_x      float
--- @param max_x      float
--- @param y          float
--- @param col        ImU32
--- @param thickness? float
--- @param flags?     ImDrawFlags
function IM_DRAW_LIST:AddLineH(min_x, max_x, y, col, thickness, flags)
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    flags = bit.bor(flags, self.Flags)
    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        self:_AddLine(ImVec2(min_x + 0.5, y + 0.5), ImVec2(max_x + 0.5, y + 0.5), col, thickness, flags)
        return
    end

    local top_y = y
    if stroke_pos == ImDrawFlags.StrokeCenter then
        top_y = top_y - thickness * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
        top_y = top_y - self:_CalculateCenterBiasedOffset(thickness)
    elseif stroke_pos == ImDrawFlags.StrokeOutside then
        top_y = top_y - thickness
    end

    if self._FringeScaleIsInteger and ImIsTruncated4(min_x, max_x, top_y, thickness) and bit.band(flags, ImDrawFlags.CapSquare) == 0 then
        if thickness < self._FringeScale then
            if thickness < (1.0 / 255.0) * self._FringeScale then
                return
            end
            col = ImAlphaMultiply(col, thickness * self._InvFringeScale)
            thickness = self._FringeScale
        end

        self:PrimReserve(6, 4)
        self:PrimRect(ImVec2(min_x, top_y), ImVec2(max_x, top_y + thickness), col)
    else
        flags = bit.bor(bit.band(flags, bit.bnot(ImDrawFlags.StrokeMask_)), stroke_pos)
        self:_AddLine(ImVec2(min_x, y), ImVec2(max_x, y), col, thickness, flags)
    end
end

--- @param x          float
--- @param min_y      float
--- @param max_y      float
--- @param col        ImU32
--- @param thickness? float
--- @param flags?     ImDrawFlags
function IM_DRAW_LIST:AddLineV(x, min_y, max_y, col, thickness, flags)
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    flags = bit.bor(flags, self.Flags)
    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        self:_AddLine(ImVec2(x + 0.5, min_y + 0.5), ImVec2(x + 0.5, max_y + 0.5), col, thickness, flags)
        return
    end

    local left_x = x
    if stroke_pos == ImDrawFlags.StrokeCenter then
        left_x = left_x - thickness * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
        left_x = left_x - self:_CalculateCenterBiasedOffset(thickness)
    elseif stroke_pos == ImDrawFlags.StrokeOutside then
        left_x = left_x - thickness
    end

    if self._FringeScaleIsInteger and ImIsTruncated4(left_x, min_y, max_y, thickness) and bit.band(flags, ImDrawFlags.CapSquare) == 0 then
        if thickness < self._FringeScale then
            if thickness < (1.0 / 255.0) * self._FringeScale then
                return
            end
            col = ImAlphaMultiply(col, thickness * self._InvFringeScale)
            thickness = self._FringeScale
        end

        self:PrimReserve(6, 4)
        self:PrimRect(ImVec2(left_x, min_y), ImVec2(left_x + thickness, max_y), col)
    else
        flags = bit.bor(bit.band(flags, bit.bnot(ImDrawFlags.StrokeMask_)), stroke_pos)
        self:_AddLine(ImVec2(x, max_y), ImVec2(x, min_y), col, thickness, flags)
    end
end

function IM_DRAW_LIST:AddQuad(p1, p2, p3, p4, col, thickness, flags)
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then return end

    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    flags = bit.bor(bit.band(flags, bit.bnot(ImDrawFlags.StrokeMask_)), stroke_pos)
    local points = {p1, p2, p3, p4}
    self:_AddPolyline(points, 4, col, thickness, bit.bor(flags, ImDrawFlags.Closed), FLT_MAX)
end

function IM_DRAW_LIST:AddQuadFilled(p1, p2, p3, p4, col)
    if bit.band(col, IM_COL32_A_MASK) == 0 then return end

    local points = {p1, p2, p3, p4}
    self:AddConvexPolyFilled(points, 4, col)
end

function IM_DRAW_LIST:AddTriangle(p1, p2, p3, col, thickness, flags)
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then return end

    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    flags = bit.bor(bit.band(flags, bit.bnot(ImDrawFlags.StrokeMask_)), stroke_pos)
    local points = {p1, p2, p3}
    self:_AddPolyline(points, 3, col, thickness, bit.bor(flags, ImDrawFlags.Closed), FLT_MAX)
end

function IM_DRAW_LIST:AddTriangleFilled(p1, p2, p3, col)
    if bit.band(col, IM_COL32_A_MASK) == 0 then return end

    local points = {p1, p2, p3}
    self:AddConvexPolyFilled(points, 3, col)
end

local function ApproxApothem(num_segments)
    IM_ASSERT_PARANOID(num_segments >= 3)
    local u = 1.0 / num_segments
    return ((4.058712 * u * u) - 4.934802) * u * u + 1.0
end

--- @param center        ImVec2
--- @param radius        float
--- @param col           ImU32
--- @param num_segments? int
--- @param thickness?    float
--- @param flags?        ImDrawFlags
function IM_DRAW_LIST:AddCircle(center, radius, col, num_segments, thickness, flags)
    if num_segments == nil then num_segments = 0   end
    if thickness    == nil then thickness    = 1.0 end
    if flags        == nil then flags        = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    flags = bit.bor(flags, self.Flags)
    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        radius = radius - 0.5
        stroke_pos = ImDrawFlags.StrokeCenter
    end

    radius = ImMax(0.01, radius)

    local outer_radius = radius
    if stroke_pos == ImDrawFlags.StrokeCenter then
        outer_radius = radius + thickness * 0.5
    elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
        outer_radius = radius + self:_CalculateCenterBiasedOffset(thickness)
    elseif stroke_pos == ImDrawFlags.StrokeOutside then
        outer_radius = radius + thickness
    end
    if outer_radius <= thickness then
        self:AddCircleFilled(center, outer_radius, col, num_segments)
        return
    end

    if num_segments <= 0 and outer_radius <= self._Data.ArcFastRadiusCutoff then
        local a_step = math.floor(IM_DRAWLIST_ARCFAST_SAMPLE_MAX / self:_CalcCircleAutoSegmentCount(outer_radius))
        self:_PathArcToFastEx(center, radius, 0, IM_DRAWLIST_ARCFAST_SAMPLE_MAX, a_step)
        self._Path.Size = self._Path.Size - 1
    else
        if num_segments <= 0 then
            num_segments = self:_CalcCircleAutoSegmentCount(outer_radius)
        end
        num_segments = ImClamp(num_segments, 3, IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_MAX)
        local a_max = (IM_PI * 2.0) * (num_segments - 1) / num_segments
        self:PathArcTo(center, radius, 0.0, a_max, num_segments - 1)
    end

    if self._Path.Size >= 3 then
        local unit_apothem = ApproxApothem(self._Path.Size)
        local edge_dist = radius * unit_apothem
        self:_AddPolyline(self._Path.Data, self._Path.Size, col, thickness, bit.bor(ImDrawFlags.Closed, ImDrawFlags.JoinMiter, stroke_pos), edge_dist)
    end
    self._Path.Size = 0
end

--- @param center        ImVec2
--- @param radius        float
--- @param col           ImU32
--- @param num_segments? int
function IM_DRAW_LIST:AddCircleFilled(center, radius, col, num_segments)
    if num_segments == nil then num_segments = 0 end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local min_radius = self._FringeScale * 1.41421356 * 0.5
    if radius < min_radius then
        if radius < (1.0 / 255.0) * min_radius then
            return
        end
        col = ImAlphaMultiply(col, radius / min_radius)
        radius = min_radius
    end

    if num_segments <= 0 and radius <= self._Data.ArcFastRadiusCutoff then
        self:_PathArcToFastEx(center, radius, 0, IM_DRAWLIST_ARCFAST_SAMPLE_MAX, 0)
        self._Path.Size = self._Path.Size - 1
    else
        if num_segments <= 0 then
            num_segments = self:_CalcCircleAutoSegmentCount(radius)
        end
        num_segments = ImClamp(num_segments, 3, IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_MAX)
        local a_max = (IM_PI * 2.0) * (num_segments - 1) / num_segments
        self:PathArcTo(center, radius, 0.0, a_max, num_segments - 1)
    end

    self:PathFillConvex(col, ImDrawFlags.JoinMiter)
end

--- @param center       ImVec2
--- @param radius       float
--- @param col          ImU32
--- @param num_segments int
--- @param thickness?   float
--- @param flags?       ImDrawFlags
function IM_DRAW_LIST:AddNgon(center, radius, col, num_segments, thickness, flags)
    if thickness == nil then thickness = 1.0 end
    if flags     == nil then flags     = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 or num_segments <= 2 then
        return
    end

    flags = bit.bor(flags, self.Flags)
    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        radius = radius - 0.5
        stroke_pos = ImDrawFlags.StrokeCenter
    end

    radius = ImMax(0.01, radius)

    local unit_apothem = ApproxApothem(num_segments)
    local edge_dist = radius * unit_apothem

    if radius < thickness * 2.0 then
        local outer_radius = radius
        if stroke_pos == ImDrawFlags.StrokeCenter then
            outer_radius = radius + thickness * 0.5
        elseif stroke_pos == ImDrawFlags.StrokeCenterBiased then
            outer_radius = radius + self:_CalculateCenterBiasedOffset(thickness)
        elseif stroke_pos == ImDrawFlags.StrokeOutside then
            outer_radius = radius + thickness
        end
        if outer_radius * unit_apothem <= thickness then
            self:AddNgonFilled(center, outer_radius, col, num_segments)
            return
        end
    end

    local a_max = (IM_PI * 2.0) * (num_segments - 1) / num_segments
    self:PathArcTo(center, radius, 0.0, a_max, num_segments - 1)
    self:_AddPolyline(self._Path.Data, self._Path.Size, col, thickness, bit.bor(ImDrawFlags.Closed, ImDrawFlags.JoinMiter, stroke_pos), edge_dist)
    self._Path.Size = 0
end

--- @param center       ImVec2
--- @param radius       float
--- @param col          ImU32
--- @param num_segments int
function IM_DRAW_LIST:AddNgonFilled(center, radius, col, num_segments)
    if bit.band(col, IM_COL32_A_MASK) == 0 or num_segments <= 2 then
        return
    end

    local diameter = radius * 2.0
    if diameter < self._FringeScale then
        if diameter < (1.0 / 255.0) * self._FringeScale then
            return
        end
        col = ImAlphaMultiply(col, diameter * self._InvFringeScale)
        radius = self._FringeScale * 0.5
    end

    local a_max = (IM_PI * 2.0) * (num_segments - 1) / num_segments
    self:PathArcTo(center, radius, 0.0, a_max, num_segments - 1)
    self:PathFillConvex(col, ImDrawFlags.JoinMiter)
end

--- @param center        ImVec2
--- @param radius        ImVec2
--- @param col           ImU32
--- @param rot?          float
--- @param num_segments? int
--- @param thickness?    float
--- @param flags?        ImDrawFlags
function IM_DRAW_LIST:AddEllipse(center, radius, col, rot, num_segments, thickness, flags)
    if rot          == nil then rot          = 0.0 end
    if num_segments == nil then num_segments = 0   end
    if thickness    == nil then thickness    = 1.0 end
    if flags        == nil then flags        = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local stroke_pos = GetStrokePos(flags, ImDrawFlags.StrokeInside)
    if stroke_pos == ImDrawFlags.StrokeLegacy then
        stroke_pos = ImDrawFlags.StrokeCenter
    end

    local rad = ImVec2(radius.x, radius.y)
    rad.x = ImMax(0.01, rad.x)
    rad.y = ImMax(0.01, rad.y)

    if num_segments <= 0 then
        num_segments = self:_CalcCircleAutoSegmentCount(ImMax(rad.x, rad.y))
    end

    self._Path:reserve(self._Path.Size + num_segments + 1)
    local a_max = IM_PI * 2.0 * (num_segments - 1) / num_segments
    self:PathEllipticalArcTo(center, rad, rot, 0.0, a_max, num_segments - 1)

    local max_inner_offset = ImMin(rad.x, rad.y)
    self:_AddPolyline(self._Path.Data, self._Path.Size, col, thickness, bit.bor(ImDrawFlags.Closed, ImDrawFlags.JoinMiter, stroke_pos), max_inner_offset)
    self._Path.Size = 0
end

--- @param center        ImVec2
--- @param radius        ImVec2
--- @param col           ImU32
--- @param rot?          float
--- @param num_segments? int
function IM_DRAW_LIST:AddEllipseFilled(center, radius, col, rot, num_segments)
    if rot          == nil then rot          = 0.0 end
    if num_segments == nil then num_segments = 0   end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local rad = ImVec2(radius.x, radius.y)
    local diameter_x = rad.x * 2.0
    local diameter_y = rad.y * 2.0
    local min_dim = ImMin(diameter_x, diameter_y)

    if min_dim < self._FringeScale then
        if min_dim < (1.0 / 255.0) * self._FringeScale then
            return
        end
        if diameter_x < self._FringeScale then
            col = ImAlphaMultiply(col, diameter_x * self._InvFringeScale)
            rad.x = self._FringeScale * 0.5
        end
        if diameter_y < self._FringeScale then
            col = ImAlphaMultiply(col, diameter_y * self._InvFringeScale)
            rad.y = self._FringeScale * 0.5
        end
    end

    if num_segments <= 0 then
        num_segments = self:_CalcCircleAutoSegmentCount(ImMax(radius.x, radius.y))
    end

    local a_max = IM_PI * 2.0 * (num_segments - 1) / num_segments
    self:PathEllipticalArcTo(center, radius, rot, 0.0, a_max, num_segments - 1)
    self:PathFillConvex(col)
end

function IM_DRAW_LIST:AddBezierCubic(p1, p2, p3, p4, col, thickness, num_segments, flags)
    if num_segments == nil then num_segments = 0 end
    if flags        == nil then flags        = 0 end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    self:PathLineTo(p1)
    self:PathBezierCubicCurveTo(p2, p3, p4, num_segments)
    self:PathStroke(col, thickness, flags)
end

function IM_DRAW_LIST:AddBezierQuadratic(p1, p2, p3, col, thickness, num_segments, flags)
    if num_segments == nil then num_segments = 0 end
    if flags        == nil then flags        = 0 end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    self:PathLineTo(p1)
    self:PathBezierQuadraticCurveTo(p2, p3, num_segments)
    self:PathStroke(col, thickness, flags)
end

--- @param font                ImFont
--- @param font_size           float
--- @param pos                 ImVec2
--- @param col                 ImU32
--- @param text                string
--- @param text_begin?         int    # Defaults to 1
--- @param text_end            int
--- @param wrap_width?         float
--- @param cpu_fine_clip_rect? ImVec4
function IM_DRAW_LIST:AddText(font, font_size, pos, col, text, text_begin, text_end, wrap_width, cpu_fine_clip_rect)
    if text_begin == nil then text_begin = 1   end
    if wrap_width == nil then wrap_width = 0.0 end

    if bit.band(col, IM_COL32_A_MASK) == 0 then return end

    if text_begin == text_end then
        return
    end

    if font == nil then
        font = self._Data.Font
    end
    if font_size == 0.0 then
        font_size = self._Data.FontSize
    end

    local clip_rect = ImVec4() -- Don't modify the clip rect!
    ImVec4_Copy(clip_rect, self._CmdHeader.ClipRect)
    if (cpu_fine_clip_rect) then
        clip_rect.x = ImMax(clip_rect.x, cpu_fine_clip_rect.x)
        clip_rect.y = ImMax(clip_rect.y, cpu_fine_clip_rect.y)
        clip_rect.z = ImMin(clip_rect.z, cpu_fine_clip_rect.z)
        clip_rect.w = ImMin(clip_rect.w, cpu_fine_clip_rect.w)
    end

    font:RenderText(self, font_size, pos, col, clip_rect, text, text_begin, text_end, wrap_width, (cpu_fine_clip_rect ~= nil) and ImDrawTextFlags.CpuFineClip or ImDrawTextFlags.None)
end

--- @param tex_ref ImTextureRef
--- @param p_min   ImVec2
--- @param p_max   ImVec2
--- @param uv_min? ImVec2
--- @param uv_max? ImVec2
--- @param col?    ImU32
function IM_DRAW_LIST:AddImage(tex_ref, p_min, p_max, uv_min, uv_max, col)
    if uv_min == nil then uv_min = ImVec2(0, 0)   end
    if uv_max == nil then uv_max = ImVec2(1, 1)   end
    if col    == nil then col    = IM_COL32_WHITE end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    local push_texture_id = tex_ref ~= self._CmdHeader.TexRef
    if push_texture_id then
        self:PushTexture(tex_ref)
    end

    self:PrimReserve(6, 4)
    self:PrimRectUV(p_min, p_max, uv_min, uv_max, col)

    if push_texture_id then
        self:PopTexture()
    end
end

--- @param tex_ref  ImTextureRef
--- @param p_min    ImVec2
--- @param p_max    ImVec2
--- @param uv_min   ImVec2
--- @param uv_max   ImVec2
--- @param col      ImU32
--- @param rounding float
--- @param flags?   ImDrawFlags
function IM_DRAW_LIST:AddImageRounded(tex_ref, p_min, p_max, uv_min, uv_max, col, rounding, flags)
    if flags == nil then flags = 0 end

    if bit.band(col, IM_COL32_A_MASK) == 0 then
        return
    end

    IM_ASSERT(bit.band(flags, 0x0F) == 0, "Misuse of legacy hardcoded ImDrawCornerFlags values!")
    if bit.band(flags, ImDrawFlags.RoundMask_) == 0 then
        flags = bit.bor(flags, ImDrawFlags.RoundAll)
    end

    if rounding < 0.5 or bit.band(flags, ImDrawFlags.RoundMask_) == ImDrawFlags.RoundNone then
        self:AddImage(tex_ref, p_min, p_max, uv_min, uv_max, col)
        return
    end

    local push_texture_id = (tex_ref ~= self._CmdHeader.TexRef)
    if push_texture_id then
        self:PushTexture(tex_ref)
    end

    local vert_start_idx = self.VtxBuffer.Size + 1
    self:PathRect(p_min, p_max, rounding, flags)
    self:PathFillConvex(col, ImDrawFlags.JoinMiter)
    local vert_end_idx = self.VtxBuffer.Size + 1
    ImGui.ShadeVertsLinearUV(self, vert_start_idx, vert_end_idx, p_min, p_max, uv_min, uv_max, true)

    if push_texture_id then
        self:PopTexture()
    end
end

--- @param radius float
function IM_DRAW_LIST:_CalcCircleAutoSegmentCount(radius)
    radius = radius * self._InvFringeScale
    local radius_idx = ImFloor(radius + 0.999) + 1

    if radius_idx >= 1 and radius_idx <= 64 then -- IM_COUNTOF(_Data->CircleSegmentCounts)
        return self._Data.CircleSegmentCounts[radius_idx]
    else
        return IM_DRAWLIST_CIRCLE_AUTO_SEGMENT_CALC(radius, self._Data.CircleTessellationMaxError)
    end
end

--- @param cr_min                            ImVec2
--- @param cr_max                            ImVec2
--- @param intersect_with_current_clip_rect? bool
function IM_DRAW_LIST:PushClipRect(cr_min, cr_max, intersect_with_current_clip_rect)
    local cr = _ImVec4(cr_min.x, cr_min.y, cr_max.x, cr_max.y)

    if intersect_with_current_clip_rect then
        local current = self._CmdHeader.ClipRect

        if cr[1] < current[1] then cr[1] = current[1] end
        if cr[2] < current[2] then cr[2] = current[2] end
        if cr[3] > current[3] then cr[3] = current[3] end
        if cr[4] > current[4] then cr[4] = current[4] end
    end

    cr[3] = ImMax(cr[1], cr[3])
    cr[4] = ImMax(cr[2], cr[4])

    self._ClipRectStack:push_back(cr)
    ImVec4_Copy(self._CmdHeader.ClipRect, cr)
    self:_OnChangedClipRect()
end

function IM_DRAW_LIST:PopClipRect()
    self._ClipRectStack:pop_back()
    if (self._ClipRectStack.Size == 0) then -- LUA: No "Ternary Operator"
        ImVec4_Copy(self._CmdHeader.ClipRect, self._Data.ClipRectFullscreen)
    else
        ImVec4_Copy(self._CmdHeader.ClipRect, self._ClipRectStack.Data[self._ClipRectStack.Size])
    end
    self:_OnChangedClipRect()
end

--- @param center       ImVec2
--- @param radius       float
--- @param a_min_sample int
--- @param a_max_sample int
--- @param a_step       int
function IM_DRAW_LIST:_PathArcToFastEx(center, radius, a_min_sample, a_max_sample, a_step)
    if not IM_HAS_ROUNDING(self, radius) then
        self._Path:push_back(center)
        return
    end

    if a_step <= 0 then
        local auto_seg_count = self:_CalcCircleAutoSegmentCount(radius)
        a_step = CalcCornerArcStepAndCount(auto_seg_count)
    else
        a_step = ImClamp(a_step, 1, math.floor(IM_DRAWLIST_ARCFAST_TABLE_SIZE / 4))
    end

    local sample_range = ImAbs(a_max_sample - a_min_sample)
    local a_next_step = a_step

    local samples = sample_range + 1
    local extra_max_sample = false
    if a_step > 1 then
        samples = math.floor(sample_range / a_step) + 1
        local overstep = sample_range % a_step

        if overstep > 0 then
            extra_max_sample = true
            samples = samples + 1

            if sample_range > 0 then
                a_step = a_step - math.floor((a_step - overstep) / 2)
            end
        end
    end

    self._Path:resize(self._Path.Size + samples)
    local out_ptr = self._Path.Size - samples + 1

    local sample_index = a_min_sample
    if sample_index < 0 or sample_index >= IM_DRAWLIST_ARCFAST_SAMPLE_MAX then
        sample_index = sample_index % IM_DRAWLIST_ARCFAST_SAMPLE_MAX
        if sample_index < 0 then
            sample_index = sample_index + IM_DRAWLIST_ARCFAST_SAMPLE_MAX
        end
    end

    if a_max_sample >= a_min_sample then
        local a = a_min_sample
        while a <= a_max_sample do
            if sample_index >= IM_DRAWLIST_ARCFAST_SAMPLE_MAX then
                sample_index = sample_index - IM_DRAWLIST_ARCFAST_SAMPLE_MAX
            end

            local s = self._Data.ArcFastVtx[sample_index + 1]
            ImVec2_CopyV(self._Path.Data[out_ptr], center[1] + s[1] * radius, center[2] + s[2] * radius)
            out_ptr = out_ptr + 1

            a = a + a_step
            sample_index = sample_index + a_step
            a_step = a_next_step
        end
    else
        local a = a_min_sample
        while a >= a_max_sample do
            if sample_index < 0 then
                sample_index = sample_index + IM_DRAWLIST_ARCFAST_SAMPLE_MAX
            end

            local s = self._Data.ArcFastVtx[sample_index + 1]
            ImVec2_CopyV(self._Path.Data[out_ptr], center[1] + s[1] * radius, center[2] + s[2] * radius)
            out_ptr = out_ptr + 1

            a = a - a_step
            sample_index = sample_index - a_step
            a_step = a_next_step
        end
    end

    if extra_max_sample then
        local normalized_max_sample = a_max_sample % IM_DRAWLIST_ARCFAST_SAMPLE_MAX
        if normalized_max_sample < 0 then
            normalized_max_sample = normalized_max_sample + IM_DRAWLIST_ARCFAST_SAMPLE_MAX
        end

        local s = self._Data.ArcFastVtx[normalized_max_sample + 1]
        ImVec2_CopyV(self._Path.Data[out_ptr], center[1] + s[1] * radius, center[2] + s[2] * radius)
        out_ptr = out_ptr + 1
    end

    IM_ASSERT_PARANOID(self._Path.Size == out_ptr - 1)
end

function IM_DRAW_LIST:PathArcToFast(center, radius, a_min_of_12, a_max_of_12)
    if not IM_HAS_ROUNDING(self, radius) then
        self._Path:push_back(center)
        return
    end

    self:_PathArcToFastEx(center, radius, a_min_of_12 * IM_DRAWLIST_ARCFAST_SAMPLE_MAX / 12, a_max_of_12 * IM_DRAWLIST_ARCFAST_SAMPLE_MAX / 12, 0)
end

--- @param center       ImVec2
--- @param radius       float
--- @param a_min        float
--- @param a_max        float
--- @param num_segments int
function IM_DRAW_LIST:_PathArcToN(center, radius, a_min, a_max, num_segments)
    if not IM_HAS_ROUNDING(self, radius) then
        self._Path:push_back(center)
        return
    end

    -- Note that we are adding a point at both a_min and a_max.
    -- If you are trying to draw a full closed circle you don't want the overlapping points!
    self._Path:reserve(self._Path.Size + (num_segments + 1))
    for i = 0, num_segments do
        local a = a_min + (i / num_segments) * (a_max - a_min)
        self._Path:push_back(_ImVec2(center[1] + ImCos(a) * radius, center[2] + ImSin(a) * radius))
    end
end

--- @param center        ImVec2
--- @param radius        float
--- @param a_min         float
--- @param a_max         float
--- @param num_segments? int
function IM_DRAW_LIST:PathArcTo(center, radius, a_min, a_max, num_segments)
    if num_segments == nil then num_segments = 0 end

    if not IM_HAS_ROUNDING(self, radius) then
        self._Path:push_back(center)
        return
    end

    if num_segments > 0 then
        self:_PathArcToN(center, radius, a_min, a_max, num_segments)
        return
    end

    if radius <= self._Data.ArcFastRadiusCutoff then
        local a_is_reverse = a_max < a_min

        local auto_seg_count = self:_CalcCircleAutoSegmentCount(radius)
        local arc_step, arc_step_count = CalcCornerArcStepAndCount(auto_seg_count)
        local arc_seg_count = arc_step_count * 4

        local a_min_sample_f = arc_seg_count * a_min / (IM_PI * 2.0)
        local a_max_sample_f = arc_seg_count * a_max / (IM_PI * 2.0)

        local a_min_sample = (a_is_reverse and ImFloor(a_min_sample_f) or ImCeil(a_min_sample_f)) * arc_step
        local a_max_sample = (a_is_reverse and ImCeil(a_max_sample_f) or ImFloor(a_max_sample_f)) * arc_step
        local a_mid_samples = a_is_reverse and ImMax(a_min_sample - a_max_sample, 0) or ImMax(a_max_sample - a_min_sample, 0)

        local a_min_segment_angle = a_min_sample * IM_PI * 2.0 / IM_DRAWLIST_ARCFAST_SAMPLE_MAX
        local a_max_segment_angle = a_max_sample * IM_PI * 2.0 / IM_DRAWLIST_ARCFAST_SAMPLE_MAX
        local a_emit_start = ImAbs(a_min_segment_angle - a_min) >= 1e-5
        local a_emit_end = ImAbs(a_max - a_max_segment_angle) >= 1e-5

        self._Path:reserve(self._Path.Size + (a_mid_samples + 1 + (a_emit_start and 1 or 0) + (a_emit_end and 1 or 0)))

        if a_emit_start      then self._Path:push_back(_ImVec2(center.x + ImCos(a_min) * radius, center.y + ImSin(a_min) * radius)) end
        if a_mid_samples > 0 then self:_PathArcToFastEx(center, radius, a_min_sample, a_max_sample, arc_step) end
        if a_emit_end        then self._Path:push_back(_ImVec2(center.x + ImCos(a_max) * radius, center.y + ImSin(a_max) * radius)) end
    else
        local arc_length = ImAbs(a_max - a_min)
        local circle_segment_count = self:_CalcCircleAutoSegmentCount(radius)
        local arc_segment_count = ImMax(ImCeil(circle_segment_count * arc_length / (IM_PI * 2.0)), 1)

        self:_PathArcToN(center, radius, a_min, a_max, arc_segment_count)
    end
end

--- @param center        ImVec2
--- @param radius        ImVec2
--- @param rot           float
--- @param a_min         float
--- @param a_max         float
--- @param num_segments? int
function IM_DRAW_LIST:PathEllipticalArcTo(center, radius, rot, a_min, a_max, num_segments)
    if num_segments == nil then num_segments = 0 end
    if num_segments <= 0 then
        num_segments = self:_CalcCircleAutoSegmentCount(ImMax(radius.x, radius.y))
    end

    self._Path:reserve(self._Path.Size + num_segments + 1)
    local cos_rot = ImCos(rot)
    local sin_rot = ImSin(rot)
    for i = 0, num_segments do
        local a = a_min + (i / num_segments) * (a_max - a_min)
        local point_x = ImCos(a) * radius.x
        local point_y = ImSin(a) * radius.y
        local rel_x = point_x * cos_rot - point_y * sin_rot
        local rel_y = point_x * sin_rot + point_y * cos_rot
        self._Path:push_back(_ImVec2(rel_x + center.x, rel_y + center.y))
    end
end

local function ImBezierCubicCalc(p1, p2, p3, p4, t)
    local u = 1.0 - t
    local w1 = u * u * u
    local w2 = 3.0 * u * u * t
    local w3 = 3.0 * u * t * t
    local w4 = t * t * t
    return _ImVec2(w1 * p1.x + w2 * p2.x + w3 * p3.x + w4 * p4.x, w1 * p1.y + w2 * p2.y + w3 * p3.y + w4 * p4.y)
end

local function ImBezierQuadraticCalc(p1, p2, p3, t)
    local u = 1.0 - t
    local w1 = u * u
    local w2 = 2.0 * u * t
    local w3 = t * t
    return _ImVec2(w1 * p1.x + w2 * p2.x + w3 * p3.x, w1 * p1.y + w2 * p2.y + w3 * p3.y)
end

local function PathBezierCubicCurveToCasteljau(path, x1, y1, x2, y2, x3, y3, x4, y4, max_error_sqr, level)
    local dx = x4 - x1
    local dy = y4 - y1
    local d2 = ImAbs((x2 - x4) * dy - (y2 - y4) * dx)
    local d3 = ImAbs((x3 - x4) * dy - (y3 - y4) * dx)
    if (d2 + d3) * (d2 + d3) < max_error_sqr * (dx * dx + dy * dy) then
        path:push_back(_ImVec2(x4, y4))
    elseif level < 10 then
        local x12, y12 = (x1 + x2) * 0.5, (y1 + y2) * 0.5
        local x23, y23 = (x2 + x3) * 0.5, (y2 + y3) * 0.5
        local x34, y34 = (x3 + x4) * 0.5, (y3 + y4) * 0.5
        local x123, y123 = (x12 + x23) * 0.5, (y12 + y23) * 0.5
        local x234, y234 = (x23 + x34) * 0.5, (y23 + y34) * 0.5
        local x1234, y1234 = (x123 + x234) * 0.5, (y123 + y234) * 0.5
        PathBezierCubicCurveToCasteljau(path, x1, y1, x12, y12, x123, y123, x1234, y1234, max_error_sqr, level + 1)
        PathBezierCubicCurveToCasteljau(path, x1234, y1234, x234, y234, x34, y34, x4, y4, max_error_sqr, level + 1)
    end
end

local function PathBezierQuadraticCurveToCasteljau(path, x1, y1, x2, y2, x3, y3, max_error_sqr, level)
    local dx = x3 - x1
    local dy = y3 - y1
    local det = (x2 - x3) * dy - (y2 - y3) * dx
    if det * det * 4.0 < max_error_sqr * (dx * dx + dy * dy) then
        path:push_back(_ImVec2(x3, y3))
    elseif level < 10 then
        local x12, y12 = (x1 + x2) * 0.5, (y1 + y2) * 0.5
        local x23, y23 = (x2 + x3) * 0.5, (y2 + y3) * 0.5
        local x123, y123 = (x12 + x23) * 0.5, (y12 + y23) * 0.5
        PathBezierQuadraticCurveToCasteljau(path, x1, y1, x12, y12, x123, y123, max_error_sqr, level + 1)
        PathBezierQuadraticCurveToCasteljau(path, x123, y123, x23, y23, x3, y3, max_error_sqr, level + 1)
    end
end

function IM_DRAW_LIST:PathBezierCubicCurveTo(p2, p3, p4, num_segments)
    if num_segments == nil then num_segments = 0 end

    local p1 = self._Path.Data[self._Path.Size]
    if num_segments == 0 then
        IM_ASSERT(self._Data.CurveTessellationMaxError > 0.0)
        local max_error = self._Data.CurveTessellationMaxError * self._FringeScale
        PathBezierCubicCurveToCasteljau(self._Path, p1.x, p1.y, p2.x, p2.y, p3.x, p3.y, p4.x, p4.y, max_error * max_error, 0)
    else
        local t_step = 1.0 / num_segments
        for i_step = 1, num_segments do
            self._Path:push_back(ImBezierCubicCalc(p1, p2, p3, p4, t_step * i_step))
        end
    end
end

function IM_DRAW_LIST:PathBezierQuadraticCurveTo(p2, p3, num_segments)
    if num_segments == nil then num_segments = 0 end

    local p1 = self._Path.Data[self._Path.Size]
    if num_segments == 0 then
        IM_ASSERT(self._Data.CurveTessellationMaxError > 0.0)
        local max_error = self._Data.CurveTessellationMaxError * self._FringeScale
        PathBezierQuadraticCurveToCasteljau(self._Path, p1.x, p1.y, p2.x, p2.y, p3.x, p3.y, max_error * max_error, 0)
    else
        local t_step = 1.0 / num_segments
        for i_step = 1, num_segments do
            self._Path:push_back(ImBezierQuadraticCalc(p1, p2, p3, t_step * i_step))
        end
    end
end

-- Not recommended to call this directly!
--- @param draw_list   ImDrawList
--- @param size        float
--- @param pos         ImVec2
--- @param col         ImU32
--- @param clip_rect   ImVec4
--- @param text        ImString
--- @param text_begin  int
--- @param text_end    int
--- @param wrap_width? float
--- @param flags?      ImDrawTextFlags
function IM_FONT:RenderText(draw_list, size, pos, col, clip_rect, text, text_begin, text_end, wrap_width, flags)
    if wrap_width == nil then wrap_width = .0 end
    if flags      == nil then flags      = 0  end

:: begin ::
    local x = pos.x
    local y = pos.y
    if y > clip_rect.w then
        return
    end
    flags = bit.bor(flags, draw_list.Flags)
    if bit.band(flags, ImDrawFlags.TextNoPixelSnap) == 0 then
        x = IM_TRUNC(x)
        y = IM_TRUNC(y)
    end

    -- if not text_end then
    -- end

    local line_height = size
    local baked = self:GetFontBaked(size)

    local scale = size / baked.Size
    local origin_x = x
    local word_wrap_enabled = (wrap_width > 0.0)

    local s = text_begin
    if y + line_height < clip_rect.y then
        while y + line_height < clip_rect.y and s < text_end do
            local line_end = ImMemchr(text, '\n', s)
            if word_wrap_enabled then
                s = ImFontCalcWordWrapPositionEx(self, size, text, s, (line_end ~= nil) and line_end or text_end, wrap_width, flags)
                s = ImTextCalcWordWrapNextLineStart(text, s, text_end, flags)
            else
                s = (line_end ~= nil) and (line_end + 1) or text_end
            end

            y = y + line_height
        end
    end

    if text_end - s > 1e4 and not word_wrap_enabled then
        local s_end = s
        local y_end = y
        while (y_end < clip_rect.w and s_end < text_end) do
            local _end = ImMemchr(text, '\n', s_end)
            s_end = (_end ~= nil) and (_end + 1) or text_end
            y_end = y_end + line_height
        end

        text_end = s_end
    end

    if s == text_end then
        return
    end

    local vtx_count_max = (text_end - s) * 4
    local idx_count_max = (text_end - s) * 6
    local idx_expected_size = draw_list.IdxBuffer.Size + idx_count_max
    draw_list:PrimReserve(idx_count_max, vtx_count_max)
    local vtx_write = draw_list._VtxWritePtr
    local idx_write = draw_list._IdxWritePtr
    local vtx_index = draw_list._VtxCurrentIdx
    local cmd_count = draw_list.CmdBuffer.Size
    local cpu_fine_clip = bit.band(flags, ImDrawTextFlags.CpuFineClip) ~= 0

    local idx_data = draw_list.IdxBuffer.Data; local vtx_data = draw_list.VtxBuffer.Data

    local color_untinted = bit.bor(col, bit.bnot(IM_COL32_A_MASK))

    local word_wrap_eol

    while s < text_end do
        if word_wrap_enabled then
            if not word_wrap_eol then
                word_wrap_eol = ImFontCalcWordWrapPositionEx(self, size, text, s, text_end, wrap_width - (x - origin_x), flags)
            end

            if s >= word_wrap_eol then
                x = origin_x
                y = y + line_height
                if y > clip_rect.w then
                    break
                end
                word_wrap_eol = nil
                s = ImTextCalcWordWrapNextLineStart(text, s, text_end, flags)

                goto __CONTINUE__
            end
        end

        local c = ImStrByte(text, s)
        if c < 0x80 then
            s = s + 1
        else
            local wanted, out_char = ImStd.ImTextCharFromUtf8(text, s, text_end)
            c = out_char
            s = s + wanted
        end

        if c < 32 then
            if c == 10 then -- '\n'
                x = origin_x
                y = y + line_height
                if y > clip_rect.w then
                    break
                end

                goto __CONTINUE__
            end

            if c == 13 then -- '\r'
                goto __CONTINUE__
            end
        end

        local glyph = baked:FindGlyph(c)

        local char_width = glyph.AdvanceX * scale
        if glyph.Visible then
            local x1 = x + glyph.X0 * scale
            local x2 = x + glyph.X1 * scale
            local y1 = y + glyph.Y0 * scale
            local y2 = y + glyph.Y1 * scale
            if x1 <= clip_rect.z and x2 >= clip_rect.x then
                local u1 = glyph.U0
                local v1 = glyph.V0
                local u2 = glyph.U1
                local v2 = glyph.V1

                if (cpu_fine_clip) then
                    if (x1 < clip_rect.x) then
                        u1 = u1 + (1.0 - (x2 - clip_rect.x) / (x2 - x1)) * (u2 - u1)
                        x1 = clip_rect.x
                    end
                    if (y1 < clip_rect.y) then
                        v1 = v1 + (1.0 - (y2 - clip_rect.y) / (y2 - y1)) * (v2 - v1)
                        y1 = clip_rect.y
                    end
                    if (x2 > clip_rect.z) then
                        u2 = u1 + ((clip_rect.z - x1) / (x2 - x1)) * (u2 - u1)
                        x2 = clip_rect.z
                    end
                    if (y2 > clip_rect.w) then
                        v2 = v1 + ((clip_rect.w - y1) / (y2 - y1)) * (v2 - v1)
                        y2 = clip_rect.w
                    end
                    if (y1 >= y2) then
                        x = x + char_width

                        goto __CONTINUE__
                    end
                end

                local glyph_col = glyph.Colored and color_untinted or col

                do
                    local vtx0 = vtx_data[vtx_write + 0]; vtx0[1][1] = x1; vtx0[1][2] = y1; vtx0[3] = glyph_col; vtx0[2][1] = u1; vtx0[2][2] = v1;
                    local vtx1 = vtx_data[vtx_write + 1]; vtx1[1][1] = x2; vtx1[1][2] = y1; vtx1[3] = glyph_col; vtx1[2][1] = u2; vtx1[2][2] = v1;
                    local vtx2 = vtx_data[vtx_write + 2]; vtx2[1][1] = x2; vtx2[1][2] = y2; vtx2[3] = glyph_col; vtx2[2][1] = u2; vtx2[2][2] = v2;
                    local vtx3 = vtx_data[vtx_write + 3]; vtx3[1][1] = x1; vtx3[1][2] = y2; vtx3[3] = glyph_col; vtx3[2][1] = u1; vtx3[2][2] = v2;
                    idx_data[idx_write + 0] = vtx_index; idx_data[idx_write + 1] = vtx_index + 1; idx_data[idx_write + 2] = vtx_index + 2;
                    idx_data[idx_write + 3] = vtx_index; idx_data[idx_write + 4] = vtx_index + 2; idx_data[idx_write + 5] = vtx_index + 3;
                    vtx_write = vtx_write + 4
                    vtx_index = vtx_index + 4
                    idx_write = idx_write + 6
                end
            end
        end

        x = x + char_width

        :: __CONTINUE__ ::
    end

    -- Edge case: calling RenderText() with unloaded glyphs triggering texture change. It doesn't happen via ImGui.* calls because CalcTextSize() is always used
    if cmd_count ~= draw_list.CmdBuffer.Size then
        IM_ASSERT(draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size].ElemCount == 0)
        draw_list.CmdBuffer:pop_back()
        draw_list:PrimUnreserve(idx_count_max, vtx_count_max)
        draw_list:AddDrawCmd()

        -- self:RenderText(draw_list, size, pos, col, clip_rect, text, text_begin, text_end, wrap_width, flags)
        goto begin
    end

    draw_list.VtxBuffer.Size = vtx_write - 1
    draw_list.IdxBuffer.Size = idx_write - 1
    draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size].ElemCount = draw_list.CmdBuffer.Data[draw_list.CmdBuffer.Size].ElemCount - (idx_expected_size - draw_list.IdxBuffer.Size)
    draw_list._VtxWritePtr = vtx_write
    draw_list._IdxWritePtr = idx_write
    draw_list._VtxCurrentIdx = vtx_index
end

local g_ImGuiDirCosSin = {
    [ImGuiDir.Left]  = ImVec2(-1.0,  0.0),
    [ImGuiDir.Right] = ImVec2( 1.0,  0.0),
    [ImGuiDir.Up]    = ImVec2( 0.0, -1.0),
    [ImGuiDir.Down]  = ImVec2( 0.0,  1.0)
}

--- @param draw_list   ImDrawList
--- @param pos         ImVec2
--- @param col         ImU32
--- @param cos_a       float
--- @param sin_a       float
--- @param scale       float
--- @param arrow_sizes ImVec2
--- @param arrow_th    float
function ImGui.RenderArrowEx(draw_list, pos, col, cos_a, sin_a, scale, arrow_sizes, arrow_th)
    local is_fill = arrow_th <= 0.0
    local r = draw_list._Data.FontSize * 0.50 * scale
    local thickness = is_fill and 0.0 or IM_ROUND(ImClamp(r * arrow_th, 1.0, r * 0.5))

    local bias = is_fill and (r * 0.05) or (thickness * 0.8 * 0.7071)
    local center_x = pos.x + r + bias * cos_a
    local center_y = pos.y + r + bias * sin_a

    local arrow_h = arrow_sizes.y * r
    local arrow_w = arrow_sizes.x * r
    local p = {
        ImVec2(center_x - arrow_h * cos_a - arrow_w * -sin_a, center_y - arrow_h * sin_a - arrow_w * cos_a),
        ImVec2(center_x + arrow_h * cos_a,                    center_y + arrow_h * sin_a),
        ImVec2(center_x - arrow_h * cos_a + arrow_w * -sin_a, center_y - arrow_h * sin_a + arrow_w * cos_a)
    }

    if is_fill and cos_a * sin_a >= -FLT_EPSILON and cos_a * sin_a <= FLT_EPSILON then
        p[1] = ImRoundSigned(p[1])
        p[2] = ImRoundSigned(p[2])
        p[3] = ImRoundSigned(p[3])
    end

    if is_fill then
        draw_list:AddConvexPolyFilled(p, 3, col)
    else
        draw_list:_AddPolyline(p, 3, col, thickness, bit.bor(ImDrawFlags.StrokeInside, ImDrawFlags.AALineEnds), FLT_MAX)
    end
end

--- @param draw_list ImDrawList
--- @param pos       ImVec2
--- @param col       ImU32
--- @param dir       ImGuiDir
--- @param scale?    float
function ImGui.RenderArrow(draw_list, pos, col, dir, scale)
    if scale == nil then scale = 1.0 end

    local g = GImGui
    local cos_sin = g_ImGuiDirCosSin[dir]
    ImGui.RenderArrowEx(draw_list, pos, col, cos_sin.x, cos_sin.y, scale, g.Style.SymbolArrowSizeFactor, g.Style.SymbolArrowThicknessFactor)
end

--- @param draw_list ImDrawList
--- @param pos       ImVec2
--- @param col       ImU32
function ImGui.RenderBullet(draw_list, pos, col)
    -- FIXME-OPT: This should be baked in font now that it's easier
    local font_size = draw_list._Data.FontSize
    draw_list:AddCircleFilled(pos, font_size * 0.20, col, (font_size < 22) and 8 or ((font_size < 40) and 12 or 0)) -- Hardcode optimal/nice tessellation threshold
end

--- @param draw_list ImDrawList
--- @param pos       ImVec2
--- @param col       ImU32
--- @param sz        float
function ImGui.RenderCheckMark(draw_list, pos, col, sz)
    local thickness = ImMax(sz / 5.0, 1.0)
    sz = sz - thickness * 0.5
    pos = pos + ImVec2(thickness * 0.25, thickness * 0.25)

    local third = sz / 3.0
    local bx = pos.x + third
    local by = pos.y + sz - third * 0.5

    draw_list:PathLineTo(ImVec2(bx - third, by - third))
    draw_list:PathLineTo(ImVec2(bx, by))
    draw_list:PathLineTo(ImVec2(bx + third * 2.0, by - third * 2.0))
    draw_list:PathStroke(col, thickness, ImDrawFlags.AALineEnds)
end

local function ImAcos01(x)
    if x <= 0.0 then return IM_PI * 0.5 end
    if x >= 1.0 then return 0.0 end
    return ImAcos(x)
end

-- FIXME: Cleanup and move code to ImDrawList
--- @param draw_list ImDrawList
--- @param rect      ImRect
--- @param col       ImU32
--- @param fill_x0   float
--- @param fill_x1   float
--- @param rounding  float
function ImGui.RenderRectFilledInRangeH(draw_list, rect, col, fill_x0, fill_x1, rounding)
    if fill_x0 > fill_x1 then
        return
    end

    local p0 = ImVec2(fill_x0, rect.Min.y)
    local p1 = ImVec2(fill_x1, rect.Max.y)

    if rounding == 0.0 then
        draw_list:AddRectFilled(p0, p1, col, 0.0)
        return
    end

    rounding = ImClamp(ImMin((rect.Max.x - rect.Min.x) * 0.5, (rect.Max.y - rect.Min.y) * 0.5) - 1.0, 0.0, rounding)
    local inv_rounding = 1.0 / rounding
    local arc0_b = ImAcos01(1.0 - (p0.x - rect.Min.x) * inv_rounding)
    local arc0_e = ImAcos01(1.0 - (p1.x - rect.Min.x) * inv_rounding)
    local half_pi = IM_PI * 0.5 -- We will == compare to this because we know this is the exact value ImAcos01 can return.
    local x0 = ImMax(p0.x, rect.Min.x + rounding)

    if arc0_b == arc0_e then
        draw_list:PathLineTo(ImVec2(x0, p1.y))
        draw_list:PathLineTo(ImVec2(x0, p0.y))
    elseif arc0_b == 0.0 and arc0_e == half_pi then
        draw_list:PathArcToFast(ImVec2(x0, p1.y - rounding), rounding, 3, 6) -- BL
        draw_list:PathArcToFast(ImVec2(x0, p0.y + rounding), rounding, 6, 9) -- TR
    else
        draw_list:PathArcTo(ImVec2(x0, p1.y - rounding), rounding, math.pi - arc0_e, math.pi - arc0_b) -- BL
        draw_list:PathArcTo(ImVec2(x0, p0.y + rounding), rounding, math.pi + arc0_b, math.pi + arc0_e) -- TR
    end

    if p1.x > rect.Min.x + rounding then
        local arc1_b = ImAcos01(1.0 - (rect.Max.x - p1.x) * inv_rounding)
        local arc1_e = ImAcos01(1.0 - (rect.Max.x - p0.x) * inv_rounding)
        local x1 = ImMin(p1.x, rect.Max.x - rounding)

        if arc1_b == arc1_e then
            draw_list:PathLineTo(ImVec2(x1, p0.y))
            draw_list:PathLineTo(ImVec2(x1, p1.y))
        elseif arc1_b == 0.0 and arc1_e == half_pi then
            draw_list:PathArcToFast(ImVec2(x1, p0.y + rounding), rounding, 9, 12) -- TR
            draw_list:PathArcToFast(ImVec2(x1, p1.y - rounding), rounding, 0, 3)  -- BR
        else
            draw_list:PathArcTo(ImVec2(x1, p0.y + rounding), rounding, -arc1_e, -arc1_b) -- TR
            draw_list:PathArcTo(ImVec2(x1, p1.y - rounding), rounding, arc1_b, arc1_e)   -- BR
        end
    end

    draw_list:PathFillConvex(col, ImDrawFlags.JoinMiter)
end

--- @param r_in      ImRect
--- @param r_outer   ImRect
--- @param threshold float
--- @return ImDrawFlags
function ImGui.CalcRoundingFlagsForRectInRect(r_in, r_outer, threshold)
    local round_l = r_in.Min.x <= r_outer.Min.x + threshold
    local round_r = r_in.Max.x >= r_outer.Max.x - threshold
    local round_t = r_in.Min.y <= r_outer.Min.y + threshold
    local round_b = r_in.Max.y >= r_outer.Max.y - threshold

    local flags = ImDrawFlags.RoundNone

    if round_t and round_l then
        flags = bit.bor(flags, ImDrawFlags.RoundTopLeft)
    end
    if round_t and round_r then
        flags = bit.bor(flags, ImDrawFlags.RoundTopRight)
    end
    if round_b and round_l then
        flags = bit.bor(flags, ImDrawFlags.RoundBottomLeft)
    end
    if round_b and round_r then
        flags = bit.bor(flags, ImDrawFlags.RoundBottomRight)
    end

    return flags
end

-- Helper for ColorPicker4()
-- NB: This is rather brittle and will show artifact when rounding this enabled if rounded corners overlap multiple cells. Caller currently responsible for avoiding that.
--- @param draw_list ImDrawList
--- @param p_min     ImVec2
--- @param p_max     ImVec2
--- @param col       ImU32
--- @param alpha     float
--- @param grid_step float
--- @param grid_off  ImVec2
--- @param rounding? float
--- @param flags?    ImDrawFlags
function ImGui.RenderColorRectWithAlphaCheckerboard(draw_list, p_min, p_max, col, alpha, grid_step, grid_off, rounding, flags)
    if rounding == nil then rounding = 0.0 end
    if flags    == nil then flags    = 0   end

    if bit.band(flags, ImDrawFlags.RoundMask_) == 0 then
        flags = ImDrawFlags.RoundAll
    end

    if bit.rshift(bit.band(col, IM_COL32_A_MASK), IM_COL32_A_SHIFT) < 0xFF then
        IM_ASSERT(alpha >= 0.0 and alpha <= 1.0)
        local a_mask = bit.lshift(ImFloor(alpha * 255.0), IM_COL32_A_SHIFT)
        local col_bg1 = bit.bor(bit.band(ImStd.ImAlphaBlendColors(IM_COL32(128, 128, 128, 255), col), bit.bnot(IM_COL32_A_MASK)), a_mask)
        local col_bg2 = bit.bor(bit.band(ImStd.ImAlphaBlendColors(IM_COL32(204, 204, 204, 255), col), bit.bnot(IM_COL32_A_MASK)), a_mask)
        local dual_layer = (alpha == 1.0) -- Dual layer is faster but incorrect if blending
        if dual_layer then
            draw_list:AddRectFilled(p_min, p_max, col_bg1, rounding, flags)
        end

        local yi = 0
        local y = p_min.y + grid_off.y
        local x
        local x_step
        local xi
        local col_bg
        local cell_flags
        while y < p_max.y do
            local y1 = ImClamp(ImTrunc(y), p_min.y, p_max.y)
            local y2 = ImMin(ImTrunc(y + grid_step), p_max.y)

            if y2 <= y1 then
                goto __CONTINUE_OUTER__
            end

            x_step = dual_layer and (grid_step * 2.0) or grid_step
            xi = 0
            x = p_min.x + grid_off.x + (dual_layer and (((yi + 1) % 2) * grid_step) or 0.0)
            while x < p_max.x do
                local x1 = ImClamp(ImTrunc(x), p_min.x, p_max.x)
                local x2 = ImMin(ImTrunc(x + grid_step), p_max.x)

                if x2 <= x1 then
                    goto __CONTINUE_INNER__
                end

                cell_flags = ImDrawFlags.RoundNone
                if y1 <= p_min.y then
                    if x1 <= p_min.x then cell_flags = bit.bor(cell_flags, ImDrawFlags.RoundTopLeft) end
                    if x2 >= p_max.x then cell_flags = bit.bor(cell_flags, ImDrawFlags.RoundTopRight) end
                end
                if y2 >= p_max.y then
                    if x1 <= p_min.x then cell_flags = bit.bor(cell_flags, ImDrawFlags.RoundBottomLeft) end
                    if x2 >= p_max.x then cell_flags = bit.bor(cell_flags, ImDrawFlags.RoundBottomRight) end
                end

                -- Combine flags
                if flags == ImDrawFlags.RoundNone or cell_flags == ImDrawFlags.RoundNone then
                    cell_flags = ImDrawFlags.RoundNone
                else
                    cell_flags = bit.band(cell_flags, flags)
                end
                col_bg = dual_layer and col_bg2 or (((yi + xi) % 2 == 1) and col_bg2 or col_bg1)
                draw_list:AddRectFilled(ImVec2(x1, y1), ImVec2(x2, y2), col_bg, rounding, cell_flags)

                :: __CONTINUE_INNER__ ::

                x = x + x_step
                xi = xi + 1
            end

            :: __CONTINUE_OUTER__ ::

            y = y + grid_step
            yi = yi + 1
        end
    else
        draw_list:AddRectFilled(p_min, p_max, col, rounding, flags)
    end
end
