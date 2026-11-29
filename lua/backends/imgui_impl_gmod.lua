-- imgui sincerely: Renderer + Platform Backend for Garry's Mod
-- Uses client-side VGUI panels for windowing, input and paint dispatch, and render/mesh for drawing
-- Deliberately follows official C++ backends (SDL, GLFW, Win32) where GMod permits and is suitable
--
-- Implemented features:
--  [X] Renderer: User texture binding via AddTexture(ITexture) / RemoveTexture(ImTextureID)
--  [X] Renderer: Texture updates for the dynamic font atlas (ImGuiBackendFlags.RendererHasTextures)
--  [X] Renderer: Large meshes using VtxOffset (ImGuiBackendFlags.RendererHasVtxOffset)
--  [X] Renderer: Multi-viewport rendering via VGUI Paint callbacks
--  [X] Platform: Mouse and keyboard input
--  [X] Platform: Mouse cursor shape, visibility and positioning
--  [X] Platform: Clipboard copying
--  [X] Platform: IME support via a native TextEntry
--  [X] Platform: Multi-viewport support using VGUI panels, not OS windows
-- Missing features or issues:
--  [ ] Platform: Clipboard pasting (no Lua clipboard-read API)
--  [ ] Platform: Full gamepad support (digital key mappings only)
--  [ ] Renderer: Texture filtering relies on an engine workaround

-- FIXME: `input.GetCursorPos()` has issues in MacOS:
-- https://github.com/Facepunch/garrysmod-issues/issues/4964

-- e.g. DFrame default `GetSize()` and `GetPos()` doesn't take titlebar and border into consideration, so
-- we need to solve this manually. This is probably not perfect, but definitely better than hardcoding
-- some titlebar or border sizes directly.
-- Official hardcoded data: https://github.com/Facepunch/garrysmod/blob/972df225ae326086db3ccda084dc8001cd62a70e/garrysmod/lua/vgui/dframe.lua#L65
local VGUI_HONOR_DOCK_PADDING = true

-- Remove when https://github.com/Facepunch/garrysmod-issues/issues/6918 is fixed or a better solution is found
local TEXFILTER_RESET_WORKAROUND = true

-- Requires a stencil-capable target and owns its stencil contents, false uses screen-space scissors.
-- NOTE: requires _exclusive_ stencil ownership!
local STENCIL_CLIPPING = false

-- Select shader-backed surface.DrawPoly at module load; false keeps mesh rendering.
-- This is _NOT_ an optimization!
local RENDERER_USE_DRAWPOLY = false

-- TODO: do we have cleaner ways of doing this?
--- @param panel Panel
local function VGUI_GetClientAreaOffset(panel)
    if not VGUI_HONOR_DOCK_PADDING then
        return 0, 0, 0, 0
    end
    return panel:GetDockPadding()
end

local render = render
local mesh   = mesh

local GMOD_StartTextInput
local GMOD_StopTextInput
local GMOD_FocusTextInput
local GMOD_SetTextInputArea
local GMOD_TextInputActive

local ImGui_ImplGMOD_GetBackendData
local ImGui_ImplGMOD_UpdateTexture
local ImGui_ImplGMOD_RenderDrawData
local ImGui_ImplGMOD_MouseButtonCallback
local ImGui_ImplGMOD_KeyCallback
local ImGui_ImplGMOD_CursorPosCallback
local ImGui_ImplGMOD_ScrollCallback
local ImGui_ImplGMOD_Shutdown
local ImGui_ImplGMOD_InvalidateEngineObjects

local CURSOR_MAP = {
    [ImGuiMouseCursor.None]       = "blank",
    [ImGuiMouseCursor.Arrow]      = "arrow",
    [ImGuiMouseCursor.TextInput]  = "beam",
    [ImGuiMouseCursor.ResizeAll]  = "sizeall",
    [ImGuiMouseCursor.ResizeNS]   = "sizens",
    [ImGuiMouseCursor.ResizeEW]   = "sizewe",
    [ImGuiMouseCursor.ResizeNESW] = "sizenesw",
    [ImGuiMouseCursor.ResizeNWSE] = "sizenwse",
    [ImGuiMouseCursor.Hand]       = "hand",
    [ImGuiMouseCursor.Wait]       = "hourglass",
    [ImGuiMouseCursor.Progress]   = "waitarrow",
    [ImGuiMouseCursor.NotAllowed] = "no",
}

local BUTTON_MAP = {
    [KEY_NONE] = ImGuiKey.None,

    [KEY_PAD_DIVIDE] = ImGuiKey.KeypadDivide,   [KEY_PAD_MULTIPLY] = ImGuiKey.KeypadMultiply,
    [KEY_PAD_MINUS]  = ImGuiKey.KeypadSubtract, [KEY_PAD_PLUS]     = ImGuiKey.KeypadAdd,
    [KEY_PAD_ENTER]  = ImGuiKey.KeypadEnter,    [KEY_PAD_DECIMAL]  = ImGuiKey.KeypadDecimal,
    [KEY_LBRACKET]   = ImGuiKey.LeftBracket,    [KEY_RBRACKET]     = ImGuiKey.RightBracket,
    [KEY_SEMICOLON]  = ImGuiKey.Semicolon,      [KEY_APOSTROPHE]   = ImGuiKey.Apostrophe,
    [KEY_BACKQUOTE]  = ImGuiKey.GraveAccent,    [KEY_COMMA]        = ImGuiKey.Comma,
    [KEY_PERIOD]     = ImGuiKey.Period,         [KEY_SLASH]        = ImGuiKey.Slash,
    [KEY_BACKSLASH]  = ImGuiKey.Backslash,      [KEY_MINUS]        = ImGuiKey.Minus,
    [KEY_EQUAL]      = ImGuiKey.Equal,          [KEY_ENTER]        = ImGuiKey.Enter,
    [KEY_SPACE]      = ImGuiKey.Space,          [KEY_BACKSPACE]    = ImGuiKey.Backspace,
    [KEY_TAB]        = ImGuiKey.Tab,            [KEY_CAPSLOCK]     = ImGuiKey.CapsLock,
    [KEY_NUMLOCK]    = ImGuiKey.NumLock,        [KEY_ESCAPE]       = ImGuiKey.Escape,
    [KEY_SCROLLLOCK] = ImGuiKey.ScrollLock,
    [KEY_INSERT]     = ImGuiKey.Insert,         [KEY_DELETE]       = ImGuiKey.Delete,
    [KEY_HOME]       = ImGuiKey.Home,           [KEY_END]          = ImGuiKey.End,
    [KEY_PAGEUP]     = ImGuiKey.PageUp,         [KEY_PAGEDOWN]     = ImGuiKey.PageDown,
    [KEY_BREAK]      = ImGuiKey.Pause,
    [KEY_LSHIFT]     = ImGuiKey.LeftShift,      [KEY_RSHIFT]       = ImGuiKey.RightShift,
    [KEY_LALT]       = ImGuiKey.LeftAlt,        [KEY_RALT]         = ImGuiKey.RightAlt,
    [KEY_LCONTROL]   = ImGuiKey.LeftCtrl,       [KEY_RCONTROL]     = ImGuiKey.RightCtrl,
    [KEY_LWIN]       = ImGuiKey.LeftSuper,      [KEY_RWIN]         = ImGuiKey.RightSuper,
    [KEY_APP]        = ImGuiKey.Menu,
    [KEY_UP]         = ImGuiKey.UpArrow,        [KEY_LEFT]         = ImGuiKey.LeftArrow,
    [KEY_DOWN]       = ImGuiKey.DownArrow,      [KEY_RIGHT]        = ImGuiKey.RightArrow,

    [KEY_XBUTTON_A]             = ImGuiKey.GamepadFaceDown,    [KEY_XBUTTON_B]              = ImGuiKey.GamepadFaceRight,
    [KEY_XBUTTON_X]             = ImGuiKey.GamepadFaceLeft,    [KEY_XBUTTON_Y]              = ImGuiKey.GamepadFaceUp,
    [KEY_XBUTTON_LEFT_SHOULDER] = ImGuiKey.GamepadL1,          [KEY_XBUTTON_RIGHT_SHOULDER] = ImGuiKey.GamepadR1,
    [KEY_XBUTTON_BACK]          = ImGuiKey.GamepadBack,        [KEY_XBUTTON_START]          = ImGuiKey.GamepadStart,
    [KEY_XBUTTON_STICK1]        = ImGuiKey.GamepadL3,          [KEY_XBUTTON_STICK2]         = ImGuiKey.GamepadR3,
    [KEY_XBUTTON_UP]            = ImGuiKey.GamepadDpadUp,      [KEY_XBUTTON_RIGHT]          = ImGuiKey.GamepadDpadRight,
    [KEY_XBUTTON_DOWN]          = ImGuiKey.GamepadDpadDown,    [KEY_XBUTTON_LEFT]           = ImGuiKey.GamepadDpadLeft,
    [KEY_XSTICK1_RIGHT]         = ImGuiKey.GamepadLStickRight, [KEY_XSTICK1_LEFT]           = ImGuiKey.GamepadLStickLeft,
    [KEY_XSTICK1_DOWN]          = ImGuiKey.GamepadLStickDown,  [KEY_XSTICK1_UP]             = ImGuiKey.GamepadLStickUp,
    [KEY_XBUTTON_LTRIGGER]      = ImGuiKey.GamepadL2,          [KEY_XBUTTON_RTRIGGER]       = ImGuiKey.GamepadR2,
    [KEY_XSTICK2_RIGHT]         = ImGuiKey.GamepadRStickRight, [KEY_XSTICK2_LEFT]           = ImGuiKey.GamepadRStickLeft,
    [KEY_XSTICK2_DOWN]          = ImGuiKey.GamepadRStickDown,  [KEY_XSTICK2_UP]             = ImGuiKey.GamepadRStickUp
}

for k = KEY_0,     KEY_9     do BUTTON_MAP[k] = k - KEY_0 + ImGuiKey.K0 end
for k = KEY_A,     KEY_Z     do BUTTON_MAP[k] = k - KEY_A + ImGuiKey.A end
for k = KEY_PAD_0, KEY_PAD_9 do BUTTON_MAP[k] = k - KEY_PAD_0 + ImGuiKey.Keypad0 end
for k = KEY_F1,    KEY_F12   do BUTTON_MAP[k] = k - KEY_F1 + ImGuiKey.F1 end

local function ImGui_ImplGMOD_UpdateKeyModifiers(io)
    io:AddKeyEvent(ImGuiMod_Ctrl, input.IsKeyDown(KEY_LCONTROL) or input.IsKeyDown(KEY_RCONTROL))
    io:AddKeyEvent(ImGuiMod_Shift, input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT))
    io:AddKeyEvent(ImGuiMod_Alt, input.IsKeyDown(KEY_LALT) or input.IsKeyDown(KEY_RALT))
    io:AddKeyEvent(ImGuiMod_Super, input.IsKeyDown(KEY_LWIN) or input.IsKeyDown(KEY_RWIN))
end

-- e.g. console focus can swallow modifier releases
local function ImGui_ImplGMOD_ProcessKeyEventsWorkarounds(io)
    for key_code = KEY_LSHIFT, KEY_RWIN do -- GMod modifier key codes are contiguous
        local key = BUTTON_MAP[key_code]
        if not input.IsKeyDown(key_code) then
            io:AddKeyEvent(key, false)
        end
    end
    ImGui_ImplGMOD_UpdateKeyModifiers(io)
end

local function GMOD_ResourcePrefix(id) return string.format("imgui_implgmod_%d", id) end
local function GMOD_MaterialName(id) return string.format("%s_material", GMOD_ResourcePrefix(id)) end
local function GMOD_TextureName(id, k) return string.format("%s_rt_%d", GMOD_ResourcePrefix(id), k) end

-- Reserve an engine-wide "namespace" so independently loaded backend copies cannot share resources
local g_InstanceId = 1 do
    while not Material("!" .. GMOD_MaterialName(g_InstanceId)):IsError() do
        g_InstanceId = g_InstanceId + 1
    end
end

-- One backend instance only needs one engine material, make it `error` initially
local g_EngineMaterial = CreateMaterial(GMOD_MaterialName(g_InstanceId), "UnlitGeneric", {
    ["$basetexture"] = "error",
    ["$translucent"] = 1,
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
    ["$ignorez"] = 1,
    ["$nofog"  ] = 1,
    ["$linearwrite"   ] = 1, -- Disables SRGB conversion of shader results
    ["$gammacolorread"] = 1  -- Disables SRGB conversion of color texture read
})

local ImGui_ImplGMOD_SamplerResetWorkaround do
    local mat_blank = Material("vgui/white")
    local mesh_reset = Mesh(mat_blank) -- _NOT_ destroyed on our own!
    mesh.Begin(mesh_reset, MATERIAL_TRIANGLES, 1)
    for i = 1, 3 do
        mesh.Position(0, 0, 0) mesh.AdvanceVertex()
    end
    mesh.End()

    -- A zero-area draw binds a different texture so the next draw refreshes sampler overrides
    function ImGui_ImplGMOD_SamplerResetWorkaround()
        if not TEXFILTER_RESET_WORKAROUND then return end
        render.SetMaterial(mat_blank)
        mesh_reset:Draw()
        render.SetMaterial(g_EngineMaterial)
    end
end

-- We don't have a game-level cursor setter in GMod, so just set cursor for the hovered panel that happens to be our viewport
local function GMOD_VGuiSetCursor(panel, cursor_type)
    panel:SetCursor(cursor_type)
end

--- @param panel     Panel
--- @param func_name string
--- @param hook_func function
--- @param io        ImGuiIO
local function VGUI_Hook(panel, func_name, hook_func, io)
    local old_func = panel[func_name]
    if old_func then
        panel[func_name] = function(self, a1, a2, a3, a4) local ret = old_func(self, a1, a2, a3, a4); hook_func(io, self, a1, a2, a3, a4); return ret; end
    else
        panel[func_name] = function(self, a1, a2, a3, a4) hook_func(io, self, a1, a2, a3, a4); end
    end
end

do
    local TextEntry = vgui.Create("TextEntry")

    TextEntry:SetMouseInputEnabled(false)
    TextEntry:SetKeyboardInputEnabled(false)
    TextEntry:SetAllowNonAsciiCharacters(true)
    TextEntry:SetPos(0, 0)
    TextEntry:SetSize(1, 1)

    -- This disables drawing of the TextEntry entirely while keeping the IME related ui
    -- which currently can only show when a game/engine text entry panel is activated and is typing?
    TextEntry.Paint = function() return true end

    -- Submit new characters
    TextEntry.OnTextChanged = function(self)
        local ctx = self._ImGuiCtx
        if ctx == nil then return end
        local io = ctx.IO

        local text_cur = self:GetText()
        if #text_cur > #self._ImGuiPrevText then
            IM_ASSERT(text_cur:sub(1, #self._ImGuiPrevText) == self._ImGuiPrevText, "TextEntry growth must be append-only")
            for _, c in utf8.codes(text_cur:sub(#self._ImGuiPrevText + 1)) do
                io:AddInputCharacter(c)
            end
        end

        self._ImGuiPrevText = text_cur
    end

    -- FIXME: engine console (` or other key binds) related interference issue
    TextEntry.OnKeyCodeTyped = function(self, key_code)
        if self._ImGuiCtx == nil then return true end
        ImGui_ImplGMOD_KeyCallback(self._ImGuiCtx.IO, key_code, true)

        -- Keep the TextEntry cursor always on the back so we can get input content by diff easily
        self:SetCaretPos(#self._ImGuiPrevText)
        return true
    end

    TextEntry.OnKeyCodeReleased = function(self, key_code)
        if self._ImGuiCtx == nil then return true end
        ImGui_ImplGMOD_KeyCallback(self._ImGuiCtx.IO, key_code, false)
        return true
    end

    function GMOD_StartTextInput(io)
        TextEntry._ImGuiCtx = io.Ctx
        TextEntry._ImGuiPrevText = ""
        -- Everytime TextInput is started, clear the string content of it
        TextEntry:SetText("")

        TextEntry:SetKeyboardInputEnabled(true)
        TextEntry:RequestFocus()
    end

    function GMOD_StopTextInput(io)
        if TextEntry._ImGuiCtx ~= io.Ctx then return end
        TextEntry._ImGuiCtx = nil
        TextEntry._ImGuiPrevText = ""
        TextEntry:SetKeyboardInputEnabled(false) -- Disable before reparenting so the host releases its focused child
        TextEntry:KillFocus()
        TextEntry:SetParent(vgui.GetWorldPanel())
        TextEntry:SetKeyboardInputEnabled(false) -- NOTE: SetParent() re-enables keyboard input!
        TextEntry:SetPos(0, 0)
        TextEntry:SetSize(1, 1)
    end

    --- @param window Panel
    --- @param x      int
    --- @param y      int
    --- @param w      int
    --- @param h      int
    function GMOD_SetTextInputArea(window, x, y, w, h)
        TextEntry:SetParent(window)
        TextEntry:SetPos(x, y)
        TextEntry:SetSize(w, h)
    end

    function GMOD_FocusTextInput(io)
        -- A native control may have taken focus without deactivating our input
        if TextEntry._ImGuiCtx == io.Ctx and not TextEntry:HasFocus() then
            TextEntry:RequestFocus()
        end
    end

    function GMOD_TextInputActive(io)
        return TextEntry._ImGuiCtx ~= nil and TextEntry._ImGuiCtx == io.Ctx
    end
end

--- @return ImGui_ImplGMOD_Data?
function ImGui_ImplGMOD_GetBackendData()
    return ImGui.GetCurrentContext() and ImGui.GetIO().BackendPlatformUserData or nil
end

--- @param platform_io ImGuiPlatformIO
--- @param window      Panel
--- @return ImGuiViewport?
local function ImGui_ImplGMOD_FindViewportByPlatformHandle(platform_io, window)
    for _, viewport in platform_io.Viewports:iter() do
        if (viewport.PlatformHandle == window) then
            return viewport
        end
    end

    return nil
end

-- VGUI callbacks run outside ImGui dispatch and may find another context current
local function ImGui_ImplGMOD_RunWithContext(ctx, callback, ...)
    if ctx.IO.BackendPlatformUserData == nil then return end
    local previous_ctx = ImGui.GetCurrentContext()
    ImGui.SetCurrentContext(ctx)
    callback(...)
    ImGui.SetCurrentContext(previous_ctx)
end

local g_VGuiCallbacks = {
    OnCursorMoved     = function(io) local x, y = input.GetCursorPos(); ImGui_ImplGMOD_CursorPosCallback(io, x, y); end,
    OnMousePressed    = function(io, panel, key_code) panel:MouseCapture(true); ImGui_ImplGMOD_MouseButtonCallback(io, key_code, true); end,
    OnMouseReleased   = function(io, panel, key_code) panel:MouseCapture(false); ImGui_ImplGMOD_MouseButtonCallback(io, key_code, false); end,
    OnMouseWheeled    = function(io, _, scroll_dt) ImGui_ImplGMOD_ScrollCallback(io, scroll_dt); end,
    OnKeyCodePressed  = function(io, _, key_code) if GMOD_TextInputActive(io) then return end; ImGui_ImplGMOD_KeyCallback(io, key_code, true); end,
    OnKeyCodeReleased = function(io, _, key_code) if GMOD_TextInputActive(io) then return end; ImGui_ImplGMOD_KeyCallback(io, key_code, false); end,
    OnScreenSizeChanged = function(io)
        local bd = io.BackendPlatformUserData
        if bd == nil then return end
        bd.WantUpdateMonitors = true
        ImGui_ImplGMOD_RunWithContext(io.Ctx, ImGui_ImplGMOD_InvalidateEngineObjects)
    end,
}

--- @param panel Panel
local function ImGui_ImplGMOD_InstallCallbacks(panel)
    local bd = ImGui_ImplGMOD_GetBackendData()
    IM_ASSERT(bd ~= nil, "Backend must be initialized before installing callbacks")
    IM_ASSERT(not bd.InstalledCallbacks, "Callbacks already installed")
    IM_ASSERT(IsValid(panel) and bd.Window == panel, "Expected the main viewport panel")
    local io = ImGui.GetIO()
    bd.PrevUserCallbacks = {}
    for name, callback in pairs(g_VGuiCallbacks) do
        bd.PrevUserCallbacks[name] = panel[name]
        VGUI_Hook(panel, name, callback, io)
    end
    bd.InstalledCallbacks = true
end

-- NOTE: Do not replace installed callbacks before corresponding restoration!
--- @param panel Panel
local function ImGui_ImplGMOD_RestoreCallbacks(panel)
    local bd = ImGui_ImplGMOD_GetBackendData()
    IM_ASSERT(bd ~= nil and bd.InstalledCallbacks, "Callbacks not installed")
    IM_ASSERT(bd.Window == panel, "Expected the main viewport panel")
    if IsValid(panel) then
        for name in pairs(g_VGuiCallbacks) do
            panel[name] = bd.PrevUserCallbacks[name]
        end
    end
    bd.InstalledCallbacks = false
    bd.PrevUserCallbacks = nil
end

--- @param io          ImGuiIO
--- @param platform_io ImGuiPlatformIO
local function ImGui_ImplGMOD_UpdateMouseData(io, platform_io)
    if io.WantSetMousePos and system.HasFocus() then
        local focused_panel = vgui.GetKeyboardFocus()
        if IsValid(focused_panel) and (focused_panel._ImGuiCtx == io.Ctx or ImGui_ImplGMOD_FindViewportByPlatformHandle(platform_io, focused_panel) ~= nil) then
            input.SetCursorPos(io.MousePos.x, io.MousePos.y) -- uses the same game-window coordinates as our mouse input
        end
    end

    local hovered_panel = vgui.GetHoveredPanel() -- This lags behind panel Paint(), but should be fine in this use case
    local mouse_viewport_id = 0
    local vp = ImGui_ImplGMOD_FindViewportByPlatformHandle(platform_io, hovered_panel)
    if vp then
        mouse_viewport_id = vp.ID
    end
    io:AddMouseViewportEvent(mouse_viewport_id)
end

local MOUSE_BUTTON_MAP = {
    [MOUSE_LEFT]   = 0,
    [MOUSE_RIGHT]  = 1,
    [MOUSE_MIDDLE] = 2,
    [MOUSE_4]      = 3,
    [MOUSE_5]      = 4,
}

--- @param io       ImGuiIO
--- @param key_code MOUSE
--- @param is_down  bool
function ImGui_ImplGMOD_MouseButtonCallback(io, key_code, is_down)
    local mouse_button = MOUSE_BUTTON_MAP[key_code]
    if mouse_button == nil then return end
    ImGui_ImplGMOD_UpdateKeyModifiers(io)
    io:AddMouseSourceEvent(ImGuiMouseSource.Mouse)
    io:AddMouseButtonEvent(mouse_button, is_down)
end

--- @param io       ImGuiIO
--- @param key_code KEY
--- @param is_down  bool
function ImGui_ImplGMOD_KeyCallback(io, key_code, is_down)
    if key_code < KEY_FIRST or key_code > KEY_LAST or BUTTON_MAP[key_code] == nil then return end
    ImGui_ImplGMOD_UpdateKeyModifiers(io)
    io:AddKeyEvent(BUTTON_MAP[key_code], is_down)
end

-- - Single-viewport mode: mouse position in GMod Derma window coordinates
-- - Multi-viewport mode: mouse position in GMod screen absolute coordinates
--- @param io ImGuiIO
--- @param x  number
--- @param y  number
function ImGui_ImplGMOD_CursorPosCallback(io, x, y)
    io:AddMouseSourceEvent(ImGuiMouseSource.Mouse)
    io:AddMousePosEvent(x, y)
end

--- @param io           ImGuiIO
--- @param scroll_delta number
function ImGui_ImplGMOD_ScrollCallback(io, scroll_delta)
    io:AddMouseWheelEvent(0.0, scroll_delta)
end

--- @class ImGui_ImplGMOD_Texture
--- @field RenderTarget ITexture
--- @field Handle       int
--- @field Width        int
--- @field Height       int

--- @return ImGui_ImplGMOD_Texture
--- @nodiscard
local function ImGui_ImplGMOD_Texture()
    return {
        RenderTarget = nil,
        Handle = nil,
        Width  = nil,
        Height = nil
    }
end

local g_Textures = {} -- All the `ITexture` available
local g_TextureInUseMarkers = {} -- Keep the in-use status of textures
local g_NextUserTextureID = -2 -- User IDs are negative; -1 is invalid and positive IDs belong to the atlas pool

--- @class ImGui_ImplGMOD_Data
--- @field Textures            table<ITexture> # For convenience
--- @field TextureInUseMarkers table<bool>     # For convenience
--- @field UserTextures        table<ImTextureID, bool>
--- @field Window              Panel
--- @field AppFocused          bool?           # GMod window focused
--- @field InstalledCallbacks  bool
--- @field PrevUserCallbacks   table<string, function?>?
--- @field CurrentSampler      TEXFILTER
--- @field OldClippingEnabled  bool
--- @field OldFogMode          MATERIAL_FOG

--- @return ImGui_ImplGMOD_Data
--- @nodiscard
local function ImGui_ImplGMOD_Data()
    return {
        Textures = g_Textures,
        TextureInUseMarkers = g_TextureInUseMarkers,
        UserTextures = {},

        NumFramesInFlight = 2,
        Time = 0,
        Window = nil,
        AppFocused = nil,
        InstalledCallbacks = false,

        CurrentSampler = TEXFILTER.LINEAR,
        OldClippingEnabled = false,
        OldFogMode = MATERIAL_FOG_NONE,

        ImeData = nil,
        ImeDirty = false
    }
end

--- @class ImGui_ImplGMOD_ViewportData
--- @field VGuiWindow        Panel
--- @field VGuiWindowParent? Panel
--- @field VGuiWindowOwned   bool

--- @return ImGui_ImplGMOD_ViewportData
--- @nodiscard
local function ImGui_ImplGMOD_ViewportData()
    return {
        VGuiWindow       = nil,
        VGuiWindowParent = nil,
        VGuiWindowOwned  = false
    }
end

--- @param viewport ImGuiViewport
--- @return Panel?
local function ImGui_ImplGMOD_GetDermaWindowFromViewport(viewport)
    if viewport ~= nil then
        return viewport.PlatformHandle
    end
    return nil
end

local function ImGui_ImplGMOD_CreateWindow(viewport)
    local ctx = ImGui.GetCurrentContext()
    local vd = ImGui_ImplGMOD_ViewportData()
    viewport.PlatformUserData = vd

    -- VGUI treats child windows as "inside" the parent
    -- - Disable panel clipping entirely: https://wiki.facepunch.com/gmod/Global.DisableClipping
    -- vd.VGuiWindowParent = ImGui_ImplGMOD_GetDermaWindowFromViewport(viewport.ParentViewport)
    vd.VGuiWindow = vgui.Create("EditablePanel", nil, "ImGui Platform")

    local left, top, right, bottom = VGUI_GetClientAreaOffset(vd.VGuiWindow) -- this is likely all 0 for EditablePanel
    vd.VGuiWindow:SetPos(viewport.Pos.x - left, viewport.Pos.y - top)
    vd.VGuiWindow:SetSize(viewport.Size.x + (left + right), viewport.Size.y + (top + bottom))
    vd.VGuiWindow:SetDrawOnTop(bit.band(viewport.Flags, ImGuiViewportFlags.TopMost) ~= 0)
    vd.VGuiWindowOwned = true

    local io = ctx.IO
    for name, callback in pairs(g_VGuiCallbacks) do
        if name ~= "OnScreenSizeChanged" then
            VGUI_Hook(vd.VGuiWindow, name, callback, io)
        end
    end

    vd.VGuiWindow.Paint = function()
        ImGui_ImplGMOD_RunWithContext(ctx, ImGui_ImplGMOD_RenderDrawData, viewport.DrawData)
    end

    viewport.PlatformRequestResize = false

    viewport.PlatformHandle    = vd.VGuiWindow
    viewport.PlatformHandleRaw = vd.VGuiWindow
end

local function ImGui_ImplGMOD_DestroyWindow(viewport)
    local vd = viewport.PlatformUserData
    if vd then
        local bd = ImGui_ImplGMOD_GetBackendData()
        if bd ~= nil and bd.ImeWindow ~= nil and bd.ImeWindow == vd.VGuiWindow then
            GMOD_StopTextInput(ImGui.GetIO()) -- Detach the shared TextEntry before removing its parent
            bd.ImeWindow = nil
            bd.ImeDirty = true
        end
        if IsValid(vd.VGuiWindow) and vd.VGuiWindowOwned then
            vd.VGuiWindow:Remove()
        end
        vd.VGuiWindow = nil
    end
    viewport.PlatformUserData = nil

    vd = viewport.RendererUserData
    if vd then

    end
    viewport.RendererUserData = nil
end

local function ImGui_ImplGMOD_ShowWindow(viewport)
    local vd = viewport.PlatformUserData
    vd.VGuiWindow:MakePopup()
end

local function ImGui_ImplGMOD_SetWindowPos(viewport, pos)
    local vd = viewport.PlatformUserData
    local left, top = VGUI_GetClientAreaOffset(vd.VGuiWindow)
    vd.VGuiWindow:SetPos(pos.x - left, pos.y - top)
end

--- @param viewport ImGuiViewport
--- @return ImVec2
--- @nodiscard
local function ImGui_ImplGMOD_GetWindowPos(viewport)
    local vd = viewport.PlatformUserData
    local x, y = vd.VGuiWindow:GetPos()
    local left, top = VGUI_GetClientAreaOffset(vd.VGuiWindow)
    return ImVec2(x + left, y + top)
end

local function ImGui_ImplGMOD_SetWindowSize(viewport, size)
    local vd = viewport.PlatformUserData
    local left, top, right, bottom = VGUI_GetClientAreaOffset(vd.VGuiWindow)
    vd.VGuiWindow:SetSize(size.x + (left + right), size.y + (top + bottom))
end

local function ImGui_ImplGMOD_GetWindowSize(viewport)
    local vd = viewport.PlatformUserData
    local x, y = vd.VGuiWindow:GetSize()
    local left, top, right, bottom = VGUI_GetClientAreaOffset(vd.VGuiWindow)
    return ImVec2(x - (left + right), y - (top + bottom))
end

local function ImGui_ImplGMOD_SetWindowFocus(viewport)
    local vd = viewport.PlatformUserData
    vd.VGuiWindow:RequestFocus()
end

local function ImGui_ImplGMOD_GetWindowFocus(viewport)
    local vd = viewport.PlatformUserData
    return vd.VGuiWindow:HasFocus()
end

local function ImGui_ImplGMOD_SetWindowTitle(viewport, title)
    local vd = viewport.PlatformUserData
    vd.VGuiWindow:SetName(title)
end

local function ImGui_ImplGMOD_UpdateIme(ctx, vp)
    local io = ctx.IO
    local bd = io.BackendPlatformUserData
    local data = bd.ImeData
    local window = ImGui_ImplGMOD_GetDermaWindowFromViewport(vp)

    -- Stop previous input
    if (not (data.WantVisible or data.WantTextInput) or bd.ImeWindow ~= window) and bd.ImeWindow ~= nil then
        GMOD_StopTextInput(io)
        bd.ImeWindow = nil
    end
    if (not bd.ImeDirty and bd.ImeWindow == window) or window == nil then
        return
    end

    -- Start/update current input
    bd.ImeDirty = false
    if data.WantVisible then
        local viewport_pos = ImVec2()
        local viewport = ImGui_ImplGMOD_FindViewportByPlatformHandle(ctx.PlatformIO, window)
        if viewport then
            ImVec2_Copy(viewport_pos, viewport.Pos)
        end
        GMOD_SetTextInputArea(window, data.InputPos.x - viewport_pos.x, data.InputPos.y - viewport_pos.y, 1, data.InputLineHeight)
    end
    if data.WantVisible or data.WantTextInput then
        bd.ImeWindow = window
        if not GMOD_TextInputActive(io) then
            GMOD_StartTextInput(io)
        end
    end
end

--- @param ctx  ImGuiContext
--- @param vp   ImGuiViewport
--- @param data ImGuiPlatformImeData
local function ImGui_ImplGMOD_PlatformSetImeData(ctx, vp, data)
    local bd = ctx.IO.BackendPlatformUserData
    bd.ImeData = data
    bd.ImeDirty = true
    ImGui_ImplGMOD_UpdateIme(ctx, vp)
end

--- @param ctx  ImGuiContext
--- @param text string
local function ImGui_ImplGMOD_PlatformSetClipboardText(ctx, text)
    SetClipboardText(text)
end

--- @param ctx  ImGuiContext
--- @param path string
local function ImGui_ImplGMOD_OpenInShellFn(ctx, path)
    gui.OpenURL(path)
end

--- @param platform_has_own_dc bool
local function ImGui_ImplGMOD_InitMultiViewportSupport(platform_has_own_dc)
    local platform_io = ImGui.GetPlatformIO()
    platform_io.Platform_CreateWindow = ImGui_ImplGMOD_CreateWindow
    platform_io.Platform_DestroyWindow = ImGui_ImplGMOD_DestroyWindow
    platform_io.Platform_ShowWindow = ImGui_ImplGMOD_ShowWindow
    platform_io.Platform_SetWindowPos = ImGui_ImplGMOD_SetWindowPos
    platform_io.Platform_SetWindowSize = ImGui_ImplGMOD_SetWindowSize
    platform_io.Platform_SetWindowFocus = ImGui_ImplGMOD_SetWindowFocus
    platform_io.Platform_SetWindowTitle = ImGui_ImplGMOD_SetWindowTitle

    platform_io.Platform_GetWindowPos = ImGui_ImplGMOD_GetWindowPos
    platform_io.Platform_GetWindowSize = ImGui_ImplGMOD_GetWindowSize
    platform_io.Platform_GetWindowFocus = ImGui_ImplGMOD_GetWindowFocus

    -- Currently unused:
    -- platform_io.Renderer_RenderWindow = ImGui_ImplGMOD_RenderWindow
    -- platform_io.Renderer_SwapBuffers = ImGui_ImplGMOD_SwapBuffers

    local main_viewport = ImGui.GetMainViewport()
    local bd = ImGui_ImplGMOD_GetBackendData()
    local vd = ImGui_ImplGMOD_ViewportData()
    vd.VGuiWindow = bd.Window
    vd.VGuiWindowOwned = false
    main_viewport.PlatformUserData = vd
end

local function ImGui_ImplGMOD_ShutdownMultiViewportSupport()
    ImGui.DestroyPlatformWindows()
end

local function ImGui_ImplGMOD_UpdateMonitors()
    local bd = ImGui_ImplGMOD_GetBackendData()
    local io = ImGui.GetPlatformIO()
    io.Monitors:resize(0)

    local imgui_monitor = ImGuiPlatformMonitor()
    ImVec2_Copy(imgui_monitor.MainSize, ImVec2(ScrW(), ScrH()))
    ImVec2_Copy(imgui_monitor.WorkSize, ImVec2(ScrW(), ScrH()))

    io.Monitors:push_back(imgui_monitor)

    bd.WantUpdateMonitors = false
end

local function ImGui_ImplGMOD_DrawCallback_ResetRenderState() end

local function ImGui_ImplGMOD_DrawCallback_SetSamplerNearest()
    ImGui_ImplGMOD_GetBackendData().CurrentSampler = TEXFILTER.POINT
end

local function ImGui_ImplGMOD_DrawCallback_SetSamplerLinear()
    ImGui_ImplGMOD_GetBackendData().CurrentSampler = TEXFILTER.LINEAR
end

--- @param window Panel
local function ImGui_ImplGMOD_Init(window, platform_has_own_dc)
    local io = ImGui.GetIO()

    local bd = ImGui_ImplGMOD_Data()
    bd.Window = window
    bd.Time = 0.0
    io.BackendPlatformUserData = bd

    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.HasMouseCursors)
    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.HasSetMousePos)
    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.PlatformHasViewports)
    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.HasMouseHoveredViewport)
    -- io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.HasParentViewport)

    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.RendererHasTextures)
    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.RendererHasVtxOffset)
    io.BackendFlags = bit.bor(io.BackendFlags, ImGuiBackendFlags.RendererHasViewports)

    local platform_io = ImGui.GetPlatformIO()
    platform_io.Platform_SetImeDataFn = ImGui_ImplGMOD_PlatformSetImeData
    platform_io.Platform_SetClipboardTextFn = ImGui_ImplGMOD_PlatformSetClipboardText
    platform_io.Platform_OpenInShellFn = ImGui_ImplGMOD_OpenInShellFn

    platform_io.DrawCallback_ResetRenderState = ImGui_ImplGMOD_DrawCallback_ResetRenderState
    platform_io.DrawCallback_SetSamplerLinear = ImGui_ImplGMOD_DrawCallback_SetSamplerLinear
    platform_io.DrawCallback_SetSamplerNearest = ImGui_ImplGMOD_DrawCallback_SetSamplerNearest

    ImGui_ImplGMOD_UpdateMonitors()

    local main_viewport = ImGui.GetMainViewport()
    main_viewport.PlatformHandle = bd.Window
    main_viewport.PlatformHandleRaw = bd.Window
    ImGui_ImplGMOD_InitMultiViewportSupport(platform_has_own_dc)
end

--- @param io           ImGuiIO
--- @param platform_io  ImGuiPlatformIO
local function ImGui_ImplGMOD_UpdateMouseCursor(io, platform_io)
    if bit.band(io.ConfigFlags, ImGuiConfigFlags.NoMouseCursorChange) ~= 0 then
        return
    end

    local hovered_panel = vgui.GetHoveredPanel() -- This lags behind panel Paint(), but should be fine in this use case
    if hovered_panel and ImGui_ImplGMOD_FindViewportByPlatformHandle(platform_io, hovered_panel) then
        GMOD_VGuiSetCursor(hovered_panel, io.MouseDrawCursor and "blank" or CURSOR_MAP[ImGui.GetMouseCursor()])
    end
end

function ImGui_ImplGMOD_InvalidateEngineObjects()
    local bd = ImGui_ImplGMOD_GetBackendData()
    if not bd then
        return
    end

    -- Destroy all textures
    for _, tex in ImGui.GetPlatformIO().Textures:iter() do
        if tex.RefCount == 1 then
            tex:SetStatus(ImTextureStatus.WantDestroy)
            ImGui_ImplGMOD_UpdateTexture(tex)
        end
    end
end

function ImGui_ImplGMOD_Shutdown()
    local bd = ImGui_ImplGMOD_GetBackendData()
    IM_ASSERT(bd ~= nil, "No platform backend to shutdown, or already shutdown?")

    local io = ImGui.GetIO()
    local platform_io = ImGui.GetPlatformIO()

    GMOD_StopTextInput(io)
    ImGui_ImplGMOD_ShutdownMultiViewportSupport()
    if bd.InstalledCallbacks then
        ImGui_ImplGMOD_RestoreCallbacks(bd.Window)
    end
    ImGui_ImplGMOD_InvalidateEngineObjects()
    for tex_id in pairs(bd.UserTextures) do
        bd.Textures[tex_id] = nil
    end
    bd.UserTextures = {}

    io.BackendPlatformName = nil
    io.BackendPlatformUserData = nil
    io.BackendFlags = bit.band(io.BackendFlags, bit.bnot(bit.bor(ImGuiBackendFlags.HasMouseCursors, ImGuiBackendFlags.HasSetMousePos, ImGuiBackendFlags.HasGamepad, ImGuiBackendFlags.PlatformHasViewports, ImGuiBackendFlags.HasMouseHoveredViewport, ImGuiBackendFlags.HasParentViewport)))
    platform_io:ClearPlatformHandlers()
end

local function ImGui_ImplGMOD_NewFrame()
    local io = ImGui.GetIO()
    local platform_io = ImGui.GetPlatformIO()
    local bd = ImGui_ImplGMOD_GetBackendData()

    ImGui_ImplGMOD_ProcessKeyEventsWorkarounds(io)

    local focused = system.HasFocus()
    if bd.AppFocused ~= focused then
        io:AddFocusEvent(focused)
        bd.AppFocused = focused
    end

    -- Restore TextEntry focus only when keyboard focus returns to an owning viewport's host panel
    if GMOD_TextInputActive(io) then
        local focused_panel = vgui.GetKeyboardFocus()
        if IsValid(focused_panel) and ImGui_ImplGMOD_FindViewportByPlatformHandle(platform_io, focused_panel) ~= nil then
            GMOD_FocusTextInput(io)
        end
    end

    local x, y = bd.Window:GetSize()
    local left, top, right, bottom = VGUI_GetClientAreaOffset(bd.Window)
    ImVec2_CopyV(io.DisplaySize, x - (left + right), y - (top + bottom))
    if bd.WantUpdateMonitors then
        ImGui_ImplGMOD_UpdateMonitors()
    end

    local current_time = SysTime()
    if current_time <= bd.Time then
        current_time = bd.Time + 1e-5
    end
    io.DeltaTime = (bd.Time > 0.0) and (current_time - bd.Time) or (1.0 / 60.0)
    bd.Time = current_time

    ImGui_ImplGMOD_UpdateMouseData(io, platform_io)
    ImGui_ImplGMOD_UpdateMouseCursor(io, platform_io)
end

--- @param bd ImGui_ImplGMOD_Data
local function ImGui_ImplGMOD_BackupRenderState(bd)
    bd.OldClippingEnabled = render.EnableClipping(false)
    bd.OldFogMode = render.GetFogMode()
end

--- @param bd ImGui_ImplGMOD_Data
local function ImGui_ImplGMOD_SetupRenderState(bd)
    -- Preserve the caller's viewport and projection, including render-target offsets
    render.CullMode(MATERIAL_CULLMODE_NONE)
    render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
    render.FogMode(MATERIAL_FOG_NONE)
    render.SetStencilEnable(false)
    render.EnableClipping(false)
    render.SetScissorRect(0, 0, 0, 0, false)
    render.SetMaterial(g_EngineMaterial)
    bd.CurrentSampler = TEXFILTER.LINEAR
end

--- @param bd ImGui_ImplGMOD_Data
local function ImGui_ImplGMOD_RestoreRenderState(bd)
    render.SetScissorRect(0, 0, 0, 0, false)
    render.CullMode(MATERIAL_CULLMODE_CCW)
    render.OverrideBlend(false)
    render.FogMode(bd.OldFogMode)
    render.SetStencilEnable(false)
    render.EnableClipping(bd.OldClippingEnabled)
end

local bitAnd, bitRShift = bit.band, bit.rshift
local meshPosition = mesh.Position
local meshTexCoord = mesh.TexCoord
local meshColor    = mesh.Color
local meshAdvVtx   = mesh.AdvanceVertex

local function u32ToRGBA(col)
    return bitAnd(bitRShift(col, 0), 0xFF), bitAnd(bitRShift(col, 8), 0xFF), bitAnd(bitRShift(col, 16), 0xFF), bitAnd(bitRShift(col, 24), 0xFF)
end

local function meshVtx(vtx)
    meshPosition(vtx[1][1], vtx[1][2], 0)
    meshTexCoord(0, vtx[2][1], vtx[2][2])
    meshColor(u32ToRGBA(vtx[3]))
    meshAdvVtx()
end

-- GMod dynamic meshes are limited to 32768 vertices and indices
local MAX_MESH_INDEX_COUNT = 32768
local MAX_MESH_TRIANGLE_ELEM_COUNT = math.floor(MAX_MESH_INDEX_COUNT / 3) * 3
local MAX_MESH_QUAD_COUNT = math.floor(MAX_MESH_INDEX_COUNT / 6)
-- Amortize additional mesh.Begin()/End() calls
local MIN_MESH_QUAD_RUN = 16

-- Submit an index range as triangle-list chunks.
local function _DrawIndexedTriangles(idx_data, vtx_data, pcmd, elem_start, elem_count)
    local idx_offset = pcmd.IdxOffset
    local vtx_offset = pcmd.VtxOffset
    local elem_end = elem_start + elem_count
    for chunk_start = elem_start, elem_end - 1, MAX_MESH_TRIANGLE_ELEM_COUNT do
        local chunk_count = math.min(elem_end - chunk_start, MAX_MESH_TRIANGLE_ELEM_COUNT)
        mesh.Begin(MATERIAL_TRIANGLES, chunk_count / 3)
        for i = chunk_start, chunk_start + chunk_count - 1, 3 do
            meshVtx(vtx_data[vtx_offset + idx_data[idx_offset + 1 + i]])
            meshVtx(vtx_data[vtx_offset + idx_data[idx_offset + 2 + i]])
            meshVtx(vtx_data[vtx_offset + idx_data[idx_offset + 3 + i]])
        end
        mesh.End()
    end
end

-- Submit canonical `a, b, c, a, c, d` pairs as four-vertex quad chunks.
local function _DrawIndexedQuads(idx_data, vtx_data, pcmd, elem_start, quad_count)
    local idx_offset = pcmd.IdxOffset
    local vtx_offset = pcmd.VtxOffset
    for chunk_start = 0, quad_count - 1, MAX_MESH_QUAD_COUNT do
        local chunk_count = math.min(quad_count - chunk_start, MAX_MESH_QUAD_COUNT)
        mesh.Begin(MATERIAL_QUADS, chunk_count)
        for quad = chunk_start, chunk_start + chunk_count - 1 do
            local idx_base = idx_offset + elem_start + quad * 6
            meshVtx(vtx_data[vtx_offset + idx_data[idx_base + 1]])
            meshVtx(vtx_data[vtx_offset + idx_data[idx_base + 2]])
            meshVtx(vtx_data[vtx_offset + idx_data[idx_base + 3]])
            meshVtx(vtx_data[vtx_offset + idx_data[idx_base + 6]])
        end
        mesh.End()
    end
end

local function _CountIndexedQuadRun(idx_data, idx_offset, elem_start, elem_end)
    local elem = elem_start
    while elem + 5 < elem_end do
        local idx_base = idx_offset + elem
        if idx_data[idx_base + 1] ~= idx_data[idx_base + 4] or idx_data[idx_base + 3] ~= idx_data[idx_base + 5] then
            break
        end
        elem = elem + 6
    end
    return (elem - elem_start) / 6
end

-- Route index ranges through triangles or quads to reduce Lua-to-C vertex submission calls.
-- Each quad submits 4 instead of 6 vertices, saving 8 mesh calls: 2 vertices * (Position + TexCoord + Color + AdvanceVertex).
local function DrawIndexed(idx_data, vtx_data, pcmd)
    if pcmd.ElemCount < MIN_MESH_QUAD_RUN * 6 then
        _DrawIndexedTriangles(idx_data, vtx_data, pcmd, 0, pcmd.ElemCount)
        return
    end

    local idx_off, elem, elem_end = pcmd.IdxOffset, 0, pcmd.ElemCount
    local quad_count = _CountIndexedQuadRun(idx_data, idx_off, elem, elem_end)
    while elem < elem_end do
        if quad_count >= MIN_MESH_QUAD_RUN then
            _DrawIndexedQuads(idx_data, vtx_data, pcmd, elem, quad_count)
            elem = elem + quad_count * 6
            quad_count = _CountIndexedQuadRun(idx_data, idx_off, elem, elem_end)
        else
            local triangle_start = elem
            repeat
                elem = elem + (quad_count > 0 and quad_count * 6 or 3)
                quad_count = _CountIndexedQuadRun(idx_data, idx_off, elem, elem_end)
            until elem >= elem_end or quad_count >= MIN_MESH_QUAD_RUN
            _DrawIndexedTriangles(idx_data, vtx_data, pcmd, triangle_start, elem - triangle_start)
        end
    end
end

-- NOTE FOR THIS ALTERNATIVE, SLOWER RENDERER:
--  - Driver failures may go undetected.
--  - Imaging result byte-exact with mesh in tested Windows x64/Proton cases; other configurations remain unverified
--  - Requires affine model transforms; temporarily carries vertex attributes in model registers c58-c60
--  - Build <name>_vs2x.hlsl and <name>_ps2x.hlsl with SCell555/ShaderCompile -ver 20b /O 3 and native d3dcompiler_47.
--    Wine's builtin compiler ignored register assignments in testing.
if RENDERER_USE_DRAWPOLY then
    --[[
    // Vertex shader
    // Reconstruct per-vertex UV/color from the model registers before hardware interpolation
    float4 V0 : register(c58);
    float4 V1 : register(c59);
    float4 V2 : register(c60);
    float4x4 ViewProj : register(c8);
    struct VS_INPUT { float3 pos : POSITION; float2 uv : TEXCOORD0; };
    struct VS_OUTPUT { float4 pos : POSITION; float2 uv : TEXCOORD0; float4 col : COLOR0; };
    float4 Decode(float2 packed) {
        float2 high = floor(packed / 256.0);
        float2 low = packed - high * 256.0;
        // Split the quotient to match UNORM8 conversion instead of one rounded reciprocal multiply
        float4 bytes = float4(low.x, high.x, low.y, high.y);
        float4 highPart = floor(bytes * (65536.0 / 255.0)) / 65536.0;
        float4 remainder = bytes - highPart * 255.0;
        return highPart + remainder * (1.0 / 255.0);
    }
    VS_OUTPUT main(VS_INPUT v) {
        VS_OUTPUT o;
        o.pos = mul(float4(v.pos.xy, v.uv.x, 1), ViewProj);
        float3 w = float3(v.uv.y < 0.5 ? 1 : 0, (v.uv.y >= 0.5 && v.uv.y < 1.5) ? 1 : 0, v.uv.y >= 1.5 ? 1 : 0);
        // One-hot dot products avoid selector arithmetic perturbing the original attributes
        o.uv = float2(dot(float3(V0.x, V1.x, V2.x), w), dot(float3(V0.y, V1.y, V2.y), w));
        float4 a = Decode(V0.zw), b = Decode(V1.zw), c = Decode(V2.zw);
        o.col = float4(dot(float3(a.r, b.r, c.r), w), dot(float3(a.g, b.g, c.g), w), dot(float3(a.b, b.b, c.b), w), dot(float3(a.a, b.a, c.a), w));
        return o;
    }
    // Pixel shader
    // Consume interpolated UV/color and match UnlitGeneric's alpha modulation
    sampler BASETEXTURE : register(s0);
    float4 Controls : register(c0);
    struct PS_INPUT { float2 uv : TEXCOORD0; float4 col : COLOR0; };
    float4 main(PS_INPUT frag) : COLOR {
        float4 texel = tex2D(BASETEXTURE, frag.uv);
        // Keep the enable uniform: a literal 1 folds away the stock rounding behavior
        float alpha = lerp(texel.a, texel.a * frag.col.a, Controls.x);
        return float4(texel.rgb * frag.col.rgb, alpha);
    }
    ]]
    -- First 12 hex digits of the compiled .vcs SHA-256 avoid stale mounted/cached shader versions
    local DRAWPOLY_VXS_NAME = "imgui_drawpoly_8411682c9297_vs20"
    local DRAWPOLY_PXS_NAME = "imgui_drawpoly_381f2d49c219_ps20b"
    local DRAWPOLY_SHADER_GMA =
        "R01BRAMAAAAAAAAAAAAAAAAAAAAAAER5bmFtaWMgbW9kZWwgbWF0cml4IGF0dHJpYnV0ZXMAe30AaW1ndWktbHVhAAEAAAAB" ..
        "AAAAc2hhZGVycy9meGMvaW1ndWlfZHJhd3BvbHlfODQxMTY4MmM5Mjk3X3ZzMjAudmNzAEMCAAAAAAAA7WsmXgIAAABzaGFk" ..
        "ZXJzL2Z4Yy9pbWd1aV9kcmF3cG9seV8zODFmMmQ0OWMyMTlfcHMyMGIudmNzABwBAAAAAAAAT752wgAAAAAGAAAAAQAAAAEA" ..
        "AAAAAAAAAAAAAAIAAAC7dzzEAAAAADAAAAD/////QwIAAAAAAAALAgBATFpNQfwEAAD6AQAAXQAAAAEAAGi7XZyFv1u+q2vQ" ..
        "uuxJ00wR+kWhTFaPkIbKEIuUY1eYPiDtGidWvGhEOprGfImj+DKleOwuz2xOhrPZOWVvlfGJn1b/M7vl2rVw9jdV+a6K3A4f" ..
        "IZGtX7aykpRZAkSM4FO3E2gW0VfcjhsQKR796HiDTsnPdaNHOwMdAdHQUujnNy6hKezR3jtKWXueMlYAQV9GYPXXqSyNGECX" ..
        "YtT4GzISOA024K7NnsrterxJhyIwq+nV8Uyru3WcSmqA6kEmFfBo7fW3erkud3p1uaGmE1C3KSGyCg8Dt7bJbz0Oz1Ypf282" ..
        "GMnPXh3wGf3uVyVcxCA+PH/qWK5M6oCyLF/LP0Vc+l4kxNIwUh7hBBjTeermuOHuPQ39hIB2dwLNIULZ/VobIDZs0u4m7DOl" ..
        "a28cg2zRxRVOvbvRVUcjAkWQst7/WPzd1Z8PysKTW1KBr2Z0oUoxyXORIXXgv3mo8RpHN8kteBgbXuVyyBpqMoCW3f/ma7qj" ..
        "KpuZoqSM6JK+jfxluAfybxlNsM2uxoBTFcqLE67tEJrPsBEs5qNqNQZZ1syw9G452A1q3+X23lPSNTNF6Ispm/wXnXQPlS31" ..
        "Aoc/F3hFezPJvsuS8FaIcH+oDBrg2VEQ5XiE0wNjrkbeVEBshs1Ea9MsTTJe+ijt8AsbowiKXWmqLiZAAP////8GAAAAAQAA" ..
        "AAEAAAAAAAAAAAAAAAIAAAD6r+CyAAAAADAAAAD/////HAEAAAAAAADkAABATFpNQTwBAADTAAAAXQAAAAEAAGiLXfwFQSd5" ..
        "7seXk1rpUw5pQpe+Z8gmNlcSWNvrJwOT/yaZ5sbwqMGDwSYmPhDUL9b4Pub5m/cijYhEewNS1ac4b/r7f/DyMuiwvAhAObaE" ..
        "3f6oMsBMeDt4ombBHpHEZAAKLIQ1Jfe4pRDqdEvsW1tL185VdU9Y0UvoRWba3OV9tZUF8qSIfYUgtxwb6pytxyRWJJ8ZQy9i" ..
        "oTVMN5xq6hCU4BaqXVZyx1SF5v79I9C/NhK2uqpKrpD56hQFEQr0KBdHI8O9RPzi7Gslx0M++gAA/////8PgTvc="

    local err
    local pxs_path = "shaders/fxc/" .. DRAWPOLY_PXS_NAME .. ".vcs"
    local vxs_path = "shaders/fxc/" .. DRAWPOLY_VXS_NAME .. ".vcs"
    if not file.Exists(pxs_path, "GAME") or not file.Exists(vxs_path, "GAME") then
        local archive_path = "imgui_shaders/" .. DRAWPOLY_VXS_NAME .. "_" .. DRAWPOLY_PXS_NAME .. ".gma"
        file.CreateDir("imgui_shaders")
        if not file.Write(archive_path, util.Base64Decode(DRAWPOLY_SHADER_GMA)) then
            err = "Unable to write the embedded DrawPoly shader archive"
        elseif not game.MountGMA("data/" .. archive_path) or not file.Exists(pxs_path, "GAME") or not file.Exists(vxs_path, "GAME") then
            err = "Unable to mount the embedded DrawPoly shader archive"
        end
    end
    if err ~= nil then
        ErrorNoHalt(err .. "\n")
        goto __UNAVAILABLE__
    end

    local poly_mat = CreateMaterial(GMOD_MaterialName(g_InstanceId) .. "_drawpoly", "screenspace_general", {
        ["$pixshader"   ] = DRAWPOLY_PXS_NAME,
        ["$vertexshader"] = DRAWPOLY_VXS_NAME,
        ["$basetexture" ] = "error",
        ["$vertextransform"] = 1,
        ["$ignorez"] = 1,
        ["$cull"   ] = 0,
        ["$alphablend"] = 1,
        ["$writealpha"] = 1,
        ["$writedepth"] = 0,
        ["$linearwrite"           ] = 1,
        ["$linearread_basetexture"] = 1,
        ["$c0_x"] = 1 -- Vertex alpha enable
    })
    if poly_mat:IsError() then
        err = "Unable to create the DrawPoly shader material"
        ErrorNoHalt(err .. "\n")
        goto __UNAVAILABLE__
    end

    local params = Matrix()
    local poly_verts = {
        { x = 0, y = 0, u = 0, v = 0 },
        { x = 0, y = 0, u = 0, v = 1 },
        { x = 0, y = 0, u = 0, v = 2 }
    }

    --- @param idx_data ImDrawIdx[]
    --- @param vtx_data ImDrawVert[]
    --- @param pcmd     ImDrawCmd
    function DrawIndexed(idx_data, vtx_data, pcmd)
        local caller = cam.GetModelMatrix()
        local m11, m12, m14 = caller:GetField(1, 1), caller:GetField(1, 2), caller:GetField(1, 4)
        local m21, m22, m24 = caller:GetField(2, 1), caller:GetField(2, 2), caller:GetField(2, 4)
        local m31, m32, m34 = caller:GetField(3, 1), caller:GetField(3, 2), caller:GetField(3, 4)
        local paint = surface.GetPanelPaintState()
        local old_color = surface.GetDrawColor()
        local old_alpha = surface.GetAlphaMultiplier()
        local old_clipping = DisableClipping(true)
        surface.SetAlphaMultiplier(1)
        surface.SetDrawColor(255, 255, 255, 255)

        poly_mat:SetTexture("$basetexture", g_EngineMaterial:GetTexture("$basetexture"))
        surface.SetMaterial(poly_mat)
        for elem = 0, pcmd.ElemCount - 1, 3 do
            local v0 = vtx_data[pcmd.VtxOffset + idx_data[pcmd.IdxOffset + elem + 1]]
            local v1 = vtx_data[pcmd.VtxOffset + idx_data[pcmd.IdxOffset + elem + 2]]
            local v2 = vtx_data[pcmd.VtxOffset + idx_data[pcmd.IdxOffset + elem + 3]]
            -- Apply the real model transform before replacing it with attributes
            -- DrawPoly carries world XY in position, world Z in U and the vertex selector in V
            for n = 1, 3 do
                local v = n == 1 and v0 or n == 2 and v1 or v2
                local x, y = v[1][1], v[1][2]
                poly_verts[n].x = m11 * x + m12 * y + m14 - paint.translate_x
                poly_verts[n].y = m21 * x + m22 * y + m24 - paint.translate_y
                poly_verts[n].u = m31 * x + m32 * y + m34
            end
            -- Matrix rows carry UV plus two exact 16-bit packed RGBA values
            params:SetUnpacked(
                v0[2][1], v0[2][2], bit.band(v0[3], 0xFFFF), bit.rshift(v0[3], 16),
                v1[2][1], v1[2][2], bit.band(v1[3], 0xFFFF), bit.rshift(v1[3], 16),
                v2[2][1], v2[2][2], bit.band(v2[3], 0xFFFF), bit.rshift(v2[3], 16),
                0, 0, 0, 1
            )
            cam.PushModelMatrix(params, false)
            surface.DrawPoly(poly_verts)
            cam.PopModelMatrix()
        end

        DisableClipping(old_clipping)
        surface.SetDrawColor(old_color)
        surface.SetAlphaMultiplier(old_alpha)
        surface.SetMaterial(g_EngineMaterial)
        render.SetMaterial(g_EngineMaterial)
    end

    :: __UNAVAILABLE__ ::
end

local ImGui_ImplGMOD_SetScissorRect do
    local mat_stencil = Material("vgui/white")
    local stencil_ref = 0

    function ImGui_ImplGMOD_SetScissorRect(clip_rect, reset_reference)
        if reset_reference then
            stencil_ref = 0
        end

        if not STENCIL_CLIPPING then
            -- Scissors use render-target pixels, unaffected by model/view transforms
            if clip_rect then
                render.SetScissorRect(clip_rect[1], clip_rect[2], clip_rect[3], clip_rect[4], true)
            else
                render.SetScissorRect(0, 0, 0, 0, false)
            end
            return
        end

        render.SetStencilEnable(clip_rect ~= nil)
        if not clip_rect then
            return
        end

        stencil_ref = stencil_ref % 255 + 1
        render.SetStencilWriteMask(0xFF)
        render.SetStencilTestMask(0xFF)
        if stencil_ref == 1 then
            render.ClearStencil()
        end
        render.SetStencilReferenceValue(stencil_ref)
        render.SetStencilCompareFunction(STENCIL_NEVER)
        render.SetStencilFailOperation(STENCIL_REPLACE)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)

        -- Stencil-fail writes the mask without touching color or depth
        render.SetMaterial(mat_stencil)
        mesh.Begin(MATERIAL_QUADS, 1)
        meshPosition(clip_rect[1], clip_rect[2], 0) meshAdvVtx()
        meshPosition(clip_rect[3], clip_rect[2], 0) meshAdvVtx()
        meshPosition(clip_rect[3], clip_rect[4], 0) meshAdvVtx()
        meshPosition(clip_rect[1], clip_rect[4], 0) meshAdvVtx()
        mesh.End()
        render.SetMaterial(g_EngineMaterial)

        render.SetStencilCompareFunction(STENCIL_EQUAL)
        render.SetStencilFailOperation(STENCIL_KEEP)
    end
end

function ImGui_ImplGMOD_RenderDrawData(draw_data)
    local bd = ImGui_ImplGMOD_GetBackendData() --[[@as ImGui_ImplGMOD_Data]]

    if (draw_data.DisplaySize.x <= 0.0 or draw_data.DisplaySize.y <= 0.0) then
        return
    end

    if (draw_data.Textures ~= nil) then
        for _, tex in draw_data.Textures:iter() do
            if (tex.Status ~= ImTextureStatus.OK) then
                ImGui_ImplGMOD_UpdateTexture(tex)
            end
        end
    end

    ImGui_ImplGMOD_BackupRenderState(bd)
    ImGui_ImplGMOD_SetupRenderState(bd)
    ImGui_ImplGMOD_SetScissorRect(nil, true)

    local idx_data, vtx_data
    for _, draw_list in draw_data.CmdLists:iter() do
        idx_data = draw_list.IdxBuffer.Data; vtx_data = draw_list.VtxBuffer.Data

        for _, pcmd in draw_list.CmdBuffer:iter() do
            if pcmd.UserCallback ~= nil then
                -- Refresh restored filters for callback draws
                ImGui_ImplGMOD_SamplerResetWorkaround()
                if pcmd.UserCallback == ImGui_ImplGMOD_DrawCallback_ResetRenderState then
                    ImGui_ImplGMOD_SetupRenderState(bd)
                else
                    pcmd.UserCallback(draw_list, pcmd)
                    -- External draws may overwrite stencil contents or reuse our reference values
                    ImGui_ImplGMOD_SetScissorRect(nil, true)
                end
            elseif pcmd.ElemCount > 0 then
                if pcmd.ClipRect.z <= pcmd.ClipRect.x or pcmd.ClipRect.w <= pcmd.ClipRect.y then
                    continue
                end

                ImGui_ImplGMOD_SetScissorRect(pcmd.ClipRect)

                local tex_id = pcmd:GetTexID()
                g_EngineMaterial:SetTexture("$basetexture", bd.Textures[tex_id])

                render.PushFilterMin(bd.CurrentSampler)
                render.PushFilterMag(bd.CurrentSampler)

                -- Apply current filter
                ImGui_ImplGMOD_SamplerResetWorkaround()
                DrawIndexed(idx_data, vtx_data, pcmd)

                render.PopFilterMin()
                render.PopFilterMag()

                ImGui_ImplGMOD_SetScissorRect(nil)
            end
        end
    end

    -- Refresh restored filters for subsequent external draws
    ImGui_ImplGMOD_SamplerResetWorkaround()
    ImGui_ImplGMOD_RestoreRenderState(bd)
end

--- Register a caller-owned texture; use ImTextureRef(tex_id) with Image/ImageButton/AddImage.
--- Registration lasts until RemoveTexture() or shutdown of the registering backend
--- @param texture ITexture
--- @return ImTextureID
local function ImGui_ImplGMOD_AddTexture(texture)
    local bd = ImGui_ImplGMOD_GetBackendData()
    IM_ASSERT(bd ~= nil, "Backend must be initialized before registering textures")
    IM_ASSERT(type(texture) == "ITexture", "Expected ITexture")

    local tex_id = g_NextUserTextureID
    g_NextUserTextureID = g_NextUserTextureID - 1
    bd.Textures[tex_id] = texture
    bd.UserTextures[tex_id] = true
    return tex_id
end

--- Unregister only after all draw data referencing this ID has been rendered.
--- Does not destroy or recycle the caller-owned texture
--- @param tex_id ImTextureID
local function ImGui_ImplGMOD_RemoveTexture(tex_id)
    local bd = ImGui_ImplGMOD_GetBackendData()
    IM_ASSERT(bd ~= nil, "Backend must be initialized before unregistering textures")
    IM_ASSERT(bd.UserTextures[tex_id], "Texture is not registered with this backend")
    bd.Textures[tex_id] = nil
    bd.UserTextures[tex_id] = nil
end

-- Currently there's no way to destroy a `ITexture` unless you disconnect
--- @param tex ImTextureData
local function ImGui_ImplGMOD_DestroyTexture(tex)
    local backend_tex = tex.BackendUserData

    if (backend_tex) then
        IM_ASSERT(backend_tex.Handle == tex.TexID)

        local bd = ImGui_ImplGMOD_GetBackendData()
        bd.TextureInUseMarkers[tex.TexID] = false -- Mark the `ITexture` as not in-use

        tex:SetTexID(ImTextureID_Invalid)
        tex.BackendUserData = nil
    end

    tex:SetStatus(ImTextureStatus.Destroyed)
end

--- @param bd          ImGui_ImplGMOD_Data
--- @param backend_tex ImGui_ImplGMOD_Texture
--- @param tex         ImTextureData
local function CreateEngineResource(bd, backend_tex, tex)
    backend_tex.Width = tex.Width
    backend_tex.Height = tex.Height

    local rt
    for idx = #bd.TextureInUseMarkers, 1, -1 do
        rt = bd.Textures[idx]
        if bd.TextureInUseMarkers[idx] == false and rt:Width() == backend_tex.Width and rt:Height() == backend_tex.Height then
            bd.TextureInUseMarkers[idx] = true
            backend_tex.Handle = idx
            return rt
        end
    end

    local i = #bd.Textures + 1
    --- @diagnostic disable-next-line
    rt = GetRenderTargetEx(GMOD_TextureName(g_InstanceId, i), backend_tex.Width, backend_tex.Height, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, 0, 0, IMAGE_FORMAT_RGBA8888)
    bd.Textures[i] = rt
    bd.TextureInUseMarkers[i] = true
    backend_tex.Handle = i

    return rt
end

-- Uses RLE to reduce render calls in most cases, since we don't have efficient ITexture pixel upload APIs yet.
--- @param tex     ImTextureData
--- @param start_x int
--- @param start_y int
--- @param w       int
local function UploadPixelDataRowToTexture(tex, start_x, start_y, w)
    local row, row_base = tex:GetPixelsAt(start_x, start_y)
    local x_end = start_x + w

    local prev_w, prev_h = ScrW(), ScrH()

    local x = start_x
    while x < x_end do
        local x_off = x - start_x
        local pixel_off = x_off * 4
        local a = row[row_base + pixel_off + 3]

        if a <= 0 then
            x = x + 1
            continue -- The dest texture region should be blank already, so it's safe to skip alpha=0 draws
        end

        local r = row[row_base + pixel_off + 0]
        local g = row[row_base + pixel_off + 1]
        local b = row[row_base + pixel_off + 2]

        local run_len = 1
        while x + run_len < x_end do
            local next_off = (x_off + run_len) * 4
            local a_next = row[row_base + next_off + 3]
            if a_next <= 0 then
                break
            end

            if     (r ~= row[row_base + next_off + 0])
                or (g ~= row[row_base + next_off + 1])
                or (b ~= row[row_base + next_off + 2])
                or (a ~= a_next) then

                break
            end

            run_len = run_len + 1
        end

        render.SetViewPort(x, start_y, run_len, 1)
        render.Clear(r, g, b, a) -- Set pixels in the restricted region

        x = x + run_len
    end

    render.SetViewPort(0, 0, prev_w, prev_h)
end

--- @param tex ImTextureData
function ImGui_ImplGMOD_UpdateTexture(tex)
    local bd = ImGui_ImplGMOD_GetBackendData() --[[@as ImGui_ImplGMOD_Data]]

    if tex.Status == ImTextureStatus.WantCreate then
        IM_ASSERT(tex.TexID == ImTextureID_Invalid and tex.BackendUserData == nil)
        IM_ASSERT(tex.Format == ImTextureFormat.RGBA32)

        local backend_tex = ImGui_ImplGMOD_Texture()

        local render_target = CreateEngineResource(bd, backend_tex, tex)
        backend_tex.RenderTarget = render_target

        render.PushRenderTarget(render_target)

        -- https://wiki.facepunch.com/gmod/render.PushRenderTarget
        -- This is probably a hack to use proper alpha channel with RTs
        render.OverrideAlphaWriteEnable(true, true)
        render.ClearDepth()
        render.Clear(0, 0, 0, 0)

        for y = 0, tex.Height - 1 do
            UploadPixelDataRowToTexture(tex, 0, y, tex.Width)
        end

        render.OverrideAlphaWriteEnable(false, false)

        render.PopRenderTarget()

        tex:SetTexID(backend_tex.Handle)
        tex.BackendUserData = backend_tex

        tex:SetStatus(ImTextureStatus.OK)
    elseif tex.Status == ImTextureStatus.WantUpdates then
        local backend_tex = tex.BackendUserData
        IM_ASSERT(tex.Format == ImTextureFormat.RGBA32)

        render.PushRenderTarget(backend_tex.RenderTarget)

        render.OverrideAlphaWriteEnable(true, true)
        render.ClearDepth()

        for _, r in tex.Updates:iter() do
            for y = r.y, r.y + r.h - 1 do
                UploadPixelDataRowToTexture(tex, r.x, y, r.w)
            end
        end

        render.OverrideAlphaWriteEnable(false, false)
        render.PopRenderTarget()

        tex:SetStatus(ImTextureStatus.OK)
    elseif tex.Status == ImTextureStatus.WantDestroy then
        ImGui_ImplGMOD_DestroyTexture(tex)
    end
end

return {
    InstallCallbacks = ImGui_ImplGMOD_InstallCallbacks,
    RestoreCallbacks = ImGui_ImplGMOD_RestoreCallbacks,

    GetBackendData = ImGui_ImplGMOD_GetBackendData,
    Init           = ImGui_ImplGMOD_Init,
    Shutdown       = ImGui_ImplGMOD_Shutdown,
    NewFrame       = ImGui_ImplGMOD_NewFrame,
    RenderDrawData = ImGui_ImplGMOD_RenderDrawData,

    AddTexture     = ImGui_ImplGMOD_AddTexture,
    RemoveTexture  = ImGui_ImplGMOD_RemoveTexture
}
