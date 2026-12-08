--- ImGui Sincerely WIP
-- (Demo Code)

-- NOTE: Make sure to use fields with different names inside `static`!

local IM_MIN = math.min
local IM_MAX = math.max
local function IM_CLAMP(V, MN, MX) return (V < MN) and MN or (V > MX) and MX or V end

--- @param desc string
local function HelpMarker(desc)
    ImGui.TextDisabled("(?)")
    if ImGui.BeginItemTooltip() then
        ImGui.PushTextWrapPos(ImGui.GetFontSize() * 35.0)
        ImGui.TextUnformatted(desc)
        ImGui.PopTextWrapPos()
        ImGui.EndTooltip()
    end
end
-- TODO: ImColor helpers?

--- @class ImGuiDemoWindowData

--- @return ImGuiDemoWindowData
--- @nodiscard
local function ImGuiDemoWindowData()
    return {
        ShowAppCustomRendering = false,
        ShowAppImageViewer = false,
        ShowAppFullscreen = false,
        ShowAppLongText = false,

        ShowMetrics = false,
        ShowStyleEditor = false,

        LiveEditOverride = false,
        LiveEditFlags = ImGuiItemFlags.LiveEditOnInputText,
    }
end

--- @class ExampleImageViewerData

--- @return ExampleImageViewerData
--- @nodiscard
local function ExampleImageViewerData()
    return {
        ImageBgColor = IM_COL32(100, 100, 100, 255),
        GridColor    = IM_COL32(255, 255, 255, 100),
        GridEnabled  = true,
        ViewReset    = true,
        ViewOffset   = ImVec2(0, 0),
        Zoom         = 10.0,
        ZoomMin      = 1.0,
        ZoomMax      = 10000.0
    }
end

--- @param data ExampleImageViewerData
local function ExampleImageViewer_DrawOptions(data)
    ImGui.SetNextItemShortcut(ImGuiKey.G, ImGuiInputFlags.Tooltip)
    _, data.GridEnabled = ImGui.Checkbox("Grid", data.GridEnabled)
    ImGui.SameLine()
    ImGui.SetNextItemWidth(ImGui.GetFontSize() * 10.0)
    local zoom_100 = data.Zoom * 100.0
    local changed
    zoom_100, changed = ImGui.DragFloat("##Zoom", zoom_100, 5.0, data.ZoomMin * 100.0, data.ZoomMax * 100.0, "%.0f%%", ImGuiSliderFlags.AlwaysClamp)
    if changed then
        data.Zoom = zoom_100 / 100.0
    end
end

--- @param data          ExampleImageViewerData
--- @param canvas_size   ImVec2
--- @param image_tex_ref ImTextureRef
--- @param image_w       int
--- @param image_h       int
local function ExampleImageViewer_DrawCanvas(data, canvas_size, image_tex_ref, image_w, image_h)
    local io = ImGui.GetIO()
    local platform_io = ImGui.GetPlatformIO()
    local draw_list = ImGui.GetWindowDrawList()
    IM_ASSERT(canvas_size.x >= 0.0 and canvas_size.y >= 0.0)

    ImGui.InvisibleButton("##Canvas", canvas_size)
    local canvas_min = ImGui.GetItemRectMin()
    local canvas_max = ImGui.GetItemRectMax()

    if data.ViewReset then
        data.ViewOffset = ImVec2((canvas_size.x * 0.5 / data.Zoom) - 0.5, (canvas_size.y * 0.5 / data.Zoom) - 0.5)
    end
    data.ViewReset = false

    if ImGui.SetItemKeyOwner(ImGuiKey.MouseWheelY) then
        if io.MouseWheel ~= 0.0 then
            data.Zoom = IM_CLAMP(data.Zoom * (1.0 + io.MouseWheel * 0.10), data.ZoomMin, data.ZoomMax)
        end
    end
    local zoom = data.Zoom
    if ImGui.IsItemActive() and ImGui.IsMouseDragging(0) then
        data.ViewOffset.x = data.ViewOffset.x - io.MouseDelta.x / zoom
        data.ViewOffset.y = data.ViewOffset.y - io.MouseDelta.y / zoom
    end

    local image_min = ImVec2(); local image_max = ImVec2()
    image_min.x = math.floor((canvas_min.x - (data.ViewOffset.x * zoom)) + (canvas_size.x * 0.5))
    image_min.y = math.floor((canvas_min.y - (data.ViewOffset.y * zoom)) + (canvas_size.y * 0.5))
    image_max.x = math.floor(image_min.x + image_w * zoom)
    image_max.y = math.floor(image_min.y + image_h * zoom)

    draw_list:AddRect(ImVec2(canvas_min.x - 1.0, canvas_min.y - 1.0), ImVec2(canvas_max.x + 1.0, canvas_max.y + 1.0), IM_COL32(255, 255, 255, 255))
    draw_list:PushClipRect(canvas_min, canvas_max, true)
    draw_list:AddRectFilled(image_min, image_max, data.ImageBgColor)
    if platform_io.DrawCallback_SetSamplerNearest ~= nil then
        draw_list:AddCallback(platform_io.DrawCallback_SetSamplerNearest)
    end
    draw_list:AddImage(image_tex_ref, image_min, image_max)
    if platform_io.DrawCallback_SetSamplerLinear ~= nil then
        draw_list:AddCallback(ImGui.GetPlatformIO().DrawCallback_SetSamplerLinear)
    end

    if data.GridEnabled and zoom > 6.0 then
        local step = zoom
        for px = math.floor((canvas_min.x - image_min.x) / step), math.floor((canvas_max.x - image_min.x) / step) do
            draw_list:AddLineV(image_min.x + px * step, canvas_min.y, canvas_max.y, data.GridColor, 1.0)
        end
        for py = math.floor((canvas_min.y - image_min.y) / step), math.floor((canvas_max.y - image_min.y) / step) do
            draw_list:AddLineH(canvas_min.x, canvas_max.x, image_min.y + py * step, data.GridColor, 1.0)
        end
    end
    draw_list:PopClipRect()
end

local function ShowExampleMenuFile()
    ImGui.MenuItem("(demo menu)", nil, false, false)
    if ImGui.MenuItem("New") then end
    if ImGui.MenuItem("Open", "Ctrl+O") then end
    if ImGui.BeginMenu("Open Recent") then
        ImGui.MenuItem("fish_hat.c")
        ImGui.MenuItem("fish_hat.inl")
        ImGui.MenuItem("fish_hat.h")
        if ImGui.BeginMenu("More..") then
            ImGui.MenuItem("Hello")
            ImGui.MenuItem("Sailor")
            if ImGui.BeginMenu("Recurse..") then
                ShowExampleMenuFile()
                ImGui.EndMenu()
            end
            ImGui.EndMenu()
        end
        ImGui.EndMenu()
    end
    if ImGui.MenuItem("Save", "Ctrl+S") then end
    if ImGui.MenuItem("Save As..") then end
end

local function DemoWindowMenuBar(demo_data)
    if ImGui.BeginMenuBar() then
        if ImGui.BeginMenu("Menu") then
            ShowExampleMenuFile()
            ImGui.EndMenu()
        end
        if ImGui.BeginMenu("Examples") then
            ImGui.SeparatorText("Concepts")
            _, demo_data.ShowAppCustomRendering = ImGui.MenuItem("Custom rendering", nil, demo_data.ShowAppCustomRendering)
            _, demo_data.ShowAppImageViewer = ImGui.MenuItem("Image viewer", nil, demo_data.ShowAppImageViewer)
            _, demo_data.ShowAppFullscreen = ImGui.MenuItem("Fullscreen window", nil, demo_data.ShowAppFullscreen)
            _, demo_data.ShowAppLongText = ImGui.MenuItem("Long text display", nil, demo_data.ShowAppLongText)

            ImGui.EndMenu()
        end
        if ImGui.BeginMenu("Tools") then

local has_debug_tools = false
if not IMGUI_DISABLE_DEBUG_TOOLS then
    has_debug_tools = true
end

            _, demo_data.ShowMetrics = ImGui.MenuItem("Metrics/Debugger", nil, demo_data.ShowMetrics, has_debug_tools)
            _, demo_data.ShowStyleEditor = ImGui.MenuItem("Style Editor", nil, demo_data.ShowStyleEditor)

            ImGui.EndMenu()
        end

        ImGui.EndMenuBar()
    end
end

local DemoWindowWidgetsBasic
do

local static = {}

local clicked = 0
local checked = true
local radio_v = 0

local col0 = ImVec4(0, 0, 0, 1)
local col1 = ImVec4(0, 0, 0, 1)
local col2 = ImVec4(0, 0, 0, 1)
local col3 = ImVec4(1, 1, 1, 1)

local counter = 0

local str0 = {string.byte("Hello, World!", 1, 13)}
table.insert(str0, 0)

local str1 = {}
str1[1] = 0

local hint0 = {string.byte("enter text here", 1, 15)}
table.insert(hint0, 0)

local vec4a = { 0.10, 0.20, 0.30, 0.44 }

local Element = { Fire = 1, Earth = 2, Air = 3, Water = 4, COUNT = 5 }
local elems_names = { "Fire", "Earth", "Air", "Water" }

function DemoWindowWidgetsBasic()
    if ImGui.TreeNode("Basic") then
        ImGui.SeparatorText("General")

        if ImGui.Button("Button") then
            clicked = clicked + 1
        end

        if clicked % 2 ~= 0 then
            ImGui.SameLine()
            ImGui.Text("Thanks for clicking me!")
        end

        _, check = ImGui.Checkbox("checkbox", check)

        _, radio_v = ImGui.RadioButton("radio a", radio_v, 0) ImGui.SameLine()
        _, radio_v = ImGui.RadioButton("radio b", radio_v, 1) ImGui.SameLine()
        _, radio_v = ImGui.RadioButton("radio c", radio_v, 2)

        ImGui.AlignTextToFramePadding()
        ImGui.TextLinkOpenURL("Hyperlink", "https://github.com/GrayWolf64/imgui-lua")

        for i = 1, 7 do
            if i > 1 then
                ImGui.SameLine()
            end
            ImGui.PushID(i)

            col0.x, col0.y, col0.z = ImGui.ColorConvertHSVtoRGB(i / 7.0, 0.6, 0.6)
            col1.x, col1.y, col1.z = ImGui.ColorConvertHSVtoRGB(i / 7.0, 0.7, 0.7)
            col2.x, col2.y, col2.z = ImGui.ColorConvertHSVtoRGB(i / 7.0, 0.8, 0.8)
            ImGui.PushStyleColor(ImGuiCol.Button, col0)
            ImGui.PushStyleColor(ImGuiCol.ButtonHovered, col1)
            ImGui.PushStyleColor(ImGuiCol.ButtonActive, col2)
            ImGui.PushStyleColor(ImGuiCol.Text, col3)

            ImGui.Button("Click")

            ImGui.PopStyleColor(4)
            ImGui.PopID()
        end

        -- Use AlignTextToFramePadding() to align text baseline to the baseline of framed widgets elements
        -- (otherwise a Text+SameLine+Button sequence will have the text a little too high by default!)
        -- See 'Demo->Layout->Text Baseline Alignment' for details.
        ImGui.AlignTextToFramePadding()
        ImGui.Text("Hold to repeat:")
        ImGui.SameLine()

        -- Arrow buttons with Repeater
        local spacing = ImGui.GetStyle().ItemInnerSpacing.x
        ImGui.PushItemFlag(ImGuiItemFlags.ButtonRepeat, true)
        if ImGui.ArrowButton("##left", ImGuiDir.Left) then counter = counter - 1 end
        ImGui.SameLine(0.0, spacing)
        if ImGui.ArrowButton("##right", ImGuiDir.Right) then counter = counter + 1 end
        ImGui.PopItemFlag()
        ImGui.SameLine()
        ImGui.Text("%d", counter)

        ImGui.Button("Tooltip")
        ImGui.SetItemTooltip("I am a tooltip")

        ImGui.LabelText("label", "Value")

        ImGui.SeparatorText("Inputs")

        do
            ImGui.InputText("input text", str0, 128)

            ImGui.InputTextWithHint("input text (w/ hint)", hint0, str1, 128)

            if not static.i0 then static.i0 = 233 end
            static.i0 = ImGui.InputInt("input int", static.i0)

            if not static.f0 then static.f0 = 0.001 end
            static.f0 = ImGui.InputFloat("input float", static.f0, 0.01, 1.0)

            if not static.d0 then static.d0 = 999999.00000001 end
            static.d0 = ImGui.InputDouble("input double", static.d0, 0.01, 1.0, "%.8f")
            -- TODO:

            ImGui.InputFloat3("input float3", vec4a)
        end

        ImGui.SeparatorText("Drags")

        do
            if not static.i1 then static.i1 = 50  end
            if not static.i2 then static.i2 = 42  end
            if not static.i3 then static.i3 = 128 end
            static.i1 = ImGui.DragInt("drag int", static.i1, 1)
            static.i2 = ImGui.DragInt("drag int 0..100", static.i2, 1, 0, 100, "%d%%", ImGuiSliderFlags.AlwaysClamp)
            static.i3 = ImGui.DragInt("drag int wrap 100..200", static.i3, 1, 100, 200, "%d", ImGuiSliderFlags.WrapAround)

            if not static.f1 then static.f1 = 1.00   end
            if not static.f2 then static.f2 = 0.0067 end
            static.f1 = ImGui.DragFloat("drag float", static.f1, 0.005)
            static.f2 = ImGui.DragFloat("drag small float", static.f2, 0.0001, 0.0, 0.0, "%.06f ns")
        end

        ImGui.SeparatorText("Sliders")

        do
            if not static.f01 then static.f01 = 0.123 end
            if not static.f02 then static.f02 = 0.0   end
            static.f01 = ImGui.SliderFloat("slider float", static.f01, 0.0, 1.0, "ratio = %.3f")
            static.f02 = ImGui.SliderFloat("slider float (log)", static.f02, -10.0, 10.0, "%.4f", ImGuiSliderFlags.Logarithmic)

            if not static.angle then static.angle = 0.0 end
            static.angle = ImGui.SliderAngle("slider angle", static.angle)

            if not static.elem then static.elem = Element.Fire end
            local elem_name = (static.elem >= 1 and static.elem < Element.COUNT) and elems_names[static.elem] or "Unknown"
            static.elem = ImGui.SliderInt("slider enum", static.elem, 1, Element.COUNT - 1, elem_name)
        end

        ImGui.TreePop()
    end
end

end

local function DemoWindowWidgetsBullets()
    if ImGui.TreeNode("Bullets") then
        ImGui.BulletText("Bullet point 1")
        ImGui.BulletText("Bullet point 2\nOn multiple lines")
        if ImGui.TreeNode("Tree node") then
            ImGui.BulletText("Another bullet point")
            ImGui.TreePop()
        end
        ImGui.Bullet() ImGui.Text("Bullet point 3 (two calls)")
        ImGui.Bullet() ImGui.SmallButton("Button")
        ImGui.TreePop()
    end
end

local DemoWindowWidgetsColorAndPickers
do

local color = {114.0 / 255.0, 144.0 / 255.0, 154.0 / 255.0, 200.0 / 255.0}
local base_flags = ImGuiColorEditFlags.None

local ref_color = false
local ref_color_v = {1.0, 0.0, 1.0, 0.5}
local picker_mode = 0
local display_mode = 0
local color_picker_flags = ImGuiColorEditFlags.AlphaBar
local picker_mode_names = {"Auto/Current", "ImGuiColorEditFlags.PickerHueBar", "ImGuiColorEditFlags.PickerHueWheel"}
local display_mode_names = {"Auto/Current", "ImGuiColorEditFlags.NoInputs", "ImGuiColorEditFlags.DisplayRGB", "ImGuiColorEditFlags.DisplayHSV", "ImGuiColorEditFlags.DisplayHex"}

function DemoWindowWidgetsColorAndPickers()
    if ImGui.TreeNode("Color/Picker Widgets") then
        ImGui.SeparatorText("Options")

        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.NoAlpha", base_flags, ImGuiColorEditFlags.NoAlpha)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.AlphaOpaque", base_flags, ImGuiColorEditFlags.AlphaOpaque)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.AlphaNoBg", base_flags, ImGuiColorEditFlags.AlphaNoBg)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.AlphaPreviewHalf", base_flags, ImGuiColorEditFlags.AlphaPreviewHalf)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.NoOptions", base_flags, ImGuiColorEditFlags.NoOptions)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.NoDragDrop", base_flags, ImGuiColorEditFlags.NoDragDrop)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.NoColorMarkers", base_flags, ImGuiColorEditFlags.NoColorMarkers)
        _, base_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.HDR", base_flags, ImGuiColorEditFlags.HDR)

        ImGui.SeparatorText("Inline color editor")
        ImGui.Text("Color widget:")
        ImGui.ColorEdit3("MyColor##1", color, base_flags)

        ImGui.Text("Color widget HSV with Alpha:")
        ImGui.ColorEdit4("MyColor##2", color, bit.bor(ImGuiColorEditFlags.DisplayHSV, base_flags))

        ImGui.Text("Color widget with Float Display:")
        ImGui.ColorEdit4("MyColor##2f", color, bit.bor(ImGuiColorEditFlags.Float, base_flags))

        ImGui.Text("Color button with Picker:")
        ImGui.ColorEdit4("MyColor##3", color, bit.bor(ImGuiColorEditFlags.NoInputs, ImGuiColorEditFlags.NoLabel, base_flags))

        -- TODO:

        ImGui.SeparatorText("Color picker")

        ImGui.PushID("Color picker")
        _, color_picker_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.NoAlpha", color_picker_flags, ImGuiColorEditFlags.NoAlpha)
        _, color_picker_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.AlphaBar", color_picker_flags, ImGuiColorEditFlags.AlphaBar)
        _, color_picker_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.NoSidePreview", color_picker_flags, ImGuiColorEditFlags.NoSidePreview)

        if bit.band(color_picker_flags, ImGuiColorEditFlags.NoSidePreview) ~= 0 then
            ImGui.SameLine()
            _, ref_color = ImGui.Checkbox("With Ref Color", ref_color)
            if ref_color then
                ImGui.SameLine()
                ImGui.ColorEdit4("##RefColor", ref_color_v, bit.bor(ImGuiColorEditFlags.NoInputs, base_flags))
            end
        end
        _, color_picker_flags = ImGui.CheckboxFlags("ImGuiColorEditFlags.PickerNoRotate", color_picker_flags, ImGuiColorEditFlags.PickerNoRotate)

        if ImGui.BeginCombo("Picker Mode", picker_mode_names[picker_mode + 1], ImGuiComboFlags.None) then
            for mode_idx, mode_name in ipairs(picker_mode_names) do
                local pressed = ImGui.Selectable(mode_name, mode_idx == picker_mode + 1)
                if pressed then
                    picker_mode = mode_idx - 1
                end
            end
            ImGui.EndCombo()
        end

        if ImGui.BeginCombo("Display Mode", display_mode_names[display_mode + 1], ImGuiComboFlags.None) then
            for mode_idx, mode_name in ipairs(display_mode_names) do
                local pressed = ImGui.Selectable(mode_name, mode_idx == display_mode + 1)
                if pressed then
                    display_mode = mode_idx - 1
                end
            end
            ImGui.EndCombo()
        end

        local flags = bit.bor(base_flags, color_picker_flags)
        if picker_mode == 1 then flags = bit.bor(flags, ImGuiColorEditFlags.PickerHueBar) end
        if picker_mode == 2 then flags = bit.bor(flags, ImGuiColorEditFlags.PickerHueWheel) end
        if display_mode == 1 then flags = bit.bor(flags, ImGuiColorEditFlags.NoInputs) end   -- Disable all RGB/HSV/Hex displays
        if display_mode == 2 then flags = bit.bor(flags, ImGuiColorEditFlags.DisplayRGB) end -- Override display mode
        if display_mode == 3 then flags = bit.bor(flags, ImGuiColorEditFlags.DisplayHSV) end
        if display_mode == 4 then flags = bit.bor(flags, ImGuiColorEditFlags.DisplayHex) end

        ImGui.ColorPicker4("MyColor##4", color, flags, ref_color and ref_color_v or nil)

        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsImages do

local pressed_count = 0

local image_viewer = ExampleImageViewerData()

function DemoWindowWidgetsImages()
    if ImGui.TreeNode("Images") then
        ImGui.TextWrapped(
            "Below we are displaying the font texture (which is the only texture we have access to in this demo). " ..
            "Use the 'ImTextureID' type as storage to pass pointers or identifier to your own texture data. " ..
            "Hover the texture for a zoomed view!"
        )

        -- Grab the current texture identifier used by the font atlas
        local io = ImGui.GetIO()

        local atlas = io.Fonts
        local my_tex_id = atlas.TexRef
        local my_tex_w = atlas.TexData.Width
        local my_tex_h = atlas.TexData.Height
        ImGui.Text("%.0fx%.0f", my_tex_w, my_tex_h)

        ImGui.SeparatorText("Image()/ImageWithBg() function")
        local uv_min = ImVec2(0.0, 0.0)
        local uv_max = ImVec2(1.0, 1.0)
        ImGui.PushStyleVar(ImGuiStyleVar.ImageBorderSize, IM_MAX(1.0, ImGui.GetStyle().ImageBorderSize))
        ImGui.ImageWithBg(my_tex_id, ImVec2(my_tex_w, my_tex_h), uv_min, uv_max, ImVec4(0.0, 0.0, 0.0, 1.0))
        ImGui.PopStyleVar()

        -- Fancy widget
        ImGui.SeparatorText("Interactive Image Viewer")

        local canvas_size = ImVec2(ImGui.GetContentRegionAvail().x, my_tex_h * 2.0)
        ExampleImageViewer_DrawOptions(image_viewer)
        ExampleImageViewer_DrawCanvas(image_viewer, canvas_size, my_tex_id, my_tex_w, my_tex_h)

        ImGui.SeparatorText("Textured Buttons")

        ImGui.TextWrapped("And now some textured buttons..")
        for i = 1, 8 do
            -- UV coordinates are often (0.0f, 0.0f) and (1.0f, 1.0f) to display an entire textures.
            -- Here are trying to display only a 32x32 pixels area of the texture, hence the UV computation.
            ImGui.PushID(i)
            if i > 1 then
                ImGui.PushStyleVar(ImGuiStyleVar.FramePadding, ImVec2(i, i))
            end

            local size = ImVec2(32.0, 32.0) -- Size of the image we want to make visible
            local uv0 = ImVec2(0.0, 0.0) -- UV coordinates for lower-left
            local uv1 = ImVec2(32.0 / my_tex_w, 32.0 / my_tex_h) -- UV coordinates for (32,32) in our texture
            local bg_col = ImVec4(0.0, 0.0, 0.0, 1.0) -- Black background
            local tint_col = ImVec4(1.0, 1.0, 1.0, 1.0) -- No tint

            if ImGui.ImageButton("", my_tex_id, size, uv0, uv1, bg_col, tint_col) then
                pressed_count = pressed_count + 1
            end

            if i > 1 then
                ImGui.PopStyleVar()
            end

            ImGui.PopID()
            ImGui.SameLine()
        end

        ImGui.NewLine()
        ImGui.Text("Pressed %d times.", pressed_count)

        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsLiveEdit do

local str = { 0 }
local i = 0
local f = 0.0

function DemoWindowWidgetsLiveEdit(demo_data)
    if ImGui.TreeNode("Live Edit Flags") then
        ImGui.TextWrapped("Select whether to apply keyboard edits to backing variables _while_ typing.")

        _, demo_data.LiveEditOverride = ImGui.Checkbox("Override Live Edit Flags in Demo Window", demo_data.LiveEditOverride)
        if not demo_data.LiveEditOverride then
            demo_data.LiveEditFlags = ImGui.GetItemFlags()
        end

        ImGui.BeginDisabled(not demo_data.LiveEditOverride)
        ImGui.Indent()
        _, demo_data.LiveEditFlags = ImGui.CheckboxFlags("ImGuiItemFlags.LiveEditOnInputText", demo_data.LiveEditFlags, ImGuiItemFlags.LiveEditOnInputText)
        _, demo_data.LiveEditFlags = ImGui.CheckboxFlags("ImGuiItemFlags.LiveEditOnInputScalar", demo_data.LiveEditFlags, ImGuiItemFlags.LiveEditOnInputScalar)
        ImGui.Unindent()
        ImGui.EndDisabled()

        ImGui.Text("Try typing '123' and seeing effect on backing value:")
        ImGui.InputText("str", str, 32)
        ImGui.Text("Backing value: \"%s\"", ImBuf2Str(str))
        i = ImGui.InputInt("int", i, 0, 0)
        ImGui.Text("Backing value: %d", i)
        f = ImGui.SliderFloat("float", f, 0.0, 100.0)
        ImGui.Text("Backing value: %f", f)

        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsMixedValues do

local use_liveedit = false
local items = { 12.0, 0.0, 0.0 }

function DemoWindowWidgetsMixedValues()
    if ImGui.TreeNode("Mixed Values") then
        local item_ref = 1
        local is_mixed = items[item_ref] ~= items[2] or items[item_ref] ~= items[3]
        _, use_liveedit = ImGui.Checkbox("ImGuiItemFlags.LiveEditOnInput", use_liveedit)

        ImGui.SeparatorText("Scalar/Text Widgets")
        ImGui.PushItemFlag(ImGuiItemFlags.LiveEditOnInput, use_liveedit)
        ImGui.PushItemFlag(ImGuiItemFlags.MixedValue, is_mixed)
        local edited, changed
        items[item_ref], changed = ImGui.DragFloat("DragFloat", items[item_ref])
        edited = changed
        items[item_ref], changed = ImGui.SliderFloat("SliderFloat", items[item_ref], 0.0, 100.0)
        edited = edited or changed
        items[item_ref], changed = ImGui.InputFloat("InputFloat", items[item_ref], 1.0)
        edited = edited or changed
        if edited then
            for i = 1, 3 do
                if i ~= item_ref then
                    items[i] = items[item_ref]
                end
            end
        end
        ImGui.PopItemFlag()

        ImGui.Text("Underlying data:")
        items[1] = ImGui.InputFloat("item 0 (ref)", items[1])
        items[2] = ImGui.InputFloat("item 1", items[2])
        items[3] = ImGui.InputFloat("item 2", items[3])
        ImGui.PopItemFlag()

        ImGui.SeparatorText("Others Widgets")
        ImGui.Text("(note: edits are not applied in this demo)")
        local b_on, b_off = true, false
        _, b_on = ImGui.Checkbox("Checkbox On", b_on)
        _, b_off = ImGui.Checkbox("Checkbox Off", b_off)
        ImGui.PushItemFlag(ImGuiItemFlags.MixedValue, true)
        _, b_off = ImGui.Checkbox("Checkbox Mixed", b_off)
        ImGui.RadioButtonEx("RadioButton Mixed", true)
        ImGui.SameLine()
        ImGui.RadioButtonEx("RadioButton Mixed##2", true)
        local color = { 0.5, 0.5, 0.5, 0.5 }
        ImGui.ColorEdit4("ColorEdit4", color)
        ImGui.PopItemFlag()

        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsPlotting
do

local animate = true
local arr = { 0.6, 0.1, 1.0, 0.5, 0.92, 0.1, 0.2 }

local values_sz = 90
local values = {} for i = 1, values_sz do values[i] = 0 end
local values_offset = 0
local refresh_time = 0.0
local phase = 0.0

function DemoWindowWidgetsPlotting()
    if ImGui.TreeNode("Plotting") then
        _, animate = ImGui.Checkbox("Animate", animate)

        local plot_sz = ImVec2(0.0, ImGui.GetFrameHeight() * 4.0)

        -- Plot as lines and plot as histogram
        ImGui.PlotLines("Frame Times", arr, nil, #arr)
        ImGui.PlotHistogram("Histogram", arr, nil, #arr, 0, nil, 0.0, 1.0, plot_sz)

        if not animate or refresh_time == 0.0 then
            refresh_time = ImGui.GetTime()
        end
        while refresh_time < ImGui.GetTime() do -- Create data at fixed 60 Hz rate for the demo
            values[values_offset + 1] = math.cos(phase)
            values_offset = (values_offset + 1) % values_sz
            phase = phase + 0.10 * values_offset
            refresh_time = refresh_time + 1.0 / 60.0
        end

        -- Plots can display overlay texts
        -- (in this example, we will display an average value)
        do
            local average = 0.0
            for i = 1, values_sz do
                average = average + values[i]
            end
            average = average / values_sz
            local overlay = string.format("avg %f", average)
            ImGui.PlotLines("Lines", values, nil, values_sz, values_offset, overlay, -1.0, 1.0, plot_sz)
        end

        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsProgressBars do

local progress_accum = 0.0
local progress_dir = 1.0

function DemoWindowWidgetsProgressBars()
    if ImGui.TreeNode("Progress Bars") then
        -- Animate a simple progress bar
        progress_accum = progress_accum + progress_dir * 0.4 * ImGui.GetIO().DeltaTime
        if progress_accum >= 1.1 then
            progress_accum = 1.1
            progress_dir = progress_dir * -1.0
        end

        if progress_accum <= -0.1 then
            progress_accum = -0.1
            progress_dir = progress_dir * -1.0
        end

        local progress = IM_CLAMP(progress_accum, 0.0, 1.0)

        -- Typically we would use ImVec2(-1.0,0.0) or ImVec2(-math.huge,0.0) to use all available width,
        -- or ImVec2(width,0.0) for a specified width. ImVec2(0.0,0.0) uses ItemWidth
        ImGui.ProgressBar(progress, ImVec2(0.0, 0.0))
        ImGui.SameLine(0.0, ImGui.GetStyle().ItemInnerSpacing.x)
        ImGui.Text("Progress Bar")

        local buf = string.format("%d/%d", math.floor(progress * 1753), 1753)
        ImGui.ProgressBar(progress, ImVec2(0.0, 0.0), buf)

        -- Pass an animated negative value, e.g. -1.0 * ImGui.GetTime() is the recommended value
        -- Adjust the factor if you want to adjust the animation speed
        ImGui.ProgressBar(-1.0 * ImGui.GetTime(), ImVec2(0.0, 0.0), "Searching..")
        ImGui.SameLine(0.0, ImGui.GetStyle().ItemInnerSpacing.x)
        ImGui.Text("Indeterminate")

        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsTabs
do

local function EditTabBarFittingPolicyFlags(flags)
    if bit.band(flags, ImGuiTabBarFlags.FittingPolicyMask_) == 0 then
        flags = bit.bor(flags, ImGuiTabBarFlags.FittingPolicyDefault_)
    end
    local changed
    changed, flags = ImGui.CheckboxFlags("ImGuiTabBarFlags.FittingPolicyMixed", flags, ImGuiTabBarFlags.FittingPolicyMixed)
    if changed then
        flags = bit.band(flags, bit.bnot(bit.bxor(ImGuiTabBarFlags.FittingPolicyMask_, ImGuiTabBarFlags.FittingPolicyMixed)))
    end
    changed, flags = ImGui.CheckboxFlags("ImGuiTabBarFlags.FittingPolicyShrink", flags, ImGuiTabBarFlags.FittingPolicyShrink)
    if changed then
        flags = bit.band(flags, bit.bnot(bit.bxor(ImGuiTabBarFlags.FittingPolicyMask_, ImGuiTabBarFlags.FittingPolicyShrink)))
    end
    changed, flags = ImGui.CheckboxFlags("ImGuiTabBarFlags.FittingPolicyScroll", flags, ImGuiTabBarFlags.FittingPolicyScroll)
    if changed then
        flags = bit.band(flags, bit.bnot(bit.bxor(ImGuiTabBarFlags.FittingPolicyMask_, ImGuiTabBarFlags.FittingPolicyScroll)))
    end
    return flags
end

local tab_bar_flags_advanced = ImGuiTabBarFlags.Reorderable
local names = { "Artichoke", "Beetroot", "Celery", "Daikon" }
local opened = { true, true, true, true }
local active_tabs = ImVector()
local next_tab_id = 0
local show_leading_button = true
local show_trailing_button = true
local show_leading_trailing_tabs = false
local tab_bar_flags_buttons = bit.bor(ImGuiTabBarFlags.AutoSelectNewTabs, ImGuiTabBarFlags.Reorderable, ImGuiTabBarFlags.FittingPolicyMixed)

function DemoWindowWidgetsTabs()
    if ImGui.TreeNode("Tabs") then
        if ImGui.TreeNode("Basic") then
            local tab_bar_flags = ImGuiTabBarFlags.None
            if ImGui.BeginTabBar("MyTabBar", tab_bar_flags) then
                local contents_visible
                _, contents_visible = ImGui.BeginTabItem("Avocado")
                if contents_visible then
                    ImGui.Text("This is the Avocado tab!\nblah blah blah blah blah")
                    ImGui.EndTabItem()
                end
                _, contents_visible = ImGui.BeginTabItem("Broccoli")
                if contents_visible then
                    ImGui.Text("This is the Broccoli tab!\nblah blah blah blah blah")
                    ImGui.EndTabItem()
                end
                _, contents_visible = ImGui.BeginTabItem("Cucumber")
                if contents_visible then
                    ImGui.Text("This is the Cucumber tab!\nblah blah blah blah blah")
                    ImGui.EndTabItem()
                end
                ImGui.EndTabBar()
            end
            ImGui.Separator()
            ImGui.TreePop()
        end

        if ImGui.TreeNode("Advanced & Close Button") then
            _, tab_bar_flags_advanced = ImGui.CheckboxFlags("ImGuiTabBarFlags.Reorderable", tab_bar_flags_advanced, ImGuiTabBarFlags.Reorderable)
            _, tab_bar_flags_advanced = ImGui.CheckboxFlags("ImGuiTabBarFlags.AutoSelectNewTabs", tab_bar_flags_advanced, ImGuiTabBarFlags.AutoSelectNewTabs)
            _, tab_bar_flags_advanced = ImGui.CheckboxFlags("ImGuiTabBarFlags.TabListPopupButton", tab_bar_flags_advanced, ImGuiTabBarFlags.TabListPopupButton)
            _, tab_bar_flags_advanced = ImGui.CheckboxFlags("ImGuiTabBarFlags.NoCloseWithMiddleMouseButton", tab_bar_flags_advanced, ImGuiTabBarFlags.NoCloseWithMiddleMouseButton)
            _, tab_bar_flags_advanced = ImGui.CheckboxFlags("ImGuiTabBarFlags.DrawSelectedOverline", tab_bar_flags_advanced, ImGuiTabBarFlags.DrawSelectedOverline)
            tab_bar_flags_advanced = EditTabBarFittingPolicyFlags(tab_bar_flags_advanced)

            ImGui.AlignTextToFramePadding()
            ImGui.Text("Opened:")
            for n = 1, #opened do
                ImGui.SameLine()
                _, opened[n] = ImGui.Checkbox(names[n], opened[n])
            end

            if ImGui.BeginTabBar("MyTabBar", tab_bar_flags_advanced) then
                for n = 1, #opened do
                    if opened[n] then
                        local contents_visible
                        opened[n], contents_visible = ImGui.BeginTabItem(names[n], opened[n], ImGuiTabItemFlags.None)
                        if contents_visible then
                            ImGui.Text("This is the %s tab!", names[n])
                            if bit.band(n - 1, 1) ~= 0 then
                                ImGui.Text("I am an odd tab.")
                            end
                            ImGui.EndTabItem()
                        end
                    end
                end
                ImGui.EndTabBar()
            end
            ImGui.Separator()
            ImGui.TreePop()
        end

        if ImGui.TreeNode("TabItemButton & Leading/Trailing flags") then
            if next_tab_id == 0 then
                for i = 0, 2 do
                    active_tabs:push_back(next_tab_id)
                    next_tab_id = next_tab_id + 1
                end
            end

            _, show_leading_button = ImGui.Checkbox("Show Leading TabItemButton()", show_leading_button)
            _, show_trailing_button = ImGui.Checkbox("Show Trailing TabItemButton()", show_trailing_button)
            _, show_leading_trailing_tabs = ImGui.Checkbox("Show Leading+Trailing TabItem()", show_leading_trailing_tabs)
            tab_bar_flags_buttons = EditTabBarFittingPolicyFlags(tab_bar_flags_buttons)

            if ImGui.BeginTabBar("MyTabBar", tab_bar_flags_buttons) then
                if show_leading_button then
                    if ImGui.TabItemButton("?", bit.bor(ImGuiTabItemFlags.Leading, ImGuiTabItemFlags.NoTooltip)) then
                        ImGui.OpenPopup("MyHelpMenu")
                    end
                end
                if ImGui.BeginPopup("MyHelpMenu") then
                    ImGui.Selectable("Hello!")
                    ImGui.EndPopup()
                end

                if show_leading_trailing_tabs then
                    local contents_visible
                    _, contents_visible = ImGui.BeginTabItem("Leading", nil, ImGuiTabItemFlags.Leading)
                    if contents_visible then ImGui.EndTabItem() end
                    _, contents_visible = ImGui.BeginTabItem("Trailing", nil, ImGuiTabItemFlags.Trailing)
                    if contents_visible then ImGui.EndTabItem() end
                end

                if show_trailing_button then
                    if ImGui.TabItemButton("+", bit.bor(ImGuiTabItemFlags.Trailing, ImGuiTabItemFlags.NoTooltip)) then
                        active_tabs:push_back(next_tab_id)
                        next_tab_id = next_tab_id + 1
                    end
                end

                local n = 1
                while n <= active_tabs.Size do
                    local open = true
                    local name = string.format("%04d", active_tabs.Data[n])
                    local contents_visible
                    open, contents_visible = ImGui.BeginTabItem(name, open, ImGuiTabItemFlags.None)
                    if contents_visible then
                        ImGui.Text("This is the %s tab!", name)
                        ImGui.EndTabItem()
                    end
                    if not open then
                        active_tabs:erase(n)
                    else
                        n = n + 1
                    end
                end
                ImGui.EndTabBar()
            end
            ImGui.Separator()
            ImGui.TreePop()
        end
        ImGui.TreePop()
    end
end

end

local DemoWindowWidgetsVerticalSliders do

local int_value = 0
local values = { 0.0, 0.60, 0.35, 0.9, 0.70, 0.20, 0.0 }
local values2 = { 0.20, 0.80, 0.40, 0.25 }

local col0 = ImVec4(0, 0, 0, 1)
local col1 = ImVec4(0, 0, 0, 1)
local col2 = ImVec4(0, 0, 0, 1)
local col3 = ImVec4(0, 0, 0, 1)
local col4 = ImVec4(0, 0, 0, 1)

function DemoWindowWidgetsVerticalSliders()
    if ImGui.TreeNode("Vertical Sliders") then
        local style = ImGui.GetStyle()
        local slider_sz = ImVec2(ImGui.GetFrameHeight(), ImGui.GetFrameHeight() * 9)

        ImGui.PushStyleVarX(ImGuiStyleVar.ItemSpacing, math.floor(style.ItemSpacing.x * 0.5))
        ImGui.PushStyleVar(ImGuiStyleVar.FrameRounding, math.floor(slider_sz.x * 0.25))
        ImGui.PushStyleVar(ImGuiStyleVar.GrabRounding, math.floor(slider_sz.x * 0.25))
        local spacing = style.ItemSpacing.x

        int_value = ImGui.VSliderInt("##int", slider_sz, int_value, 0, 5)
        ImGui.SameLine()

        ImGui.PushID("set1")
        for i = 1, 7 do
            if i > 1 then ImGui.SameLine() end
            ImGui.PushID(i)
            local hue = (i - 1) / 7.0
            col0.x, col0.y, col0.z = ImGui.ColorConvertHSVtoRGB(hue, 0.5, 0.5)
            col1.x, col1.y, col1.z = ImGui.ColorConvertHSVtoRGB(hue, 0.6, 0.5)
            col2.x, col2.y, col2.z = ImGui.ColorConvertHSVtoRGB(hue, 0.7, 0.5)
            col3.x, col3.y, col3.z = ImGui.ColorConvertHSVtoRGB(hue, 0.8, 0.7)
            col4.x, col4.y, col4.z = ImGui.ColorConvertHSVtoRGB(hue, 0.9, 0.9)
            ImGui.PushStyleColor(ImGuiCol.FrameBg, col0)
            ImGui.PushStyleColor(ImGuiCol.FrameBgHovered, col1)
            ImGui.PushStyleColor(ImGuiCol.FrameBgActive, col2)
            ImGui.PushStyleColor(ImGuiCol.SliderGrab, col3)
            ImGui.PushStyleColor(ImGuiCol.SliderGrabActive, col4)
            values[i] = ImGui.VSliderFloat("##v", slider_sz, values[i], 0.0, 1.0, "")
            if ImGui.IsItemActive() or ImGui.IsItemHovered() then
                ImGui.SetTooltip("%.3f", values[i])
            end
            ImGui.PopStyleColor(5)
            ImGui.PopID()
        end
        ImGui.PopID()

        ImGui.SameLine()
        ImGui.PushID("set2")
        local rows = 3
        local slider_size_small = ImVec2(slider_sz.x, math.floor((slider_sz.y - (rows - 1) * spacing) / rows))
        for nx = 1, 4 do
            if nx > 1 then ImGui.SameLine() end
            ImGui.BeginGroup()
            for ny = 1, rows do
                ImGui.PushID((nx - 1) * rows + ny)
                values2[nx] = ImGui.VSliderFloat("##v", slider_size_small, values2[nx], 0.0, 1.0, "")
                if ImGui.IsItemActive() or ImGui.IsItemHovered() then
                    ImGui.SetTooltip("%.3f", values2[nx])
                end
                ImGui.PopID()
            end
            ImGui.EndGroup()
        end
        ImGui.PopID()

        ImGui.SameLine()
        ImGui.PushID("set3")
        for i = 1, 4 do
            if i > 1 then ImGui.SameLine() end
            ImGui.PushID(i)
            ImGui.PushStyleVar(ImGuiStyleVar.GrabMinSize, slider_sz.y * 0.25)
            values[i] = ImGui.VSliderFloat("##v", ImVec2(slider_sz.x * 2.0, slider_sz.y), values[i], 0.0, 1.0, "%.2f\nsec")
            ImGui.PopStyleVar()
            ImGui.PopID()
        end
        ImGui.PopID()

        ImGui.PopStyleVar(3)

        ImGui.TreePop()
    end
end

end

local function DemoWindowWidgets(demo_data)
    if not ImGui.CollapsingHeader("Widgets") then
        return
    end

    local override_liveedit = demo_data.LiveEditOverride
    if override_liveedit then
        ImGui.PushItemFlag(ImGuiItemFlags.LiveEditOnInputText, bit.band(demo_data.LiveEditFlags, ImGuiItemFlags.LiveEditOnInputText) ~= 0)
        ImGui.PushItemFlag(ImGuiItemFlags.LiveEditOnInputScalar, bit.band(demo_data.LiveEditFlags, ImGuiItemFlags.LiveEditOnInputScalar) ~= 0)
    end

    DemoWindowWidgetsBasic()
    DemoWindowWidgetsBullets()
    DemoWindowWidgetsColorAndPickers()
    DemoWindowWidgetsImages()
    DemoWindowWidgetsLiveEdit(demo_data)
    DemoWindowWidgetsMixedValues()
    DemoWindowWidgetsPlotting()
    DemoWindowWidgetsProgressBars()
    DemoWindowWidgetsTabs()
    DemoWindowWidgetsVerticalSliders()

    if override_liveedit then
        ImGui.PopItemFlag()
        ImGui.PopItemFlag()
    end
end

local function DemoWindowLayout()
    if not ImGui.CollapsingHeader("Layout & Scrolling") then
        return
    end

end

local function DemoWindowPopups()
    if not ImGui.CollapsingHeader("Popups & Modal windows") then
        return
    end

end

local DemoWindowTables do

local table_demo_state = { disable_indent = false }
local MyItemColumnID = { ID = 0, Name = 1, Action = 2, Quantity = 3, Description = 4 }

--- @class (exact) MyItem
--- @field ID       int
--- @field Name     string?
--- @field Quantity int

--- @return MyItem
local function MyItem()
    return { ID = 0, Name = nil, Quantity = 0 }
end

local s_current_sort_specs
local function MyItem_CompareWithSortSpecs(a, b)
    for n = 1, s_current_sort_specs.SpecsCount do
        local sort_spec = s_current_sort_specs.Specs[n]
        local delta = 0
        if sort_spec.ColumnUserID == MyItemColumnID.ID then
            delta = a.ID - b.ID
        elseif sort_spec.ColumnUserID == MyItemColumnID.Name or sort_spec.ColumnUserID == MyItemColumnID.Description then
            if a.Name ~= b.Name then delta = a.Name < b.Name and -1 or 1 end
        elseif sort_spec.ColumnUserID == MyItemColumnID.Quantity then
            delta = a.Quantity - b.Quantity
        else
            IM_ASSERT(false)
        end
        -- LUA: ImQsort expects a less-than predicate
        if delta > 0 then return sort_spec.SortDirection ~= ImGuiSortDirection.Ascending end
        if delta < 0 then return sort_spec.SortDirection == ImGuiSortDirection.Ascending end
    end
    return a.ID < b.ID
end

local function MyItem_SortWithSortSpecs(sort_specs, items, items_count)
    s_current_sort_specs = sort_specs
    if items_count > 1 then
        ImStd.ImQsort(items, 1, items_count, MyItem_CompareWithSortSpecs)
    end
    s_current_sort_specs = nil
end

local function PushStyleCompact()
    local style = ImGui.GetStyle()
    ImGui.PushStyleVarY(ImGuiStyleVar.FramePadding, math.floor(style.FramePadding.y * 0.60))
    ImGui.PushStyleVarY(ImGuiStyleVar.ItemSpacing, math.floor(style.ItemSpacing.y * 0.60))
end

local function PopStyleCompact()
    ImGui.PopStyleVar(2)
end

local policies = {
    { Value = ImGuiTableFlags.None, Name = "Default", Tooltip = "Use default sizing policy:\n- ImGuiTableFlags_SizingFixedFit if ScrollX is on or if host window has ImGuiWindowFlags_AlwaysAutoResize.\n- ImGuiTableFlags_SizingStretchSame otherwise." },
    { Value = ImGuiTableFlags.SizingFixedFit, Name = "ImGuiTableFlags_SizingFixedFit", Tooltip = "Columns default to _WidthFixed (if resizable) or _WidthAuto (if not resizable), matching contents width." },
    { Value = ImGuiTableFlags.SizingFixedSame, Name = "ImGuiTableFlags_SizingFixedSame", Tooltip = "Columns are all the same width, matching the maximum contents width.\nImplicitly disable ImGuiTableFlags_Resizable and enable ImGuiTableFlags_NoKeepColumnsVisible." },
    { Value = ImGuiTableFlags.SizingStretchProp, Name = "ImGuiTableFlags_SizingStretchProp", Tooltip = "Columns default to _WidthStretch with weights proportional to their widths." },
    { Value = ImGuiTableFlags.SizingStretchSame, Name = "ImGuiTableFlags_SizingStretchSame", Tooltip = "Columns default to _WidthStretch with same weights." },
}

local function EditTableSizingFlags(flags)
    local idx = 1
    while idx <= #policies and policies[idx].Value ~= bit.band(flags, ImGuiTableFlags.SizingMask_) do
        idx = idx + 1
    end
    local preview_text = idx <= #policies and string.sub(policies[idx].Name, idx > 1 and (#"ImGuiTableFlags" + 1) or 1) or ""
    if ImGui.BeginCombo("Sizing Policy", preview_text) then
        for n = 1, #policies do
            if ImGui.Selectable(policies[n].Name, idx == n) then
                flags = bit.bor(bit.band(flags, bit.bnot(ImGuiTableFlags.SizingMask_)), policies[n].Value)
            end
        end
        ImGui.EndCombo()
    end
    ImGui.SameLine()
    ImGui.TextDisabled("(?)")
    if ImGui.BeginItemTooltip() then
        ImGui.PushTextWrapPos(ImGui.GetFontSize() * 50.0)
        for m = 1, #policies do
            ImGui.Separator()
            ImGui.Text("%s:", policies[m].Name)
            ImGui.Separator()
            ImGui.SetCursorPosX(ImGui.GetCursorPosX() + ImGui.GetStyle().IndentSpacing * 0.5)
            ImGui.TextUnformatted(policies[m].Tooltip)
        end
        ImGui.PopTextWrapPos()
        ImGui.EndTooltip()
    end
    return flags
end

local function EditTableColumnsFlags(flags)
    local pressed
    pressed, flags = ImGui.CheckboxFlags("_Disabled", flags, ImGuiTableColumnFlags.Disabled); ImGui.SameLine(); HelpMarker("Master disable flag (also hide from context menu)")
    pressed, flags = ImGui.CheckboxFlags("_DefaultHide", flags, ImGuiTableColumnFlags.DefaultHide)
    pressed, flags = ImGui.CheckboxFlags("_DefaultSort", flags, ImGuiTableColumnFlags.DefaultSort)
    pressed, flags = ImGui.CheckboxFlags("_WidthStretch", flags, ImGuiTableColumnFlags.WidthStretch)
    if pressed then flags = bit.band(flags, bit.bnot(bit.bxor(ImGuiTableColumnFlags.WidthMask_, ImGuiTableColumnFlags.WidthStretch))) end
    pressed, flags = ImGui.CheckboxFlags("_WidthFixed", flags, ImGuiTableColumnFlags.WidthFixed)
    if pressed then flags = bit.band(flags, bit.bnot(bit.bxor(ImGuiTableColumnFlags.WidthMask_, ImGuiTableColumnFlags.WidthFixed))) end
    pressed, flags = ImGui.CheckboxFlags("_NoResize", flags, ImGuiTableColumnFlags.NoResize)
    pressed, flags = ImGui.CheckboxFlags("_NoReorder", flags, ImGuiTableColumnFlags.NoReorder)
    pressed, flags = ImGui.CheckboxFlags("_NoHide", flags, ImGuiTableColumnFlags.NoHide)
    pressed, flags = ImGui.CheckboxFlags("_NoClip", flags, ImGuiTableColumnFlags.NoClip)
    pressed, flags = ImGui.CheckboxFlags("_NoSort", flags, ImGuiTableColumnFlags.NoSort)
    pressed, flags = ImGui.CheckboxFlags("_NoSortAscending", flags, ImGuiTableColumnFlags.NoSortAscending)
    pressed, flags = ImGui.CheckboxFlags("_NoSortDescending", flags, ImGuiTableColumnFlags.NoSortDescending)
    pressed, flags = ImGui.CheckboxFlags("_NoHeaderLabel", flags, ImGuiTableColumnFlags.NoHeaderLabel)
    pressed, flags = ImGui.CheckboxFlags("_NoHeaderWidth", flags, ImGuiTableColumnFlags.NoHeaderWidth)
    pressed, flags = ImGui.CheckboxFlags("_PreferSortAscending", flags, ImGuiTableColumnFlags.PreferSortAscending)
    pressed, flags = ImGui.CheckboxFlags("_PreferSortDescending", flags, ImGuiTableColumnFlags.PreferSortDescending)
    pressed, flags = ImGui.CheckboxFlags("_IndentEnable", flags, ImGuiTableColumnFlags.IndentEnable); ImGui.SameLine(); HelpMarker("Default for column 1")
    pressed, flags = ImGui.CheckboxFlags("_IndentDisable", flags, ImGuiTableColumnFlags.IndentDisable); ImGui.SameLine(); HelpMarker("Default for column >1")
    pressed, flags = ImGui.CheckboxFlags("_AngledHeader", flags, ImGuiTableColumnFlags.AngledHeader)
    return flags
end

local function ShowTableColumnsStatusFlags(flags)
    local unused
    unused, flags = ImGui.CheckboxFlags("_IsEnabled", flags, ImGuiTableColumnFlags.IsEnabled)
    unused, flags = ImGui.CheckboxFlags("_IsVisible", flags, ImGuiTableColumnFlags.IsVisible)
    unused, flags = ImGui.CheckboxFlags("_IsSorted", flags, ImGuiTableColumnFlags.IsSorted)
    unused, flags = ImGui.CheckboxFlags("_IsHovered", flags, ImGuiTableColumnFlags.IsHovered)
end

local template_items_names = {
    "Banana", "Apple", "Cherry", "Watermelon", "Grapefruit", "Strawberry", "Mango",
    "Kiwi", "Orange", "Pineapple", "Blueberry", "Plum", "Coconut", "Pear", "Apricot",
}

-- Dummy file-system tree; child indices refer to the 1-based nodes array
local function DisplayNode(node, all_nodes, tree_node_flags_base)
    ImGui.TableNextRow()
    ImGui.TableNextColumn()
    local is_folder = node.ChildCount > 0
    local node_flags = tree_node_flags_base
    if node ~= all_nodes[1] then
        node_flags = bit.band(node_flags, bit.bnot(ImGuiTreeNodeFlags.LabelSpanAllColumns))
    end
    if is_folder then
        local open = ImGui.TreeNodeEx(node.Name, node_flags)
        if bit.band(node_flags, ImGuiTreeNodeFlags.LabelSpanAllColumns) == 0 then
            ImGui.TableNextColumn()
            ImGui.TextDisabled("--")
            ImGui.TableNextColumn()
            ImGui.TextUnformatted(node.Type)
        end
        if open then
            for child_n = 0, node.ChildCount - 1 do
                DisplayNode(all_nodes[node.ChildIdx + child_n], all_nodes, tree_node_flags_base)
            end
            ImGui.TreePop()
        end
    else
        ImGui.TreeNodeEx(node.Name, bit.bor(node_flags, ImGuiTreeNodeFlags.Leaf, ImGuiTreeNodeFlags.Bullet, ImGuiTreeNodeFlags.NoTreePushOnOpen))
        ImGui.TableNextColumn()
        ImGui.Text("%d", node.Size)
        ImGui.TableNextColumn()
        ImGui.TextUnformatted(node.Type)
    end
end

function DemoWindowTables()
    if not ImGui.CollapsingHeader("Tables & Columns") then return end
    local TEXT_BASE_WIDTH = ImGui.CalcTextSize("A").x
    local TEXT_BASE_HEIGHT = ImGui.GetTextLineHeightWithSpacing()
    ImGui.PushID("Tables")
    local open_action = -1
    if ImGui.Button("Expand all") then open_action = 1 end
    ImGui.SameLine()
    if ImGui.Button("Collapse all") then open_action = 0 end
    ImGui.SameLine()
    local unused
    unused, table_demo_state.disable_indent = ImGui.Checkbox("Disable tree indentation", table_demo_state.disable_indent)
    ImGui.SameLine()
    HelpMarker("Disable the indenting of tree nodes so demo tables can use the full window width.")
    ImGui.Separator()
    if table_demo_state.disable_indent then ImGui.PushStyleVar(ImGuiStyleVar.IndentSpacing, 0.0) end
    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Basic") then
        HelpMarker("Using TableNextRow() + calling TableSetColumnIndex() _before_ each cell, in a loop.")
        if ImGui.BeginTable("table1", 3) then
            for row = 0, 3 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("Row %d Column %d", row, column)
                end
            end
            ImGui.EndTable()
        end
        HelpMarker("Using TableNextRow() + calling TableNextColumn() _before_ each cell, manually.")
        if ImGui.BeginTable("table2", 3) then
            for row = 0, 3 do
                ImGui.TableNextRow()
                ImGui.TableNextColumn()
                ImGui.Text("Row %d", row)
                ImGui.TableNextColumn()
                ImGui.Text("Some contents")
                ImGui.TableNextColumn()
                ImGui.Text("123.456")
            end
            ImGui.EndTable()
        end
        HelpMarker("Only using TableNextColumn(), which tends to be convenient for tables where every cell contains " ..
            "the same type of contents.\n This is also more similar to the old NextColumn() function of the " ..
            "Columns API, and provided to facilitate the Columns->Tables API transition.")
        if ImGui.BeginTable("table3", 3) then
            for item = 0, 13 do
                ImGui.TableNextColumn()
                ImGui.Text("Item %d", item)
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Borders, background") then
        if table_demo_state.borders == nil then
            table_demo_state.borders = { flags = bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.RowBg), display_headers = false, contents_type = 0 }
        end
        local static = table_demo_state.borders
        local pressed
        PushStyleCompact()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_RowBg", static.flags, ImGuiTableFlags.RowBg)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Borders", static.flags, ImGuiTableFlags.Borders)
        ImGui.SameLine(); HelpMarker("ImGuiTableFlags_Borders\n = ImGuiTableFlags_BordersInnerV\n | ImGuiTableFlags_BordersOuterV\n | ImGuiTableFlags_BordersInnerH\n | ImGuiTableFlags_BordersOuterH")
        ImGui.Indent()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersH", static.flags, ImGuiTableFlags.BordersH)
        ImGui.Indent()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuterH", static.flags, ImGuiTableFlags.BordersOuterH)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInnerH", static.flags, ImGuiTableFlags.BordersInnerH)
        ImGui.Unindent()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersV", static.flags, ImGuiTableFlags.BordersV)
        ImGui.Indent()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuterV", static.flags, ImGuiTableFlags.BordersOuterV)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInnerV", static.flags, ImGuiTableFlags.BordersInnerV)
        ImGui.Unindent()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuter", static.flags, ImGuiTableFlags.BordersOuter)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInner", static.flags, ImGuiTableFlags.BordersInner)
        ImGui.Unindent()
        ImGui.AlignTextToFramePadding(); ImGui.Text("Cell contents:")
        ImGui.SameLine(); pressed, static.contents_type = ImGui.RadioButton("Text", static.contents_type, 0)
        ImGui.SameLine(); pressed, static.contents_type = ImGui.RadioButton("FillButton", static.contents_type, 1)
        pressed, static.display_headers = ImGui.Checkbox("Display headers", static.display_headers)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_PadOuterX", static.flags, ImGuiTableFlags.PadOuterX)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoBordersInBody", static.flags, ImGuiTableFlags.NoBordersInBody)
        ImGui.SameLine(); HelpMarker("Disable vertical borders in columns Body (borders will always appear in Headers)")
        PopStyleCompact()
        if ImGui.BeginTable("table1", 3, static.flags) then
            if static.display_headers then
                ImGui.TableSetupColumn("One")
                ImGui.TableSetupColumn("Two")
                ImGui.TableSetupColumn("Three")
                ImGui.TableHeadersRow()
            end
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    local buf = string.format("Hello %d,%d", column, row)
                    if static.contents_type == 0 then ImGui.TextUnformatted(buf)
                    elseif static.contents_type == 1 then ImGui.Button(buf, ImVec2(-FLT_MIN, 0)) end
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Resizable, stretch") then
        if table_demo_state.resizable_stretch == nil then
            table_demo_state.resizable_stretch = { flags = bit.bor(ImGuiTableFlags.SizingStretchSame, ImGuiTableFlags.Resizable, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.ContextMenuInBody) }
        end
        local static = table_demo_state.resizable_stretch
        local pressed
        PushStyleCompact()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", static.flags, ImGuiTableFlags.Resizable)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersV", static.flags, ImGuiTableFlags.BordersV)
        ImGui.SameLine(); HelpMarker("Using the _Resizable flag automatically enables the _BordersInnerV flag as well, " ..
            "this is why the resize borders are still showing when unchecking this.")
        PopStyleCompact()
        if ImGui.BeginTable("table1", 3, static.flags) then
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("Hello %d,%d", column, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Resizable, fixed") then
        HelpMarker("Using _Resizable + _SizingFixedFit flags.\n" ..
            "Fixed-width columns generally makes more sense if you want to use horizontal scrolling.\n\n" ..
            "Double-click a column border to auto-fit the column to its contents.")
        PushStyleCompact()
        if table_demo_state.resizable_fixed == nil then
            table_demo_state.resizable_fixed = { flags = bit.bor(ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.Resizable, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.ContextMenuInBody) }
        end
        local static = table_demo_state.resizable_fixed
        local pressed
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoHostExtendX", static.flags, ImGuiTableFlags.NoHostExtendX)
        PopStyleCompact()
        if ImGui.BeginTable("table1", 3, static.flags) then
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("Hello %d,%d", column, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Resizable, mixed") then
        HelpMarker("Using TableSetupColumn() to alter resizing policy on a per-column basis.\n\n" ..
            "When combining Fixed and Stretch columns, generally you only want one, maybe two trailing columns to use _WidthStretch.")
        if table_demo_state.resizable_mixed == nil then
            table_demo_state.resizable_mixed = { flags = bit.bor(ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.RowBg, ImGuiTableFlags.Borders, ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable) }
        end
        local static = table_demo_state.resizable_mixed
        if ImGui.BeginTable("table1", 3, static.flags) then
            ImGui.TableSetupColumn("AAA", ImGuiTableColumnFlags.WidthFixed)
            ImGui.TableSetupColumn("BBB", ImGuiTableColumnFlags.WidthFixed)
            ImGui.TableSetupColumn("CCC", ImGuiTableColumnFlags.WidthStretch)
            ImGui.TableHeadersRow()
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("%s %d,%d", column == 2 and "Stretch" or "Fixed", column, row)
                end
            end
            ImGui.EndTable()
        end
        if ImGui.BeginTable("table2", 6, static.flags) then
            ImGui.TableSetupColumn("AAA", ImGuiTableColumnFlags.WidthFixed)
            ImGui.TableSetupColumn("BBB", ImGuiTableColumnFlags.WidthFixed)
            ImGui.TableSetupColumn("CCC", bit.bor(ImGuiTableColumnFlags.WidthFixed, ImGuiTableColumnFlags.DefaultHide))
            ImGui.TableSetupColumn("DDD", ImGuiTableColumnFlags.WidthStretch)
            ImGui.TableSetupColumn("EEE", ImGuiTableColumnFlags.WidthStretch)
            ImGui.TableSetupColumn("FFF", bit.bor(ImGuiTableColumnFlags.WidthStretch, ImGuiTableColumnFlags.DefaultHide))
            ImGui.TableHeadersRow()
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 0, 5 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("%s %d,%d", column >= 3 and "Stretch" or "Fixed", column, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Reorderable, hideable, with headers") then
        HelpMarker("Click and drag column headers to reorder columns.\n\nRight-click on a header to open a context menu.")
        if table_demo_state.headers == nil then
            table_demo_state.headers = { flags = bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV) }
        end
        local static = table_demo_state.headers
        local pressed
        PushStyleCompact()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", static.flags, ImGuiTableFlags.Resizable)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Reorderable", static.flags, ImGuiTableFlags.Reorderable)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Hideable", static.flags, ImGuiTableFlags.Hideable)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoBordersInBody", static.flags, ImGuiTableFlags.NoBordersInBody)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoBordersInBodyUntilResize", static.flags, ImGuiTableFlags.NoBordersInBodyUntilResize)
        ImGui.SameLine(); HelpMarker("Disable vertical borders in columns Body until hovered for resize (borders will always appear in Headers)")
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_HighlightHoveredColumn", static.flags, ImGuiTableFlags.HighlightHoveredColumn)
        PopStyleCompact()
        if ImGui.BeginTable("table1", 3, static.flags) then
            ImGui.TableSetupColumn("One")
            ImGui.TableSetupColumn("Two")
            ImGui.TableSetupColumn("Three")
            ImGui.TableHeadersRow()
            for row = 0, 5 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("Hello %d,%d", column, row)
                end
            end
            ImGui.EndTable()
        end
        if ImGui.BeginTable("table2", 3, bit.bor(static.flags, ImGuiTableFlags.SizingFixedFit), ImVec2(0, 0)) then
            ImGui.TableSetupColumn("One")
            ImGui.TableSetupColumn("Two")
            ImGui.TableSetupColumn("Three")
            ImGui.TableHeadersRow()
            for row = 0, 5 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    ImGui.Text("Fixed %d,%d", column, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Padding") then
        HelpMarker("We often want outer padding activated when any using features which makes the edges of a column visible:\n" ..
            "e.g.:\n- BorderOuterV\n- any form of row selection\n" ..
            "Because of this, activating BorderOuterV sets the default to PadOuterX. " ..
            "Using PadOuterX or NoPadOuterX you can override the default.\n\n" ..
            "Actual padding values are using style.CellPadding.\n\n" ..
            "In this demo we don't show horizontal borders to emphasize how they don't affect default horizontal padding.")
        if table_demo_state.padding == nil then
            table_demo_state.padding = {
                flags1 = ImGuiTableFlags.BordersV, show_headers = false,
                flags2 = bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.RowBg),
                cell_padding = ImVec2(0, 0), show_widget_frame_bg = false, text_bufs = {}, init = true
            }
        end
        local static = table_demo_state.padding
        local pressed
        ImGui.PushID("flags1")
        PushStyleCompact()
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_PadOuterX", static.flags1, ImGuiTableFlags.PadOuterX)
        ImGui.SameLine(); HelpMarker("Enable outer-most padding (default if ImGuiTableFlags_BordersOuterV is set)")
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_NoPadOuterX", static.flags1, ImGuiTableFlags.NoPadOuterX)
        ImGui.SameLine(); HelpMarker("Disable outer-most padding (default if ImGuiTableFlags_BordersOuterV is not set)")
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_NoPadInnerX", static.flags1, ImGuiTableFlags.NoPadInnerX)
        ImGui.SameLine(); HelpMarker("Disable inner padding between columns (double inner padding if BordersOuterV is on, single inner padding if BordersOuterV is off)")
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuterV", static.flags1, ImGuiTableFlags.BordersOuterV)
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInnerV", static.flags1, ImGuiTableFlags.BordersInnerV)
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersH", static.flags1, ImGuiTableFlags.BordersH)
        pressed, static.show_headers = ImGui.Checkbox("show_headers", static.show_headers)
        PopStyleCompact()
        ImGui.PopID()
        if ImGui.BeginTable("table_padding", 3, static.flags1) then
            if static.show_headers then
                ImGui.TableSetupColumn("One")
                ImGui.TableSetupColumn("Two")
                ImGui.TableSetupColumn("Three")
                ImGui.TableHeadersRow()
            end
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 0, 2 do
                    ImGui.TableSetColumnIndex(column + 1)
                    if row == 0 then
                        ImGui.Text("Avail %.2f", ImGui.GetContentRegionAvail().x)
                    else
                        local buf = string.format("Hello %d,%d", column, row)
                        ImGui.Button(buf, ImVec2(-FLT_MIN, 0))
                    end
                end
            end
            ImGui.EndTable()
        end
        HelpMarker("Setting style.CellPadding to (0,0) or a custom value.")
        PushStyleCompact()
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_Borders", static.flags2, ImGuiTableFlags.Borders)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersH", static.flags2, ImGuiTableFlags.BordersH)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersV", static.flags2, ImGuiTableFlags.BordersV)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInner", static.flags2, ImGuiTableFlags.BordersInner)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuter", static.flags2, ImGuiTableFlags.BordersOuter)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_RowBg", static.flags2, ImGuiTableFlags.RowBg)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", static.flags2, ImGuiTableFlags.Resizable)
        pressed, static.show_widget_frame_bg = ImGui.Checkbox("show_widget_frame_bg", static.show_widget_frame_bg)
        ImGui.SliderFloat2("CellPadding", static.cell_padding, 0, 10, "%.0f")
        PopStyleCompact()
        ImGui.PushStyleVar(ImGuiStyleVar.CellPadding, static.cell_padding)
        if ImGui.BeginTable("table_padding_2", 3, static.flags2) then
            if static.show_widget_frame_bg then ImGui.PushStyleVar(ImGuiStyleVar.FrameRounding, 0)
            else ImGui.PushStyleColor(ImGuiCol.FrameBg, 0) end
            for cell = 0, 14 do
                ImGui.TableNextColumn()
                if static.init then
                    static.text_bufs[cell + 1] = ImStr2Buf("edit me", 16)
                end
                ImGui.SetNextItemWidth(-FLT_MIN)
                ImGui.PushID(cell)
                ImGui.InputText("##cell", static.text_bufs[cell + 1], 16)
                ImGui.PopID()
            end
            if static.show_widget_frame_bg then ImGui.PopStyleVar() else ImGui.PopStyleColor() end
            static.init = false
            ImGui.EndTable()
        end
        ImGui.PopStyleVar()
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Sizing policies") then
        if table_demo_state.sizing == nil then
            table_demo_state.sizing = {
                flags1 = bit.bor(ImGuiTableFlags.BordersV, ImGuiTableFlags.BordersOuterH, ImGuiTableFlags.RowBg, ImGuiTableFlags.ContextMenuInBody),
                sizing_policy_flags = { ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.SizingFixedSame, ImGuiTableFlags.SizingStretchProp, ImGuiTableFlags.SizingStretchSame },
                flags = bit.bor(ImGuiTableFlags.ScrollY, ImGuiTableFlags.Borders, ImGuiTableFlags.RowBg, ImGuiTableFlags.Resizable),
                contents_type = 0, column_count = 3, text_buf = ImStr2Buf("", 32)
            }
        end
        local static = table_demo_state.sizing
        local pressed
        PushStyleCompact()
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", static.flags1, ImGuiTableFlags.Resizable)
        pressed, static.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_NoHostExtendX", static.flags1, ImGuiTableFlags.NoHostExtendX)
        PopStyleCompact()
        for table_n = 0, 3 do
            ImGui.PushID(table_n)
            ImGui.SetNextItemWidth(TEXT_BASE_WIDTH * 30)
            static.sizing_policy_flags[table_n + 1] = EditTableSizingFlags(static.sizing_policy_flags[table_n + 1])
            if ImGui.BeginTable("table1", 3, bit.bor(static.sizing_policy_flags[table_n + 1], static.flags1)) then
                for row = 0, 2 do
                    ImGui.TableNextRow()
                    ImGui.TableNextColumn(); ImGui.Text("Oh dear")
                    ImGui.TableNextColumn(); ImGui.Text("Oh dear")
                    ImGui.TableNextColumn(); ImGui.Text("Oh dear")
                end
                ImGui.EndTable()
            end
            if ImGui.BeginTable("table2", 3, bit.bor(static.sizing_policy_flags[table_n + 1], static.flags1)) then
                for row = 0, 2 do
                    ImGui.TableNextRow()
                    ImGui.TableNextColumn(); ImGui.Text("AAAA")
                    ImGui.TableNextColumn(); ImGui.Text("BBBBBBBB")
                    ImGui.TableNextColumn(); ImGui.Text("CCCCCCCCCCCC")
                end
                ImGui.EndTable()
            end
            ImGui.PopID()
        end
        ImGui.Spacing()
        ImGui.TextUnformatted("Advanced")
        ImGui.SameLine()
        HelpMarker("This section allows you to interact and see the effect of various sizing policies " ..
            "depending on whether Scroll is enabled and the contents of your columns.")
        PushStyleCompact()
        ImGui.PushID("Advanced")
        ImGui.PushItemWidth(TEXT_BASE_WIDTH * 30)
        static.flags = EditTableSizingFlags(static.flags)
        local contents_item = ImGui.Combo("Contents", static.contents_type + 1, "Show width\0Short Text\0Long Text\0Button\0Fill Button\0InputText\0")
        static.contents_type = contents_item - 1
        if static.contents_type == 4 then
            ImGui.SameLine()
            HelpMarker("Be mindful that using right-alignment (e.g. size.x = -FLT_MIN) creates a feedback loop " ..
                "where contents width can feed into auto-column width can feed into contents width.")
        end
        static.column_count = ImGui.DragInt("Columns", static.column_count, 0.1, 1, 64, "%d", ImGuiSliderFlags.AlwaysClamp)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", static.flags, ImGuiTableFlags.Resizable)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_PreciseWidths", static.flags, ImGuiTableFlags.PreciseWidths)
        ImGui.SameLine(); HelpMarker("Disable distributing remainder width to stretched columns (width allocation on a 100-wide table with 3 columns: Without this flag: 33,33,34. With this flag: 33,33,33). With larger number of columns, resizing will appear to be less smooth.")
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollX", static.flags, ImGuiTableFlags.ScrollX)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollY", static.flags, ImGuiTableFlags.ScrollY)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoClip", static.flags, ImGuiTableFlags.NoClip)
        ImGui.PopItemWidth()
        ImGui.PopID()
        PopStyleCompact()
        if ImGui.BeginTable("table2", static.column_count, static.flags, ImVec2(0, TEXT_BASE_HEIGHT * 7)) then
            for cell = 0, 10 * static.column_count - 1 do
                ImGui.TableNextColumn()
                local column = ImGui.TableGetColumnIndex() - 1
                local row = ImGui.TableGetRowIndex()
                ImGui.PushID(cell)
                local label = string.format("Hello %d,%d", column, row)
                if static.contents_type == 1 then ImGui.TextUnformatted(label)
                elseif static.contents_type == 2 then ImGui.Text("Some %s text %d,%d\nOver two lines..", column == 0 and "long" or "longeeer", column, row)
                elseif static.contents_type == 0 then ImGui.Text("W: %.1f", ImGui.GetContentRegionAvail().x)
                elseif static.contents_type == 3 then ImGui.Button(label)
                elseif static.contents_type == 4 then ImGui.Button(label, ImVec2(-FLT_MIN, 0))
                elseif static.contents_type == 5 then
                    ImGui.SetNextItemWidth(-FLT_MIN)
                    ImGui.InputText("##", static.text_buf, 32)
                end
                ImGui.PopID()
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Vertical scrolling, with clipping") then
        HelpMarker("Here we activate ScrollY, which will create a child window container to allow hosting scrollable contents.\n\n" ..
            "We also demonstrate using ImGuiListClipper to virtualize the submission of many items.")
        if table_demo_state.vertical == nil then
            table_demo_state.vertical = { flags = bit.bor(ImGuiTableFlags.ScrollY, ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable) }
        end
        local static = table_demo_state.vertical
        local pressed
        PushStyleCompact()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollY", static.flags, ImGuiTableFlags.ScrollY)
        PopStyleCompact()
        local outer_size = ImVec2(0, TEXT_BASE_HEIGHT * 8)
        if ImGui.BeginTable("table_scrolly", 3, static.flags, outer_size) then
            ImGui.TableSetupScrollFreeze(0, 1)
            ImGui.TableSetupColumn("One", ImGuiTableColumnFlags.None)
            ImGui.TableSetupColumn("Two", ImGuiTableColumnFlags.None)
            ImGui.TableSetupColumn("Three", ImGuiTableColumnFlags.None)
            ImGui.TableHeadersRow()
            local clipper = ImGuiListClipper()
            clipper:Begin(1000)
            while clipper:Step() do
                for row = clipper.DisplayStart - 1, clipper.DisplayEnd - 2 do
                    ImGui.TableNextRow()
                    for column = 0, 2 do
                        ImGui.TableSetColumnIndex(column + 1)
                        ImGui.Text("Hello %d,%d", column, row)
                    end
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Horizontal scrolling") then
        HelpMarker("When ScrollX is enabled, the default sizing policy becomes ImGuiTableFlags_SizingFixedFit, " ..
            "as automatically stretching columns doesn't make much sense with horizontal scrolling.\n\n" ..
            "Also note that as of the current version, you will almost always want to enable ScrollY along with ScrollX, " ..
            "because the container window won't automatically extend vertically to fix contents " ..
            "(this may be improved in future versions).")
        if table_demo_state.horizontal == nil then
            table_demo_state.horizontal = {
                flags = bit.bor(ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY, ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable),
                freeze_cols = 1, freeze_rows = 1,
                flags2 = bit.bor(ImGuiTableFlags.SizingStretchSame, ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.RowBg, ImGuiTableFlags.ContextMenuInBody),
                inner_width = 1000
            }
        end
        local static = table_demo_state.horizontal
        local pressed
        PushStyleCompact()
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", static.flags, ImGuiTableFlags.Resizable)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollX", static.flags, ImGuiTableFlags.ScrollX)
        pressed, static.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollY", static.flags, ImGuiTableFlags.ScrollY)
        ImGui.SetNextItemWidth(ImGui.GetFrameHeight())
        static.freeze_cols = ImGui.DragInt("freeze_cols", static.freeze_cols, 0.2, 0, 9, nil, ImGuiSliderFlags.NoInput)
        ImGui.SetNextItemWidth(ImGui.GetFrameHeight())
        static.freeze_rows = ImGui.DragInt("freeze_rows", static.freeze_rows, 0.2, 0, 9, nil, ImGuiSliderFlags.NoInput)
        PopStyleCompact()
        local outer_size = ImVec2(0, TEXT_BASE_HEIGHT * 8)
        if ImGui.BeginTable("table_scrollx", 7, static.flags, outer_size) then
            ImGui.TableSetupScrollFreeze(static.freeze_cols, static.freeze_rows)
            ImGui.TableSetupColumn("Line #", ImGuiTableColumnFlags.NoHide)
            ImGui.TableSetupColumn("One")
            ImGui.TableSetupColumn("Two")
            ImGui.TableSetupColumn("Three")
            ImGui.TableSetupColumn("Four")
            ImGui.TableSetupColumn("Five")
            ImGui.TableSetupColumn("Six")
            ImGui.TableHeadersRow()
            for row = 0, 19 do
                ImGui.TableNextRow()
                for column = 0, 6 do
                    local visible = ImGui.TableSetColumnIndex(column + 1)
                    if visible or column == 0 then
                        if column == 0 then ImGui.Text("Line %d", row)
                        else ImGui.Text("Hello world %d,%d", column, row) end
                    end
                end
            end
            ImGui.EndTable()
        end
        ImGui.Spacing()
        ImGui.TextUnformatted("Stretch + ScrollX")
        ImGui.SameLine()
        HelpMarker("Showcase using Stretch columns + ScrollX together: " ..
            "this is rather unusual and only makes sense when specifying an 'inner_width' for the table!\n" ..
            "Without an explicit value, inner_width is == outer_size.x and therefore using Stretch columns " ..
            "along with ScrollX doesn't make sense.")
        PushStyleCompact()
        ImGui.PushID("flags3")
        ImGui.PushItemWidth(TEXT_BASE_WIDTH * 30)
        pressed, static.flags2 = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollX", static.flags2, ImGuiTableFlags.ScrollX)
        static.inner_width = ImGui.DragFloat("inner_width", static.inner_width, 1, 0, FLT_MAX, "%.1f")
        ImGui.PopItemWidth()
        ImGui.PopID()
        PopStyleCompact()
        if ImGui.BeginTable("table2", 7, static.flags2, outer_size, static.inner_width) then
            for cell = 0, 139 do
                ImGui.TableNextColumn()
                ImGui.Text("Hello world %d,%d", ImGui.TableGetColumnIndex() - 1, ImGui.TableGetRowIndex())
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end
    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Columns flags") then
        if table_demo_state.column_flags == nil then
            table_demo_state.column_flags = {
                column_flags = { ImGuiTableColumnFlags.DefaultSort, ImGuiTableColumnFlags.None, ImGuiTableColumnFlags.DefaultHide },
                column_flags_out = { 0, 0, 0 },
            }
        end
        local tbl = table_demo_state.column_flags
        local column_count = 3
        local column_names = { "One", "Two", "Three" }
        -- Show input flags and the output from TableGetColumnFlags()
        if ImGui.BeginTable("table_columns_flags_checkboxes", column_count, ImGuiTableFlags.None) then
            PushStyleCompact()
            for column = 1, column_count do
                ImGui.TableNextColumn()
                ImGui.PushID(column - 1)
                ImGui.AlignTextToFramePadding()
                ImGui.Text("'%s'", column_names[column])
                ImGui.Spacing()
                ImGui.Text("Input flags:")
                tbl.column_flags[column] = EditTableColumnsFlags(tbl.column_flags[column])
                ImGui.Spacing()
                ImGui.Text("Output flags:")
                ImGui.BeginDisabled()
                ShowTableColumnsStatusFlags(tbl.column_flags_out[column])
                ImGui.EndDisabled()
                ImGui.PopID()
            end
            PopStyleCompact()
            ImGui.EndTable()
        end
        -- Scrolling showcases the difference between IsEnabled and IsVisible
        local flags = bit.bor(ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY,
            ImGuiTableFlags.RowBg, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV,
            ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Sortable)
        local outer_size = ImVec2(0, TEXT_BASE_HEIGHT * 9)
        if ImGui.BeginTable("table_columns_flags", column_count, flags, outer_size) then
            local has_angled_header = false
            for column = 1, column_count do
                has_angled_header = has_angled_header or bit.band(tbl.column_flags[column], ImGuiTableColumnFlags.AngledHeader) ~= 0
                ImGui.TableSetupColumn(column_names[column], tbl.column_flags[column])
            end
            if has_angled_header then ImGui.TableAngledHeadersRow() end
            ImGui.TableHeadersRow()
            for column = 1, column_count do
                tbl.column_flags_out[column] = ImGui.TableGetColumnFlags(column)
            end
            local indent_step = math.floor(math.floor(TEXT_BASE_WIDTH) / 2)
            for row = 0, 7 do
                ImGui.Indent(indent_step)
                ImGui.TableNextRow()
                for column = 1, column_count do
                    ImGui.TableSetColumnIndex(column)
                    ImGui.Text("%s %s", column == 1 and "Indented" or "Hello", ImGui.TableGetColumnName(column))
                end
            end
            ImGui.Unindent(indent_step * 8)
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Columns widths") then
        HelpMarker("Using TableSetupColumn() to setup default width.")
        if table_demo_state.column_widths == nil then
            table_demo_state.column_widths = { flags1 = bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.NoBordersInBodyUntilResize), flags3 = ImGuiTableFlags.None }
        end
        local tbl = table_demo_state.column_widths
        local pressed
        PushStyleCompact()
        pressed, tbl.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", tbl.flags1, ImGuiTableFlags.Resizable)
        pressed, tbl.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_NoBordersInBodyUntilResize", tbl.flags1, ImGuiTableFlags.NoBordersInBodyUntilResize)
        PopStyleCompact()
        if ImGui.BeginTable("table1", 4, tbl.flags1) then
            ImGui.TableSetupColumn("one", ImGuiTableColumnFlags.WidthFixed, 100)
            ImGui.TableSetupColumn("two", ImGuiTableColumnFlags.WidthFixed, 200)
            ImGui.TableSetupColumn("three", ImGuiTableColumnFlags.WidthFixed)
            ImGui.TableSetupColumn("four", ImGuiTableColumnFlags.WidthStretch)
            ImGui.TableHeadersRow()
            for row = 0, 3 do
                ImGui.TableNextRow()
                for column = 1, 4 do
                    ImGui.TableNextColumn()
                    if row == 0 then ImGui.Text("(w: %5.1f)", ImGui.GetContentRegionAvail().x)
                    else ImGui.Text("Hello %d,%d", column - 1, row) end
                end
            end
            ImGui.EndTable()
        end
        if ImGui.BeginTable("table2", 2, tbl.flags1) then
            ImGui.TableSetupColumn("one", ImGuiTableColumnFlags.WidthStretch, 1)
            ImGui.TableSetupColumn("two", ImGuiTableColumnFlags.WidthStretch, 2)
            ImGui.TableHeadersRow()
            for column = 1, 2 do
                if ImGui.TableNextColumn() then ImGui.Text("Default weight %d%%", column % 2 == 0 and 200 or 100) end
            end
            ImGui.EndTable()
        end
        HelpMarker("Using TableSetupColumn() to setup explicit width.\n\nUnless _NoKeepColumnsVisible is set, " ..
            "fixed columns with set width may still be shrunk down if there's not enough space in the host.")
        PushStyleCompact()
        pressed, tbl.flags3 = ImGui.CheckboxFlags("ImGuiTableFlags_NoKeepColumnsVisible", tbl.flags3, ImGuiTableFlags.NoKeepColumnsVisible)
        pressed, tbl.flags3 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInnerV", tbl.flags3, ImGuiTableFlags.BordersInnerV)
        pressed, tbl.flags3 = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuterV", tbl.flags3, ImGuiTableFlags.BordersOuterV)
        PopStyleCompact()
        if ImGui.BeginTable("table3", 4, tbl.flags3) then
            ImGui.TableSetupColumn("", ImGuiTableColumnFlags.WidthFixed, 100)
            ImGui.TableSetupColumn("", ImGuiTableColumnFlags.WidthFixed, TEXT_BASE_WIDTH * 15)
            ImGui.TableSetupColumn("", ImGuiTableColumnFlags.WidthFixed, TEXT_BASE_WIDTH * 30)
            ImGui.TableSetupColumn("", ImGuiTableColumnFlags.WidthFixed, TEXT_BASE_WIDTH * 15)
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 1, 4 do
                    ImGui.TableSetColumnIndex(column)
                    if row == 0 then ImGui.Text("(w: %5.1f)", ImGui.GetContentRegionAvail().x)
                    else ImGui.Text("Hello %d,%d", column - 1, row) end
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Nested tables") then
        HelpMarker("This demonstrates embedding a table into another table cell.")
        if ImGui.BeginTable("table_nested1", 2, bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable)) then
            ImGui.TableSetupColumn("A0")
            ImGui.TableSetupColumn("A1")
            ImGui.TableHeadersRow()
            ImGui.TableNextColumn()
            ImGui.Text("A0 Row 0")
            do
                local rows_height = TEXT_BASE_HEIGHT * 2 + ImGui.GetStyle().CellPadding.y * 2
                if ImGui.BeginTable("table_nested2", 2, bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable)) then
                    ImGui.TableSetupColumn("B0")
                    ImGui.TableSetupColumn("B1")
                    ImGui.TableHeadersRow()
                    ImGui.TableNextRow(ImGuiTableRowFlags.None, rows_height)
                    ImGui.TableNextColumn()
                    ImGui.Text("B0 Row 0")
                    ImGui.TableNextColumn()
                    ImGui.Text("B1 Row 0")
                    ImGui.TableNextRow(ImGuiTableRowFlags.None, rows_height)
                    ImGui.TableNextColumn()
                    ImGui.Text("B0 Row 1")
                    ImGui.TableNextColumn()
                    ImGui.Text("B1 Row 1")
                    ImGui.EndTable()
                end
            end
            ImGui.TableNextColumn(); ImGui.Text("A1 Row 0")
            ImGui.TableNextColumn(); ImGui.Text("A0 Row 1")
            ImGui.TableNextColumn(); ImGui.Text("A1 Row 1")
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Row height") then
        HelpMarker("You can pass a 'min_row_height' to TableNextRow().\n\nRows are padded with 'style.CellPadding.y' on top and bottom, " ..
            "so effectively the minimum row height will always be >= 'style.CellPadding.y * 2.0f'.\n\n" ..
            "We cannot honor a _maximum_ row height as that would require a unique clipping rectangle per row.")
        if ImGui.BeginTable("table_row_height", 1, ImGuiTableFlags.Borders) then
            for row = 0, 7 do
                local min_row_height = math.floor(TEXT_BASE_HEIGHT * 0.30 * row + ImGui.GetStyle().CellPadding.y * 2)
                ImGui.TableNextRow(ImGuiTableRowFlags.None, min_row_height)
                ImGui.TableNextColumn()
                ImGui.Text("min_row_height = %.2f", min_row_height)
            end
            ImGui.EndTable()
        end
        HelpMarker("Showcase using SameLine(0,0) to share Current Line Height between cells.\n\n" ..
            "Please note that Tables Row Height is not the same thing as Current Line Height, " ..
            "as a table cell may contains multiple lines.")
        if ImGui.BeginTable("table_share_lineheight", 2, ImGuiTableFlags.Borders) then
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            ImGui.ColorButton("##1", ImVec4(0.13, 0.26, 0.40, 1), ImGuiColorEditFlags.None, ImVec2(40, 40))
            ImGui.TableNextColumn()
            ImGui.Text("Line 1")
            ImGui.Text("Line 2")
            ImGui.TableNextRow()
            ImGui.TableNextColumn()
            ImGui.ColorButton("##2", ImVec4(0.13, 0.26, 0.40, 1), ImGuiColorEditFlags.None, ImVec2(40, 40))
            ImGui.TableNextColumn()
            ImGui.SameLine(0, 0) -- Reuse line height from previous column
            ImGui.Text("Line 1, with SameLine(0,0)")
            ImGui.Text("Line 2")
            ImGui.EndTable()
        end
        HelpMarker("Showcase altering CellPadding.y between rows. Note that CellPadding.x is locked for the entire table.")
        if ImGui.BeginTable("table_changing_cellpadding_y", 1, ImGuiTableFlags.Borders) then
            local style = ImGui.GetStyle()
            for row = 0, 7 do
                if row % 3 == 2 then ImGui.PushStyleVarY(ImGuiStyleVar.CellPadding, 20) end
                ImGui.TableNextRow(ImGuiTableRowFlags.None)
                ImGui.TableNextColumn()
                ImGui.Text("CellPadding.y = %.2f", style.CellPadding.y)
                if row % 3 == 2 then ImGui.PopStyleVar() end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Outer size") then
        ImGui.Text("Using NoHostExtendX and NoHostExtendY:")
        PushStyleCompact()
        if table_demo_state.outer_size == nil then
            table_demo_state.outer_size = { flags = bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.Resizable, ImGuiTableFlags.ContextMenuInBody, ImGuiTableFlags.RowBg, ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.NoHostExtendX) }
        end
        local tbl = table_demo_state.outer_size
        local pressed
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoHostExtendX", tbl.flags, ImGuiTableFlags.NoHostExtendX)
        ImGui.SameLine(); HelpMarker("Make outer width auto-fit to columns, overriding outer_size.x value.\n\nOnly available when ScrollX/ScrollY are disabled and Stretch columns are not used.")
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoHostExtendY", tbl.flags, ImGuiTableFlags.NoHostExtendY)
        ImGui.SameLine(); HelpMarker("Make outer height stop exactly at outer_size.y (prevent auto-extending table past the limit).\n\nOnly available when ScrollX/ScrollY are disabled. Data below the limit will be clipped and not visible.")
        PopStyleCompact()
        local outer_size = ImVec2(0, TEXT_BASE_HEIGHT * 5.5)
        if ImGui.BeginTable("table1", 3, tbl.flags, outer_size) then
            for row = 0, 9 do
                ImGui.TableNextRow()
                for column = 1, 3 do
                    ImGui.TableNextColumn()
                    ImGui.Text("Cell %d,%d", column - 1, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.SameLine()
        ImGui.Text("Hello!")
        ImGui.Spacing()
        ImGui.Text("Using explicit size:")
        if ImGui.BeginTable("table2", 3, bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.RowBg), ImVec2(TEXT_BASE_WIDTH * 30, 0)) then
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 1, 3 do
                    ImGui.TableNextColumn()
                    ImGui.Text("Cell %d,%d", column - 1, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.SameLine()
        if ImGui.BeginTable("table3", 3, bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.RowBg), ImVec2(TEXT_BASE_WIDTH * 30, 0)) then
            local rows_height = TEXT_BASE_HEIGHT * 1.5 + ImGui.GetStyle().CellPadding.y * 2
            for row = 0, 2 do
                ImGui.TableNextRow(0, rows_height)
                for column = 1, 3 do
                    ImGui.TableNextColumn()
                    ImGui.Text("Cell %d,%d", column - 1, row)
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Background color") then
        if table_demo_state.background_color == nil then
            table_demo_state.background_color = { flags = ImGuiTableFlags.RowBg, row_bg_type = 1, row_bg_target = 1, cell_bg_type = 1 }
        end
        local tbl = table_demo_state.background_color
        local pressed
        PushStyleCompact()
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Borders", tbl.flags, ImGuiTableFlags.Borders)
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_RowBg", tbl.flags, ImGuiTableFlags.RowBg)
        ImGui.SameLine(); HelpMarker("ImGuiTableFlags_RowBg automatically sets RowBg0 to alternative colors pulled from the Style.")
        tbl.row_bg_type = ImGui.Combo("row bg type", tbl.row_bg_type + 1, "None\0Red\0Gradient\0") - 1
        tbl.row_bg_target = ImGui.Combo("row bg target", tbl.row_bg_target + 1, "RowBg0\0RowBg1\0") - 1
        ImGui.SameLine(); HelpMarker("Target RowBg0 to override the alternating odd/even colors,\nTarget RowBg1 to blend with them.")
        tbl.cell_bg_type = ImGui.Combo("cell bg type", tbl.cell_bg_type + 1, "None\0Blue\0") - 1
        ImGui.SameLine(); HelpMarker("We are colorizing cells to B1->C2 here.")
        IM_ASSERT(tbl.row_bg_type >= 0 and tbl.row_bg_type <= 2)
        IM_ASSERT(tbl.row_bg_target >= 0 and tbl.row_bg_target <= 1)
        IM_ASSERT(tbl.cell_bg_type >= 0 and tbl.cell_bg_type <= 1)
        PopStyleCompact()
        if ImGui.BeginTable("table1", 5, tbl.flags) then
            for row = 0, 5 do
                ImGui.TableNextRow()
                -- RowBg1 blends over the existing RowBg0 color
                if tbl.row_bg_type ~= 0 then
                    local row_bg_color = ImGui.GetColorU32(tbl.row_bg_type == 1 and ImVec4(0.7, 0.3, 0.3, 0.40) or ImVec4(0.2 + row * 0.1, 0.2, 0.2, 0.40))
                    ImGui.TableSetBgColor(ImGuiTableBgTarget.RowBg0 + tbl.row_bg_target, row_bg_color)
                end
                for column = 1, 5 do
                    ImGui.TableSetColumnIndex(column)
                    ImGui.Text("%c%c", string.byte('A') + row, string.byte('0') + column - 1)
                    -- CellBg blends over row and column backgrounds
                    if row >= 1 and row <= 2 and column >= 2 and column <= 3 and tbl.cell_bg_type == 1 then
                        local cell_bg_color = ImGui.GetColorU32(ImVec4(0.3, 0.3, 0.7, 0.65))
                        ImGui.TableSetBgColor(ImGuiTableBgTarget.CellBg, cell_bg_color)
                    end
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Tree view") then
        if table_demo_state.tree_view == nil then
            table_demo_state.tree_view = {
                table_flags = bit.bor(ImGuiTableFlags.BordersV, ImGuiTableFlags.BordersOuterH, ImGuiTableFlags.Resizable, ImGuiTableFlags.RowBg, ImGuiTableFlags.NoBordersInBody),
                tree_node_flags_base = bit.bor(ImGuiTreeNodeFlags.SpanAllColumns, ImGuiTreeNodeFlags.DefaultOpen, ImGuiTreeNodeFlags.DrawLinesFull),
                nodes = {
                    { Name = "Root with Long Name", Type = "Folder", Size = -1, ChildIdx = 2, ChildCount = 3 },
                    { Name = "Music", Type = "Folder", Size = -1, ChildIdx = 5, ChildCount = 2 },
                    { Name = "Textures", Type = "Folder", Size = -1, ChildIdx = 7, ChildCount = 3 },
                    { Name = "desktop.ini", Type = "System file", Size = 1024, ChildIdx = -1, ChildCount = -1 },
                    { Name = "File1_a.wav", Type = "Audio file", Size = 123000, ChildIdx = -1, ChildCount = -1 },
                    { Name = "File1_b.wav", Type = "Audio file", Size = 456000, ChildIdx = -1, ChildCount = -1 },
                    { Name = "Image001.png", Type = "Image file", Size = 203128, ChildIdx = -1, ChildCount = -1 },
                    { Name = "Copy of Image001.png", Type = "Image file", Size = 203256, ChildIdx = -1, ChildCount = -1 },
                    { Name = "Copy of Image001 (Final2).png", Type = "Image file", Size = 203512, ChildIdx = -1, ChildCount = -1 },
                },
            }
        end
        local tbl = table_demo_state.tree_view
        local pressed
        pressed, tbl.tree_node_flags_base = ImGui.CheckboxFlags("ImGuiTreeNodeFlags_SpanFullWidth", tbl.tree_node_flags_base, ImGuiTreeNodeFlags.SpanFullWidth)
        pressed, tbl.tree_node_flags_base = ImGui.CheckboxFlags("ImGuiTreeNodeFlags_SpanLabelWidth", tbl.tree_node_flags_base, ImGuiTreeNodeFlags.SpanLabelWidth)
        pressed, tbl.tree_node_flags_base = ImGui.CheckboxFlags("ImGuiTreeNodeFlags_SpanAllColumns", tbl.tree_node_flags_base, ImGuiTreeNodeFlags.SpanAllColumns)
        pressed, tbl.tree_node_flags_base = ImGui.CheckboxFlags("ImGuiTreeNodeFlags_LabelSpanAllColumns", tbl.tree_node_flags_base, ImGuiTreeNodeFlags.LabelSpanAllColumns)
        ImGui.SameLine(); HelpMarker("Useful if you know that you aren't displaying contents in other columns")
        HelpMarker("See \"Columns flags\" section to configure how indentation is applied to individual columns.")
        if ImGui.BeginTable("3ways", 3, tbl.table_flags) then
            ImGui.TableSetupColumn("Name", ImGuiTableColumnFlags.NoHide)
            ImGui.TableSetupColumn("Size", ImGuiTableColumnFlags.WidthFixed, TEXT_BASE_WIDTH * 12)
            ImGui.TableSetupColumn("Type", ImGuiTableColumnFlags.WidthFixed, TEXT_BASE_WIDTH * 18)
            ImGui.TableHeadersRow()
            DisplayNode(tbl.nodes[1], tbl.nodes, tbl.tree_node_flags_base)
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Item width") then
        HelpMarker("Showcase using PushItemWidth() and how it is preserved on a per-column basis.\n\n" ..
            "Note that on auto-resizing non-resizable fixed columns, querying the content width for " ..
            "e.g. right-alignment doesn't make sense.")
        if table_demo_state.item_width == nil then table_demo_state.item_width = { dummy_f = 0 } end
        local tbl = table_demo_state.item_width
        if ImGui.BeginTable("table_item_width", 3, ImGuiTableFlags.Borders) then
            ImGui.TableSetupColumn("small")
            ImGui.TableSetupColumn("half")
            ImGui.TableSetupColumn("right-align")
            ImGui.TableHeadersRow()
            for row = 0, 2 do
                ImGui.TableNextRow()
                if row == 0 then
                    -- Set once per column; EndTable restores the item-width stack
                    ImGui.TableSetColumnIndex(1)
                    ImGui.PushItemWidth(TEXT_BASE_WIDTH * 3)
                    ImGui.TableSetColumnIndex(2)
                    ImGui.PushItemWidth(-ImGui.GetContentRegionAvail().x * 0.5)
                    ImGui.TableSetColumnIndex(3)
                    ImGui.PushItemWidth(-FLT_MIN)
                end
                ImGui.PushID(row)
                ImGui.TableSetColumnIndex(1)
                tbl.dummy_f = ImGui.SliderFloat("float0", tbl.dummy_f, 0, 1)
                ImGui.TableSetColumnIndex(2)
                tbl.dummy_f = ImGui.SliderFloat("float1", tbl.dummy_f, 0, 1)
                ImGui.TableSetColumnIndex(3)
                tbl.dummy_f = ImGui.SliderFloat("##float2", tbl.dummy_f, 0, 1)
                ImGui.PopID()
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    -- Submit custom TableHeader() calls rather than TableHeadersRow()
    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Custom headers") then
        local COLUMNS_COUNT = 3
        if table_demo_state.custom_headers == nil then table_demo_state.custom_headers = { column_selected = { false, false, false } } end
        local tbl = table_demo_state.custom_headers
        if ImGui.BeginTable("table_custom_headers", COLUMNS_COUNT, bit.bor(ImGuiTableFlags.Borders, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable)) then
            ImGui.TableSetupColumn("Apricot")
            ImGui.TableSetupColumn("Banana")
            ImGui.TableSetupColumn("Cherry")
            ImGui.TableNextRow(ImGuiTableRowFlags.Headers)
            for column = 1, COLUMNS_COUNT do
                ImGui.TableSetColumnIndex(column)
                local column_name = ImGui.TableGetColumnName(column)
                ImGui.PushID(column - 1)
                ImGui.PushStyleVar(ImGuiStyleVar.FramePadding, ImVec2(0, 0))
                local pressed
                pressed, tbl.column_selected[column] = ImGui.Checkbox("##checkall", tbl.column_selected[column])
                ImGui.PopStyleVar()
                ImGui.SameLine(0, ImGui.GetStyle().ItemInnerSpacing.x)
                ImGui.TableHeader(column_name)
                ImGui.PopID()
            end
            for row = 0, 4 do
                ImGui.TableNextRow()
                for column = 1, 3 do
                    local buf = string.format("Cell %d,%d", column - 1, row)
                    ImGui.TableSetColumnIndex(column)
                    ImGui.Selectable(buf, tbl.column_selected[column])
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Angled headers") then
        local column_names = { "Track", "cabasa", "ride", "smash", "tom-hi", "tom-mid", "tom-low", "hihat-o", "hihat-c", "snare-s", "snare-c", "clap", "rim", "kick" }
        local columns_count = #column_names
        local rows_count = 12
        if table_demo_state.angled_headers == nil then
            table_demo_state.angled_headers = {
                table_flags = bit.bor(ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY, ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersInnerH, ImGuiTableFlags.Hideable, ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.HighlightHoveredColumn),
                column_flags = bit.bor(ImGuiTableColumnFlags.AngledHeader, ImGuiTableColumnFlags.WidthFixed),
                bools = {}, frozen_cols = 1, frozen_rows = 2,
            }
            for n = 1, columns_count * rows_count do table_demo_state.angled_headers.bools[n] = false end
        end
        local tbl = table_demo_state.angled_headers
        local pressed
        pressed, tbl.table_flags = ImGui.CheckboxFlags("_ScrollX", tbl.table_flags, ImGuiTableFlags.ScrollX)
        pressed, tbl.table_flags = ImGui.CheckboxFlags("_ScrollY", tbl.table_flags, ImGuiTableFlags.ScrollY)
        pressed, tbl.table_flags = ImGui.CheckboxFlags("_Resizable", tbl.table_flags, ImGuiTableFlags.Resizable)
        pressed, tbl.table_flags = ImGui.CheckboxFlags("_Sortable", tbl.table_flags, ImGuiTableFlags.Sortable)
        pressed, tbl.table_flags = ImGui.CheckboxFlags("_NoBordersInBody", tbl.table_flags, ImGuiTableFlags.NoBordersInBody)
        pressed, tbl.table_flags = ImGui.CheckboxFlags("_HighlightHoveredColumn", tbl.table_flags, ImGuiTableFlags.HighlightHoveredColumn)
        ImGui.SetNextItemWidth(ImGui.GetFontSize() * 8)
        tbl.frozen_cols = ImGui.SliderInt("Frozen columns", tbl.frozen_cols, 0, 2)
        ImGui.SetNextItemWidth(ImGui.GetFontSize() * 8)
        tbl.frozen_rows = ImGui.SliderInt("Frozen rows", tbl.frozen_rows, 0, 2)
        pressed, tbl.column_flags = ImGui.CheckboxFlags("Disable header contributing to column width", tbl.column_flags, ImGuiTableColumnFlags.NoHeaderWidth)
        if ImGui.TreeNode("Style settings") then
            ImGui.SameLine()
            HelpMarker("Giving access to some ImGuiStyle value in this demo for convenience.")
            local style = ImGui.GetStyle()
            ImGui.SetNextItemWidth(ImGui.GetFontSize() * 8)
            style.TableAngledHeadersAngle = ImGui.SliderAngle("style.TableAngledHeadersAngle", style.TableAngledHeadersAngle, -50, 50)
            ImGui.SetNextItemWidth(ImGui.GetFontSize() * 8)
            ImGui.SliderFloat2("style.TableAngledHeadersTextAlign", style.TableAngledHeadersTextAlign, 0, 1, "%.2f")
            ImGui.TreePop()
        end
        if ImGui.BeginTable("table_angled_headers", columns_count, tbl.table_flags, ImVec2(0, TEXT_BASE_HEIGHT * 12)) then
            ImGui.TableSetupColumn(column_names[1], bit.bor(ImGuiTableColumnFlags.NoHide, ImGuiTableColumnFlags.NoReorder))
            for n = 2, columns_count do ImGui.TableSetupColumn(column_names[n], tbl.column_flags) end
            ImGui.TableSetupScrollFreeze(tbl.frozen_cols, tbl.frozen_rows)
            ImGui.TableAngledHeadersRow()
            ImGui.TableHeadersRow()
            for row = 0, rows_count - 1 do
                ImGui.PushID(row)
                ImGui.TableNextRow()
                ImGui.TableSetColumnIndex(1)
                ImGui.AlignTextToFramePadding()
                ImGui.Text("Track %d", row)
                for column = 2, columns_count do
                    if ImGui.TableSetColumnIndex(column) then
                        ImGui.PushID(column - 1)
                        pressed, tbl.bools[row * columns_count + column] = ImGui.Checkbox("", tbl.bools[row * columns_count + column])
                        ImGui.PopID()
                    end
                end
                ImGui.PopID()
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Context menus") then
        HelpMarker("By default, right-clicking over a TableHeadersRow()/TableHeader() line will open the default context-menu.\n" ..
            "Using ImGuiTableFlags_ContextMenuInBody we also allow right-clicking over columns body.")
        if table_demo_state.context_menus == nil then
            table_demo_state.context_menus = { flags1 = bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Borders, ImGuiTableFlags.ContextMenuInBody) }
        end
        local tbl = table_demo_state.context_menus
        local pressed
        PushStyleCompact()
        pressed, tbl.flags1 = ImGui.CheckboxFlags("ImGuiTableFlags_ContextMenuInBody", tbl.flags1, ImGuiTableFlags.ContextMenuInBody)
        PopStyleCompact()
        local COLUMNS_COUNT = 3
        -- Default context menu over headers, and optionally over the body
        if ImGui.BeginTable("table_context_menu", COLUMNS_COUNT, tbl.flags1) then
            ImGui.TableSetupColumn("One")
            ImGui.TableSetupColumn("Two")
            ImGui.TableSetupColumn("Three")
            ImGui.TableHeadersRow()
            for row = 0, 3 do
                ImGui.TableNextRow()
                for column = 1, COLUMNS_COUNT do
                    ImGui.TableSetColumnIndex(column)
                    ImGui.Text("Cell %d,%d", column - 1, row)
                end
            end
            ImGui.EndTable()
        end
        HelpMarker("Demonstrate mixing table context menu (over header), item context button (over button) " ..
            "and custom per-column context menu (over column body).")
        local flags2 = bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Borders)
        if ImGui.BeginTable("table_context_menu_2", COLUMNS_COUNT, flags2) then
            ImGui.TableSetupColumn("One")
            ImGui.TableSetupColumn("Two")
            ImGui.TableSetupColumn("Three")
            ImGui.TableHeadersRow()
            for row = 0, 3 do
                ImGui.TableNextRow()
                for column = 1, COLUMNS_COUNT do
                    ImGui.TableSetColumnIndex(column)
                    ImGui.Text("Cell %d,%d", column - 1, row)
                    ImGui.SameLine()
                    -- Item popup takes priority over the column popup below
                    ImGui.PushID(row * COLUMNS_COUNT + column - 1)
                    ImGui.SmallButton("..")
                    if ImGui.BeginPopupContextItem() then
                        ImGui.Text("This is the popup for Button(\"..\") in Cell %d,%d", column - 1, row)
                        if ImGui.Button("Close") then ImGui.CloseCurrentPopup() end
                        ImGui.EndPopup()
                    end
                    ImGui.PopID()
                end
            end
            local hovered_column = -1
            -- Include unused space after the last column
            for column = 1, COLUMNS_COUNT + 1 do
                ImGui.PushID(column - 1)
                if bit.band(ImGui.TableGetColumnFlags(column), ImGuiTableColumnFlags.IsHovered) ~= 0 then hovered_column = column end
                if hovered_column == column and not ImGui.IsAnyItemHovered() and ImGui.IsMouseReleased(1) then ImGui.OpenPopup("MyPopup") end
                if ImGui.BeginPopup("MyPopup") then
                    if column == COLUMNS_COUNT + 1 then ImGui.Text("This is a custom popup for unused space after the last column.")
                    else ImGui.Text("This is a custom popup for Column %d", column - 1) end
                    if ImGui.Button("Close") then ImGui.CloseCurrentPopup() end
                    ImGui.EndPopup()
                end
                ImGui.PopID()
            end
            ImGui.EndTable()
            ImGui.Text("Hovered column: %d", hovered_column == -1 and -1 or hovered_column - 1)
        end
        ImGui.TreePop()
    end

    -- Same ID intentionally shares settings between all instances
    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Synced instances") then
        HelpMarker("Multiple tables with the same identifier will share their settings, width, visibility, order etc.")
        if table_demo_state.synced_instances == nil then
            table_demo_state.synced_instances = { flags = bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Borders, ImGuiTableFlags.SizingFixedFit, ImGuiTableFlags.NoSavedSettings) }
        end
        local tbl = table_demo_state.synced_instances
        local pressed
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", tbl.flags, ImGuiTableFlags.Resizable)
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollY", tbl.flags, ImGuiTableFlags.ScrollY)
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_SizingFixedFit", tbl.flags, ImGuiTableFlags.SizingFixedFit)
        pressed, tbl.flags = ImGui.CheckboxFlags("ImGuiTableFlags_HighlightHoveredColumn", tbl.flags, ImGuiTableFlags.HighlightHoveredColumn)
        for n = 0, 2 do
            local buf = string.format("Synced Table %d", n)
            local open = ImGui.CollapsingHeader(buf, ImGuiTreeNodeFlags.DefaultOpen)
            if open and ImGui.BeginTable("Table", 3, tbl.flags, ImVec2(0, ImGui.GetTextLineHeightWithSpacing() * 5)) then
                ImGui.TableSetupColumn("One")
                ImGui.TableSetupColumn("Two")
                ImGui.TableSetupColumn("Three")
                ImGui.TableHeadersRow()
                -- The second instance has a scrollbar
                local cell_count = n == 1 and 27 or 9
                for cell = 0, cell_count - 1 do
                    ImGui.TableNextColumn()
                    ImGui.Text("this cell %d", cell)
                end
                ImGui.EndTable()
            end
        end
        ImGui.TreePop()
    end
    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Sorting") then
        if table_demo_state.sorting == nil then
            table_demo_state.sorting = {
                items = ImVector(MyItem),
                flags = bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable,
                    ImGuiTableFlags.Sortable, ImGuiTableFlags.SortMulti, ImGuiTableFlags.RowBg,
                    ImGuiTableFlags.BordersOuter, ImGuiTableFlags.BordersV, ImGuiTableFlags.NoBordersInBody, ImGuiTableFlags.ScrollY)
            }
        end
        local state = table_demo_state.sorting
        local items = state.items
        if items.Size == 0 then
            items:resize(50)
            for n = 0, items.Size - 1 do
                local item = items.Data[n + 1]
                item.ID = n
                item.Name = template_items_names[n % #template_items_names + 1]
                item.Quantity = (n * n - n) % 20
            end
        end
        PushStyleCompact()
        _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_SortMulti", state.flags, ImGuiTableFlags.SortMulti)
        ImGui.SameLine(); HelpMarker("When sorting is enabled: hold shift when clicking headers to sort on multiple column. TableGetSortSpecs() may return specs where (SpecsCount > 1).")
        _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_SortTristate", state.flags, ImGuiTableFlags.SortTristate)
        ImGui.SameLine(); HelpMarker("When sorting is enabled: allow no sorting, disable default sorting. TableGetSortSpecs() may return specs where (SpecsCount == 0).")
        PopStyleCompact()
        if ImGui.BeginTable("table_sorting", 4, state.flags, ImVec2(0, TEXT_BASE_HEIGHT * 15), 0) then
            ImGui.TableSetupColumn("ID", bit.bor(ImGuiTableColumnFlags.DefaultSort, ImGuiTableColumnFlags.WidthFixed), 0, MyItemColumnID.ID)
            ImGui.TableSetupColumn("Name", ImGuiTableColumnFlags.WidthFixed, 0, MyItemColumnID.Name)
            ImGui.TableSetupColumn("Action", bit.bor(ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed), 0, MyItemColumnID.Action)
            ImGui.TableSetupColumn("Quantity", bit.bor(ImGuiTableColumnFlags.PreferSortDescending, ImGuiTableColumnFlags.WidthStretch), 0, MyItemColumnID.Quantity)
            ImGui.TableSetupScrollFreeze(0, 1)
            ImGui.TableHeadersRow()
            local sort_specs = ImGui.TableGetSortSpecs()
            if sort_specs and sort_specs.SpecsDirty then
                MyItem_SortWithSortSpecs(sort_specs, items.Data, items.Size)
                sort_specs.SpecsDirty = false
            end
            local clipper = ImGuiListClipper()
            clipper:Begin(items.Size)
            while clipper:Step() do
                for row_n = clipper.DisplayStart, clipper.DisplayEnd - 1 do
                    local item = items.Data[row_n]
                    ImGui.PushID(item.ID)
                    ImGui.TableNextRow()
                    ImGui.TableNextColumn()
                    ImGui.Text("%04d", item.ID)
                    ImGui.TableNextColumn()
                    ImGui.TextUnformatted(item.Name)
                    ImGui.TableNextColumn()
                    ImGui.SmallButton("None")
                    ImGui.TableNextColumn()
                    ImGui.Text("%d", item.Quantity)
                    ImGui.PopID()
                end
            end
            ImGui.EndTable()
        end
        ImGui.TreePop()
    end

    if open_action ~= -1 then ImGui.SetNextItemOpen(open_action ~= 0) end
    if ImGui.TreeNode("Advanced") then
        if table_demo_state.advanced == nil then
            table_demo_state.advanced = {
                flags = bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable,
                    ImGuiTableFlags.Sortable, ImGuiTableFlags.SortMulti, ImGuiTableFlags.RowBg, ImGuiTableFlags.Borders,
                    ImGuiTableFlags.NoBordersInBody, ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY, ImGuiTableFlags.SizingFixedFit),
                columns_base_flags = ImGuiTableColumnFlags.None,
                contents_type = 6,
                freeze_cols = 1, freeze_rows = 1,
                items_count = #template_items_names * 2,
                outer_size_value = ImVec2(0, TEXT_BASE_HEIGHT * 12),
                row_min_height = 0, inner_width_with_scroll = 0,
                outer_size_enabled = true, show_headers = true, show_wrapped_text = false,
                items = ImVector(MyItem), selection = ImVector(), items_need_sort = false,
                show_debug_details = false
            }
        end
        local state = table_demo_state.advanced
        local CT_Text, CT_Button, CT_SmallButton, CT_FillButton, CT_Selectable, CT_SelectableSpanRow = 1, 2, 3, 4, 5, 6
        local contents_type_names = { "Text", "Button", "SmallButton", "FillButton", "Selectable", "Selectable (span row)" }
        if ImGui.TreeNode("Options") then
            PushStyleCompact()
            ImGui.PushItemWidth(TEXT_BASE_WIDTH * 28)
            if ImGui.TreeNodeEx("Features:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Resizable", state.flags, ImGuiTableFlags.Resizable)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Reorderable", state.flags, ImGuiTableFlags.Reorderable)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Hideable", state.flags, ImGuiTableFlags.Hideable)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_Sortable", state.flags, ImGuiTableFlags.Sortable)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoSavedSettings", state.flags, ImGuiTableFlags.NoSavedSettings)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ContextMenuInBody", state.flags, ImGuiTableFlags.ContextMenuInBody)
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Decorations:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_RowBg", state.flags, ImGuiTableFlags.RowBg)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersV", state.flags, ImGuiTableFlags.BordersV)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuterV", state.flags, ImGuiTableFlags.BordersOuterV)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInnerV", state.flags, ImGuiTableFlags.BordersInnerV)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersH", state.flags, ImGuiTableFlags.BordersH)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersOuterH", state.flags, ImGuiTableFlags.BordersOuterH)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_BordersInnerH", state.flags, ImGuiTableFlags.BordersInnerH)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoBordersInBody", state.flags, ImGuiTableFlags.NoBordersInBody)
                ImGui.SameLine(); HelpMarker("Disable vertical borders in columns Body (borders will always appear in Headers)")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoBordersInBodyUntilResize", state.flags, ImGuiTableFlags.NoBordersInBodyUntilResize)
                ImGui.SameLine(); HelpMarker("Disable vertical borders in columns Body until hovered for resize (borders will always appear in Headers)")
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Sizing:", ImGuiTreeNodeFlags.DefaultOpen) then
                state.flags = EditTableSizingFlags(state.flags)
                ImGui.SameLine(); HelpMarker("In the Advanced demo we override the policy of each column so those table-wide settings have less effect that typical.")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoHostExtendX", state.flags, ImGuiTableFlags.NoHostExtendX)
                ImGui.SameLine(); HelpMarker("Make outer width auto-fit to columns, overriding outer_size.x value.\n\nOnly available when ScrollX/ScrollY are disabled and Stretch columns are not used.")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoHostExtendY", state.flags, ImGuiTableFlags.NoHostExtendY)
                ImGui.SameLine(); HelpMarker("Make outer height stop exactly at outer_size.y (prevent auto-extending table past the limit).\n\nOnly available when ScrollX/ScrollY are disabled. Data below the limit will be clipped and not visible.")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoKeepColumnsVisible", state.flags, ImGuiTableFlags.NoKeepColumnsVisible)
                ImGui.SameLine(); HelpMarker("Only available if ScrollX is disabled.")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_PreciseWidths", state.flags, ImGuiTableFlags.PreciseWidths)
                ImGui.SameLine(); HelpMarker("Disable distributing remainder width to stretched columns (width allocation on a 100-wide table with 3 columns: Without this flag: 33,33,34. With this flag: 33,33,33). With larger number of columns, resizing will appear to be less smooth.")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoClip", state.flags, ImGuiTableFlags.NoClip)
                ImGui.SameLine(); HelpMarker("Disable clipping rectangle for every individual columns (reduce draw command count, items will be able to overflow into other columns). Generally incompatible with ScrollFreeze options.")
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Padding:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_PadOuterX", state.flags, ImGuiTableFlags.PadOuterX)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoPadOuterX", state.flags, ImGuiTableFlags.NoPadOuterX)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_NoPadInnerX", state.flags, ImGuiTableFlags.NoPadInnerX)
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Scrolling:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollX", state.flags, ImGuiTableFlags.ScrollX)
                ImGui.SameLine()
                ImGui.SetNextItemWidth(ImGui.GetFrameHeight())
                state.freeze_cols = ImGui.DragInt("freeze_cols", state.freeze_cols, 0.2, 0, 9, nil, ImGuiSliderFlags.NoInput)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_ScrollY", state.flags, ImGuiTableFlags.ScrollY)
                ImGui.SameLine()
                ImGui.SetNextItemWidth(ImGui.GetFrameHeight())
                state.freeze_rows = ImGui.DragInt("freeze_rows", state.freeze_rows, 0.2, 0, 9, nil, ImGuiSliderFlags.NoInput)
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Sorting:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_SortMulti", state.flags, ImGuiTableFlags.SortMulti)
                ImGui.SameLine(); HelpMarker("When sorting is enabled: hold shift when clicking headers to sort on multiple column. TableGetSortSpecs() may return specs where (SpecsCount > 1).")
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_SortTristate", state.flags, ImGuiTableFlags.SortTristate)
                ImGui.SameLine(); HelpMarker("When sorting is enabled: allow no sorting, disable default sorting. TableGetSortSpecs() may return specs where (SpecsCount == 0).")
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Headers:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.show_headers = ImGui.Checkbox("show_headers", state.show_headers)
                _, state.flags = ImGui.CheckboxFlags("ImGuiTableFlags_HighlightHoveredColumn", state.flags, ImGuiTableFlags.HighlightHoveredColumn)
                _, state.columns_base_flags = ImGui.CheckboxFlags("ImGuiTableColumnFlags_AngledHeader", state.columns_base_flags, ImGuiTableColumnFlags.AngledHeader)
                ImGui.SameLine(); HelpMarker("Enable AngledHeader on all columns. Best enabled on selected narrow columns (see \"Angled headers\" section of the demo).")
                ImGui.TreePop()
            end
            if ImGui.TreeNodeEx("Other:", ImGuiTreeNodeFlags.DefaultOpen) then
                _, state.show_wrapped_text = ImGui.Checkbox("show_wrapped_text", state.show_wrapped_text)
                ImGui.DragFloat2("##OuterSize", state.outer_size_value)
                ImGui.SameLine(0, ImGui.GetStyle().ItemInnerSpacing.x)
                _, state.outer_size_enabled = ImGui.Checkbox("outer_size", state.outer_size_enabled)
                ImGui.SameLine()
                HelpMarker("If scrolling is disabled (ScrollX and ScrollY not set):\n"
                    .. "- The table is output directly in the parent window.\n"
                    .. "- OuterSize.x < 0.0f will right-align the table.\n"
                    .. "- OuterSize.x = 0.0f will narrow fit the table unless there are any Stretch columns.\n"
                    .. "- OuterSize.y then becomes the minimum size for the table, which will extend vertically if there are more rows (unless NoHostExtendY is set).")
                state.inner_width_with_scroll = ImGui.DragFloat("inner_width (when ScrollX active)", state.inner_width_with_scroll, 1, 0, FLT_MAX)
                state.row_min_height = ImGui.DragFloat("row_min_height", state.row_min_height, 1, 0, FLT_MAX)
                ImGui.SameLine(); HelpMarker("Specify height of the Selectable item.")
                state.items_count = ImGui.DragInt("items_count", state.items_count, 0.1, 0, 9999)
                state.contents_type = ImGui.Combo("items_type (first column)", state.contents_type, contents_type_names, nil, #contents_type_names)
                ImGui.TreePop()
            end
            ImGui.PopItemWidth()
            PopStyleCompact()
            ImGui.Spacing()
            ImGui.TreePop()
        end
        local items, selection = state.items, state.selection
        if items.Size ~= state.items_count then
            items:resize(state.items_count)
            for n = 0, state.items_count - 1 do
                local template_n = n % #template_items_names
                local item = items.Data[n + 1]
                item.ID = n
                item.Name = template_items_names[template_n + 1]
                item.Quantity = template_n == 3 and 10 or (template_n == 4 and 20 or 0)
            end
        end
        local parent_draw_list = ImGui.GetWindowDrawList()
        local parent_draw_list_draw_cmd_count = parent_draw_list.CmdBuffer.Size
        local table_scroll_cur, table_scroll_max
        local table_draw_list
        local inner_width_to_use = bit.band(state.flags, ImGuiTableFlags.ScrollX) ~= 0 and state.inner_width_with_scroll or 0
        if ImGui.BeginTable("table_advanced", 6, state.flags, state.outer_size_enabled and state.outer_size_value or ImVec2(0, 0), inner_width_to_use) then
            ImGui.TableSetupColumn("ID", bit.bor(state.columns_base_flags, ImGuiTableColumnFlags.DefaultSort, ImGuiTableColumnFlags.WidthFixed, ImGuiTableColumnFlags.NoHide), 0, MyItemColumnID.ID)
            ImGui.TableSetupColumn("Name", bit.bor(state.columns_base_flags, ImGuiTableColumnFlags.WidthFixed), 0, MyItemColumnID.Name)
            ImGui.TableSetupColumn("Action", bit.bor(state.columns_base_flags, ImGuiTableColumnFlags.NoSort, ImGuiTableColumnFlags.WidthFixed), 0, MyItemColumnID.Action)
            ImGui.TableSetupColumn("Quantity", bit.bor(state.columns_base_flags, ImGuiTableColumnFlags.PreferSortDescending), 0, MyItemColumnID.Quantity)
            ImGui.TableSetupColumn("Description", bit.bor(state.columns_base_flags, bit.band(state.flags, ImGuiTableFlags.NoHostExtendX) ~= 0 and 0 or ImGuiTableColumnFlags.WidthStretch), 0, MyItemColumnID.Description)
            ImGui.TableSetupColumn("Hidden", bit.bor(state.columns_base_flags, ImGuiTableColumnFlags.DefaultHide, ImGuiTableColumnFlags.NoSort))
            ImGui.TableSetupScrollFreeze(state.freeze_cols, state.freeze_rows)
            local sort_specs = ImGui.TableGetSortSpecs()
            if sort_specs and sort_specs.SpecsDirty then state.items_need_sort = true end
            if sort_specs and state.items_need_sort and items.Size > 1 then
                MyItem_SortWithSortSpecs(sort_specs, items.Data, items.Size)
                sort_specs.SpecsDirty = false
            end
            state.items_need_sort = false
            local sorts_specs_using_quantity = bit.band(ImGui.TableGetColumnFlags(4), ImGuiTableColumnFlags.IsSorted) ~= 0
            if state.show_headers and bit.band(state.columns_base_flags, ImGuiTableColumnFlags.AngledHeader) ~= 0 then
                ImGui.TableAngledHeadersRow()
            end
            if state.show_headers then ImGui.TableHeadersRow() end
            local clipper = ImGuiListClipper()
            clipper:Begin(items.Size)
            while clipper:Step() do
                for row_n = clipper.DisplayStart, clipper.DisplayEnd - 1 do
                    local item = items.Data[row_n]
                    local item_is_selected = selection:contains(item.ID)
                    ImGui.PushID(item.ID)
                    ImGui.TableNextRow(ImGuiTableRowFlags.None, state.row_min_height)
                    ImGui.TableSetColumnIndex(1)
                    local label = string.format("%04d", item.ID)
                    if state.contents_type == CT_Text then
                        ImGui.TextUnformatted(label)
                    elseif state.contents_type == CT_Button then
                        ImGui.Button(label)
                    elseif state.contents_type == CT_SmallButton then
                        ImGui.SmallButton(label)
                    elseif state.contents_type == CT_FillButton then
                        ImGui.Button(label, ImVec2(-FLT_MIN, 0))
                    elseif state.contents_type == CT_Selectable or state.contents_type == CT_SelectableSpanRow then
                        local selectable_flags = state.contents_type == CT_SelectableSpanRow and bit.bor(ImGuiSelectableFlags.SpanAllColumns, ImGuiSelectableFlags.AllowOverlap) or ImGuiSelectableFlags.None
                        if ImGui.Selectable(label, item_is_selected, selectable_flags, ImVec2(0, state.row_min_height)) then
                            if ImGui.GetIO().KeyCtrl then
                                if item_is_selected then selection:find_erase_unsorted(item.ID)
                                else selection:push_back(item.ID) end
                            else
                                selection:clear()
                                selection:push_back(item.ID)
                            end
                        end
                    end
                    if ImGui.TableSetColumnIndex(2) then ImGui.TextUnformatted(item.Name) end
                    if ImGui.TableSetColumnIndex(3) then
                        if ImGui.SmallButton("Chop") then item.Quantity = item.Quantity + 1 end
                        if sorts_specs_using_quantity and ImGui.IsItemDeactivated() then state.items_need_sort = true end
                        ImGui.SameLine()
                        if ImGui.SmallButton("Eat") then item.Quantity = item.Quantity - 1 end
                        if sorts_specs_using_quantity and ImGui.IsItemDeactivated() then state.items_need_sort = true end
                    end
                    if ImGui.TableSetColumnIndex(4) then ImGui.Text("%d", item.Quantity) end
                    ImGui.TableSetColumnIndex(5)
                    if state.show_wrapped_text then ImGui.TextWrapped("Lorem ipsum dolor sit amet")
                    else ImGui.Text("Lorem ipsum dolor sit amet") end
                    if ImGui.TableSetColumnIndex(6) then ImGui.Text("1234") end
                    ImGui.PopID()
                end
            end
            table_scroll_cur = ImVec2(ImGui.GetScrollX(), ImGui.GetScrollY())
            table_scroll_max = ImVec2(ImGui.GetScrollMaxX(), ImGui.GetScrollMaxY())
            table_draw_list = ImGui.GetWindowDrawList()
            ImGui.EndTable()
        end
        _, state.show_debug_details = ImGui.Checkbox("Debug details", state.show_debug_details)
        if state.show_debug_details and table_draw_list then
            ImGui.SameLine(0, 0)
            local table_draw_list_draw_cmd_count = table_draw_list.CmdBuffer.Size
            if table_draw_list == parent_draw_list then
                ImGui.Text(": DrawCmd: +%d (in same window)", table_draw_list_draw_cmd_count - parent_draw_list_draw_cmd_count)
            else
                ImGui.Text(": DrawCmd: +%d (in child window), Scroll: (%.f/%.f) (%.f/%.f)",
                    table_draw_list_draw_cmd_count - 1, table_scroll_cur.x, table_scroll_max.x, table_scroll_cur.y, table_scroll_max.y)
            end
        end
        ImGui.TreePop()
    end
    ImGui.PopID()
    if table_demo_state.disable_indent then ImGui.PopStyleVar() end
end

end

local function DemoWindowInputs()
    if not ImGui.CollapsingHeader("Inputs & Focus") then
        return
    end

end

do

local static = {}

local style_idx = -1
local style_names = { "Dark", "Light", "Classic" }

--- @param label string
function ImGui.ShowStyleSelector(label)
    local ret = false
    if ImGui.BeginCombo(label, (style_idx >= 1 and style_idx <= #style_names) and style_names[style_idx] or "") then
        for n = 1, #style_names do
            if ImGui.Selectable(style_names[n], style_idx == n, ImGuiSelectableFlags.SelectOnNav) then
                style_idx = n
                ret = true

                if style_idx == 1 then ImGui.StyleColorsDark() end
                if style_idx == 2 then ImGui.StyleColorsLight() end
                if style_idx == 3 then ImGui.StyleColorsClassic() end

            elseif style_idx == n then
                ImGui.SetItemDefaultFocus()
            end
        end
        ImGui.EndCombo()
    end
    return ret
end

--- @param label string
function ImGui.ShowFontSelector(label)
    local io = ImGui.GetIO()
    local font_current = ImGui.GetFont()
    if ImGui.BeginCombo(label, font_current:GetDebugName()) then
        for _, font in io.Fonts.Fonts:iter() do
            ImGui.PushID(tostring(font):match("0x%x+")) -- (void*)font
            if ImGui.Selectable(font:GetDebugName(), font == font_current, ImGuiSelectableFlags.SelectOnNav) then
                io.FontDefault = font
            end
            if font == font_current then
                ImGui.SetItemDefaultFocus()
            end
            ImGui.PopID()
        end
        ImGui.EndCombo()
    end
end

--- @param ref ImGuiStyle?
function ImGui.ShowStyleEditor(ref)
    local style = ImGui.GetStyle()

    local default_border_size = ImTrunc(style._MainScale)
    local max_border_size = ImMax(default_border_size, 2.0)

    ImGui.PushItemWidth(ImGui.GetWindowWidth() * 0.50)

    ImGui.SeparatorText("General")
    do
        if ImGui.ShowStyleSelector("Colors##Selector") then
            -- TODO:
        end
        ImGui.ShowFontSelector("Fonts##Selector")

        local ret0
        style.FontSizeBase, ret0 = ImGui.DragFloat("FontSizeBase", style.FontSizeBase, 0.20, 5.0, 100.0, "%.0f")
        if ret0 then
            style._NextFrameFontSizeBase = style.FontSizeBase -- FIXME: Temporary hack until we finish remaining work.
        end
        ImGui.SameLine(0.0, 0.0); ImGui.Text(" (out %.2f)", ImGui.GetFontSize())

        style.FontScaleMain = ImGui.DragFloat("FontScaleMain", style.FontScaleMain, 0.02, 0.5, 4.0)

        ImGui.BeginDisabled(ImGui.GetIO().ConfigDpiScaleFonts)
            style.FontScaleDpi = ImGui.DragFloat("FontScaleDpi", style.FontScaleDpi, 0.02, 0.5, 4.0)
            ImGui.SetItemTooltip("When io.ConfigDpiScaleFonts is set, this value is automatically overwritten.")
        ImGui.EndDisabled()

        local ret1
        style.FrameRounding, ret1 = ImGui.SliderFloat("FrameRounding", style.FrameRounding, 0.0, 12.0, "%.0f")
        if ret1 then
            style.GrabRounding = style.FrameRounding -- Make GrabRounding always the same value as FrameRounding
        end

        do
            local border = (style.WindowBorderSize > 0.0)
            local pressed
            pressed, border = ImGui.Checkbox("WindowBorder", border)
            if pressed then style.WindowBorderSize = (border and default_border_size or 0.0) end
        end
        ImGui.SameLine()
        do
            local border = (style.FrameBorderSize > 0.0)
            local pressed
            pressed, border = ImGui.Checkbox("FrameBorder", border)
            if pressed then style.FrameBorderSize = (border and default_border_size or 0.0) end
        end
        ImGui.SameLine()
        do
            local border = (style.PopupBorderSize > 0.0)
            local pressed
            pressed, border = ImGui.Checkbox("PopupBorder", border)
            if pressed then style.PopupBorderSize = (border and default_border_size or 0.0) end
        end
    end

    ImGui.SeparatorText("Details")
    -- TODO:

    ImGui.PopItemWidth()
end

end

local ShowExampleAppImageViewer do

local image_viewer = ExampleImageViewerData()

function ShowExampleAppImageViewer(open)
    local atlas = ImGui.GetIO().Fonts
    local tex_ref = atlas.TexRef
    local tex_w = atlas.TexData.Width
    local tex_h = atlas.TexData.Height
    local visible
    open, visible = ImGui.Begin("Example: Image Viewer", open)
    if visible then
        ExampleImageViewer_DrawOptions(image_viewer)
        local canvas_size = ImGui.GetContentRegionAvail()
        local canvas_min_size = ImGui.IsWindowAppearing() and ImVec2(3.0 * tex_w, 4.0 * tex_h) or ImVec2(1.0, 1.0)
        canvas_size = ImVec2(IM_MAX(canvas_size.x, canvas_min_size.x), IM_MAX(canvas_size.y, canvas_min_size.y))
        ExampleImageViewer_DrawCanvas(image_viewer, canvas_size, tex_ref, tex_w, tex_h)
    end
    ImGui.End()

    return open
end

end

local ShowExampleAppCustomRendering do

local sz = 42.0
local base_rounding = 8.0
local base_thickness = 3.0
local animate_rounding = false
local animate_thickness = false
local ngon_segments = 6
local circle_segments_override = false
local circle_segments_override_v = 12
local curve_segments_override = false
local curve_segments_override_v = 8
local colf_stroke = ImVec4(1.000, 0.384, 0.169, 1.000)
local colf_fill = ImVec4(0.416, 0.378, 0.420, 1.000)
local prim_stroke_flags = ImDrawFlags.None
local prim_other_flags = ImDrawFlags.AALineEnds
local scope_flags
local concave_shape = { ImVec2(0.0, 0.0), ImVec2(0.3, 0.0), ImVec2(0.3, 0.7), ImVec2(0.7, 0.7), ImVec2(0.7, 0.0), ImVec2(1.0, 0.0), ImVec2(1.0, 1.0), ImVec2(0.0, 1.0) }
local zigzag_shape = { ImVec2(0.0, 0.0), ImVec2(0.9, 0.0), ImVec2(1.0, 0.1), ImVec2(1.0, 0.9), ImVec2(0.9, 1.0), ImVec2(0.3, 1.0), ImVec2(0.3, 0.4), ImVec2(0.9, 0.4) }
local points = ImVector()
local scrolling = ImVec2(0.0, 0.0)
local opt_enable_grid = true
local opt_enable_context_menu = true
local adding_line = false
local draw_bg = true
local draw_fg = true

function ShowExampleAppCustomRendering(open)
    local _, visible
    open, visible = ImGui.Begin("Example: Custom rendering", open)
    if not visible then
        ImGui.End()
        return open
    end

    if ImGui.BeginTabBar("##TabBar") then
        _, visible = ImGui.BeginTabItem("Primitives")
        if visible then
            ImGui.PushItemWidth(-ImGui.GetFontSize() * 15)
            ImGui.PushItemFlag(ImGuiItemFlags.LiveEditOnInput, true)
            local draw_list = ImGui.GetWindowDrawList()

            ImGui.Text("Gradients")
            local gradient_size = ImVec2(ImGui.CalcItemWidth(), ImGui.GetFrameHeight())
            do
                ImGui.InvisibleButton("##gradient1", gradient_size)
                local col_a = ImGui.GetColorU32(IM_COL32(0, 0, 0, 255), nil, true)
                local col_b = ImGui.GetColorU32(IM_COL32(255, 255, 255, 255), nil, true)
                draw_list:AddRectFilledMultiColor(ImGui.GetItemRectMin(), ImGui.GetItemRectMax(), col_a, col_b, col_b, col_a)
            end
            do
                ImGui.InvisibleButton("##gradient2", gradient_size)
                local col_a = ImGui.GetColorU32(IM_COL32(0, 255, 0, 255), nil, true)
                local col_b = ImGui.GetColorU32(IM_COL32(255, 0, 0, 255), nil, true)
                draw_list:AddRectFilledMultiColor(ImGui.GetItemRectMin(), ImGui.GetItemRectMax(), col_a, col_b, col_b, col_a)
            end

            ImGui.Text("All primitives")
            sz = ImGui.DragFloat("Size", sz, 0.2, 0.2, 100.0, "%.0f")

            local rounding_anim_period = 3.0
            local rounding_wave = 1.0 - math.abs(math.fmod(ImGui.GetTime(), rounding_anim_period) * (2.0 / rounding_anim_period) - 1.0)
            local rounding = animate_rounding and ImTrunc(rounding_wave * base_rounding * 10.0) / 10.0 or base_rounding
            base_rounding = ImGui.DragFloat("Rounding", base_rounding, 0.02, 0.0, 32.0, "%.1f"); ImGui.SameLine()
            _, animate_rounding = ImGui.Checkbox("Animate##rounding", animate_rounding); ImGui.SameLine()
            ImGui.Text("%.2f", rounding)

            local thickness_anim_period = 5.0
            local thickness_wave = 1.0 - math.abs(math.fmod(ImGui.GetTime(), thickness_anim_period) * (2.0 / thickness_anim_period) - 1.0)
            local thickness = animate_thickness and thickness_wave * base_thickness or base_thickness
            base_thickness = ImGui.DragFloat("Thickness", base_thickness, 0.02, 0.0, 32.0, "%.02f"); ImGui.SameLine()
            _, animate_thickness = ImGui.Checkbox("Animate##thickness", animate_thickness); ImGui.SameLine()
            ImGui.Text("%.2f", thickness)

            ngon_segments = ImGui.SliderInt("N-gon sides", ngon_segments, 3, 12)
            _, circle_segments_override = ImGui.Checkbox("##CircleSegmentOverride", circle_segments_override)
            ImGui.SameLine(0.0, ImGui.GetStyle().ItemInnerSpacing.x)
            local changed
            circle_segments_override_v, changed = ImGui.SliderInt("Circle segments override", circle_segments_override_v, 3, 30)
            circle_segments_override = circle_segments_override or changed
            _, curve_segments_override = ImGui.Checkbox("##CurvesSegmentOverride", curve_segments_override)
            ImGui.SameLine(0.0, ImGui.GetStyle().ItemInnerSpacing.x)
            curve_segments_override_v, changed = ImGui.SliderInt("Curves segments override", curve_segments_override_v, 3, 30)
            curve_segments_override = curve_segments_override or changed
            ImGui.ColorEdit4("Stroke Color", colf_stroke)
            ImGui.ColorEdit4("Fill Color", colf_fill)

            ImGui.SeparatorText("Per primitive flags (AddXXX functions)")
            _, prim_stroke_flags = ImGui.RadioButton("Default", prim_stroke_flags, ImDrawFlags.None); ImGui.SameLine()
            _, prim_stroke_flags = ImGui.RadioButton("Inside", prim_stroke_flags, ImDrawFlags.StrokeInside); ImGui.SameLine()
            _, prim_stroke_flags = ImGui.RadioButton("Center", prim_stroke_flags, ImDrawFlags.StrokeCenter); ImGui.SameLine()
            _, prim_stroke_flags = ImGui.RadioButton("CenterBiased", prim_stroke_flags, ImDrawFlags.StrokeCenterBiased); ImGui.SameLine()
            _, prim_stroke_flags = ImGui.RadioButton("Outside", prim_stroke_flags, ImDrawFlags.StrokeOutside); ImGui.SameLine()
            _, prim_stroke_flags = ImGui.RadioButton("Legacy", prim_stroke_flags, ImDrawFlags.StrokeLegacy)
            _, prim_other_flags = ImGui.CheckboxFlags("AAFill", prim_other_flags, ImDrawFlags.AAFill); ImGui.SameLine()
            _, prim_other_flags = ImGui.CheckboxFlags("AALines", prim_other_flags, ImDrawFlags.AALines); ImGui.SameLine()
            _, prim_other_flags = ImGui.CheckboxFlags("AALineEnds", prim_other_flags, ImDrawFlags.AALineEnds); ImGui.SameLine()
            _, prim_other_flags = ImGui.CheckboxFlags("JoinMiter", prim_other_flags, ImDrawFlags.JoinMiter); ImGui.SameLine()
            _, prim_other_flags = ImGui.CheckboxFlags("CapSquare", prim_other_flags, ImDrawFlags.CapSquare)

            if scope_flags == nil then scope_flags = bit.band(draw_list.Flags, ImDrawFlags.AllowInPushScope_) end
            ImGui.SeparatorText("Current ImDrawList flags (e.g. PushDrawFlag function)")
            ImGui.PushID("ScopeFlags")
            _, scope_flags = ImGui.CheckboxFlags("AAFill", scope_flags, ImDrawFlags.AAFill); ImGui.SameLine()
            _, scope_flags = ImGui.CheckboxFlags("AALines", scope_flags, ImDrawFlags.AALines); ImGui.SameLine()
            _, scope_flags = ImGui.CheckboxFlags("AALineEnds", scope_flags, ImDrawFlags.AALineEnds); ImGui.SameLine()
            _, scope_flags = ImGui.CheckboxFlags("StrokeLegacy", scope_flags, ImDrawFlags.StrokeLegacy)
            ImGui.PopID()
            ImGui.Spacing()

            draw_list:PushDrawFlag(ImDrawFlags.AllowInPushScope_, false)
            draw_list:PushDrawFlag(scope_flags, true)
            local flags = bit.bor(prim_stroke_flags, prim_other_flags)

            local start_pos = ImGui.GetCursorScreenPos()
            local pi = 3.141592
            local step = sz + 10.0
            local corners_tl_br = bit.bor(ImDrawFlags.RoundTopLeft, ImDrawFlags.RoundBottomRight)
            local half_sz = sz * 0.5
            local circle_segments = circle_segments_override and circle_segments_override_v or 0
            local curve_segments = curve_segments_override and curve_segments_override_v or 0
            local cp3 = { ImVec2(0.0, sz * 0.6), ImVec2(sz * 0.5, -sz * 0.4), ImVec2(sz, sz) }
            local cp4 = { ImVec2(0.0, 0.0), ImVec2(sz * 1.3, sz * 0.3), ImVec2(sz - sz * 1.3, sz - sz * 0.3), ImVec2(sz, sz) }
            local rotating_square = {}
            for side = 0, 3 do
                local t = ImGui.GetTime() * 0.1 + side * pi * 0.5
                rotating_square[side + 1] = ImVec2(math.cos(t) * half_sz, math.sin(t) * half_sz)
            end

            local x = start_pos.x
            local y = start_pos.y
            for row = 0, 3 do
                x = start_pos.x
                local draw_fill = row == 2 or row == 3
                local draw_strokes = row == 0 or row == 1 or row == 3
                if draw_fill then
                    local col = ImGui.ColorConvertFloat4ToU32(colf_fill)
                    draw_list:AddNgonFilled(ImVec2(x + half_sz, y + half_sz), half_sz, col, ngon_segments); x = x + step
                    draw_list:AddCircleFilled(ImVec2(x + half_sz, y + half_sz), half_sz, col, circle_segments); x = x + step
                    draw_list:AddEllipseFilled(ImVec2(x + half_sz, y + half_sz), ImVec2(half_sz, sz * 0.3), col, -0.3, circle_segments); x = x + step
                    draw_list:AddRectFilled(ImVec2(x, y), ImVec2(x + sz, y + sz), col, 0.0, flags); x = x + step
                    draw_list:AddRectFilled(ImVec2(x, y), ImVec2(x + sz, y + sz), col, rounding, flags); x = x + step
                    draw_list:AddRectFilled(ImVec2(x, y), ImVec2(x + sz, y + sz), col, rounding, bit.bor(flags, corners_tl_br)); x = x + step
                    draw_list:AddTriangleFilled(ImVec2(x + sz * 0.5, y), ImVec2(x + sz, y + sz), ImVec2(x, y + sz), col); x = x + step
                    draw_list:AddTriangleFilled(ImVec2(x + sz * 0.2, y), ImVec2(x + sz * 0.4, y + sz), ImVec2(x, y + sz), col); x = x + step - ImTrunc(sz * 0.6)

                    for _, p in ipairs(concave_shape) do draw_list:PathLineTo(ImVec2(x + ImTrunc(sz * p.x), y + ImTrunc(sz * p.y))) end
                    draw_list:PathFillConcave(col)
                    x = x + step
                    for _, p in ipairs(zigzag_shape) do draw_list:PathLineTo(ImVec2(x + ImTrunc(sz * p.x), y + ImTrunc(sz * p.y))) end
                    draw_list:PathFillConcave(col)
                    x = x + step

                    draw_list:AddRectFilled(ImVec2(x, y), ImVec2(x + sz, y + thickness), col); x = x + step
                    draw_list:AddRectFilled(ImVec2(x, y), ImVec2(x + thickness, y + sz), col); x = x + step - ImTrunc(half_sz)
                    if not (draw_fill and draw_strokes) then
                        local block_sz, off = 1, 0
                        while block_sz < 16 and off + block_sz <= sz do
                            draw_list:AddRectFilled(ImVec2(x, y + off), ImVec2(x + block_sz, y + off + block_sz), col)
                            off = off + block_sz + 1
                            block_sz = block_sz + 1
                        end
                    end
                    x = x + step - ImTrunc(half_sz)

                    for n = 1, 4 do draw_list:PathLineTo(ImVec2(x + half_sz + rotating_square[n].x, y + half_sz + rotating_square[n].y)) end
                    draw_list:PathFillConvex(col, flags)
                    x = x + step
                    draw_list:PathArcTo(ImVec2(x + half_sz, y + half_sz), half_sz, pi * -0.5, pi * 1.1)
                    draw_list:PathFillConvex(col)
                    x = x + step
                    draw_list:PathLineTo(ImVec2(x + cp3[1].x, y + cp3[1].y))
                    draw_list:PathBezierQuadraticCurveTo(ImVec2(x + cp3[2].x, y + cp3[2].y), ImVec2(x + cp3[3].x, y + cp3[3].y), curve_segments)
                    draw_list:PathFillConvex(col)
                    x = x + step
                    if not (draw_fill and draw_strokes) then
                        draw_list:AddRectFilledMultiColor(ImVec2(x, y), ImVec2(x + sz, y + sz), IM_COL32(0, 0, 0, 255), IM_COL32(255, 0, 0, 255), IM_COL32(255, 255, 0, 255), IM_COL32(0, 255, 0, 255))
                        x = x + step
                    end
                end
                if draw_fill and draw_strokes then x = start_pos.x end
                if draw_strokes then
                    local col = ImGui.ColorConvertFloat4ToU32(colf_stroke)
                    local th = row == 0 and 1.0 or thickness
                    draw_list:AddNgon(ImVec2(x + half_sz, y + half_sz), half_sz, col, ngon_segments, th, flags); x = x + step
                    draw_list:AddCircle(ImVec2(x + half_sz, y + half_sz), half_sz, col, circle_segments, th, flags); x = x + step
                    draw_list:AddEllipse(ImVec2(x + half_sz, y + half_sz), ImVec2(half_sz, sz * 0.3), col, -0.3, circle_segments, th, flags); x = x + step
                    draw_list:AddRect(ImVec2(x, y), ImVec2(x + sz, y + sz), col, 0.0, th, flags); x = x + step
                    draw_list:AddRect(ImVec2(x, y), ImVec2(x + sz, y + sz), col, rounding, th, flags); x = x + step
                    draw_list:AddRect(ImVec2(x, y), ImVec2(x + sz, y + sz), col, rounding, th, bit.bor(flags, corners_tl_br)); x = x + step
                    draw_list:AddTriangle(ImVec2(x + sz * 0.5, y), ImVec2(x + sz, y + sz), ImVec2(x, y + sz), col, th, flags); x = x + step
                    draw_list:AddTriangle(ImVec2(x + sz * 0.2, y), ImVec2(x + sz * 0.4, y + sz), ImVec2(x, y + sz), col, th, flags); x = x + step - ImTrunc(sz * 0.6)

                    for _, p in ipairs(concave_shape) do draw_list:PathLineTo(ImVec2(x + ImTrunc(sz * p.x), y + ImTrunc(sz * p.y))) end
                    draw_list:PathStroke(col, th, bit.bor(flags, ImDrawFlags.Closed))
                    x = x + step
                    for _, p in ipairs(zigzag_shape) do draw_list:PathLineTo(ImVec2(x + ImTrunc(sz * p.x), y + ImTrunc(sz * p.y))) end
                    draw_list:PathStroke(col, th, bit.bor(flags, ImDrawFlags.Closed))
                    x = x + step

                    local off = ImTrunc(sz * 0.4)
                    draw_list:AddLineH(x, x + sz, y, col, th, flags)
                    draw_list:AddLine(ImVec2(x, y + off), ImVec2(x + sz, y + off), col, th, flags)
                    x = x + step
                    draw_list:AddLineV(x, y, y + sz, col, th, flags)
                    draw_list:AddLine(ImVec2(x + off, y + sz), ImVec2(x + off, y), col, th, flags)
                    x = x + step - ImTrunc(half_sz)
                    if not (draw_fill and draw_strokes) then
                        draw_list:AddLine(ImVec2(x, y), ImVec2(x + half_sz, y + sz), col, th, flags)
                        draw_list:AddLine(ImVec2(x, y + sz), ImVec2(x + half_sz, y), col, th, flags)
                    end
                    x = x + step - ImTrunc(half_sz)
                    for n = 1, 4 do draw_list:PathLineTo(ImVec2(x + half_sz + rotating_square[n].x, y + half_sz + rotating_square[n].y)) end
                    draw_list:PathStroke(col, th, bit.bor(flags, ImDrawFlags.Closed))
                    x = x + step
                    draw_list:PathArcTo(ImVec2(x + half_sz, y + half_sz), half_sz, pi * -0.5, pi * 1.1)
                    draw_list:PathStroke(col, th, flags)
                    x = x + step
                    draw_list:AddBezierQuadratic(ImVec2(x + cp3[1].x, y + cp3[1].y), ImVec2(x + cp3[2].x, y + cp3[2].y), ImVec2(x + cp3[3].x, y + cp3[3].y), col, th, curve_segments, flags)
                    x = x + step
                    if not (draw_fill and draw_strokes) then
                        draw_list:AddBezierCubic(ImVec2(x + cp4[1].x, y + cp4[1].y), ImVec2(x + cp4[2].x, y + cp4[2].y), ImVec2(x + cp4[3].x, y + cp4[3].y), ImVec2(x + cp4[4].x, y + cp4[4].y), col, th, curve_segments, flags)
                        x = x + step
                    end
                end
                y = y + step
            end

            ImGui.Dummy(ImVec2(step * 15.5, step * 4.0))
            draw_list:PopDrawFlag()
            draw_list:PopDrawFlag()
            ImGui.Text("ImDrawList Vector Rendering Reference:")
            ImGui.TextLinkOpenURL("https://github.com/ocornut/imgui/wiki/Draw-List")
            ImGui.PopItemFlag()
            ImGui.PopItemWidth()
            ImGui.EndTabItem()
        end

        _, visible = ImGui.BeginTabItem("Canvas")
        if visible then
            _, opt_enable_grid = ImGui.Checkbox("Enable grid", opt_enable_grid)
            _, opt_enable_context_menu = ImGui.Checkbox("Enable context menu", opt_enable_context_menu)
            ImGui.Text("Mouse Left: drag to add lines,\nMouse Right: drag to scroll, click for context menu.")

            local canvas_p0 = ImGui.GetCursorScreenPos()
            local canvas_sz = ImGui.GetContentRegionAvail()
            if canvas_sz.x < 50.0 then canvas_sz.x = 50.0 end
            if canvas_sz.y < 50.0 then canvas_sz.y = 50.0 end
            local canvas_p1 = ImVec2(canvas_p0.x + canvas_sz.x, canvas_p0.y + canvas_sz.y)
            local io = ImGui.GetIO()
            local draw_list = ImGui.GetWindowDrawList()
            draw_list:AddRectFilled(canvas_p0, canvas_p1, IM_COL32(50, 50, 50, 255))
            draw_list:AddRect(canvas_p0, canvas_p1, IM_COL32(255, 255, 255, 255))

            ImGui.InvisibleButton("canvas", canvas_sz, bit.bor(ImGuiButtonFlags.MouseButtonLeft, ImGuiButtonFlags.MouseButtonRight))
            local is_hovered = ImGui.IsItemHovered()
            local is_active = ImGui.IsItemActive()
            local origin = ImVec2(canvas_p0.x + scrolling.x, canvas_p0.y + scrolling.y)
            local mouse_pos_in_canvas = ImVec2(io.MousePos.x - origin.x, io.MousePos.y - origin.y)

            if is_hovered and not adding_line and ImGui.IsMouseClicked(ImGuiMouseButton.Left) then
                points:push_back(ImVec2(mouse_pos_in_canvas.x, mouse_pos_in_canvas.y))
                points:push_back(ImVec2(mouse_pos_in_canvas.x, mouse_pos_in_canvas.y))
                adding_line = true
            end
            if adding_line then
                ImVec2_Copy(points:back(), mouse_pos_in_canvas)
                if not ImGui.IsMouseDown(ImGuiMouseButton.Left) then adding_line = false end
            end

            local mouse_threshold_for_pan = opt_enable_context_menu and -1.0 or 0.0
            if is_active and ImGui.IsMouseDragging(ImGuiMouseButton.Right, mouse_threshold_for_pan) then
                scrolling.x = scrolling.x + io.MouseDelta.x
                scrolling.y = scrolling.y + io.MouseDelta.y
            end

            local drag_delta = ImGui.GetMouseDragDelta(ImGuiMouseButton.Right)
            if opt_enable_context_menu and drag_delta.x == 0.0 and drag_delta.y == 0.0 then
                ImGui.OpenPopupOnItemClick("context", ImGuiPopupFlags.MouseButtonRight)
            end
            if ImGui.BeginPopup("context") then
                if adding_line then points:resize(points.Size - 2) end
                adding_line = false
                if ImGui.MenuItem("Remove one", nil, false, points.Size > 0) then points:resize(points.Size - 2) end
                if ImGui.MenuItem("Remove all", nil, false, points.Size > 0) then points:clear() end
                ImGui.EndPopup()
            end

            draw_list:PushClipRect(canvas_p0, canvas_p1, true)
            if opt_enable_grid then
                local GRID_STEP = 64.0
                local x = math.fmod(scrolling.x, GRID_STEP)
                while x < canvas_sz.x do
                    draw_list:AddLineV(canvas_p0.x + x, canvas_p0.y, canvas_p1.y, IM_COL32(200, 200, 200, 40))
                    x = x + GRID_STEP
                end
                local y = math.fmod(scrolling.y, GRID_STEP)
                while y < canvas_sz.y do
                    draw_list:AddLineH(canvas_p0.x, canvas_p1.x, canvas_p0.y + y, IM_COL32(200, 200, 200, 40))
                    y = y + GRID_STEP
                end
            end
            for n = 1, points.Size, 2 do
                draw_list:AddLine(ImVec2(origin.x + points[n].x, origin.y + points[n].y), ImVec2(origin.x + points[n + 1].x, origin.y + points[n + 1].y), IM_COL32(255, 255, 0, 255), 2.0)
            end
            draw_list:PopClipRect()
            ImGui.EndTabItem()
        end

        _, visible = ImGui.BeginTabItem("BG/FG draw lists")
        if visible then
            _, draw_bg = ImGui.Checkbox("Draw in Background draw list", draw_bg)
            ImGui.SameLine(); HelpMarker("The Background draw list will be rendered below every Dear ImGui windows.")
            _, draw_fg = ImGui.Checkbox("Draw in Foreground draw list", draw_fg)
            ImGui.SameLine(); HelpMarker("The Foreground draw list will be rendered over every Dear ImGui windows.")
            local window_pos = ImGui.GetWindowPos()
            local window_size = ImGui.GetWindowSize()
            local window_center = ImVec2(window_pos.x + window_size.x * 0.5, window_pos.y + window_size.y * 0.5)
            if draw_bg then ImGui.GetBackgroundDrawList():AddCircle(window_center, window_size.x * 0.6, IM_COL32(255, 0, 0, 200), 0, 10 + 4) end
            if draw_fg then ImGui.GetForegroundDrawList():AddCircle(window_center, window_size.y * 0.6, IM_COL32(0, 255, 0, 200), 0, 10) end
            ImGui.EndTabItem()
        end

        _, visible = ImGui.BeginTabItem("Draw Channels")
        if visible then
            local draw_list = ImGui.GetWindowDrawList()
            do
                ImGui.Text("Blue shape is drawn first: appears in back")
                ImGui.Text("Red shape is drawn after: appears in front")
                local p0 = ImGui.GetCursorScreenPos()
                draw_list:AddRectFilled(ImVec2(p0.x, p0.y), ImVec2(p0.x + 50, p0.y + 50), IM_COL32(0, 0, 255, 255))
                draw_list:AddRectFilled(ImVec2(p0.x + 25, p0.y + 25), ImVec2(p0.x + 75, p0.y + 75), IM_COL32(255, 0, 0, 255))
                ImGui.Dummy(ImVec2(75, 75))
            end
            ImGui.Separator()
            do
                ImGui.Text("Blue shape is drawn first, into channel 1: appears in front")
                ImGui.Text("Red shape is drawn after, into channel 0: appears in back")
                local p1 = ImGui.GetCursorScreenPos()
                draw_list:ChannelsSplit(2)
                draw_list:ChannelsSetCurrent(1)
                draw_list:AddRectFilled(ImVec2(p1.x, p1.y), ImVec2(p1.x + 50, p1.y + 50), IM_COL32(0, 0, 255, 255))
                draw_list:ChannelsSetCurrent(0)
                draw_list:AddRectFilled(ImVec2(p1.x + 25, p1.y + 25), ImVec2(p1.x + 75, p1.y + 75), IM_COL32(255, 0, 0, 255))
                draw_list:ChannelsMerge()
                ImGui.Dummy(ImVec2(75, 75))
                ImGui.Text("After reordering, contents of channel 0 appears below channel 1.")
            end
            ImGui.EndTabItem()
        end
        ImGui.EndTabBar()
    end
    ImGui.End()
    return open
end

end

local ShowExampleAppLongText do

local test_type = 1
local log = ImGuiTextBuffer()
local lines = 0

function ShowExampleAppLongText(open)
    ImGui.SetNextWindowSize(ImVec2(520, 600), ImGuiCond.FirstUseEver)
    local ret
    open, ret = ImGui.Begin("Example: Long text display", open)
    if not ret then
        ImGui.End()
        return open
    end

    ImGui.Text("Printing unusually long amount of text.")
    test_type = ImGui.Combo("Test type", test_type,
        "Single call to TextUnformatted()\0" ..
        "Multiple calls to Text(), clipped\0" ..
        "Multiple calls to Text(), not clipped (slow)\0")
    ImGui.Text("Buffer contents: %d lines, %d bytes", lines, log:size())
    if ImGui.Button("Clear") then
        log:clear()
        lines = 0
    end
    ImGui.SameLine()
    if ImGui.Button("Add 1000 lines") then
        for i = 0, 999 do
            log:appendf("%i The quick brown fox jumps over the lazy dog\n", lines + i)
        end
        lines = lines + 1000
    end

    ImGui.BeginChild("Log")
    if test_type == 1 then
        local text = log:c_str()
        ImGui.TextUnformatted(text, log:end_())
    elseif test_type == 2 then
        ImGui.PushStyleVar(ImGuiStyleVar.ItemSpacing, ImVec2(0, 0))
        local clipper = ImGuiListClipper()
        clipper:Begin(lines)
        while clipper:Step() do
            for i = clipper.DisplayStart, clipper.DisplayEnd - 1 do
                ImGui.Text("%i The quick brown fox jumps over the lazy dog", i - 1)
            end
        end
        ImGui.PopStyleVar()
    elseif test_type == 3 then
        ImGui.PushStyleVar(ImGuiStyleVar.ItemSpacing, ImVec2(0, 0))
        for i = 0, lines - 1 do
            ImGui.Text("%i The quick brown fox jumps over the lazy dog", i)
        end
        ImGui.PopStyleVar()
    end
    ImGui.EndChild()
    ImGui.End()
    return open
end

end

local ShowExampleAppFullscreen do

local use_work_area = true
local flags = bit.bor(ImGuiWindowFlags.NoDecoration, ImGuiWindowFlags.NoMove, ImGuiWindowFlags.NoSavedSettings)

function ShowExampleAppFullscreen(open)
    local viewport = ImGui.GetMainViewport()
    ImGui.SetNextWindowPos(use_work_area and viewport.WorkPos or viewport.Pos)
    ImGui.SetNextWindowSize(use_work_area and viewport.WorkSize or viewport.Size)

    local ret
    open, ret = ImGui.Begin("Example: Fullscreen window", open, flags)
    if ret then
        _, use_work_area = ImGui.Checkbox("Use work area instead of main area", use_work_area)
        ImGui.SameLine()

        _, flags = ImGui.CheckboxFlags("ImGuiWindowFlags.NoBackground", flags, ImGuiWindowFlags.NoBackground)
        _, flags = ImGui.CheckboxFlags("ImGuiWindowFlags.NoDecoration", flags, ImGuiWindowFlags.NoDecoration)
        ImGui.Indent()
        _, flags = ImGui.CheckboxFlags("ImGuiWindowFlags.NoTitleBar", flags, ImGuiWindowFlags.NoTitleBar)
        _, flags = ImGui.CheckboxFlags("ImGuiWindowFlags.NoCollapse", flags, ImGuiWindowFlags.NoCollapse)
        _, flags = ImGui.CheckboxFlags("ImGuiWindowFlags.NoScrollbar", flags, ImGuiWindowFlags.NoScrollbar)
        ImGui.Unindent()

        if open and ImGui.Button("Close this window") then
            open = false
        end
    end
    ImGui.End()

    return open
end

end

do

local demo_data = ImGuiDemoWindowData()

local no_titlebar       = false
local no_scrollbar      = false
local no_menu           = false
local no_move           = false
local no_resize         = false
local no_collapse       = false
local no_close          = false
local no_nav            = false
local no_background     = false
local no_bring_to_front = false
local no_docking        = false
local unsaved_document  = false

function ImGui.ShowDemoWindow(open)
    if demo_data.ShowAppCustomRendering then demo_data.ShowAppCustomRendering = ShowExampleAppCustomRendering(demo_data.ShowAppCustomRendering) end
    if demo_data.ShowAppImageViewer then demo_data.ShowAppImageViewer = ShowExampleAppImageViewer(demo_data.ShowAppImageViewer) end
    if demo_data.ShowAppFullscreen then demo_data.ShowAppFullscreen = ShowExampleAppFullscreen(demo_data.ShowAppFullscreen) end
    if demo_data.ShowAppLongText then demo_data.ShowAppLongText = ShowExampleAppLongText(demo_data.ShowAppLongText) end

    if demo_data.ShowMetrics then
        demo_data.ShowMetrics = ImGui.ShowMetricsWindow(demo_data.ShowMetrics)
    end
    if demo_data.ShowStyleEditor then
        demo_data.ShowStyleEditor = ImGui.Begin("ImGui Sincerely Style Editor", demo_data.ShowStyleEditor)
        ImGui.ShowStyleEditor()
        ImGui.End()
    end

    local window_flags = 0
    if no_titlebar       then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoTitleBar) end
    if no_scrollbar      then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoScrollbar) end
    if not no_menu       then window_flags = bit.bor(window_flags, ImGuiWindowFlags.MenuBar) end
    if no_move           then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoMove) end
    if no_resize         then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoResize) end
    if no_collapse       then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoCollapse) end
    if no_nav            then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoNav) end
    if no_background     then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoBackground) end
    if no_bring_to_front then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoBringToFrontOnFocus) end
    if no_docking        then window_flags = bit.bor(window_flags, ImGuiWindowFlags.NoDocking) end
    if unsaved_document  then window_flags = bit.bor(window_flags, ImGuiWindowFlags.UnsavedDocument) end
    if no_close          then open = nil end

    if not no_menu then window_flags = bit.bor(window_flags, ImGuiWindowFlags.MenuBar) end

    local ret -- is_visible
    open, ret = ImGui.Begin("ImGui Sincerely Demo", open, window_flags)
    if not ret then
        ImGui.End()
        return open
    end

    local label_width_base = ImGui.GetFontSize() * 12
    local label_width_max = ImGui.GetContentRegionAvail().x * 0.40
    local label_width = IM_MIN(label_width_base, label_width_max)
    ImGui.PushItemWidth(-label_width)

    DemoWindowMenuBar(demo_data)

    if ImGui.CollapsingHeader("Help") then
        ImGui.SeparatorText("ABOUT THIS DEMO:")
    end

    if ImGui.CollapsingHeader("Configuration") then
        
    end

    if ImGui.CollapsingHeader("Window Options") then
        if ImGui.BeginTable("split", 3) then
            ImGui.TableNextColumn() _, no_titlebar       = ImGui.Checkbox("No titlebar", no_titlebar)
            ImGui.TableNextColumn() _, no_scrollbar      = ImGui.Checkbox("No scrollbar", no_scrollbar)
            ImGui.TableNextColumn() _, no_menu           = ImGui.Checkbox("No menu", no_menu)
            ImGui.TableNextColumn() _, no_move           = ImGui.Checkbox("No move", no_move)
            ImGui.TableNextColumn() _, no_resize         = ImGui.Checkbox("No resize", no_resize)
            ImGui.TableNextColumn() _, no_collapse       = ImGui.Checkbox("No collapse", no_collapse)
            ImGui.TableNextColumn() _, no_close          = ImGui.Checkbox("No close", no_close)
            ImGui.TableNextColumn() _, no_nav            = ImGui.Checkbox("No nav", no_nav)
            ImGui.TableNextColumn() _, no_background     = ImGui.Checkbox("No background", no_background)
            ImGui.TableNextColumn() _, no_bring_to_front = ImGui.Checkbox("No bring to front", no_bring_to_front)
            ImGui.TableNextColumn() _, no_docking        = ImGui.Checkbox("No docking", no_docking)
            ImGui.TableNextColumn() _, unsaved_document  = ImGui.Checkbox("Unsaved document", unsaved_document)
            ImGui.EndTable()
        end
    end

    DemoWindowWidgets(demo_data)
    DemoWindowLayout()
    DemoWindowPopups()
    DemoWindowTables()
    DemoWindowInputs()

    ImGui.End()

    return open
end

end
