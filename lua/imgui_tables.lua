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

--- @return int
function ImGui.TableGetColumnCount()
    local g = GImGui
    local tbl = g.CurrentTable
    return tbl and tbl.ColumnsCount or 0
end

--- @param column_n int # 1-based, negative for current column
--- @param enabled  bool
function ImGui.TableSetColumnEnabled(column_n, enabled)
    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    IM_ASSERT(bit.band(tbl.Flags, ImGuiTableFlags.Hideable) ~= 0)
    if column_n < 0 then
        column_n = tbl.CurrentColumn
    end
    IM_ASSERT(column_n >= 1 and column_n <= tbl.ColumnsCount)
    local column = tbl.Columns[column_n]
    column.IsUserEnabledNextFrame = enabled
end

-- We allow querying for an extra column in order to poll the IsHovered state of the right-most section
--- @param column_n? int # 1-based, negative for current column
--- @return ImGuiTableColumnFlags
function ImGui.TableGetColumnFlags(column_n)
    if column_n == nil then column_n = -1 end
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return ImGuiTableColumnFlags.None
    end
    if column_n < 0 then
        column_n = tbl.CurrentColumn
    end
    if column_n == tbl.ColumnsCount + 1 then
        return tbl.HoveredColumnBody == column_n and ImGuiTableColumnFlags.IsHovered or ImGuiTableColumnFlags.None
    end
    return tbl.Columns[column_n].Flags
end

-- Return the cell rectangle based on currently known height
--- @param tbl      ImGuiTable
--- @param column_n int # 1-based
--- @return ImRect
function ImGui.TableGetCellBgRect(tbl, column_n)
    local column = tbl.Columns[column_n]
    local x1 = column.MinX
    local x2 = column.MaxX
    x1 = ImMax(x1, tbl.WorkRect.Min.x)
    x2 = ImMin(x2, tbl.WorkRect.Max.x)
    return ImRect(x1, tbl.RowPosY1, x2, tbl.RowPosY2)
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

--- @return int
function ImGui.TableGetHoveredColumn()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return -1
    end
    return tbl.HoveredColumnBody
end

-- Unlike TableGetHoveredColumn(), this has a one frame latency in updating the value
--- @return int
function ImGui.TableGetHoveredRow()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return -1
    end
    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    return table_instance.HoveredRowLast
end

--- @return int
function ImGui.TableGetRowIndex()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return 0
    end
    return tbl.CurrentRow
end

--- @return int
function ImGui.TableGetColumnIndex()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return 0
    end
    return tbl.CurrentColumn
end

function ImGui.TableNextColumn()
    -- TODO:
end

--- @param tbl      ImGuiTable
--- @param column_n int # 1-based
--- @return float
function ImGui.TableCalcMaxColumnWidth(tbl, column_n)
    local column = tbl.Columns[column_n]
    local max_width = FLT_MAX
    local min_column_distance = tbl.MinColumnWidth + tbl.CellPaddingX * 2.0 + tbl.CellSpacingX1 + tbl.CellSpacingX2
    if bit.band(tbl.Flags, ImGuiTableFlags.ScrollX) ~= 0 then
        -- Frozen columns can't reach beyond visible width else scrolling will naturally break
        -- (we use DisplayOrder as within a set of multiple frozen column reordering is possible)
        if column.DisplayOrder <= tbl.FreezeColumnsRequest then
            max_width = (tbl.InnerClipRect.Max.x - (tbl.FreezeColumnsRequest - column.DisplayOrder + 1) * min_column_distance) - column.MinX
            max_width = max_width - tbl.OuterPaddingX - tbl.CellPaddingX - tbl.CellSpacingX2
        end
    elseif bit.band(tbl.Flags, ImGuiTableFlags.NoKeepColumnsVisible) == 0 then
        -- If horizontal scrolling is disabled, we apply a final lossless shrinking of columns in order to make
        -- sure they are all visible
        max_width = tbl.WorkRect.Max.x - (tbl.ColumnsEnabledCount - column.IndexWithinEnabledSet) * min_column_distance - column.MinX
        max_width = max_width - tbl.CellSpacingX2
        max_width = max_width - tbl.CellPaddingX * 2.0
        max_width = max_width - tbl.OuterPaddingX
    end
    return max_width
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

--- @param column_n int # 1-based
--- @param width    float
function ImGui.TableSetColumnWidth(column_n, width)
    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT(tbl ~= nil and tbl.IsLayoutLocked == false)
    IM_ASSERT(column_n >= 1 and column_n <= tbl.ColumnsCount)
    local column_0 = tbl.Columns[column_n]
    local column_0_width = width

    -- Apply constraints early
    -- Compare both requested and actual given width to avoid overwriting requested width when column is stuck (minimum size, bounded)
    IM_ASSERT(tbl.MinColumnWidth > 0.0)
    local min_width = tbl.MinColumnWidth
    local max_width = ImMax(min_width, column_0.WidthMax)
    column_0_width = ImClamp(column_0_width, min_width, max_width)
    if column_0.WidthGiven == column_0_width or column_0.WidthRequest == column_0_width then
        return
    end

    local column_1 = column_0.NextEnabledColumn ~= -1 and tbl.Columns[column_0.NextEnabledColumn] or nil

    -- If we have all Fixed columns OR resizing a Fixed column that doesn't come after a Stretch one, we can do an offsetting resize
    -- This is the preferred resize path
    if bit.band(column_0.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 then
        if not column_1 or tbl.LeftMostStretchedColumn == -1 or tbl.Columns[tbl.LeftMostStretchedColumn].DisplayOrder >= column_0.DisplayOrder then
            column_0.WidthRequest = column_0_width
            tbl.IsSettingsDirty = true
            return
        end
    end

    -- We can also use previous column if there's no next one (this is used when doing an auto-fit on the right-most stretch column)
    if column_1 == nil then
        column_1 = column_0.PrevEnabledColumn ~= -1 and tbl.Columns[column_0.PrevEnabledColumn] or nil
    end
    if column_1 == nil then
        return
    end

    -- Resizing from right-side of a Stretch column before a Fixed column forward sizing to left-side of fixed column
    -- (old_a + old_b == new_a + new_b) --> (new_a == old_a + old_b - new_b)
    local column_1_width = ImMax(column_1.WidthRequest - (column_0_width - column_0.WidthRequest), min_width)
    column_0_width = column_0.WidthRequest + column_1.WidthRequest - column_1_width
    IM_ASSERT(column_0_width > 0.0 and column_1_width > 0.0)
    column_0.WidthRequest = column_0_width
    column_1.WidthRequest = column_1_width
    if bit.band(bit.bor(column_0.Flags, column_1.Flags), ImGuiTableColumnFlags.WidthStretch) ~= 0 then
        ImGui.TableUpdateColumnsWeightFromWidth(tbl)
    end
    tbl.IsSettingsDirty = true
end

-- Disable clipping then auto-fit, will take 2 frames
-- (we don't take a shortcut for unclipped columns to reduce inconsistencies when e.g. resizing multiple columns)
--- @param tbl      ImGuiTable
--- @param column_n int # 1-based
function ImGui.TableSetColumnWidthAutoSingle(tbl, column_n)
    -- Single auto width uses auto-fit
    local column = tbl.Columns[column_n]
    if not column.IsEnabled then
        return
    end
    column.CannotSkipItemsQueue = bit.lshift(1, 0)
    tbl.AutoFitSingleColumn = column_n
end

--- @param tbl ImGuiTable
function ImGui.TableSetColumnWidthAutoAll(tbl)
    for column_n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[column_n]
        if not column.IsEnabled and bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) == 0 then
            goto __CONTINUE__
        end
        column.CannotSkipItemsQueue = bit.lshift(1, 0)
        column.AutoFitQueue = bit.lshift(1, 1)
        :: __CONTINUE__ ::
    end
end

--- @param tbl ImGuiTable
function ImGui.TableUpdateColumnsWeightFromWidth(tbl)
    IM_ASSERT(tbl.LeftMostStretchedColumn ~= -1 and tbl.RightMostStretchedColumn ~= -1)

    -- Measure existing quantities
    local visible_weight = 0.0
    local visible_width = 0.0
    for column_n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[column_n]
        if not column.IsEnabled or bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) == 0 then
            goto __CONTINUE__
        end
        IM_ASSERT(column.StretchWeight > 0.0)
        visible_weight = visible_weight + column.StretchWeight
        visible_width = visible_width + column.WidthRequest
        :: __CONTINUE__ ::
    end
    IM_ASSERT(visible_weight > 0.0 and visible_width > 0.0)

    -- Apply new weights
    for column_n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[column_n]
        if not column.IsEnabled or bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) == 0 then
            goto __CONTINUE__
        end
        column.StretchWeight = (column.WidthRequest / visible_width) * visible_weight
        IM_ASSERT(column.StretchWeight > 0.0)
        :: __CONTINUE__ ::
    end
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