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

--- @param tbl           ImGuiTable
--- @param columns_count int
function ImGui.TableBeginInitMemory(tbl, columns_count)
    -- Allocate single buffer for our arrays
    local columns_bit_array_size = ImBitArrayGetStorageSizeInBytes(columns_count) / 4
    local span_allocator = ImSpanAllocator(6)
    span_allocator:Reserve(1, columns_count)
    span_allocator:Reserve(2, columns_count)
    span_allocator:Reserve(3, columns_count)
    for n = 4, 6 do
        span_allocator:Reserve(n, columns_bit_array_size)
    end
    tbl.RawData = {}
    for n = 1, span_allocator:GetArenaSizeInSlots() do
        tbl.RawData[n] = 0
    end
    span_allocator:SetArenaBasePtr(tbl.RawData)
    span_allocator:GetSpan(1, tbl, "Columns")
    span_allocator:GetSpan(2, tbl, "DisplayOrderToIndex")
    span_allocator:GetSpan(3, tbl, "RowCellData")
    span_allocator:GetSpan(4, tbl, "EnabledMaskByDisplayOrder")
    span_allocator:GetSpan(5, tbl, "EnabledMaskByIndex")
    span_allocator:GetSpan(6, tbl, "VisibleMaskByIndex")
    for n = 1, columns_count do
        tbl.Columns[n] = ImGuiTableColumn(true)
        tbl.RowCellData[n] = ImGuiTableCellData()
    end
end

--- @param tbl ImGuiTable
function ImGui.TableApplyQueuedRequests(tbl)
    -- Handle resizing request
    -- (We process this in the TableBegin() of the first instance of each table)
    if tbl.InstanceCurrent == 0 then
        if tbl.ResizedColumn ~= -1 and tbl.ResizedColumnNextWidth ~= FLT_MAX then
            ImGui.TableSetColumnWidth(tbl.ResizedColumn, tbl.ResizedColumnNextWidth)
        end
        tbl.LastResizedColumn = tbl.ResizedColumn
        tbl.ResizedColumnNextWidth = FLT_MAX
        tbl.ResizedColumn = -1

        -- Process auto-fit for single column, which is a special case for stretch columns and fixed columns with FixedSame policy
        if tbl.AutoFitSingleColumn ~= -1 then
            ImGui.TableSetColumnWidth(tbl.AutoFitSingleColumn, tbl.Columns[tbl.AutoFitSingleColumn].WidthAuto)
            tbl.AutoFitSingleColumn = -1
        end
    end

    -- Handle reordering request
    if tbl.InstanceCurrent == 0 then
        tbl.LastHeldHeaderColumn = tbl.HeldHeaderColumn
        tbl.HeldHeaderColumn = -1
        if tbl.ReorderColumn ~= -1 and tbl.ReorderColumnDstOrder ~= -1 then
            ImGui.TableSetColumnDisplayOrder(tbl, tbl.ReorderColumn, tbl.ReorderColumnDstOrder)
            tbl.ReorderColumnDstOrder = -1
        end

        -- Release
        local g = GImGui
        if g.ActiveId == 0 then
            tbl.ReorderColumn = -1
        end
    end

    -- Handle reset requests (display order / visibility / sizes)
    if tbl.IsResetDisplayOrderRequest then
        for n = 1, tbl.ColumnsCount do
            tbl.Columns[n].DisplayOrder = n
            tbl.DisplayOrderToIndex[n] = n
        end
        tbl.IsResetDisplayOrderRequest = false
        tbl.IsSettingsDirty = true
    end
    if tbl.IsResetVisibilityRequest then
        for column_n = 1, tbl.ColumnsCount do
            ImGui.TableInitColumnDefaults(tbl, tbl.Columns[column_n], column_n, ImGuiTableFlags.Hideable)
        end
        tbl.IsResetVisibilityRequest = false
        tbl.IsSettingsDirty = true
    end
    if tbl.IsResetSizesRequest then
        for column_n = 1, tbl.ColumnsCount do
            ImGui.TableInitColumnDefaults(tbl, tbl.Columns[column_n], column_n, ImGuiTableFlags.Resizable)
        end
        tbl.IsResetSizesRequest = false
        tbl.IsSettingsDirty = true
    end
end

-- Apply immediately. See TableQueueSetColumnDisplayOrder() for additional checks/constraints
--- @param tbl       ImGuiTable
--- @param column_n  int # 1-based
--- @param dst_order int # 1-based
function ImGui.TableSetColumnDisplayOrder(tbl, column_n, dst_order)
    IM_ASSERT(column_n >= 1 and column_n <= tbl.ColumnsCount)
    IM_ASSERT(dst_order >= 1 and dst_order <= tbl.ColumnsCount)

    local src_column = tbl.Columns[column_n]
    local src_order = src_column.DisplayOrder
    if src_order == dst_order then
        return
    end
    local reorder_dir = dst_order < src_order and -1 or 1

    src_column.DisplayOrder = dst_order
    for order_n = src_order + reorder_dir, dst_order, reorder_dir do
        local column = tbl.Columns[tbl.DisplayOrderToIndex[order_n]]
        column.DisplayOrder = column.DisplayOrder - reorder_dir
    end

    for n = 1, tbl.ColumnsCount do
        tbl.DisplayOrderToIndex[tbl.Columns[n].DisplayOrder] = n
    end
    tbl.IsSettingsDirty = true
end

--- @param tbl       ImGuiTable
--- @param src_order int # 1-based
--- @param dst_order int # 1-based
--- @return int
local function TableGetMaxDisplayOrderAllowed(tbl, src_order, dst_order)
    dst_order = ImClamp(dst_order, 1, tbl.ColumnsCount)
    if src_order == dst_order then
        return dst_order
    end

    -- Cannot cross over the frozen column limit when interactively reordering
    if tbl.FreezeColumnsRequest > 0 then
        dst_order = src_order <= tbl.FreezeColumnsRequest and ImMin(dst_order, tbl.FreezeColumnsRequest) or ImMax(dst_order, tbl.FreezeColumnsRequest + 1)
    end

    -- Cannot cross over a column with the ImGuiTableColumnFlags_NoReorder flag
    local reorder_dir = src_order < dst_order and 1 or -1
    local order_n = src_order
    while (src_order < dst_order and order_n <= dst_order) or (dst_order < src_order and order_n >= dst_order) do
        if bit.band(tbl.Columns[tbl.DisplayOrderToIndex[order_n]].Flags, ImGuiTableColumnFlags.NoReorder) ~= 0 then
            dst_order = order_n == src_order and src_order or order_n - reorder_dir
            break
        end
        order_n = order_n + reorder_dir
    end
    return dst_order
end

-- Reorder requested by user interaction
--- @param tbl       ImGuiTable
--- @param column_n  int # 1-based
--- @param dst_order int # 1-based
function ImGui.TableQueueSetColumnDisplayOrder(tbl, column_n, dst_order)
    local src_order = tbl.Columns[column_n].DisplayOrder
    tbl.ReorderColumn = column_n
    tbl.ReorderColumnDstOrder = -1
    dst_order = TableGetMaxDisplayOrderAllowed(tbl, src_order, dst_order)
    if tbl.IsLayoutLocked and dst_order == src_order then
        return
    end
    tbl.ReorderColumnDstOrder = dst_order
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

--- @param tbl  ImGuiTable
--- @param rect ImRect
function ImGui.TableApplyExternalUnclipRect(tbl, rect)
    if rect:IsInverted() then
        return
    end
    for column_n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[column_n]
        if not column.IsRequestOutput then
            if rect:Overlaps(ImRect(column.MinX, tbl.WorkRect.Min.y, column.MaxX, FLT_MAX)) then
                column.IsRequestOutput = true
            end
        end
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

--- @param column_n? int # 1-based, negative for current column
--- @return string?
function ImGui.TableGetColumnName(column_n)
    if column_n == nil then column_n = -1 end
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return nil
    end
    if column_n < 0 then
        column_n = tbl.CurrentColumn
    end
    return ImGui.TableGetColumnNameEx(tbl, column_n)
end

--- @param tbl      ImGuiTable
--- @param column_n int # 1-based
--- @return string
function ImGui.TableGetColumnNameEx(tbl, column_n)
    if tbl.IsLayoutLocked == false and column_n > tbl.DeclColumnsCount then
        return ""
    end
    local column = tbl.Columns[column_n]
    if column.NameOffset == -1 then
        return ""
    end
    return ImBuf2Str(tbl.ColumnsNames.Buf.Data, column.NameOffset)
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

--- @param target    ImGuiTableBgTarget
--- @param color     ImU32
--- @param column_n? int # 1-based, -1 for current column
function ImGui.TableSetBgColor(target, color, column_n)
    if column_n == nil then column_n = -1 end
    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    IM_ASSERT(target ~= ImGuiTableBgTarget.None)

    if color == IM_COL32_DISABLE then
        color = 0
    end

    -- We cannot draw the cell or row background immediately as we don't know the row height at this point in time
    if target == ImGuiTableBgTarget.CellBg then
        if tbl.RowPosY1 > tbl.InnerClipRect.Max.y then
            return
        end
        if column_n == -1 then
            column_n = tbl.CurrentColumn
        end
        if not IM_BITARRAY_TESTBIT(tbl.VisibleMaskByIndex, column_n - 1) then
            return
        end
        if tbl.RowCellDataCurrent < 0 then
            tbl.RowCellDataCurrent = 1
        elseif tbl.RowCellData[tbl.RowCellDataCurrent].Column ~= column_n then
            tbl.RowCellDataCurrent = tbl.RowCellDataCurrent + 1
        end
        local cell_data = tbl.RowCellData[tbl.RowCellDataCurrent]
        cell_data.BgColor = color
        cell_data.Column = column_n
    elseif target == ImGuiTableBgTarget.RowBg0 or target == ImGuiTableBgTarget.RowBg1 then
        if tbl.RowPosY1 > tbl.InnerClipRect.Max.y then
            return
        end
        IM_ASSERT(column_n == -1)
        local bg_idx = target == ImGuiTableBgTarget.RowBg1 and 2 or 1
        tbl.RowBgColor[bg_idx] = color
    else
        IM_ASSERT(false)
    end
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
    local g = GImGui
    local window = g.CurrentWindow
    local tbl = g.CurrentTable

    -- Optimization: avoid SetCurrentChannel() + PushClipRect()
    ImRect_Copy(tbl.HostBackupInnerClipRect, window.ClipRect)
    ImGui.SetWindowClipRectBeforeSetChannel(window, tbl.Bg2ClipRectForDrawCmd)
    tbl.DrawSplitter:SetCurrentChannel(window.DrawList, tbl.Bg2DrawChannelCurrent)
end

function ImGui.TablePopBackgroundChannel()
    local g = GImGui
    local window = g.CurrentWindow
    local tbl = g.CurrentTable

    -- Optimization: avoid PopClipRect() + SetCurrentChannel()
    ImGui.SetWindowClipRectBeforeSetChannel(window, tbl.HostBackupInnerClipRect)
    tbl.DrawSplitter:SetCurrentChannel(window.DrawList, tbl.Columns[tbl.CurrentColumn].DrawChannelCurrent)
end

-- Also see TableBeginCell()
--- @param column_n int # 1-based
function ImGui.TablePushColumnChannel(column_n)
    local g = GImGui
    local tbl = g.CurrentTable

    -- Optimization: avoid SetCurrentChannel() + PushClipRect()
    if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) ~= 0 then
        return
    end
    local window = g.CurrentWindow
    local column = tbl.Columns[column_n]
    ImGui.SetWindowClipRectBeforeSetChannel(window, column.ClipRect)
    tbl.DrawSplitter:SetCurrentChannel(window.DrawList, column.DrawChannelCurrent)
end

function ImGui.TablePopColumnChannel()
    local g = GImGui
    local tbl = g.CurrentTable

    -- Optimization: avoid PopClipRect() + SetCurrentChannel()
    if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) ~= 0 or tbl.CurrentColumn == -1 then
        return
    end
    local window = g.CurrentWindow
    local column = tbl.Columns[tbl.CurrentColumn]
    ImGui.SetWindowClipRectBeforeSetChannel(window, column.ClipRect)
    tbl.DrawSplitter:SetCurrentChannel(window.DrawList, column.DrawChannelCurrent)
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

--- @param column_n             int # 1-based
--- @param sort_direction       ImGuiSortDirection
--- @param append_to_sort_specs bool
function ImGui.TableSetColumnSortDirection(column_n, sort_direction, append_to_sort_specs)
    local g = GImGui
    local tbl = g.CurrentTable

    if bit.band(tbl.Flags, ImGuiTableFlags.SortMulti) == 0 then
        append_to_sort_specs = false
    end
    if bit.band(tbl.Flags, ImGuiTableFlags.SortTristate) == 0 then
        IM_ASSERT(sort_direction ~= ImGuiSortDirection.None)
    end

    local sort_order_max = 0
    if append_to_sort_specs then
        for other_column_n = 1, tbl.ColumnsCount do
            sort_order_max = ImMax(sort_order_max, tbl.Columns[other_column_n].SortOrder)
        end
    end

    local column = tbl.Columns[column_n]
    column.SortDirection = sort_direction
    if column.SortDirection == ImGuiSortDirection.None then
        column.SortOrder = -1
    elseif column.SortOrder == -1 or not append_to_sort_specs then
        column.SortOrder = append_to_sort_specs and sort_order_max + 1 or 0
    end

    for other_column_n = 1, tbl.ColumnsCount do
        local other_column = tbl.Columns[other_column_n]
        if other_column_n ~= column_n and not append_to_sort_specs then
            other_column.SortOrder = -1
        end
        ImGui.TableFixColumnSortDirection(tbl, other_column)
    end
    tbl.IsSettingsDirty = true
    tbl.IsSortSpecsDirty = true
end

--- @param tbl ImGuiTable
function ImGui.TableSortSpecsSanitize(tbl)
    IM_ASSERT(bit.band(tbl.Flags, ImGuiTableFlags.Sortable) ~= 0)

    -- Clear SortOrder from hidden column and verify that there's no gap or duplicate
    local sort_order_count = 0
    -- LUA: use sets for the 64-bit masks to avoid LuaJIT's 32-bit shift wrapping
    local sort_order_mask = {}
    for column_n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[column_n]
        if column.SortOrder ~= -1 and not column.IsEnabled then
            column.SortOrder = -1
        end
        if column.SortOrder == -1 then
            goto __CONTINUE__
        end
        sort_order_count = sort_order_count + 1
        sort_order_mask[column.SortOrder] = true
        IM_ASSERT(sort_order_count < 64)
        :: __CONTINUE__ ::
    end

    local need_fix_linearize = false
    for sort_n = 0, sort_order_count - 1 do
        if not sort_order_mask[sort_n] then
            need_fix_linearize = true
            break
        end
    end
    local need_fix_single_sort_order = sort_order_count > 1 and bit.band(tbl.Flags, ImGuiTableFlags.SortMulti) == 0
    if need_fix_linearize or need_fix_single_sort_order then
        local fixed_mask = {}
        for sort_n = 0, sort_order_count - 1 do
            -- Fix: Rewrite sort order fields if needed so they have no gap or duplicate
            -- (e.g. SortOrder 0 disappeared, SortOrder 1..2 exists --> rewrite them as SortOrder 0..1)
            local column_with_smallest_sort_order = -1
            for column_n = 1, tbl.ColumnsCount do
                if not fixed_mask[column_n] and tbl.Columns[column_n].SortOrder ~= -1 then
                    if column_with_smallest_sort_order == -1 or tbl.Columns[column_n].SortOrder < tbl.Columns[column_with_smallest_sort_order].SortOrder then
                        column_with_smallest_sort_order = column_n
                    end
                end
            end
            IM_ASSERT(column_with_smallest_sort_order ~= -1)
            fixed_mask[column_with_smallest_sort_order] = true
            tbl.Columns[column_with_smallest_sort_order].SortOrder = sort_n

            -- Fix: Make sure only one column has a SortOrder if ImGuiTableFlags_SortMulti is not set
            if need_fix_single_sort_order then
                sort_order_count = 1
                for column_n = 1, tbl.ColumnsCount do
                    if column_n ~= column_with_smallest_sort_order then
                        tbl.Columns[column_n].SortOrder = -1
                    end
                end
                break
            end
        end
    end

    -- Fallback default sort order (if no column with the ImGuiTableColumnFlags_DefaultSort flag)
    if sort_order_count == 0 and bit.band(tbl.Flags, ImGuiTableFlags.SortTristate) == 0 then
        for column_n = 1, tbl.ColumnsCount do
            local column = tbl.Columns[column_n]
            if column.IsEnabled and bit.band(column.Flags, ImGuiTableColumnFlags.NoSort) == 0 then
                sort_order_count = 1
                column.SortOrder = 0
                column.SortDirection = TableGetColumnAvailSortDirection(column, 0)
                break
            end
        end
    end

    tbl.SortSpecsCount = sort_order_count
end

--- @param tbl ImGuiTable
function ImGui.TableSortSpecsBuild(tbl)
    local dirty = tbl.IsSortSpecsDirty
    if dirty then
        ImGui.TableSortSpecsSanitize(tbl)
        tbl.SortSpecsMulti:resize(tbl.SortSpecsCount <= 1 and 0 or tbl.SortSpecsCount)
        tbl.SortSpecs.SpecsDirty = true -- Mark as dirty for user
        tbl.IsSortSpecsDirty = false -- Mark as not dirty for us
    end

    -- Write output
    local sort_specs
    if tbl.SortSpecsCount == 0 then
        sort_specs = nil
    elseif tbl.SortSpecsCount == 1 then
        -- LUA: one-element array, reusing the published view
        sort_specs = tbl.SortSpecs.Specs
        if sort_specs == nil or sort_specs[1] ~= tbl.SortSpecsSingle then
            sort_specs = { tbl.SortSpecsSingle }
        end
    else
        sort_specs = tbl.SortSpecsMulti.Data
    end
    if dirty and sort_specs ~= nil then
        for column_n = 1, tbl.ColumnsCount do
            local column = tbl.Columns[column_n]
            local sort_spec
            if column.SortOrder == -1 then
                goto __CONTINUE__
            end
            IM_ASSERT(column.SortOrder < tbl.SortSpecsCount)
            sort_spec = sort_specs[column.SortOrder + 1]
            sort_spec.ColumnUserID = column.UserData
            sort_spec.ColumnIndex = column_n
            sort_spec.SortOrder = column.SortOrder
            sort_spec.SortDirection = column.SortDirection
            :: __CONTINUE__ ::
        end
    end

    tbl.SortSpecs.Specs = sort_specs
    tbl.SortSpecs.SpecsCount = tbl.SortSpecsCount
end

--- @return float
function ImGui.TableGetHeaderRowHeight()
    local g = GImGui
    local tbl = g.CurrentTable
    local row_height = g.FontSize
    for column_n = 1, tbl.ColumnsCount do
        if IM_BITARRAY_TESTBIT(tbl.EnabledMaskByIndex, column_n - 1) then
            if bit.band(tbl.Columns[column_n].Flags, ImGuiTableColumnFlags.NoHeaderLabel) == 0 then
                row_height = ImMax(row_height, ImGui.CalcTextSize(ImGui.TableGetColumnNameEx(tbl, column_n)).y)
            end
        end
    end
    return row_height + g.Style.CellPadding.y * 2.0
end

--- @return float
function ImGui.TableGetHeaderAngledMaxLabelWidth()
    local g = GImGui
    local tbl = g.CurrentTable
    local width = 0.0
    for column_n = 1, tbl.ColumnsCount do
        if IM_BITARRAY_TESTBIT(tbl.EnabledMaskByIndex, column_n - 1) then
            if bit.band(tbl.Columns[column_n].Flags, ImGuiTableColumnFlags.AngledHeader) ~= 0 then
                width = ImMax(width, ImGui.CalcTextSize(ImGui.TableGetColumnNameEx(tbl, column_n), nil, true).x)
            end
        end
    end
    return width + g.Style.CellPadding.y * 2.0 -- Swap padding
end

--- @param tbl_or_temp_data ImGuiTable|ImGuiTableTempData
function ImGui.TableGcCompactTransientBuffers(tbl_or_temp_data)
    if tbl_or_temp_data.LastTimeActive == nil then
        --- @cast tbl_or_temp_data ImGuiTable
        -- TODO: ImGuiTable overload
    else
        --- @cast tbl_or_temp_data ImGuiTableTempData
        tbl_or_temp_data.AngledHeadersRequests:clear()
        tbl_or_temp_data.DrawSplitter:ClearFreeMemory()
        tbl_or_temp_data.LastTimeActive = -1.0
    end
end

-- Preemptively overwrite the clipping rectangle without altering the command buffer
-- The subsequent SetCurrentChannel() updates the draw command once
--- @param window    ImGuiWindow
--- @param clip_rect ImRect
function ImGui.SetWindowClipRectBeforeSetChannel(window, clip_rect)
    local clip_rect_vec4 = clip_rect:ToVec4()
    ImRect_Copy(window.ClipRect, clip_rect)
    ImVec4_Copy(window.DrawList._CmdHeader.ClipRect, clip_rect_vec4)
    ImVec4_Copy(window.DrawList._ClipRectStack.Data[window.DrawList._ClipRectStack.Size], clip_rect_vec4)
end