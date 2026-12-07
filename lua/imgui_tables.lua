--- ImGui Sincerely WIP
-- (Tables and Columns Code)

--- @type ImGuiContext?
local GImGui

-- Sets local `GImGui` in this file(imgui_tables.lua).
-- This is currently only used in main code `ImGui.SetCurrentContext()`
--- @param ctx ImGuiContext?
function ImGui._SetCurrentContext_Tables(ctx)
    GImGui = ctx
end

--- @param flags        ImGuiTableFlags
--- @param outer_window ImGuiWindow
--- @return ImGuiTableFlags
local function TableFixFlags(flags, outer_window)
    -- Adjust flags: set default sizing policy
    if bit.band(flags, ImGuiTableFlags.SizingMask_) == 0 then
        flags = bit.bor(flags, (bit.band(flags, ImGuiTableFlags.ScrollX) ~= 0 or bit.band(outer_window.Flags, ImGuiWindowFlags.AlwaysAutoResize) ~= 0) and ImGuiTableFlags.SizingFixedFit or ImGuiTableFlags.SizingStretchSame)
    end

    -- Adjust flags: enable NoKeepColumnsVisible when using ImGuiTableFlags_SizingFixedSame
    if bit.band(flags, ImGuiTableFlags.SizingMask_) == ImGuiTableFlags.SizingFixedSame then
        flags = bit.bor(flags, ImGuiTableFlags.NoKeepColumnsVisible)
    end

    -- Adjust flags: enforce borders when resizable
    if bit.band(flags, ImGuiTableFlags.Resizable) ~= 0 then
        flags = bit.bor(flags, ImGuiTableFlags.BordersInnerV)
    end

    -- Adjust flags: disable NoHostExtendX/NoHostExtendY if we have any scrolling going on
    if bit.band(flags, bit.bor(ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY)) ~= 0 then
        flags = bit.band(flags, bit.bnot(bit.bor(ImGuiTableFlags.NoHostExtendX, ImGuiTableFlags.NoHostExtendY)))
    end

    -- Adjust flags: NoBordersInBodyUntilResize takes priority over NoBordersInBody
    if bit.band(flags, ImGuiTableFlags.NoBordersInBodyUntilResize) ~= 0 then
        flags = bit.band(flags, bit.bnot(ImGuiTableFlags.NoBordersInBody))
    end

    -- Adjust flags: disable saved settings if there's nothing to save
    if bit.band(flags, bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Sortable)) == 0 then
        flags = bit.bor(flags, ImGuiTableFlags.NoSavedSettings)
    end

    -- Inherit _NoSavedSettings from top-level window (child windows always have _NoSavedSettings set)
    if bit.band(outer_window.RootWindow.Flags, ImGuiWindowFlags.NoSavedSettings) ~= 0 then
        flags = bit.bor(flags, ImGuiTableFlags.NoSavedSettings)
    end

    return flags
end

--- @param str_id        string
--- @param columns_count int
--- @param flags?        ImGuiTableFlags
--- @param outer_size?   ImVec2
--- @param inner_width?  float
function ImGui.BeginTable(str_id, columns_count, flags, outer_size, inner_width)
    if flags       == nil then flags       = 0                end
    if outer_size  == nil then outer_size  = ImVec2(0.0, 0.0) end
    if inner_width == nil then inner_width = 0.0              end

    -- TODO:
    return true
end

--- @param tbl      ImGuiTable
--- @param column   ImGuiTableColumn
--- @param column_n int # 1-based
--- @param flags_in ImGuiTableColumnFlags
local function TableSetupColumnFlags(tbl, column, column_n, flags_in)
    local flags = flags_in

    -- Sizing Policy
    if bit.band(flags, ImGuiTableColumnFlags.WidthMask_) == 0 then
        local table_sizing_policy = bit.band(tbl.Flags, ImGuiTableFlags.SizingMask_)
        if table_sizing_policy == ImGuiTableFlags.SizingFixedFit or table_sizing_policy == ImGuiTableFlags.SizingFixedSame then
            flags = bit.bor(flags, ImGuiTableColumnFlags.WidthFixed)
        else
            flags = bit.bor(flags, ImGuiTableColumnFlags.WidthStretch)
        end
    else
        IM_ASSERT(ImIsPowerOfTwo(bit.band(flags, ImGuiTableColumnFlags.WidthMask_)))
    end

    -- Resize
    if bit.band(tbl.Flags, ImGuiTableFlags.Resizable) == 0 then
        flags = bit.bor(flags, ImGuiTableColumnFlags.NoResize)
    end

    -- Sorting
    if bit.band(flags, ImGuiTableColumnFlags.NoSortAscending) ~= 0 and bit.band(flags, ImGuiTableColumnFlags.NoSortDescending) ~= 0 then
        flags = bit.bor(flags, ImGuiTableColumnFlags.NoSort)
    end

    -- Indentation
    if bit.band(flags, ImGuiTableColumnFlags.IndentMask_) == 0 then
        flags = bit.bor(flags, column_n == 1 and ImGuiTableColumnFlags.IndentEnable or ImGuiTableColumnFlags.IndentDisable)
    end

    -- Preserve status flags
    column.Flags = bit.bor(flags, bit.band(column.Flags, ImGuiTableColumnFlags.StatusMask_))

    -- Build an ordered list of available sort directions
    column.SortDirectionsAvailCount, column.SortDirectionsAvailMask, column.SortDirectionsAvailList = 0, 0, 0
    if bit.band(tbl.Flags, ImGuiTableFlags.Sortable) ~= 0 then
        local count, mask, list = 0, 0, 0
        if bit.band(flags, ImGuiTableColumnFlags.PreferSortAscending) ~= 0 and bit.band(flags, ImGuiTableColumnFlags.NoSortAscending) == 0 then
            mask = bit.bor(mask, bit.lshift(1, ImGuiSortDirection.Ascending))
            list = bit.bor(list, bit.lshift(ImGuiSortDirection.Ascending, bit.lshift(count, 1)))
            count = count + 1
        end
        if bit.band(flags, ImGuiTableColumnFlags.PreferSortDescending) ~= 0 and bit.band(flags, ImGuiTableColumnFlags.NoSortDescending) == 0 then
            mask = bit.bor(mask, bit.lshift(1, ImGuiSortDirection.Descending))
            list = bit.bor(list, bit.lshift(ImGuiSortDirection.Descending, bit.lshift(count, 1)))
            count = count + 1
        end
        if bit.band(flags, ImGuiTableColumnFlags.PreferSortAscending) == 0 and bit.band(flags, ImGuiTableColumnFlags.NoSortAscending) == 0 then
            mask = bit.bor(mask, bit.lshift(1, ImGuiSortDirection.Ascending))
            list = bit.bor(list, bit.lshift(ImGuiSortDirection.Ascending, bit.lshift(count, 1)))
            count = count + 1
        end
        if bit.band(flags, ImGuiTableColumnFlags.PreferSortDescending) == 0 and bit.band(flags, ImGuiTableColumnFlags.NoSortDescending) == 0 then
            mask = bit.bor(mask, bit.lshift(1, ImGuiSortDirection.Descending))
            list = bit.bor(list, bit.lshift(ImGuiSortDirection.Descending, bit.lshift(count, 1)))
            count = count + 1
        end
        if bit.band(tbl.Flags, ImGuiTableFlags.SortTristate) ~= 0 or count == 0 then
            mask = bit.bor(mask, bit.lshift(1, ImGuiSortDirection.None))
            count = count + 1
        end
        column.SortDirectionsAvailList = list
        column.SortDirectionsAvailMask = mask
        column.SortDirectionsAvailCount = count
        ImGui.TableFixColumnSortDirection(tbl, column)
    end
end

function ImGui.EndTable()
    -- TODO:
end

--- @param tbl       ImGuiTable
--- @param column    ImGuiTableColumn
--- @param column_n  int # 1-based
--- @param init_mask ImGuiTableColumnFlags
function ImGui.TableInitColumnDefaults(tbl, column, column_n, init_mask)
    local flags = column.Flags
    if bit.band(init_mask, ImGuiTableFlags.Resizable) ~= 0 then
        local init_width_or_weight = column.InitStretchWeightOrWidth
        column.WidthRequest = (init_width_or_weight > 0.0 and bit.band(flags, ImGuiTableColumnFlags.WidthFixed) ~= 0) and init_width_or_weight or -1.0
        column.StretchWeight = (init_width_or_weight > 0.0 and bit.band(flags, ImGuiTableColumnFlags.WidthStretch) ~= 0) and init_width_or_weight or -1.0
        if init_width_or_weight > 0.0 then -- Disable auto-fit if an explicit width/weight has been specified
            column.AutoFitQueue = 0x00
        end
    end
    if bit.band(init_mask, ImGuiTableFlags.Reorderable) ~= 0 then
        column.DisplayOrder = bit.band(tbl.Flags, ImGuiTableFlags.Reorderable) ~= 0 and -1 or column_n
    end
    if bit.band(init_mask, ImGuiTableFlags.Hideable) ~= 0 then
        column.IsUserEnabled = bit.band(flags, ImGuiTableColumnFlags.DefaultHide) == 0
        column.IsUserEnabledNextFrame = column.IsUserEnabled
    end
    if bit.band(init_mask, ImGuiTableFlags.Sortable) ~= 0 then
        -- Multiple columns using _DefaultSort will be reassigned unique SortOrder values when building the sort specs
        column.SortOrder = bit.band(flags, ImGuiTableColumnFlags.DefaultSort) ~= 0 and 0 or -1
        column.SortDirection = bit.band(flags, ImGuiTableColumnFlags.DefaultSort) ~= 0 and (bit.band(flags, ImGuiTableColumnFlags.PreferSortDescending) ~= 0 and ImGuiSortDirection.Descending or ImGuiSortDirection.Ascending) or ImGuiSortDirection.None
    end
end

-- Return the resizing ID for the right-side of the given column
--- @param tbl          ImGuiTable
--- @param column_n     int # 1-based
--- @param instance_no? int # 0-based
--- @return ImGuiID
function ImGui.TableGetColumnResizeID(tbl, column_n, instance_no)
    if instance_no == nil then instance_no = 0 end
    IM_ASSERT(column_n >= 1 and column_n <= tbl.ColumnsCount)
    local instance_id = ImGui.TableGetInstanceID(tbl, instance_no)
    return ImU32(instance_id + column_n)
end

function ImGui.TableNextColumn()
    -- TODO:
end

-- Note this is meant to be stored in column.WidthAuto, please generally use the WidthAuto field
--- @param tbl    ImGuiTable
--- @param column ImGuiTableColumn
--- @return float
function ImGui.TableGetColumnWidthAuto(tbl, column)
    local content_width_body = ImMax(column.ContentMaxXFrozen, column.ContentMaxXUnfrozen) - column.WorkMinX
    local content_width_headers = column.ContentMaxXHeadersIdeal - column.WorkMinX
    local width_auto = content_width_body
    if bit.band(column.Flags, ImGuiTableColumnFlags.NoHeaderWidth) == 0 then
        width_auto = ImMax(width_auto, content_width_headers)
    end

    -- Non-resizable fixed columns preserve their requested width
    if bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 and column.InitStretchWeightOrWidth > 0.0 then
        if bit.band(tbl.Flags, ImGuiTableFlags.Resizable) == 0 or bit.band(column.Flags, ImGuiTableColumnFlags.NoResize) ~= 0 then
            width_auto = column.InitStretchWeightOrWidth
        end
    end

    return ImMax(width_auto, tbl.MinColumnWidth)
end

function ImGui.TablePushBackgroundChannel()
    -- TODO:
end

function ImGui.TablePopBackgroundChannel()
    -- TODO:
end

--- @param column ImGuiTableColumn
--- @param n int
--- @return ImGuiSortDirection
local function TableGetColumnAvailSortDirection(column, n)
    IM_ASSERT(n < column.SortDirectionsAvailCount)
    return bit.band(bit.rshift(column.SortDirectionsAvailList, bit.lshift(n, 1)), 0x03)
end

-- Fix sort direction if currently set on a value which is unavailable (e.g. activating NoSortAscending/NoSortDescending)
--- @param tbl ImGuiTable
--- @param column ImGuiTableColumn
function ImGui.TableFixColumnSortDirection(tbl, column)
    if column.SortOrder == -1 or bit.band(column.SortDirectionsAvailMask, bit.lshift(1, column.SortDirection)) ~= 0 then
        return
    end
    column.SortDirection = TableGetColumnAvailSortDirection(column, 0)
    tbl.IsSortSpecsDirty = true
end

-- Calculate next sort direction that would be set after clicking the column
-- - If the PreferSortDescending flag is set, we will default to a Descending direction on the first click
-- - Note that the PreferSortAscending flag is never checked, it is essentially the default and therefore a no-op
--- @param column ImGuiTableColumn
--- @return ImGuiSortDirection
function ImGui.TableGetColumnNextSortDirection(column)
    IM_ASSERT(column.SortDirectionsAvailCount > 0)
    if column.SortOrder == -1 then
        return TableGetColumnAvailSortDirection(column, 0)
    end
    for n = 0, 2 do
        if column.SortDirection == TableGetColumnAvailSortDirection(column, n) then
            return TableGetColumnAvailSortDirection(column, (n + 1) % column.SortDirectionsAvailCount)
        end
    end
    IM_ASSERT(false)
    return ImGuiSortDirection.None
end