--- ImGui Sincerely WIP
-- (Tables and Columns Code)

local TABLE_BORDER_SIZE = 1.0
local TABLE_RESIZE_SEPARATOR_HALF_THICKNESS = 4.0
local TABLE_RESIZE_SEPARATOR_FEEDBACK_TIMER = 0.06

--- @type ImGuiContext?
local GImGui

-- Sets local `GImGui` in this file(imgui_tables.lua).
-- This is currently only used in main code `ImGui.SetCurrentContext()`
--- @param ctx ImGuiContext?
function ImGui._SetCurrentContext_Tables(ctx)
    GImGui = ctx
end

----------------------------------------------------------------
-- [SECTION] Tables: Main code
----------------------------------------------------------------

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

    local id = GImGui.CurrentWindow:GetID(str_id)
    return ImGui.BeginTableEx(str_id, id, columns_count, flags, outer_size, inner_width)
end

--- @param name          string
--- @param id            ImGuiID
--- @param columns_count int
--- @param flags?        ImGuiTableFlags
--- @param outer_size?   ImVec2
--- @param inner_width?  float
--- @return bool
function ImGui.BeginTableEx(name, id, columns_count, flags, outer_size, inner_width)
    if flags       == nil then flags       = 0                end
    if outer_size  == nil then outer_size  = ImVec2(0.0, 0.0) end
    if inner_width == nil then inner_width = 0.0              end
    local g = GImGui
    local outer_window = ImGui.GetCurrentWindow()
    if outer_window.SkipItems then
        return false
    end

    IM_ASSERT(columns_count > 0 and columns_count < IMGUI_TABLE_MAX_COLUMNS)
    if bit.band(flags, ImGuiTableFlags.ScrollX) ~= 0 then
        IM_ASSERT(inner_width >= 0.0)
    end

    local use_child_window = bit.band(flags, bit.bor(ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY)) ~= 0
    local avail_size = ImGui.GetContentRegionAvail()
    local actual_outer_size = ImTrunc(ImGui.CalcItemSize(outer_size, ImMax(avail_size.x, IMGUI_WINDOW_HARD_MIN_SIZE), use_child_window and ImMax(avail_size.y, IMGUI_WINDOW_HARD_MIN_SIZE) or 0.0))
    local outer_rect = ImRect(outer_window.DC.CursorPos, outer_window.DC.CursorPos + actual_outer_size)
    local outer_window_is_measuring_size = outer_window.AutoFitFramesX > 0 or outer_window.AutoFitFramesY > 0
    if use_child_window and ImGui.IsClippedEx(outer_rect, 0) and not outer_window_is_measuring_size then
        ImGui.ItemSize(outer_rect)
        ImGui.ItemAdd(outer_rect, id)
        g.NextWindowData:ClearFlags()
        return false
    end

    local tbl = ImPool.GetOrAddByKey(g.Tables, id, ImGuiTable)
    local table_idx = id
    g.TablesTempDataStacked = g.TablesTempDataStacked + 1
    if g.TablesTempDataStacked > g.TablesTempData.Size then
        g.TablesTempData:resize(g.TablesTempDataStacked)
    end
    local temp_data = g.TablesTempData.Data[g.TablesTempDataStacked]
    tbl.TempData = temp_data
    temp_data.TableIndex = table_idx
    temp_data.ReconcileColumnsRequests:resize(0)
    tbl.DrawSplitter = tbl.TempData.DrawSplitter
    tbl.DrawSplitter:Clear()

    tbl.IsDefaultSizingPolicy = bit.band(flags, ImGuiTableFlags.SizingMask_) == 0
    flags = TableFixFlags(flags, outer_window)

    local previous_frame_active = tbl.LastFrameActive
    local instance_no = previous_frame_active ~= g.FrameCount and 0 or tbl.InstanceCurrent + 1
    local previous_flags = tbl.Flags
    tbl.ID = id
    tbl.Flags = flags
    tbl.LastFrameActive = g.FrameCount
    tbl.OuterWindow = outer_window
    tbl.InnerWindow = outer_window
    tbl.ColumnsCount = columns_count
    tbl.IsLayoutLocked = false
    tbl.InnerWidth = inner_width
    tbl.NavLayer = outer_window.DC.NavLayerCurrent
    tbl.IsNewTable = previous_frame_active == -1
    ImVec2_Copy(temp_data.UserOuterSize, outer_size)

    local instance_id
    tbl.InstanceCurrent = instance_no
    if instance_no > 0 then
        IM_ASSERT(tbl.ColumnsCount == columns_count, "BeginTable(): Cannot change columns count mid-frame while preserving same ID")
        if tbl.InstanceDataExtra.Size < instance_no then
            tbl.InstanceDataExtra:push_back(ImGuiTableInstanceData())
        end
        instance_id = ImGui.GetIDWithSeed(instance_no, ImGui.GetIDWithSeed("##Instances", nil, id))
    else
        instance_id = id
    end
    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    table_instance.TableInstanceID = instance_id

    if use_child_window then
        local override_content_size = ImVec2(FLT_MAX, FLT_MAX)
        if bit.band(flags, ImGuiTableFlags.ScrollX) ~= 0 and bit.band(flags, ImGuiTableFlags.ScrollY) == 0 then
            override_content_size.y = FLT_MIN
        end
        if bit.band(flags, ImGuiTableFlags.ScrollX) ~= 0 and inner_width > 0.0 then
            override_content_size.x = inner_width
        end
        if override_content_size.x ~= FLT_MAX or override_content_size.y ~= FLT_MAX then
            ImGui.SetNextWindowContentSize(ImVec2(override_content_size.x ~= FLT_MAX and override_content_size.x or 0.0, override_content_size.y ~= FLT_MAX and override_content_size.y or 0.0))
        end
        if bit.band(previous_flags, bit.bor(ImGuiTableFlags.ScrollX, ImGuiTableFlags.ScrollY)) == 0 then
            if bit.band(g.NextWindowData.HasFlags, ImGuiNextWindowDataFlags.HasScroll) == 0 then
                ImGui.SetNextWindowScroll(ImVec2(0.0, 0.0))
            end
        end
        local child_window_flags = bit.band(flags, ImGuiTableFlags.ScrollX) ~= 0 and ImGuiWindowFlags.HorizontalScrollbar or ImGuiWindowFlags.None
        ImGui.BeginChildEx(name, instance_id, outer_rect:GetSize(), ImGuiChildFlags.None, child_window_flags)
        tbl.InnerWindow = g.CurrentWindow
        ImRect_Copy(tbl.WorkRect, tbl.InnerWindow.WorkRect)
        ImRect_Copy(tbl.OuterRect, tbl.InnerWindow:Rect())
        ImRect_Copy(tbl.InnerRect, tbl.InnerWindow.InnerRect)
        IM_ASSERT(tbl.InnerWindow.WindowPadding.x == 0.0 and tbl.InnerWindow.WindowPadding.y == 0.0 and tbl.InnerWindow.WindowBorderSize == 0.0)
        if tbl.InnerWindow.SkipItems and outer_window_is_measuring_size then
            tbl.InnerWindow.SkipItems = false
        end
        if instance_no == 0 then
            tbl.HasScrollbarYPrev = tbl.HasScrollbarYCurr
            tbl.HasScrollbarYCurr = false
        end
        tbl.HasScrollbarYCurr = tbl.HasScrollbarYCurr or tbl.InnerWindow.ScrollbarY
    else
        ImRect_Copy(tbl.WorkRect, outer_rect)
        ImRect_Copy(tbl.OuterRect, outer_rect)
        ImRect_Copy(tbl.InnerRect, outer_rect)
        tbl.HasScrollbarYPrev = false
        tbl.HasScrollbarYCurr = false
        tbl.InnerWindow.DC.TreeDepth = tbl.InnerWindow.DC.TreeDepth + 1
    end

    ImGui.PushOverrideID(id)
    if instance_no > 0 then
        ImGui.PushOverrideID(instance_id)
    end

    local inner_window = tbl.InnerWindow
    tbl.HostIndentX = inner_window.DC.Indent.x
    ImRect_Copy(tbl.HostClipRect, inner_window.ClipRect)
    tbl.HostSkipItems = inner_window.SkipItems
    temp_data.WindowID = inner_window.ID
    ImRect_Copy(temp_data.HostBackupWorkRect, inner_window.WorkRect)
    ImRect_Copy(temp_data.HostBackupParentWorkRect, inner_window.ParentWorkRect)
    temp_data.HostBackupColumnsOffset.x = outer_window.DC.ColumnsOffset.x
    ImVec2_Copy(temp_data.HostBackupPrevLineSize, inner_window.DC.PrevLineSize)
    ImVec2_Copy(temp_data.HostBackupCurrLineSize, inner_window.DC.CurrLineSize)
    ImVec2_Copy(temp_data.HostBackupCursorMaxPos, inner_window.DC.CursorMaxPos)
    temp_data.HostBackupItemWidth = outer_window.DC.ItemWidth
    temp_data.HostBackupItemWidthStackSize = outer_window.DC.ItemWidthStack.Size
    temp_data.HostBackupLayoutType = inner_window.DC.LayoutType
    ImVec2_Copy(inner_window.DC.PrevLineSize, ImVec2(0.0, 0.0))
    ImVec2_Copy(inner_window.DC.CurrLineSize, ImVec2(0.0, 0.0))
    inner_window.DC.LayoutType = ImGuiLayoutType.Vertical

    local border_size = TABLE_BORDER_SIZE
    tbl.BorderSize = border_size
    temp_data.BorderOuterSizes.Min.x = bit.band(flags, ImGuiTableFlags.BordersOuterV) ~= 0 and border_size or 0.0
    temp_data.BorderOuterSizes.Min.y = bit.band(flags, ImGuiTableFlags.BordersOuterH) ~= 0 and border_size or 0.0
    temp_data.BorderOuterSizes.Max.x = (bit.band(flags, ImGuiTableFlags.BordersOuterV) ~= 0 and (inner_window == outer_window or inner_window.DecoOuterSizeX2 == 0.0)) and border_size or 0.0
    temp_data.BorderOuterSizes.Max.y = (bit.band(flags, ImGuiTableFlags.BordersOuterH) ~= 0 and (inner_window == outer_window or inner_window.DecoOuterSizeY2 == 0.0)) and border_size or 0.0
    if inner_window ~= outer_window then
        tbl.HostClipRect:ShrinkClamp(temp_data.BorderOuterSizes.Min, temp_data.BorderOuterSizes.Max)
    end

    local pad_outer_x = bit.band(flags, ImGuiTableFlags.NoPadOuterX) == 0 and bit.band(flags, bit.bor(ImGuiTableFlags.PadOuterX, ImGuiTableFlags.BordersOuterV)) ~= 0
    local pad_inner_x = bit.band(flags, ImGuiTableFlags.NoPadInnerX) == 0
    local inner_spacing_for_border = bit.band(flags, ImGuiTableFlags.BordersInnerV) ~= 0 and border_size or 0.0
    local inner_spacing_explicit = (pad_inner_x and bit.band(flags, ImGuiTableFlags.BordersInnerV) == 0) and g.Style.CellPadding.x or 0.0
    local inner_padding_explicit = (pad_inner_x and bit.band(flags, ImGuiTableFlags.BordersInnerV) ~= 0) and g.Style.CellPadding.x or 0.0
    tbl.CellSpacingX1 = inner_spacing_explicit + inner_spacing_for_border
    tbl.CellSpacingX2 = inner_spacing_explicit
    tbl.CellPaddingX = inner_padding_explicit
    local outer_padding_for_border = bit.band(flags, ImGuiTableFlags.BordersOuterV) ~= 0 and border_size or 0.0
    local outer_padding_explicit = pad_outer_x and g.Style.CellPadding.x or 0.0
    tbl.OuterPaddingX = (outer_padding_for_border + outer_padding_explicit) - tbl.CellPaddingX

    tbl.RowPosY1 = tbl.WorkRect.Min.y
    tbl.RowPosY2 = tbl.WorkRect.Min.y
    tbl.RowTextBaseline = 0.0
    tbl.RowCellPaddingY = 0.0
    tbl.RowBgColorCounter = 0
    tbl.LastRowFlags = ImGuiTableRowFlags.None
    tbl.FreezeRowsRequest = 0
    tbl.FreezeRowsCount = 0
    tbl.FreezeColumnsRequest = 0
    tbl.FreezeColumnsCount = 0
    tbl.IsUnfrozenRows = true
    tbl.DeclColumnsCount = 0
    tbl.AngledHeadersCount = 0
    if previous_frame_active + 1 < g.FrameCount then
        tbl.IsActiveIdInTable = false
    end
    tbl.AngledHeadersHeight = 0.0
    temp_data.AngledHeadersExtraWidth = 0.0

    tbl.CurrentColumn = -1
    tbl.CurrentRow = -1
    ImRect_Copy(tbl.InnerClipRect, inner_window == outer_window and tbl.WorkRect or inner_window.ClipRect)
    if inner_window == outer_window then
        tbl.InnerClipRect:ShrinkClamp(temp_data.BorderOuterSizes.Min, temp_data.BorderOuterSizes.Max)
    end
    tbl.InnerClipRect:ClipWith(tbl.WorkRect)
    tbl.InnerClipRect:ClipWithFull(tbl.HostClipRect)
    if bit.band(flags, ImGuiTableFlags.NoHostExtendY) == 0 then
        tbl.InnerClipRect.Max.y = tbl.HostClipRect.Max.y
    end
    tbl.BorderColorStrong = ImGui.GetColorU32(ImGuiCol.TableBorderStrong)
    tbl.BorderColorLight = ImGui.GetColorU32(ImGuiCol.TableBorderLight)

    g.CurrentTable = tbl
    inner_window.DC.NavIsScrollPushableX = false
    outer_window.DC.CurrentTableIdx = table_idx
    if inner_window ~= outer_window then
        inner_window.DC.CurrentTableIdx = table_idx
    end
    if bit.band(previous_flags, ImGuiTableFlags.Reorderable) ~= 0 and bit.band(flags, ImGuiTableFlags.Reorderable) == 0 then
        tbl.IsResetDisplayOrderRequest = true
    end

    g.TablesLastTimeActive[table_idx] = g.Time
    temp_data.LastTimeActive = g.Time
    tbl.MemoryCompacted = false

    local old_columns_count = #tbl.Columns
    if old_columns_count ~= 0 and old_columns_count ~= columns_count then
        IM_ASSERT(temp_data.OldColumnsData == nil)
        temp_data.OldColumnsData = tbl.Columns
        for n = 1, #temp_data.OldColumnsData do
            temp_data.OldColumnsData[n].IsNeedReconcileSrc = true
        end
    end
    if old_columns_count ~= columns_count then
        ImGui.TableBeginInitMemory(tbl, columns_count)
        tbl.IsInitializing = true
    end
    if tbl.IsResetAllRequest then
        ImGui.TableResetSettings(tbl)
    end
    if tbl.IsInitializing then
        if tbl.IsNewTable then
            tbl.SettingsOffset = -1
            tbl.IsSettingsRequestLoad = true
        end
        tbl.IsSortSpecsDirty = true
        tbl.IsSettingsDirty = true
        tbl.IsReconcileMode = false
        tbl.InstanceInteracted = -1
        tbl.ContextPopupColumn = -1
        tbl.ReorderColumn = -1
        tbl.ReorderColumnDstOrder = -1
        tbl.ResizedColumn = -1
        tbl.LastResizedColumn = -1
        tbl.AutoFitSingleColumn = -1
        tbl.HoveredColumnBody = -1
        tbl.HoveredColumnBorder = -1
        for n = 1, columns_count do
            local column = tbl.Columns[n]
            if temp_data.OldColumnsData ~= nil and n <= #temp_data.OldColumnsData then
                ImGuiTableColumn_Copy(column, temp_data.OldColumnsData[n])
            else
                local width_auto = column.WidthAuto
                ImGuiTableColumn_Copy(column, ImGuiTableColumn())
                column.WidthAuto = width_auto
                column.IsPreserveWidthAuto = true
                column.IsEnabled = true
                column.IsUserEnabled = true
                column.IsUserEnabledNextFrame = true
                column.DisplayOrder = n
            end
            tbl.DisplayOrderToIndex[n] = column.DisplayOrder
        end
    end
    if tbl.IsSettingsRequestLoad then
        ImGui.TableLoadSettings(tbl)
    end
    inner_window.SkipItems = true
    for n = #tbl.ColumnsNames, 1, -1 do
        tbl.ColumnsNames[n] = nil
    end
    return true
end

--- @param tbl           ImGuiTable
--- @param columns_count int
function ImGui.TableBeginInitMemory(tbl, columns_count)
    local columns_bit_array_size = ImBitArrayGetStorageSizeInBytes(columns_count) / 4
    tbl.Columns = {}
    tbl.DisplayOrderToIndex = {}
    tbl.RowCellData = {}
    tbl.EnabledMaskByDisplayOrder = {}
    tbl.EnabledMaskByIndex = {}
    tbl.VisibleMaskByIndex = {}
    for n = 1, columns_count do
        tbl.Columns[n] = ImGuiTableColumn(true)
        tbl.DisplayOrderToIndex[n] = 0
        tbl.RowCellData[n] = ImGuiTableCellData()
    end
    for n = 1, columns_bit_array_size do
        tbl.EnabledMaskByDisplayOrder[n] = 0
        tbl.EnabledMaskByIndex[n] = 0
        tbl.VisibleMaskByIndex[n] = 0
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

--- @param tbl ImGuiTable
function ImGui.TableUpdateLayout(tbl)
    local g = GImGui
    local temp_data = tbl.TempData
    IM_ASSERT(tbl.IsLayoutLocked == false)
    local columns_count = tbl.ColumnsCount

    -- Reconcile moved columns
    if temp_data.ReconcileColumnsRequests.Size > 0 then
        ImGui.TableReconcileColumns(tbl)
    end
    temp_data.OldColumnsData = nil

    -- Apply columns settings
    if tbl.IsSettingsRequestLoad then
        ImGui.TableLoadSettingsForColumns(tbl)
    end
    if tbl.IsInitializing or tbl.IsSettingsRequestLoad then
        for column_n = 1, columns_count do
            local column = tbl.Columns[column_n]
            local init_flags
            if tbl.IsSettingsRequestLoad then
                init_flags = column.IsLoadedSettings and bit.bnot(tbl.SettingsLoadedFlags) or -1
            else
                init_flags = column.IsJustCreated and -1 or 0
            end
            ImGui.TableInitColumnDefaults(tbl, column, column_n, init_flags)
        end
        ImGui.TableFixDisplayOrder(tbl)
        tbl.IsSettingsRequestLoad = false
    end

    ImGui.TableApplyQueuedRequests(tbl)

    -- Handle DPI/font resize
    local new_ref_scale_unit = g.FontSize
    if tbl.RefScale ~= 0.0 and tbl.RefScale ~= new_ref_scale_unit then
        local scale_factor = new_ref_scale_unit / tbl.RefScale
        for n = 1, columns_count do
            tbl.Columns[n].WidthRequest = tbl.Columns[n].WidthRequest * scale_factor
        end
    end
    tbl.RefScale = new_ref_scale_unit

    local table_sizing_policy = bit.band(tbl.Flags, ImGuiTableFlags.SizingMask_)
    tbl.IsDefaultDisplayOrder, tbl.IsDefaultVisibility = true, true
    tbl.ColumnsEnabledCount = 0
    ImBitArrayClearAllBits(tbl.EnabledMaskByIndex, columns_count)
    ImBitArrayClearAllBits(tbl.EnabledMaskByDisplayOrder, columns_count)
    tbl.LeftMostEnabledColumn = -1
    tbl.MinColumnWidth = ImMax(1.0, g.Style.FramePadding.x * 1.0)

    -- [Part 1] Lock enabled/order states, calculate auto widths and count fixed/stretch columns
    local count_fixed, count_stretch = 0, 0
    local prev_visible_column_idx = -1
    local has_auto_fit_request, has_resizable = false, false
    local stretch_sum_width_auto, fixed_max_width_auto = 0.0, 0.0
    for order_n = 1, columns_count do
        do
            local column_n = tbl.DisplayOrderToIndex[order_n]
            local column = tbl.Columns[column_n]
            if tbl.DeclColumnsCount < column_n then
                TableSetupColumnFlags(tbl, column, column_n, ImGuiTableColumnFlags.None)
                column.NameOffset = -1
                column.ID, column.UserData = 0, 0
                column.InitStretchWeightOrWidth = -1.0
            end

            if bit.band(tbl.Flags, ImGuiTableFlags.Hideable) == 0 or bit.band(column.Flags, ImGuiTableColumnFlags.NoHide) ~= 0 then
                column.IsUserEnabledNextFrame = true
            end
            if column.IsUserEnabled ~= column.IsUserEnabledNextFrame then
                column.IsUserEnabled = column.IsUserEnabledNextFrame
                tbl.IsSettingsDirty = true
            end
            column.IsEnabled = column.IsUserEnabled and bit.band(column.Flags, ImGuiTableColumnFlags.Disabled) == 0
            column.IsJustCreated = false
            if column.IsEnabled ~= (bit.band(column.Flags, ImGuiTableColumnFlags.DefaultHide) == 0) then
                tbl.IsDefaultVisibility = false
            end
            if column_n ~= order_n then
                tbl.IsDefaultDisplayOrder = false
            end
            if column.SortOrder ~= -1 and not column.IsEnabled then
                tbl.IsSortSpecsDirty = true
            end
            if column.SortOrder > 0 and bit.band(tbl.Flags, ImGuiTableFlags.SortMulti) == 0 then
                tbl.IsSortSpecsDirty = true
            end

            local start_auto_fit
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 then
                start_auto_fit = column.WidthRequest < 0.0
            else
                start_auto_fit = column.StretchWeight < 0.0
            end
            if start_auto_fit then
                column.AutoFitQueue, column.CannotSkipItemsQueue = 7, 7
            end
            if not column.IsEnabled then
                column.IndexWithinEnabledSet = -1
                goto __CONTINUE__
            end

            column.PrevEnabledColumn = prev_visible_column_idx
            column.NextEnabledColumn = -1
            if prev_visible_column_idx ~= -1 then
                tbl.Columns[prev_visible_column_idx].NextEnabledColumn = column_n
            else
                tbl.LeftMostEnabledColumn = column_n
            end
            column.IndexWithinEnabledSet = tbl.ColumnsEnabledCount + 1
            tbl.ColumnsEnabledCount = tbl.ColumnsEnabledCount + 1
            ImBitArraySetBit(tbl.EnabledMaskByIndex, column_n - 1)
            ImBitArraySetBit(tbl.EnabledMaskByDisplayOrder, column.DisplayOrder - 1)
            prev_visible_column_idx = column_n
            IM_ASSERT(column.IndexWithinEnabledSet <= column.DisplayOrder)

            if not column.IsPreserveWidthAuto and tbl.InstanceCurrent == 0 then
                column.WidthAuto = ImGui.TableGetColumnWidthAuto(tbl, column)
            end
            local column_is_resizable = bit.band(column.Flags, ImGuiTableColumnFlags.NoResize) == 0
            if column_is_resizable then
                has_resizable = true
            end
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 and column.InitStretchWeightOrWidth > 0.0 and not column_is_resizable then
                column.WidthAuto = column.InitStretchWeightOrWidth
            end
            if column.AutoFitQueue ~= 0x00 then
                has_auto_fit_request = true
            end
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) ~= 0 then
                stretch_sum_width_auto = stretch_sum_width_auto + column.WidthAuto
                count_stretch = count_stretch + 1
            else
                fixed_max_width_auto = ImMax(fixed_max_width_auto, column.WidthAuto)
                count_fixed = count_fixed + 1
            end
        end
        :: __CONTINUE__ ::
    end
    if bit.band(tbl.Flags, ImGuiTableFlags.Sortable) ~= 0 and tbl.SortSpecsCount == 0 and bit.band(tbl.Flags, ImGuiTableFlags.SortTristate) == 0 then
        tbl.IsSortSpecsDirty = true
    end
    tbl.RightMostEnabledColumn = prev_visible_column_idx
    IM_ASSERT(tbl.LeftMostEnabledColumn >= 1 and tbl.RightMostEnabledColumn >= 1)

    -- [Part 2] Disable child clipping while fitting columns
    if has_auto_fit_request and tbl.OuterWindow ~= tbl.InnerWindow then
        tbl.InnerWindow.SkipItems = false
    end
    if has_auto_fit_request then
        tbl.IsSettingsDirty = true
    end

    -- [Part 3] Fix column flags and record requested widths/weights
    local sum_width_requests, stretch_sum_weights = 0.0, 0.0
    tbl.LeftMostStretchedColumn, tbl.RightMostStretchedColumn = -1, -1
    for column_n = 1, columns_count do
        if not IM_BITARRAY_TESTBIT(tbl.EnabledMaskByIndex, column_n - 1) then
            goto __CONTINUE__
        end
        do
            local column = tbl.Columns[column_n]
            local column_is_resizable = bit.band(column.Flags, ImGuiTableColumnFlags.NoResize) == 0
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 then
                local width_auto = column.WidthAuto
                if table_sizing_policy == ImGuiTableFlags.SizingFixedSame and (column.AutoFitQueue ~= 0x00 or not column_is_resizable) then
                    width_auto = fixed_max_width_auto
                end
                if column.AutoFitQueue ~= 0x00 then
                    column.WidthRequest = width_auto
                elseif bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 and not column_is_resizable and column.IsRequestOutput then
                    column.WidthRequest = width_auto
                end
                if column.AutoFitQueue > 0x01 and tbl.IsInitializing and not column.IsPreserveWidthAuto then
                    column.WidthRequest = ImMax(column.WidthRequest, tbl.MinColumnWidth * 4.0)
                end
                sum_width_requests = sum_width_requests + column.WidthRequest
            else
                if column.AutoFitQueue ~= 0x00 or column.StretchWeight < 0.0 or not column_is_resizable then
                    if column.InitStretchWeightOrWidth > 0.0 then
                        column.StretchWeight = column.InitStretchWeightOrWidth
                    elseif table_sizing_policy == ImGuiTableFlags.SizingStretchProp then
                        column.StretchWeight = (column.WidthAuto / stretch_sum_width_auto) * count_stretch
                    else
                        column.StretchWeight = 1.0
                    end
                end
                stretch_sum_weights = stretch_sum_weights + column.StretchWeight
                if tbl.LeftMostStretchedColumn == -1 or tbl.Columns[tbl.LeftMostStretchedColumn].DisplayOrder > column.DisplayOrder then
                    tbl.LeftMostStretchedColumn = column_n
                end
                if tbl.RightMostStretchedColumn == -1 or tbl.Columns[tbl.RightMostStretchedColumn].DisplayOrder < column.DisplayOrder then
                    tbl.RightMostStretchedColumn = column_n
                end
            end
            column.IsPreserveWidthAuto = false
            sum_width_requests = sum_width_requests + tbl.CellPaddingX * 2.0
        end
        :: __CONTINUE__ ::
    end
    tbl.ColumnsEnabledFixedCount = count_fixed
    tbl.ColumnsStretchSumWeights = stretch_sum_weights

    -- [Part 4] Apply final widths based on requested widths
    local work_rect = ImRect()
    ImRect_Copy(work_rect, tbl.WorkRect)
    local width_spacings = (tbl.OuterPaddingX * 2.0) + (tbl.CellSpacingX1 + tbl.CellSpacingX2) * (tbl.ColumnsEnabledCount - 1)
    local width_removed = (tbl.HasScrollbarYPrev and not tbl.InnerWindow.ScrollbarY) and g.Style.ScrollbarSize or 0.0
    local width_avail = ImMax(1.0, ((bit.band(tbl.Flags, ImGuiTableFlags.ScrollX) ~= 0 and tbl.InnerWidth == 0.0) and tbl.InnerClipRect:GetWidth() or work_rect:GetWidth()) - width_removed)
    local width_avail_for_stretched_columns = width_avail - width_spacings - sum_width_requests
    local width_remaining_for_stretched_columns = width_avail_for_stretched_columns
    tbl.ColumnsGivenWidth = width_spacings + (tbl.CellPaddingX * 2.0) * tbl.ColumnsEnabledCount
    for column_n = 1, columns_count do
        if not IM_BITARRAY_TESTBIT(tbl.EnabledMaskByIndex, column_n - 1) then
            goto __CONTINUE__
        end
        do
            local column = tbl.Columns[column_n]
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) ~= 0 then
                local weight_ratio = column.StretchWeight / stretch_sum_weights
                column.WidthRequest = math.floor(ImMax(width_avail_for_stretched_columns * weight_ratio, tbl.MinColumnWidth) + 0.01)
                width_remaining_for_stretched_columns = width_remaining_for_stretched_columns - column.WidthRequest
            end
            if column.NextEnabledColumn == -1 and tbl.LeftMostStretchedColumn ~= -1 then
                column.Flags = bit.bor(column.Flags, ImGuiTableColumnFlags.NoDirectResize_)
            end
            column.WidthGiven = math.floor(ImMax(column.WidthRequest, tbl.MinColumnWidth))
            tbl.ColumnsGivenWidth = tbl.ColumnsGivenWidth + column.WidthGiven
        end
        :: __CONTINUE__ ::
    end

    -- [Part 5] Redistribute stretch rounding remainder from right to left
    if width_remaining_for_stretched_columns >= 1.0 and bit.band(tbl.Flags, ImGuiTableFlags.PreciseWidths) == 0 then
        for order_n = columns_count, 1, -1 do
            if not (stretch_sum_weights > 0.0 and width_remaining_for_stretched_columns >= 1.0) then
                break
            end
            if not IM_BITARRAY_TESTBIT(tbl.EnabledMaskByDisplayOrder, order_n - 1) then
                goto __CONTINUE__
            end
            do
                local column = tbl.Columns[tbl.DisplayOrderToIndex[order_n]]
                if bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) == 0 then
                    goto __CONTINUE__
                end
                column.WidthRequest = column.WidthRequest + 1.0
                column.WidthGiven = column.WidthGiven + 1.0
                width_remaining_for_stretched_columns = width_remaining_for_stretched_columns - 1.0
            end
            :: __CONTINUE__ ::
        end
    end

    -- Temporarily clear ActiveId to allow hovering while an item is active
    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    table_instance.HoveredRowLast = table_instance.HoveredRowNext
    table_instance.HoveredRowNext = -1
    tbl.HoveredColumnBody, tbl.HoveredColumnBorder = -1, -1
    local mouse_hit_rect = ImRect(tbl.OuterRect.Min.x, tbl.OuterRect.Min.y, tbl.OuterRect.Max.x, ImMax(tbl.OuterRect.Max.y, tbl.OuterRect.Min.y + table_instance.LastOuterHeight))
    local backup_active_id = g.ActiveId
    g.ActiveId = 0
    local is_hovering_table = ImGui.ItemHoverable(mouse_hit_rect, 0, ImGuiItemFlags.None)
    g.ActiveId = backup_active_id

    local mouse_skewed_x = g.IO.MousePos.x
    if tbl.AngledHeadersHeight > 0.0 then
        if g.IO.MousePos.y >= tbl.OuterRect.Min.y and g.IO.MousePos.y <= tbl.OuterRect.Min.y + tbl.AngledHeadersHeight then
            mouse_skewed_x = mouse_skewed_x + ImTrunc((tbl.OuterRect.Min.y + tbl.AngledHeadersHeight - g.IO.MousePos.y) * tbl.AngledHeadersSlope)
        end
    end

    -- [Part 6] Set positions, clipping/output states and hovered column
    local has_at_least_one_column_requesting_output = false
    local offset_x_frozen = tbl.FreezeColumnsCount > 0
    local offset_x = (tbl.FreezeColumnsCount > 0 and tbl.OuterRect.Min.x or work_rect.Min.x) + tbl.OuterPaddingX - tbl.CellSpacingX1
    local host_clip_rect = ImRect()
    ImRect_Copy(host_clip_rect, tbl.InnerClipRect)
    ImBitArrayClearAllBits(tbl.VisibleMaskByIndex, columns_count)
    for order_n = 1, columns_count do
        do
            local column_n = tbl.DisplayOrderToIndex[order_n]
            local column = tbl.Columns[column_n]
            column.NavLayerCurrent = tbl.FreezeRowsCount > 0 and ImGuiNavLayer.Menu or tbl.NavLayer
            if offset_x_frozen and order_n == tbl.FreezeColumnsCount + 1 then
                offset_x = offset_x + (work_rect.Min.x - tbl.OuterRect.Min.x)
                offset_x_frozen = false
            end
            column.Flags = bit.band(column.Flags, bit.bnot(ImGuiTableColumnFlags.StatusMask_))
            if not IM_BITARRAY_TESTBIT(tbl.EnabledMaskByDisplayOrder, order_n - 1) then
                column.MinX, column.MaxX, column.WorkMinX = offset_x, offset_x, offset_x
                column.ClipRect.Min.x, column.ClipRect.Max.x = offset_x, offset_x
                column.WidthGiven = 0.0
                column.ClipRect.Min.y = work_rect.Min.y
                column.ClipRect.Max.y = FLT_MAX
                column.ClipRect:ClipWithFull(host_clip_rect)
                column.IsVisibleX, column.IsVisibleY, column.IsRequestOutput = false, false, false
                column.IsSkipItems = true
                column.ItemWidth = 1.0
                goto __CONTINUE__
            end

            column.MinX = offset_x
            column.WidthMax = ImGui.TableCalcMaxColumnWidth(tbl, column_n)
            column.WidthGiven = ImMin(column.WidthGiven, column.WidthMax)
            column.WidthGiven = ImMax(column.WidthGiven, ImMin(column.WidthRequest, tbl.MinColumnWidth))
            column.MaxX = offset_x + column.WidthGiven + tbl.CellSpacingX1 + tbl.CellSpacingX2 + tbl.CellPaddingX * 2.0
            local previous_instance_work_min_x = column.WorkMinX
            column.WorkMinX = column.MinX + tbl.CellPaddingX + tbl.CellSpacingX1
            column.WorkMaxX = column.MaxX - tbl.CellPaddingX - tbl.CellSpacingX2
            column.ItemWidth = math.floor(column.WidthGiven * 0.65)
            column.ClipRect.Min.x = column.MinX
            column.ClipRect.Min.y = work_rect.Min.y
            column.ClipRect.Max.x = column.MaxX
            column.ClipRect.Max.y = FLT_MAX
            column.ClipRect:ClipWithFull(host_clip_rect)
            column.IsVisibleX = column.ClipRect.Max.x > column.ClipRect.Min.x
            column.IsVisibleY = true
            local is_visible = column.IsVisibleX
            if is_visible then
                ImBitArraySetBit(tbl.VisibleMaskByIndex, column_n - 1)
            end
            column.IsRequestOutput = is_visible or column.AutoFitQueue ~= 0 or column.CannotSkipItemsQueue ~= 0
            column.IsSkipItems = not column.IsEnabled or tbl.HostSkipItems
            if column.IsSkipItems then
                IM_ASSERT(not is_visible)
            end
            if column.IsRequestOutput and not column.IsSkipItems then
                has_at_least_one_column_requesting_output = true
            end

            column.Flags = bit.bor(column.Flags, ImGuiTableColumnFlags.IsEnabled)
            if is_visible then
                column.Flags = bit.bor(column.Flags, ImGuiTableColumnFlags.IsVisible)
            end
            if column.SortOrder ~= -1 then
                column.Flags = bit.bor(column.Flags, ImGuiTableColumnFlags.IsSorted)
            end
            if is_hovering_table and mouse_skewed_x >= column.ClipRect.Min.x and mouse_skewed_x < column.ClipRect.Max.x then
                column.Flags = bit.bor(column.Flags, ImGuiTableColumnFlags.IsHovered)
                tbl.HoveredColumnBody = column_n
            end

            if tbl.InstanceCurrent == 0 then
                column.ContentMaxXFrozen = column.WorkMinX
                column.ContentMaxXUnfrozen = column.WorkMinX
                column.ContentMaxXHeadersUsed = column.WorkMinX
                column.ContentMaxXHeadersIdeal = column.WorkMinX
            else
                local offset_from_previous_instance = column.WorkMinX - previous_instance_work_min_x
                column.ContentMaxXFrozen = column.ContentMaxXFrozen + offset_from_previous_instance
                column.ContentMaxXUnfrozen = column.ContentMaxXUnfrozen + offset_from_previous_instance
                column.ContentMaxXHeadersUsed = column.ContentMaxXHeadersUsed + offset_from_previous_instance
                column.ContentMaxXHeadersIdeal = column.ContentMaxXHeadersIdeal + offset_from_previous_instance
            end
            if tbl.HostSkipItems == false and tbl.InstanceCurrent == 0 then
                column.AutoFitQueue = bit.rshift(column.AutoFitQueue, 1)
                column.CannotSkipItemsQueue = bit.rshift(column.CannotSkipItemsQueue, 1)
            end
            if order_n <= tbl.FreezeColumnsCount then
                host_clip_rect.Min.x = ImClamp(column.MaxX + tbl.BorderSize, host_clip_rect.Min.x, host_clip_rect.Max.x)
            end
            offset_x = offset_x + (column.WidthGiven + tbl.CellSpacingX1 + tbl.CellSpacingX2 + tbl.CellPaddingX * 2.0)
        end
        :: __CONTINUE__ ::
    end
    if has_at_least_one_column_requesting_output == false then
        tbl.Columns[tbl.LeftMostEnabledColumn].IsRequestOutput = true
        tbl.Columns[tbl.LeftMostEnabledColumn].IsSkipItems = false
    end

    -- [Part 7] Detect hovering over unused space and clear Resizable if unused
    local unused_x1 = ImMax(tbl.WorkRect.Min.x, tbl.Columns[tbl.RightMostEnabledColumn].ClipRect.Max.x)
    if is_hovering_table and tbl.HoveredColumnBody == -1 then
        if mouse_skewed_x >= unused_x1 then
            tbl.HoveredColumnBody = columns_count + 1
        end
    end
    if has_resizable == false and bit.band(tbl.Flags, ImGuiTableFlags.Resizable) ~= 0 then
        tbl.Flags = bit.band(tbl.Flags, bit.bnot(ImGuiTableFlags.Resizable))
    end
    tbl.IsActiveIdAliveBeforeTable = g.ActiveIdIsAlive ~= 0

    -- [Part 8] Lock OuterRect/WorkRect right-most position
    if tbl.RightMostStretchedColumn ~= -1 then
        tbl.Flags = bit.band(tbl.Flags, bit.bnot(ImGuiTableFlags.NoHostExtendX))
    end
    if bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendX) ~= 0 then
        local border_size_outer_w = bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterV) ~= 0 and tbl.BorderSize or 0.0
        tbl.OuterRect.Max.x = ImMin(tbl.OuterRect.Max.x, unused_x1 + border_size_outer_w)
        tbl.WorkRect.Max.x = tbl.OuterRect.Max.x
        tbl.InnerClipRect.Max.x = ImClamp(tbl.OuterRect.Max.x - border_size_outer_w, tbl.InnerClipRect.Min.x, tbl.InnerClipRect.Max.x)
    end
    ImRect_Copy(tbl.InnerWindow.ParentWorkRect, tbl.WorkRect)
    tbl.InnerWindow.ParentWorkRect:ShrinkClamp(temp_data.BorderOuterSizes.Min, temp_data.BorderOuterSizes.Max)
    tbl.BorderX1 = tbl.InnerClipRect.Min.x
    tbl.BorderX2 = tbl.InnerClipRect.Max.x
    local window_content_max_y
    if bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendY) ~= 0 then
        window_content_max_y = tbl.OuterRect.Max.y
    else
        window_content_max_y = ImMax(tbl.InnerWindow.ContentRegionRect.Max.y, bit.band(tbl.Flags, ImGuiTableFlags.ScrollY) ~= 0 and 0.0 or tbl.OuterRect.Max.y)
    end
    tbl.InnerWindow.WorkRect.Max.y = ImClamp(window_content_max_y - g.Style.CellPadding.y, tbl.InnerWindow.WorkRect.Min.y, tbl.InnerWindow.WorkRect.Max.y)

    -- [Part 9] Allocate draw channels and set background clip rectangle
    ImGui.TableSetupDrawChannels(tbl)

    -- [Part 10] Hit testing on borders
    if bit.band(tbl.Flags, ImGuiTableFlags.Resizable) ~= 0 then
        ImGui.TableUpdateBorders(tbl)
    end
    table_instance.LastTopHeadersRowHeight = 0.0
    tbl.IsLayoutLocked = true
    tbl.IsUsingHeaders = false
    tbl.HighlightColumnHeader = -1
    if tbl.IsContextPopupOpen and tbl.ContextPopupColumn ~= -1 and tbl.InstanceInteracted == tbl.InstanceCurrent then
        tbl.HighlightColumnHeader = tbl.ContextPopupColumn
    elseif bit.band(tbl.Flags, ImGuiTableFlags.HighlightHoveredColumn) ~= 0 and tbl.HoveredColumnBody ~= -1 and tbl.HoveredColumnBody ~= columns_count + 1 and tbl.HoveredColumnBorder == -1 then
        if g.ActiveId == 0 or (tbl.IsActiveIdInTable or g.DragDropActive) then
            tbl.HighlightColumnHeader = tbl.HoveredColumnBody
        end
    end

    -- [Part 11] Default context menu
    if tbl.DisableDefaultContextMenu == false and ImGui.TableBeginContextMenuPopup(tbl) then
        ImGui.TableDrawDefaultContextMenu(tbl, tbl.Flags)
        ImGui.EndPopup()
    end

    -- [Part 12] Sanitize and build sort specs
    if tbl.IsSortSpecsDirty and bit.band(tbl.Flags, ImGuiTableFlags.Sortable) ~= 0 then
        ImGui.TableSortSpecsBuild(tbl)
    end

    -- [Part 13] Set inner window decoration size for frozen rows/columns
    if tbl.FreezeColumnsRequest > 0 then
        tbl.InnerWindow.DecoInnerSizeX1 = tbl.Columns[tbl.DisplayOrderToIndex[tbl.FreezeColumnsRequest]].MaxX - tbl.OuterRect.Min.x
    end
    if tbl.FreezeRowsRequest > 0 then
        tbl.InnerWindow.DecoInnerSizeY1 = table_instance.LastFrozenHeight
    end
    table_instance.LastFrozenHeight = 0.0

    local inner_window = tbl.InnerWindow
    local bs = g.BoxSelectState
    if bs.Window == inner_window and bs.UnclipMode then
        ImGui.TableApplyExternalUnclipRect(tbl, bs.UnclipRect)
    end
    if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) ~= 0 then
        tbl.DrawSplitter:SetCurrentChannel(inner_window.DrawList, 2)
    else
        inner_window.DrawList:PushClipRect(inner_window.InnerClipRect.Min, inner_window.InnerClipRect.Max, false)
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

--- @param tbl ImGuiTable
function ImGui.TableUpdateBorders(tbl)
    local g = GImGui
    IM_ASSERT(bit.band(tbl.Flags, ImGuiTableFlags.Resizable) ~= 0)

    -- Use last frame's height while the current table height is still incomplete
    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    local hit_half_width = ImTrunc(TABLE_RESIZE_SEPARATOR_HALF_THICKNESS * g.CurrentDpiScale)
    local hit_y1 = (tbl.FreezeRowsCount >= 1 and tbl.OuterRect.Min.y or tbl.WorkRect.Min.y) + tbl.AngledHeadersHeight
    local hit_y2_body = ImMax(tbl.OuterRect.Max.y, hit_y1 + table_instance.LastOuterHeight - tbl.AngledHeadersHeight)
    local hit_y2_head = hit_y1 + table_instance.LastTopHeadersRowHeight

    for order_n = 1, tbl.ColumnsCount do
        if not IM_BITARRAY_TESTBIT(tbl.EnabledMaskByDisplayOrder, order_n - 1) then
            goto __CONTINUE__
        end
        do
            local column_n = tbl.DisplayOrderToIndex[order_n]
            local column = tbl.Columns[column_n]
            if bit.band(column.Flags, bit.bor(ImGuiTableColumnFlags.NoResize, ImGuiTableColumnFlags.NoDirectResize_)) ~= 0 then
                goto __CONTINUE__
            end

            local border_y2_hit = bit.band(tbl.Flags, ImGuiTableFlags.NoBordersInBody) ~= 0 and hit_y2_head or hit_y2_body
            if bit.band(tbl.Flags, ImGuiTableFlags.NoBordersInBody) ~= 0 and tbl.IsUsingHeaders == false then
                goto __CONTINUE__
            end
            if not column.IsVisibleX and tbl.LastResizedColumn ~= column_n then
                goto __CONTINUE__
            end

            local column_id = ImGui.TableGetColumnResizeID(tbl, column_n, tbl.InstanceCurrent)
            local hit_rect = ImRect(column.MaxX - hit_half_width, hit_y1, column.MaxX + hit_half_width, border_y2_hit)
            ImGui.ItemAdd(hit_rect, column_id, nil, ImGuiItemFlags.NoNav)

            local pressed, hovered, held = ImGui.ButtonBehavior(hit_rect, column_id, bit.bor(ImGuiButtonFlags.FlattenChildren, ImGuiButtonFlags.PressedOnClick, ImGuiButtonFlags.PressedOnDoubleClick, ImGuiButtonFlags.NoNavFocus))
            if pressed and ImGui.IsMouseDoubleClicked(0) then
                ImGui.TableSetColumnWidthAutoSingle(tbl, column_n)
                ImGui.ClearActiveID()
                held = false
            end
            if held then
                if tbl.LastResizedColumn == -1 then
                    if tbl.RightMostEnabledColumn ~= -1 then
                        tbl.ResizeLockMinContentsX2 = tbl.Columns[tbl.RightMostEnabledColumn].MaxX
                    else
                        tbl.ResizeLockMinContentsX2 = -FLT_MAX
                    end
                end
                tbl.ResizedColumn = column_n
                tbl.InstanceInteracted = tbl.InstanceCurrent
            end
            if (hovered and g.HoveredIdTimer > TABLE_RESIZE_SEPARATOR_FEEDBACK_TIMER) or held then
                tbl.HoveredColumnBorder = column_n
                ImGui.SetMouseCursor(ImGuiMouseCursor.ResizeEW)
            end
        end
        :: __CONTINUE__ ::
    end
end

function ImGui.EndTable()
    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "EndTable() call should only be done while in BeginTable() scope!")
    if not tbl.IsLayoutLocked then
        ImGui.TableUpdateLayout(tbl)
    end

    local flags = tbl.Flags
    local inner_window = tbl.InnerWindow
    local outer_window = tbl.OuterWindow
    local temp_data = tbl.TempData
    IM_ASSERT(inner_window == g.CurrentWindow and inner_window.ID == temp_data.WindowID)
    IM_ASSERT(outer_window == inner_window or outer_window == inner_window.ParentWindow)
    if tbl.IsInsideRow then
        ImGui.TableEndRow(tbl)
    end
    if bit.band(flags, ImGuiTableFlags.ContextMenuInBody) ~= 0 then
        if tbl.HoveredColumnBody ~= -1 and not ImGui.IsAnyItemHovered() and ImGui.IsMouseReleased(ImGuiMouseButton.Right) then
            ImGui.TableOpenContextMenu(tbl.HoveredColumnBody)
        end
    end

    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    ImVec2_Copy(inner_window.DC.PrevLineSize, temp_data.HostBackupPrevLineSize)
    inner_window.DC.LayoutType = temp_data.HostBackupLayoutType
    ImVec2_Copy(inner_window.DC.CurrLineSize, temp_data.HostBackupCurrLineSize)
    ImVec2_Copy(inner_window.DC.CursorMaxPos, temp_data.HostBackupCursorMaxPos)
    local inner_content_max_y = ImCeil(tbl.RowPosY2)
    IM_ASSERT(tbl.RowPosY2 == inner_window.DC.CursorPos.y)
    if inner_window ~= outer_window then
        inner_window.DC.CursorMaxPos.y = inner_content_max_y
    elseif bit.band(flags, ImGuiTableFlags.NoHostExtendY) == 0 then
        tbl.OuterRect.Max.y = ImMax(tbl.OuterRect.Max.y, inner_content_max_y)
        tbl.InnerRect.Max.y = tbl.OuterRect.Max.y
    end
    tbl.WorkRect.Max.y = ImMax(tbl.WorkRect.Max.y, tbl.OuterRect.Max.y)
    table_instance.LastOuterHeight = tbl.OuterRect:GetHeight()

    if bit.band(tbl.Flags, ImGuiTableFlags.ScrollX) ~= 0 then
        local border_size_outer_w = bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterV) ~= 0 and tbl.BorderSize or 0.0
        local max_pos_x = inner_window.DC.CursorMaxPos.x
        if tbl.RightMostEnabledColumn ~= -1 then
            max_pos_x = ImMax(max_pos_x, tbl.Columns[tbl.RightMostEnabledColumn].WorkMaxX + tbl.CellPaddingX + tbl.OuterPaddingX - border_size_outer_w)
        end
        if tbl.ResizedColumn ~= -1 then
            max_pos_x = ImMax(max_pos_x, tbl.ResizeLockMinContentsX2)
        end
        inner_window.DC.CursorMaxPos.x = max_pos_x + tbl.TempData.AngledHeadersExtraWidth
    end
    if bit.band(flags, ImGuiTableFlags.NoClip) == 0 then
        inner_window.DrawList:PopClipRect()
    end
    ImRect_CopyFromV4(inner_window.ClipRect, inner_window.DrawList._ClipRectStack:back())
    if bit.band(flags, ImGuiTableFlags.Borders) ~= 0 then
        ImGui.TableDrawBorders(tbl)
    end

    local splitter = tbl.DrawSplitter
    splitter:SetCurrentChannel(inner_window.DrawList, 0)
    if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) == 0 then
        ImGui.TableMergeDrawChannels(tbl)
    end
    splitter:Merge(inner_window.DrawList)

    local auto_fit_width_for_fixed = 0.0
    local auto_fit_width_for_stretched = 0.0
    local auto_fit_width_for_stretched_min = 0.0
    for column_n = 1, tbl.ColumnsCount do
        if IM_BITARRAY_TESTBIT(tbl.EnabledMaskByIndex, column_n - 1) then
            local column = tbl.Columns[column_n]
            local column_width_request = (bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 and bit.band(column.Flags, ImGuiTableColumnFlags.NoResize) == 0) and column.WidthRequest or ImGui.TableGetColumnWidthAuto(tbl, column)
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthFixed) ~= 0 then
                auto_fit_width_for_fixed = auto_fit_width_for_fixed + column_width_request
            else
                auto_fit_width_for_stretched = auto_fit_width_for_stretched + column_width_request
            end
            if bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) ~= 0 and bit.band(column.Flags, ImGuiTableColumnFlags.NoResize) ~= 0 then
                auto_fit_width_for_stretched_min = ImMax(auto_fit_width_for_stretched_min, column_width_request / (column.StretchWeight / tbl.ColumnsStretchSumWeights))
            end
        end
    end
    local width_spacings = (tbl.OuterPaddingX * 2.0) + (tbl.CellSpacingX1 + tbl.CellSpacingX2) * (tbl.ColumnsEnabledCount - 1)
    tbl.ColumnsAutoFitWidth = width_spacings + (tbl.CellPaddingX * 2.0) * tbl.ColumnsEnabledCount + auto_fit_width_for_fixed + ImMax(auto_fit_width_for_stretched, auto_fit_width_for_stretched_min)

    if bit.band(tbl.Flags, ImGuiTableFlags.ScrollX) == 0 and inner_window ~= outer_window then
        inner_window.Scroll.x = 0.0
    elseif tbl.LastResizedColumn ~= -1 and tbl.ResizedColumn == -1 and inner_window.ScrollbarX and tbl.InstanceInteracted == tbl.InstanceCurrent then
        local neighbor_width_to_keep_visible = tbl.MinColumnWidth + tbl.CellPaddingX * 2.0
        local column = tbl.Columns[tbl.LastResizedColumn]
        if column.MaxX < tbl.InnerClipRect.Min.x then
            ImGui.SetScrollFromPosX(inner_window, column.MaxX - inner_window.Pos.x - neighbor_width_to_keep_visible, 1.0)
        elseif column.MaxX > tbl.InnerClipRect.Max.x then
            ImGui.SetScrollFromPosX(inner_window, column.MaxX - inner_window.Pos.x + neighbor_width_to_keep_visible, 1.0)
        end
    end
    if tbl.ResizedColumn ~= -1 and tbl.InstanceCurrent == tbl.InstanceInteracted then
        local column = tbl.Columns[tbl.ResizedColumn]
        local new_x2 = g.IO.MousePos.x - g.ActiveIdClickOffset.x + math.floor(TABLE_RESIZE_SEPARATOR_HALF_THICKNESS * g.CurrentDpiScale)
        local new_width = ImTrunc(new_x2 - column.MinX - tbl.CellSpacingX1 - tbl.CellPaddingX * 2.0)
        tbl.ResizedColumnNextWidth = new_width
    end
    tbl.IsActiveIdInTable = g.ActiveIdIsAlive ~= 0 and tbl.IsActiveIdAliveBeforeTable == false

    IM_ASSERT_USER_ERROR(inner_window.IDStack:back() == table_instance.TableInstanceID, "Mismatching PushID/PopID!")
    IM_ASSERT_USER_ERROR(outer_window.DC.ItemWidthStack.Size >= temp_data.HostBackupItemWidthStackSize, "Too many PopItemWidth!")
    if tbl.InstanceCurrent > 0 then
        ImGui.PopID()
    end
    ImGui.PopID()

    local backup_outer_max_pos = ImVec2()
    ImVec2_Copy(backup_outer_max_pos, outer_window.DC.CursorMaxPos)
    ImRect_Copy(inner_window.WorkRect, temp_data.HostBackupWorkRect)
    ImRect_Copy(inner_window.ParentWorkRect, temp_data.HostBackupParentWorkRect)
    inner_window.SkipItems = tbl.HostSkipItems
    ImVec2_Copy(outer_window.DC.CursorPos, tbl.OuterRect.Min)
    outer_window.DC.ItemWidth = temp_data.HostBackupItemWidth
    outer_window.DC.ItemWidthStack.Size = temp_data.HostBackupItemWidthStackSize
    outer_window.DC.ColumnsOffset.x = temp_data.HostBackupColumnsOffset.x

    if inner_window ~= outer_window then
        local backup_nav_layers_active_mask = inner_window.DC.NavLayersActiveMask
        inner_window.DC.NavLayersActiveMask = bit.bor(inner_window.DC.NavLayersActiveMask, bit.lshift(1, tbl.NavLayer))
        g.CurrentTable = nil
        ImGui.EndChild()
        g.CurrentTable = tbl
        inner_window.DC.NavLayersActiveMask = backup_nav_layers_active_mask
    else
        inner_window.DC.TreeDepth = inner_window.DC.TreeDepth - 1
        ImGui.ItemSize(tbl.OuterRect:GetSize())
        ImGui.ItemAdd(tbl.OuterRect, 0)
    end

    if bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendX) ~= 0 then
        IM_ASSERT(bit.band(tbl.Flags, ImGuiTableFlags.ScrollX) == 0)
        outer_window.DC.CursorMaxPos.x = ImMax(backup_outer_max_pos.x, tbl.OuterRect.Min.x + tbl.ColumnsAutoFitWidth)
    elseif temp_data.UserOuterSize.x <= 0.0 then
        local outer_content_max_x = tbl.OuterRect.Min.x + tbl.ColumnsAutoFitWidth
        local decoration_size = tbl.TempData.AngledHeadersExtraWidth + (inner_window ~= outer_window and inner_window.ScrollbarSizes.x or 0.0)
        outer_window.DC.IdealMaxPos.x = ImMax(outer_window.DC.IdealMaxPos.x, outer_content_max_x + decoration_size - temp_data.UserOuterSize.x)
        outer_window.DC.CursorMaxPos.x = ImMax(backup_outer_max_pos.x, ImMin(tbl.OuterRect.Max.x, outer_content_max_x + decoration_size))
    else
        outer_window.DC.CursorMaxPos.x = ImMax(backup_outer_max_pos.x, tbl.OuterRect.Max.x)
    end
    if temp_data.UserOuterSize.y <= 0.0 then
        local outer_content_size_y = inner_window == outer_window and (inner_content_max_y - tbl.InnerRect.Min.y) or (inner_content_max_y - inner_window.DC.CursorStartPos.y)
        local outer_content_max_y = tbl.OuterRect.Min.y + outer_content_size_y
        local decoration_size = inner_window ~= outer_window and inner_window.ScrollbarSizes.y or 0.0
        outer_window.DC.IdealMaxPos.y = ImMax(outer_window.DC.IdealMaxPos.y, outer_content_max_y + decoration_size - temp_data.UserOuterSize.y)
        outer_window.DC.CursorMaxPos.y = ImMax(backup_outer_max_pos.y, ImMin(tbl.OuterRect.Max.y, outer_content_max_y + decoration_size))
    else
        outer_window.DC.CursorMaxPos.y = ImMax(backup_outer_max_pos.y, tbl.OuterRect.Max.y)
    end

    if tbl.IsSettingsDirty then
        ImGui.TableSaveSettings(tbl)
    end
    tbl.IsInitializing = false

    IM_ASSERT(g.CurrentWindow == outer_window and g.CurrentTable == tbl)
    IM_ASSERT(g.TablesTempDataStacked > 0)
    g.TablesTempDataStacked = g.TablesTempDataStacked - 1
    temp_data = nil
    if g.TablesTempDataStacked > 0 then
        temp_data = g.TablesTempData.Data[g.TablesTempDataStacked]
    end
    g.CurrentTable = nil
    if temp_data ~= nil and temp_data.WindowID == outer_window.ID then
        g.CurrentTable = ImPool.GetByKey(g.Tables, temp_data.TableIndex)
    end
    if g.CurrentTable ~= nil then
        g.CurrentTable.TempData = temp_data
        g.CurrentTable.DrawSplitter = temp_data.DrawSplitter
        outer_window.DC.CurrentTableIdx = g.CurrentTable.ID
    else
        outer_window.DC.CurrentTableIdx = nil
    end
    ImGui.NavUpdateCurrentWindowIsScrollPushableX()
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

--- @param tbl                  ImGuiTable
--- @param idx                  int # 1-based
--- @param id                   ImGuiID
--- @param name_offset          ImS16
--- @param flags                ImGuiTableColumnFlags
--- @param init_width_or_weight float
--- @param user_data            ImGuiID
local function TableSetupColumnApply(tbl, idx, id, name_offset, flags, init_width_or_weight, user_data)
    local column = tbl.Columns[idx]

    if tbl.IsDefaultSizingPolicy and bit.band(flags, ImGuiTableColumnFlags.WidthMask_) == 0 and bit.band(flags, ImGuiTableFlags.ScrollX) == 0 then
        IM_ASSERT_USER_ERROR_RET(init_width_or_weight <= 0.0, "TableSetupColumn(): can only specify width/weight if sizing policy is set explicitly in either Table or Column.")
    end

    if bit.band(flags, ImGuiTableColumnFlags.WidthMask_) == 0 and init_width_or_weight > 0.0 then
        local sizing_policy = bit.band(tbl.Flags, ImGuiTableFlags.SizingMask_)
        if sizing_policy == ImGuiTableFlags.SizingFixedFit or sizing_policy == ImGuiTableFlags.SizingFixedSame then
            flags = bit.bor(flags, ImGuiTableColumnFlags.WidthFixed)
        end
    end
    if bit.band(flags, ImGuiTableColumnFlags.AngledHeader) ~= 0 then
        flags = bit.bor(flags, ImGuiTableColumnFlags.NoHeaderLabel)
        tbl.AngledHeadersCount = tbl.AngledHeadersCount + 1
    end

    TableSetupColumnFlags(tbl, column, idx, flags)
    column.ID = id
    column.UserData = user_data
    column.NameOffset = name_offset
    column.InitStretchWeightOrWidth = init_width_or_weight
end

--- @param label?                string
--- @param flags?                ImGuiTableColumnFlags
--- @param init_width_or_weight? float
--- @param user_data?            ImGuiID
function ImGui.TableSetupColumn(label, flags, init_width_or_weight, user_data)
    if flags                == nil then flags                = 0   end
    if init_width_or_weight == nil then init_width_or_weight = 0.0 end
    if user_data            == nil then user_data            = 0   end

    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    IM_ASSERT_USER_ERROR_RET(tbl.DeclColumnsCount < tbl.ColumnsCount, "TableSetupColumn(): called too many times!")
    IM_ASSERT_USER_ERROR_RET(tbl.IsLayoutLocked == false, "TableSetupColumn(): need to call before first row!")
    IM_ASSERT(bit.band(flags, ImGuiTableColumnFlags.StatusMask_) == 0, "Illegal to pass StatusMask values to TableSetupColumn()")

    local name_offset = -1
    local label_length = 0
    if label ~= nil and label ~= "" and string.byte(label, 1) ~= 0 then
        label_length = ImStd.ImStrlen(label)
        name_offset = #tbl.ColumnsNames + 1
        tbl.ColumnsNames[name_offset] = string.sub(label, 1, label_length)
    end
    local column_id = name_offset ~= -1 and ImHashStr(label, label_length) or 0

    local column_idx = tbl.DeclColumnsCount + 1
    tbl.DeclColumnsCount = tbl.DeclColumnsCount + 1
    local column = tbl.Columns[column_idx]

    if tbl.IsReconcileMode == false and column.ID ~= column_id and not tbl.IsNewTable then
        tbl.IsReconcileMode = true
        tbl.TempData.ReconcileColumnsRequests:reserve(tbl.ColumnsCount - column_idx + 1)
    end

    if tbl.IsReconcileMode == false then
        TableSetupColumnApply(tbl, column_idx, column_id, name_offset, flags, init_width_or_weight, user_data)
        column.IsNeedReconcileSrc = false
        column.IsNeedReconcileDst = false
        if tbl.TempData.OldColumnsData ~= nil and column_idx <= #tbl.TempData.OldColumnsData then
            tbl.TempData.OldColumnsData[column_idx].IsNeedReconcileSrc = false
        end
        return
    end

    tbl.TempData.ReconcileColumnsRequests:push_back(ImGuiTableReconcileColumnData())
    local reconcile_data = tbl.TempData.ReconcileColumnsRequests:back()
    reconcile_data.ID = column_id
    reconcile_data.NameOffset = name_offset
    reconcile_data.Flags = flags
    reconcile_data.InitWidthOrWeight = init_width_or_weight
    reconcile_data.UserData = user_data
    reconcile_data.ColumnNewIdx = column_idx
    reconcile_data.ColumnOldIdx = -1
    column.NameOffset = name_offset
    column.IsNeedReconcileSrc = true
    column.IsNeedReconcileDst = true
end

--- @param tbl ImGuiTable
function ImGui.TableReconcileColumns(tbl)
    local temp_data = tbl.TempData
    local dst_columns = tbl.Columns
    local src_columns = temp_data.OldColumnsData or tbl.Columns

    -- Find matches for named columns
    local matches = 0
    local reconcile_requests = temp_data.ReconcileColumnsRequests
    for request_n = 1, reconcile_requests.Size do
        local reconcile_data = reconcile_requests.Data[request_n]
        if reconcile_data.ID ~= 0 then
            for src_n = 1, #src_columns do
                local src_column = src_columns[src_n]
                if src_column.ID == reconcile_data.ID and src_column.IsNeedReconcileSrc then
                    local dst_column = dst_columns[reconcile_data.ColumnNewIdx]
                    IM_ASSERT(src_column.IsNeedReconcileSrc and dst_column.IsNeedReconcileDst)
                    src_column.IsNeedReconcileSrc = false
                    dst_column.IsNeedReconcileDst = false
                    reconcile_data.ColumnOldIdx = src_n
                    ImGuiTableColumn_Copy(reconcile_data.ColumnOldData, src_column)
                    matches = matches + 1
                    break
                end
            end
        end
    end

    -- Remaining entries are matched sequentially
    local dst_idx = 1
    if matches ~= reconcile_requests.Size then
        for src_n = 1, #src_columns do
            local src_column = src_columns[src_n]
            if not src_column.IsNeedReconcileSrc then
                goto __CONTINUE__
            end
            while dst_idx <= reconcile_requests.Size and reconcile_requests.Data[dst_idx].ColumnOldIdx ~= -1 do
                dst_idx = dst_idx + 1
            end
            if dst_idx > reconcile_requests.Size then
                break
            end
            do
                local reconcile_data = reconcile_requests.Data[dst_idx]
                local dst_column = dst_columns[reconcile_data.ColumnNewIdx]
                IM_ASSERT(src_column.IsNeedReconcileSrc and dst_column.IsNeedReconcileDst)
                src_column.IsNeedReconcileSrc = false
                dst_column.IsNeedReconcileDst = false
                reconcile_data.ColumnOldIdx = src_n
                ImGuiTableColumn_Copy(reconcile_data.ColumnOldData, src_column)
            end
            :: __CONTINUE__ ::
        end
    end

    -- Apply after taking copies, as source and destination columns may overlap
    for request_n = 1, reconcile_requests.Size do
        local reconcile_data = reconcile_requests.Data[request_n]
        ImGuiTableColumn_Copy(tbl.Columns[reconcile_data.ColumnNewIdx], reconcile_data.ColumnOldData)
        TableSetupColumnApply(tbl, reconcile_data.ColumnNewIdx, reconcile_data.ID, reconcile_data.NameOffset, reconcile_data.Flags, reconcile_data.InitWidthOrWeight, reconcile_data.UserData)
    end
    ImGui.TableFixDisplayOrder(tbl)
    tbl.IsSettingsDirty = true
    tbl.IsReconcileMode = false
    reconcile_requests:resize(0)
end

--- @param columns int
--- @param rows    int
function ImGui.TableSetupScrollFreeze(columns, rows)
    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    IM_ASSERT(tbl.IsLayoutLocked == false, "TableSetupColumn(): need to call before first row!")
    IM_ASSERT(columns >= 0 and columns < IMGUI_TABLE_MAX_COLUMNS)
    IM_ASSERT(rows >= 0 and rows < 128)

    tbl.FreezeColumnsRequest = bit.band(tbl.Flags, ImGuiTableFlags.ScrollX) ~= 0 and ImMin(columns, tbl.ColumnsCount) or 0
    tbl.FreezeColumnsCount = tbl.InnerWindow.Scroll.x ~= 0.0 and tbl.FreezeColumnsRequest or 0
    tbl.FreezeRowsRequest = bit.band(tbl.Flags, ImGuiTableFlags.ScrollY) ~= 0 and rows or 0
    tbl.FreezeRowsCount = tbl.InnerWindow.Scroll.y ~= 0.0 and tbl.FreezeRowsRequest or 0
    tbl.IsUnfrozenRows = tbl.FreezeRowsCount == 0
end

----------------------------------------------------------------
-- [SECTION] Tables: Simple accessors
----------------------------------------------------------------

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
    return tbl.ColumnsNames[column.NameOffset]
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

----------------------------------------------------------------
-- [SECTION] Tables: Row changes
----------------------------------------------------------------

--- @return int
function ImGui.TableGetRowIndex()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return 0
    end
    return tbl.CurrentRow
end

--- @param row_flags?      ImGuiTableRowFlags
--- @param row_min_height? float
function ImGui.TableNextRow(row_flags, row_min_height)
    if row_flags      == nil then row_flags      = 0   end
    if row_min_height == nil then row_min_height = 0.0 end

    local g = GImGui
    local tbl = g.CurrentTable

    if not tbl.IsLayoutLocked then
        ImGui.TableUpdateLayout(tbl)
    end
    if tbl.IsInsideRow then
        ImGui.TableEndRow(tbl)
    end

    tbl.LastRowFlags = tbl.RowFlags
    tbl.RowFlags = row_flags
    tbl.RowCellPaddingY = g.Style.CellPadding.y
    tbl.RowMinHeight = row_min_height
    ImGui.TableBeginRow(tbl)

    tbl.RowPosY2 = tbl.RowPosY2 + tbl.RowCellPaddingY * 2.0
    tbl.RowPosY2 = ImMax(tbl.RowPosY2, tbl.RowPosY1 + row_min_height)

    -- Disable output until user calls TableNextColumn()
    tbl.InnerWindow.SkipItems = true
end

--- @param tbl ImGuiTable
function ImGui.TableBeginRow(tbl)
    local window = tbl.InnerWindow
    IM_ASSERT(not tbl.IsInsideRow)

    tbl.CurrentRow = tbl.CurrentRow + 1
    tbl.CurrentColumn = -1
    tbl.RowBgColor[1], tbl.RowBgColor[2] = IM_COL32_DISABLE, IM_COL32_DISABLE
    tbl.RowCellDataCurrent = -1
    tbl.IsInsideRow = true

    local next_y1 = tbl.RowPosY2
    if tbl.CurrentRow == 0 and tbl.FreezeRowsCount > 0 then
        next_y1 = tbl.OuterRect.Min.y
        window.DC.CursorPos.y = next_y1
    end

    tbl.RowPosY1, tbl.RowPosY2 = next_y1, next_y1
    tbl.RowTextBaseline = 0.0
    tbl.RowIndentOffsetX = window.DC.Indent.x - tbl.HostIndentX

    window.DC.PrevLineTextBaseOffset = 0.0
    window.DC.CursorPosPrevLine.x = window.DC.CursorPos.x
    window.DC.CursorPosPrevLine.y = window.DC.CursorPos.y + tbl.RowCellPaddingY
    window.DC.PrevLineSize.x, window.DC.PrevLineSize.y = 0.0, 0.0
    window.DC.CurrLineSize.x, window.DC.CurrLineSize.y = 0.0, 0.0
    window.DC.IsSameLine, window.DC.IsSetPos = false, false
    window.DC.CursorMaxPos.y = next_y1

    if bit.band(tbl.RowFlags, ImGuiTableRowFlags.Headers) ~= 0 then
        ImGui.TableSetBgColor(ImGuiTableBgTarget.RowBg0, ImGui.GetColorU32(ImGuiCol.TableHeaderBg))
        if tbl.CurrentRow == 0 then
            tbl.IsUsingHeaders = true
        end
    end
end

--- @param tbl ImGuiTable
function ImGui.TableEndRow(tbl)
    local g = GImGui
    local window = g.CurrentWindow
    IM_ASSERT(window == tbl.InnerWindow)
    IM_ASSERT(tbl.IsInsideRow)

    if tbl.CurrentColumn ~= -1 then
        ImGui.TableEndCell(tbl)
        tbl.CurrentColumn = -1
    end

    if g.LogEnabled then
        ImGui.LogRenderedText(nil, "|")
    end
    window.DC.CursorPos.y = tbl.RowPosY2

    local bg_y1 = tbl.RowPosY1
    local bg_y2 = tbl.RowPosY2
    local unfreeze_rows_actual = tbl.CurrentRow + 1 == tbl.FreezeRowsCount
    local unfreeze_rows_request = tbl.CurrentRow + 1 == tbl.FreezeRowsRequest
    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    if bit.band(tbl.RowFlags, ImGuiTableRowFlags.Headers) ~= 0 and (tbl.CurrentRow == 0 or bit.band(tbl.LastRowFlags, ImGuiTableRowFlags.Headers) ~= 0) then
        table_instance.LastTopHeadersRowHeight = table_instance.LastTopHeadersRowHeight + (bg_y2 - bg_y1)
    end

    local is_visible = bg_y2 >= tbl.InnerClipRect.Min.y and bg_y1 <= tbl.InnerClipRect.Max.y
    if is_visible then
        if tbl.HoveredColumnBody ~= -1 and g.IO.MousePos.y >= bg_y1 and g.IO.MousePos.y < bg_y2 and table_instance.HoveredRowNext < 0 then
            table_instance.HoveredRowNext = tbl.CurrentRow
        end

        local bg_col0, bg_col1 = 0, 0
        if tbl.RowBgColor[1] ~= IM_COL32_DISABLE then
            bg_col0 = tbl.RowBgColor[1]
        elseif bit.band(tbl.Flags, ImGuiTableFlags.RowBg) ~= 0 then
            bg_col0 = ImGui.GetColorU32(bit.band(tbl.RowBgColorCounter, 1) ~= 0 and ImGuiCol.TableRowBgAlt or ImGuiCol.TableRowBg)
        end
        if tbl.RowBgColor[2] ~= IM_COL32_DISABLE then
            bg_col1 = tbl.RowBgColor[2]
        end

        local top_border_col = 0
        if tbl.CurrentRow > 0 and bit.band(tbl.Flags, ImGuiTableFlags.BordersInnerH) ~= 0 then
            top_border_col = bit.band(tbl.LastRowFlags, ImGuiTableRowFlags.Headers) ~= 0 and tbl.BorderColorStrong or tbl.BorderColorLight
        end

        local draw_cell_bg_color = tbl.RowCellDataCurrent >= 0
        local draw_strong_bottom_border = unfreeze_rows_actual
        if bit.bor(bg_col0, bg_col1, top_border_col) ~= 0 or draw_strong_bottom_border or draw_cell_bg_color then
            if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) == 0 then
                ImVec4_Copy(window.DrawList._CmdHeader.ClipRect, tbl.Bg0ClipRectForDrawCmd:ToVec4())
            end
            tbl.DrawSplitter:SetCurrentChannel(window.DrawList, 0)
        end

        -- CPU clip backgrounds so they share the same draw-command clip rectangle
        if bg_col0 ~= 0 or bg_col1 ~= 0 then
            local row_rect = ImRect(tbl.WorkRect.Min.x, bg_y1, tbl.WorkRect.Max.x, bg_y2)
            row_rect:ClipWith(tbl.BgClipRect)
            if bg_col0 ~= 0 and row_rect.Min.y < row_rect.Max.y then
                window.DrawList:AddRectFilled(row_rect.Min, row_rect.Max, bg_col0)
            end
            if bg_col1 ~= 0 and row_rect.Min.y < row_rect.Max.y then
                window.DrawList:AddRectFilled(row_rect.Min, row_rect.Max, bg_col1)
            end
        end

        if draw_cell_bg_color then
            for cell_data_n = 1, tbl.RowCellDataCurrent do
                local cell_data = tbl.RowCellData[cell_data_n]
                local column = tbl.Columns[cell_data.Column]
                local cell_bg_rect = ImGui.TableGetCellBgRect(tbl, cell_data.Column)
                cell_bg_rect:ClipWith(tbl.BgClipRect)
                cell_bg_rect.Min.x = ImMax(cell_bg_rect.Min.x, column.ClipRect.Min.x)
                cell_bg_rect.Max.x = ImMin(cell_bg_rect.Max.x, column.MaxX)
                if cell_bg_rect.Min.y < cell_bg_rect.Max.y then
                    window.DrawList:AddRectFilled(cell_bg_rect.Min, cell_bg_rect.Max, cell_data.BgColor)
                end
            end
        end

        if top_border_col ~= 0 and bg_y1 >= tbl.BgClipRect.Min.y and bg_y1 < tbl.BgClipRect.Max.y then
            window.DrawList:AddLineH(tbl.BorderX1, tbl.BorderX2, bg_y1, top_border_col, tbl.BorderSize, ImDrawFlags.StrokeCenterBiased)
        end
        if draw_strong_bottom_border and bg_y2 >= tbl.BgClipRect.Min.y and bg_y2 < tbl.BgClipRect.Max.y then
            window.DrawList:AddLineH(tbl.BorderX1, tbl.BorderX2, bg_y2, tbl.BorderColorStrong, tbl.BorderSize, ImDrawFlags.StrokeCenterBiased)
        end
    end

    -- End frozen rows here so the clipper sees the new cursor and clip rectangle
    if unfreeze_rows_request then
        IM_ASSERT(tbl.FreezeRowsRequest > 0)
        for column_n = 1, tbl.ColumnsCount do
            tbl.Columns[column_n].NavLayerCurrent = tbl.NavLayer
        end
        local y0 = ImMax(tbl.RowPosY2 + 1, tbl.InnerClipRect.Min.y)
        table_instance.LastFrozenHeight = y0 - tbl.OuterRect.Min.y

        if unfreeze_rows_actual then
            IM_ASSERT(tbl.IsUnfrozenRows == false)
            tbl.IsUnfrozenRows = true

            tbl.BgClipRect.Min.y = ImMin(y0, tbl.InnerClipRect.Max.y)
            tbl.Bg2ClipRectForDrawCmd.Min.y = tbl.BgClipRect.Min.y
            tbl.BgClipRect.Max.y = tbl.InnerClipRect.Max.y
            tbl.Bg2ClipRectForDrawCmd.Max.y = tbl.InnerClipRect.Max.y
            tbl.Bg2DrawChannelCurrent = tbl.Bg2DrawChannelUnfrozen
            IM_ASSERT(tbl.Bg2ClipRectForDrawCmd.Min.y <= tbl.Bg2ClipRectForDrawCmd.Max.y)

            local row_height = tbl.RowPosY2 - tbl.RowPosY1
            tbl.RowPosY2 = tbl.WorkRect.Min.y + tbl.RowPosY2 - tbl.OuterRect.Min.y
            window.DC.CursorPos.y = tbl.RowPosY2
            tbl.RowPosY1 = tbl.RowPosY2 - row_height
            for column_n = 1, tbl.ColumnsCount do
                local column = tbl.Columns[column_n]
                column.DrawChannelCurrent = column.DrawChannelUnfrozen
                column.ClipRect.Min.y = tbl.Bg2ClipRectForDrawCmd.Min.y
            end

            ImGui.SetWindowClipRectBeforeSetChannel(window, tbl.Columns[1].ClipRect)
            tbl.DrawSplitter:SetCurrentChannel(window.DrawList, tbl.Columns[1].DrawChannelCurrent)
        end
    end

    if bit.band(tbl.RowFlags, ImGuiTableRowFlags.Headers) == 0 then
        tbl.RowBgColorCounter = tbl.RowBgColorCounter + 1
    end
    tbl.IsInsideRow = false
end

----------------------------------------------------------------
-- [SECTION] Tables: Columns changes
----------------------------------------------------------------

--- @return int
function ImGui.TableGetColumnIndex()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return 0
    end
    return tbl.CurrentColumn
end

--- @param column_n int # 1-based
--- @return bool
function ImGui.TableSetColumnIndex(column_n)
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return false
    end

    if tbl.CurrentColumn ~= column_n then
        if tbl.CurrentColumn ~= -1 then
            ImGui.TableEndCell(tbl)
        end
        IM_ASSERT_USER_ERROR_RET(column_n >= 1 and column_n <= tbl.ColumnsCount, "TableSetColumnIndex() invalid column index!")
        ImGui.TableBeginCell(tbl, column_n)
    end
    return tbl.Columns[column_n].IsRequestOutput
end

--- @return bool
function ImGui.TableNextColumn()
    local g = GImGui
    local tbl = g.CurrentTable
    if not tbl then
        return false
    end

    local next_column = tbl.CurrentColumn == -1 and 1 or tbl.CurrentColumn + 1
    if tbl.IsInsideRow and next_column <= tbl.ColumnsCount then
        if tbl.CurrentColumn ~= -1 then
            ImGui.TableEndCell(tbl)
        end
        ImGui.TableBeginCell(tbl, next_column)
    else
        ImGui.TableNextRow()
        ImGui.TableBeginCell(tbl, 1)
    end
    return tbl.Columns[tbl.CurrentColumn].IsRequestOutput
end

--- @param tbl      ImGuiTable
--- @param column_n int # 1-based
function ImGui.TableBeginCell(tbl, column_n)
    local g = GImGui
    local column = tbl.Columns[column_n]
    local window = tbl.InnerWindow
    tbl.CurrentColumn = column_n

    local start_x = column.WorkMinX
    if bit.band(column.Flags, ImGuiTableColumnFlags.IndentEnable) ~= 0 then
        start_x = start_x + tbl.RowIndentOffsetX
    end

    window.DC.CursorPos.x = start_x
    window.DC.CursorPos.y = tbl.RowPosY1 + tbl.RowCellPaddingY
    window.DC.CursorMaxPos.x = window.DC.CursorPos.x
    window.DC.ColumnsOffset.x = start_x - window.Pos.x - window.DC.Indent.x
    window.DC.CursorPosPrevLine.x = window.DC.CursorPos.x
    window.DC.CurrLineTextBaseOffset = tbl.RowTextBaseline
    window.DC.NavLayerCurrent = column.NavLayerCurrent

    window.WorkRect.Min.y = window.DC.CursorPos.y
    window.WorkRect.Min.x = column.WorkMinX
    window.WorkRect.Max.x = column.WorkMaxX
    window.DC.ItemWidth = column.ItemWidth

    window.SkipItems = column.IsSkipItems
    if column.IsSkipItems then
        g.LastItemData.ID = 0
        g.LastItemData.StatusFlags = 0
    end

    if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) ~= 0 then
        tbl.DrawSplitter:SetCurrentChannel(window.DrawList, 2)
    else
        ImGui.SetWindowClipRectBeforeSetChannel(window, column.ClipRect)
        tbl.DrawSplitter:SetCurrentChannel(window.DrawList, column.DrawChannelCurrent)
    end

    if g.LogEnabled and not column.IsSkipItems then
        ImGui.LogRenderedText(window.DC.CursorPos, "|")
        g.LogLinePosY = FLT_MAX
    end
end

--- @param tbl ImGuiTable
function ImGui.TableEndCell(tbl)
    local column = tbl.Columns[tbl.CurrentColumn]
    local window = tbl.InnerWindow

    if window.DC.IsSetPos then
        ImGui.ErrorCheckUsingSetCursorPosToExtendParentBoundaries()
    end

    local p_max_pos_x
    if bit.band(tbl.RowFlags, ImGuiTableRowFlags.Headers) ~= 0 then
        p_max_pos_x = "ContentMaxXHeadersUsed"
    else
        p_max_pos_x = tbl.IsUnfrozenRows and "ContentMaxXUnfrozen" or "ContentMaxXFrozen"
    end
    column[p_max_pos_x] = ImMax(column[p_max_pos_x], window.DC.CursorMaxPos.x)
    if column.IsEnabled then
        tbl.RowPosY2 = ImMax(tbl.RowPosY2, window.DC.CursorMaxPos.y + tbl.RowCellPaddingY)
    end
    column.ItemWidth = window.DC.ItemWidth
    tbl.RowTextBaseline = ImMax(tbl.RowTextBaseline, window.DC.PrevLineTextBaseOffset)
end

----------------------------------------------------------------
-- [SECTION] Tables: Columns width management
----------------------------------------------------------------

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

----------------------------------------------------------------
-- [SECTION] Tables: Drawing
----------------------------------------------------------------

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

--- @param tbl      ImGuiTable
--- @param order_n  int # 1-based
--- @param column_n int # 1-based
--- @return ImU32
local function TableGetColumnBorderCol(tbl, order_n, column_n)
    local is_hovered = tbl.HoveredColumnBorder == column_n
    local is_resized = tbl.ResizedColumn == column_n and tbl.InstanceInteracted == tbl.InstanceCurrent
    local is_frozen_separator = tbl.FreezeColumnsCount == order_n
    if is_resized or is_hovered then
        return ImGui.GetColorU32(is_resized and ImGuiCol.SeparatorActive or ImGuiCol.SeparatorHovered)
    end
    if is_frozen_separator or bit.band(tbl.Flags, bit.bor(ImGuiTableFlags.NoBordersInBody, ImGuiTableFlags.NoBordersInBodyUntilResize)) ~= 0 then
        return tbl.BorderColorStrong
    end
    return tbl.BorderColorLight
end

--- @param tbl ImGuiTable
function ImGui.TableDrawBorders(tbl)
    local inner_window = tbl.InnerWindow
    if not tbl.OuterWindow.ClipRect:Overlaps(tbl.OuterRect) then
        return
    end
    local inner_drawlist = inner_window.DrawList
    tbl.DrawSplitter:SetCurrentChannel(inner_drawlist, 0)
    inner_drawlist:PushClipRect(tbl.OuterWindow.ClipRect.Min, tbl.OuterWindow.ClipRect.Max, false)

    local border_size_outer_w = bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterV) ~= 0 and tbl.BorderSize or 0.0
    local border_size_outer_h = bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterH) ~= 0 and tbl.BorderSize or 0.0
    local border_size_inner = tbl.BorderSize
    local draw_y2_limit = tbl.OuterWindow.ClipRect.Max.y + (2.0 * ImMax(border_size_outer_h, inner_drawlist._FringeScale))
    if bit.band(tbl.Flags, ImGuiTableFlags.BordersOuter) ~= 0 then
        local outer_border = ImRect()
        ImRect_Copy(outer_border, tbl.OuterRect)
        outer_border.Max.y = ImMin(outer_border.Max.y, draw_y2_limit)
        local outer_col = tbl.BorderColorStrong
        if bit.band(tbl.Flags, ImGuiTableFlags.BordersOuter) == ImGuiTableFlags.BordersOuter then
            inner_drawlist:AddRect(outer_border.Min, outer_border.Max, outer_col, 0.0, border_size_outer_w)
        elseif bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterV) ~= 0 then
            inner_drawlist:AddLineV(outer_border.Min.x, outer_border.Min.y, outer_border.Max.y, outer_col, border_size_outer_w)
            inner_drawlist:AddLineV(outer_border.Max.x - border_size_outer_w, outer_border.Min.y, outer_border.Max.y, outer_col, border_size_outer_w)
        elseif bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterH) ~= 0 then
            inner_drawlist:AddLineH(outer_border.Min.x, outer_border.Max.x, outer_border.Min.y, outer_col, border_size_outer_h)
            inner_drawlist:AddLineH(outer_border.Min.x, outer_border.Max.x, outer_border.Max.y - border_size_outer_h, outer_col, border_size_outer_h)
        end
    end

    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    local draw_y1 = ImMax(tbl.InnerRect.Min.y, (tbl.FreezeRowsCount >= 1 and tbl.InnerRect.Min.y or tbl.WorkRect.Min.y) + tbl.AngledHeadersHeight) + (bit.band(tbl.Flags, ImGuiTableFlags.BordersOuterH) ~= 0 and border_size_outer_h or 0.0)
    local draw_y2_body = ImMin(tbl.InnerRect.Max.y - border_size_outer_h, draw_y2_limit)
    local draw_y2_head = tbl.IsUsingHeaders and ImMin(draw_y2_body, (tbl.FreezeRowsCount >= 1 and tbl.InnerRect.Min.y or tbl.WorkRect.Min.y) + table_instance.LastTopHeadersRowHeight) or draw_y1
    if bit.band(tbl.Flags, ImGuiTableFlags.BordersInnerV) ~= 0 then
        for order_n = 1, tbl.ColumnsCount do
            if not IM_BITARRAY_TESTBIT(tbl.EnabledMaskByDisplayOrder, order_n - 1) then
                goto __CONTINUE__
            end
            local column_n = tbl.DisplayOrderToIndex[order_n]
            local column = tbl.Columns[column_n]
            local is_hovered = tbl.HoveredColumnBorder == column_n
            local is_resized = tbl.ResizedColumn == column_n and tbl.InstanceInteracted == tbl.InstanceCurrent
            local is_resizable = bit.band(column.Flags, bit.bor(ImGuiTableColumnFlags.NoResize, ImGuiTableColumnFlags.NoDirectResize_)) == 0
            local is_frozen_separator = tbl.FreezeColumnsCount == order_n
            local draw_x2 = column.MaxX
            if draw_x2 >= tbl.InnerClipRect.Max.x and draw_x2 - 1.0 <= tbl.InnerClipRect.Max.x then
                draw_x2 = tbl.InnerClipRect.Max.x
            end
            if draw_x2 >= tbl.InnerClipRect.Max.x and not is_resized and not is_hovered then
                goto __CONTINUE__
            end
            if column.NextEnabledColumn == -1 and not is_resizable then
                if bit.band(tbl.Flags, ImGuiTableFlags.SizingMask_) ~= ImGuiTableFlags.SizingFixedSame or bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendX) ~= 0 then
                    goto __CONTINUE__
                end
            end
            if draw_x2 <= column.ClipRect.Min.x then
                goto __CONTINUE__
            end
            local draw_y2 = draw_y2_head
            if is_frozen_separator then
                draw_y2 = draw_y2_body
            elseif bit.band(tbl.Flags, ImGuiTableFlags.NoBordersInBodyUntilResize) ~= 0 and (is_hovered or is_resized) then
                draw_y2 = draw_y2_body
            elseif bit.band(tbl.Flags, bit.bor(ImGuiTableFlags.NoBordersInBodyUntilResize, ImGuiTableFlags.NoBordersInBody)) == 0 then
                draw_y2 = draw_y2_body
            end
            if draw_y2 > draw_y1 then
                inner_drawlist:AddLineV(draw_x2, draw_y1, draw_y2, TableGetColumnBorderCol(tbl, order_n, column_n), border_size_inner)
            end
            :: __CONTINUE__ ::
        end
    end
    if bit.band(tbl.Flags, ImGuiTableFlags.BordersInnerH) ~= 0 and tbl.RowPosY2 < tbl.OuterRect.Max.y then
        local border_y = tbl.RowPosY2
        if border_y >= tbl.BgClipRect.Min.y and border_y < tbl.BgClipRect.Max.y then
            inner_drawlist:AddLineH(tbl.BorderX1, tbl.BorderX2, border_y, tbl.BorderColorLight, border_size_inner)
        end
    end
    inner_drawlist:PopClipRect()
end

--- @param tbl ImGuiTable
function ImGui.TableSetupDrawChannels(tbl)
    local freeze_row_multiplier = tbl.FreezeRowsCount > 0 and 2 or 1
    local channels_for_row = bit.band(tbl.Flags, ImGuiTableFlags.NoClip) ~= 0 and 1 or tbl.ColumnsEnabledCount
    local channels_for_bg = 1 + freeze_row_multiplier
    local channels_for_dummy = tbl.ColumnsEnabledCount < tbl.ColumnsCount and 1 or 0
    if channels_for_dummy == 0 then
        for n = 1, ImBitArrayGetStorageSizeInBytes(tbl.ColumnsCount) / 4 do
            if bit.tobit(tbl.VisibleMaskByIndex[n]) ~= bit.tobit(tbl.EnabledMaskByIndex[n]) then
                channels_for_dummy = 1
                break
            end
        end
    end
    local channels_total = channels_for_bg + channels_for_row * freeze_row_multiplier + channels_for_dummy
    tbl.DrawSplitter:Split(tbl.InnerWindow.DrawList, channels_total)
    tbl.DummyDrawChannel = channels_for_dummy > 0 and channels_total - 1 or 65535
    tbl.Bg2DrawChannelCurrent = 1
    tbl.Bg2DrawChannelUnfrozen = tbl.FreezeRowsCount > 0 and 2 + channels_for_row or 1

    local draw_channel_current = 2
    for column_n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[column_n]
        if column.IsVisibleX and column.IsVisibleY then
            column.DrawChannelFrozen = draw_channel_current
            column.DrawChannelUnfrozen = draw_channel_current + (tbl.FreezeRowsCount > 0 and channels_for_row + 1 or 0)
            if bit.band(tbl.Flags, ImGuiTableFlags.NoClip) == 0 then
                draw_channel_current = draw_channel_current + 1
            end
        else
            column.DrawChannelFrozen = tbl.DummyDrawChannel
            column.DrawChannelUnfrozen = tbl.DummyDrawChannel
        end
        column.DrawChannelCurrent = column.DrawChannelFrozen
    end

    -- Start with the host clip rectangle to facilitate merging draw commands
    ImRect_Copy(tbl.BgClipRect, tbl.InnerClipRect)
    ImRect_Copy(tbl.Bg0ClipRectForDrawCmd, tbl.OuterWindow.ClipRect)
    ImRect_Copy(tbl.Bg2ClipRectForDrawCmd, tbl.HostClipRect)
    IM_ASSERT(tbl.BgClipRect.Min.y <= tbl.BgClipRect.Max.y)
    if bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendX) ~= 0 then
        tbl.Bg2ClipRectForDrawCmd.Max.x = ImMin(tbl.Bg2ClipRectForDrawCmd.Max.x, tbl.BgClipRect.Max.x)
    end
    if bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendY) ~= 0 then
        tbl.Bg2ClipRectForDrawCmd.Max.y = ImMin(tbl.Bg2ClipRectForDrawCmd.Max.y, tbl.BgClipRect.Max.y)
    end
end

do

local merge_groups = { nil, nil, nil, nil }
for i = 1, 4 do merge_groups[i] = { ClipRect = ImRect(), ChannelsCount = 0, ChannelsMaskOffset = -1 } end

-- Reorder channels and overwrite clip rectangles; DrawSplitter:Merge() performs the actual merge
--- @param tbl ImGuiTable
function ImGui.TableMergeDrawChannels(tbl)
    local g = GImGui
    local splitter = tbl.DrawSplitter
    local has_freeze_v = tbl.FreezeRowsCount > 0
    local has_freeze_h = tbl.FreezeColumnsCount > 0
    IM_ASSERT(splitter._Current == 0)

    local merge_group_mask = 0x00
    local max_draw_channels = 4 + tbl.ColumnsCount * 2
    local size_for_masks_bitarrays_one = ImBitArrayGetStorageSizeInBytes(max_draw_channels)
    local mask_words = size_for_masks_bitarrays_one / 4
    local mask_bits = mask_words * 32
    local masks = g._TempBuffer
    for n = 1, mask_words * 5 do
        masks[n] = 0
    end
    for n = 1, #merge_groups do
        merge_groups[n].ChannelsCount = 0
        merge_groups[n].ChannelsMaskOffset = mask_bits * (n - 1)
    end
    local remaining_mask_offset = mask_bits * 4

    -- 1. Scan channels and take note of those which can be merged
    for column_n = 1, tbl.ColumnsCount do
        if not IM_BITARRAY_TESTBIT(tbl.VisibleMaskByIndex, column_n - 1) then
            goto __CONTINUE__
        end
        local column = tbl.Columns[column_n]
        local merge_group_sub_count = has_freeze_v and 2 or 1
        for merge_group_sub_n = 0, merge_group_sub_count - 1 do
            local channel_no = merge_group_sub_n == 0 and column.DrawChannelFrozen or column.DrawChannelUnfrozen
            local src_channel = splitter._Channels.Data[channel_no + 1]
            if src_channel._CmdBuffer.Size > 0 and src_channel._CmdBuffer:back().ElemCount == 0 and src_channel._CmdBuffer:back().UserCallback == nil then
                src_channel._CmdBuffer:pop_back()
            end
            if src_channel._CmdBuffer.Size ~= 1 then
                goto __CONTINUE__
            end

            if bit.band(column.Flags, ImGuiTableColumnFlags.NoClip) == 0 then
                local content_max_x
                if not has_freeze_v then
                    content_max_x = ImMax(column.ContentMaxXUnfrozen, column.ContentMaxXHeadersUsed)
                elseif merge_group_sub_n == 0 then
                    content_max_x = ImMax(column.ContentMaxXFrozen, column.ContentMaxXHeadersUsed)
                else
                    content_max_x = column.ContentMaxXUnfrozen
                end
                if content_max_x > column.ClipRect.Max.x then
                    goto __CONTINUE__
                end
            end

            local merge_group_n = (has_freeze_h and column_n <= tbl.FreezeColumnsCount and 0 or 1) + (has_freeze_v and merge_group_sub_n == 0 and 0 or 2)
            IM_ASSERT(channel_no < max_draw_channels)
            local merge_group = merge_groups[merge_group_n + 1]
            if merge_group.ChannelsCount == 0 then
                ImRect_Copy(merge_group.ClipRect, ImRect(FLT_MAX, FLT_MAX, -FLT_MAX, -FLT_MAX))
            end
            ImBitArraySetBit(masks, merge_group.ChannelsMaskOffset + channel_no)
            merge_group.ChannelsCount = merge_group.ChannelsCount + 1
            merge_group.ClipRect:Add(src_channel._CmdBuffer.Data[1].ClipRect:ToRect())
            merge_group_mask = bit.bor(merge_group_mask, bit.lshift(1, merge_group_n))
            :: __CONTINUE__ ::
        end

        column.DrawChannelCurrent = 65535
        :: __CONTINUE__ ::
    end

    -- 2. Rewrite channel list in our preferred order
    if merge_group_mask ~= 0 then
        local LEADING_DRAW_CHANNELS = 2
        g.DrawChannelsTempMergeBuffer:resize(splitter._Count - LEADING_DRAW_CHANNELS)
        local dst_tmp = g.DrawChannelsTempMergeBuffer.Data
        local dst_tmp_n = 1
        ImBitArraySetBitRange(masks, remaining_mask_offset + LEADING_DRAW_CHANNELS, remaining_mask_offset + splitter._Count)
        ImBitArrayClearBit(masks, remaining_mask_offset + tbl.Bg2DrawChannelUnfrozen)
        IM_ASSERT(not has_freeze_v or tbl.Bg2DrawChannelUnfrozen ~= 1)
        local remaining_count = splitter._Count - (has_freeze_v and LEADING_DRAW_CHANNELS + 1 or LEADING_DRAW_CHANNELS)
        local host_rect = ImRect()
        ImRect_Copy(host_rect, tbl.HostClipRect)
        for merge_group_n = 0, #merge_groups - 1 do
            local merge_channels_count = merge_groups[merge_group_n + 1].ChannelsCount
            if merge_channels_count ~= 0 then
                local merge_group = merge_groups[merge_group_n + 1]
                local merge_clip_rect = ImRect()
                ImRect_Copy(merge_clip_rect, merge_group.ClipRect)

                -- Extend outer-most clip limits to match the host
                if bit.band(merge_group_n, 1) == 0 or not has_freeze_h then
                    merge_clip_rect.Min.x = ImMin(merge_clip_rect.Min.x, host_rect.Min.x)
                end
                if bit.band(merge_group_n, 2) == 0 or not has_freeze_v then
                    merge_clip_rect.Min.y = ImMin(merge_clip_rect.Min.y, host_rect.Min.y)
                end
                if bit.band(merge_group_n, 1) ~= 0 and bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendX) == 0 then
                    merge_clip_rect.Max.x = ImMax(merge_clip_rect.Max.x, host_rect.Max.x)
                end
                if bit.band(merge_group_n, 2) ~= 0 and bit.band(tbl.Flags, ImGuiTableFlags.NoHostExtendY) == 0 then
                    merge_clip_rect.Max.y = ImMax(merge_clip_rect.Max.y, host_rect.Max.y)
                end
                remaining_count = remaining_count - merge_group.ChannelsCount
                local remaining_mask_word_offset = remaining_mask_offset / 32
                local channels_mask_word_offset = merge_group.ChannelsMaskOffset / 32
                for n = 1, mask_words do
                    masks[remaining_mask_word_offset + n] = bit.band(masks[remaining_mask_word_offset + n], bit.bnot(masks[channels_mask_word_offset + n]))
                end
                for n = 0, splitter._Count - 1 do
                    if merge_channels_count == 0 then
                        break
                    end
                    if not IM_BITARRAY_TESTBIT(masks, merge_group.ChannelsMaskOffset + n) then
                        goto __CONTINUE__
                    end
                    IM_BITARRAY_CLEARBIT(masks, merge_group.ChannelsMaskOffset + n)
                    merge_channels_count = merge_channels_count - 1
                    local channel = splitter._Channels.Data[n + 1]
                    IM_ASSERT(channel._CmdBuffer.Size == 1 and merge_clip_rect:Contains(channel._CmdBuffer.Data[1].ClipRect:ToRect()))
                    ImVec4_Copy(channel._CmdBuffer.Data[1].ClipRect, merge_clip_rect:ToVec4())
                    dst_tmp[dst_tmp_n] = channel
                    dst_tmp_n = dst_tmp_n + 1
                    :: __CONTINUE__ ::
                end
            end

            if merge_group_n == 1 and has_freeze_v then
                dst_tmp[dst_tmp_n] = splitter._Channels.Data[tbl.Bg2DrawChannelUnfrozen + 1]
                dst_tmp_n = dst_tmp_n + 1
            end
        end

        -- Append unmergeable channels at the end
        for n = 0, splitter._Count - 1 do
            if remaining_count == 0 then
                break
            end
            if not IM_BITARRAY_TESTBIT(masks, remaining_mask_offset + n) then
                goto __CONTINUE__
            end
            local channel = splitter._Channels.Data[n + 1]
            dst_tmp[dst_tmp_n] = channel
            dst_tmp_n = dst_tmp_n + 1
            remaining_count = remaining_count - 1
            :: __CONTINUE__ ::
        end
        IM_ASSERT(dst_tmp_n == g.DrawChannelsTempMergeBuffer.Size + 1)
        for n = 1, g.DrawChannelsTempMergeBuffer.Size do
            splitter._Channels.Data[LEADING_DRAW_CHANNELS + n] = dst_tmp[n]
        end
    end
end

end

----------------------------------------------------------------
-- [SECTION] Tables: Sorting
----------------------------------------------------------------

--- @return ImGuiTableSortSpecs?
function ImGui.TableGetSortSpecs()
    local g = GImGui
    local tbl = g.CurrentTable
    if tbl == nil or bit.band(tbl.Flags, ImGuiTableFlags.Sortable) == 0 then
        return nil
    end
    if not tbl.IsLayoutLocked then
        ImGui.TableUpdateLayout(tbl)
    end
    ImGui.TableSortSpecsBuild(tbl)
    return tbl.SortSpecs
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

----------------------------------------------------------------
-- [SECTION] Tables: Headers
----------------------------------------------------------------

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

function ImGui.TableHeadersRow()
    local g = GImGui
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    if not tbl.IsLayoutLocked then
        ImGui.TableUpdateLayout(tbl)
    end

    local row_height = ImGui.TableGetHeaderRowHeight()
    ImGui.TableNextRow(ImGuiTableRowFlags.Headers, row_height)
    local row_y1 = ImGui.GetCursorScreenPos().y
    if tbl.HostSkipItems then
        return
    end

    local columns_count = ImGui.TableGetColumnCount()
    for column_n = 1, columns_count do
        if not ImGui.TableSetColumnIndex(column_n) and tbl.LastHeldHeaderColumn ~= column_n then
            goto __CONTINUE__
        end
        local name = bit.band(ImGui.TableGetColumnFlags(column_n), ImGuiTableColumnFlags.NoHeaderLabel) ~= 0 and "" or ImGui.TableGetColumnName(column_n)
        ImGui.PushID(column_n)
        ImGui.TableHeader(name)
        ImGui.PopID()
        :: __CONTINUE__ ::
    end

    local mouse_pos = ImGui.GetMousePos()
    if ImGui.IsMouseReleased(1) and ImGui.TableGetHoveredColumn() == columns_count + 1 then
        if mouse_pos.y >= row_y1 and mouse_pos.y < row_y1 + row_height then
            ImGui.TableOpenContextMenu(columns_count + 1)
        end
    end
end

--- @param label? string
function ImGui.TableHeader(label)
    local g = GImGui
    local window = g.CurrentWindow
    if window.SkipItems then
        return
    end
    local tbl = g.CurrentTable
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    IM_ASSERT(tbl.CurrentColumn ~= -1)
    local column_n = tbl.CurrentColumn
    local column = tbl.Columns[column_n]

    if label == nil then label = "" end
    local label_end = ImGui.FindRenderedTextEnd(label)
    local label_size = ImGui.CalcTextSize(label, label_end, false)
    local label_pos = ImVec2()
    ImVec2_Copy(label_pos, window.DC.CursorPos)
    local cell_r = ImGui.TableGetCellBgRect(tbl, column_n)
    local label_height = ImMax(label_size.y, tbl.RowMinHeight - tbl.RowCellPaddingY * 2.0)

    local w_arrow, w_sort_text = 0.0, 0.0
    local sort_arrow = false
    local sort_order_suf = ""
    local ARROW_SCALE = 0.65
    if bit.band(tbl.Flags, ImGuiTableFlags.Sortable) ~= 0 and bit.band(column.Flags, ImGuiTableColumnFlags.NoSort) == 0 then
        w_arrow = math.floor(g.FontSize * ARROW_SCALE + g.Style.FramePadding.x)
        if column.SortOrder ~= -1 then
            sort_arrow = true
        end
        if column.SortOrder > 0 then
            sort_order_suf = ImFormatString("%d", column.SortOrder + 1)
            w_sort_text = g.Style.ItemInnerSpacing.x + ImGui.CalcTextSize(sort_order_suf).x
        end
    end

    local max_pos_x = label_pos.x + label_size.x + w_sort_text + w_arrow
    column.ContentMaxXHeadersUsed = ImMax(column.ContentMaxXHeadersUsed, sort_arrow and cell_r.Max.x or ImMin(max_pos_x, cell_r.Max.x))
    column.ContentMaxXHeadersIdeal = ImMax(column.ContentMaxXHeadersIdeal, max_pos_x)

    local id = window:GetID(label)
    local bb = ImRect(cell_r.Min.x, cell_r.Min.y, cell_r.Max.x, ImMax(cell_r.Max.y, cell_r.Min.y + label_height + g.Style.CellPadding.y * 2.0))
    ImGui.ItemSize(ImVec2(0.0, label_height))
    if not ImGui.ItemAdd(bb, id) then
        return
    end

    local highlight = tbl.HighlightColumnHeader == column_n
    local pressed, hovered, held = ImGui.ButtonBehavior(bb, id, ImGuiButtonFlags.AllowOverlap)
    if held or hovered or highlight then
        local col = ImGui.GetColorU32(held and ImGuiCol.HeaderActive or hovered and ImGuiCol.HeaderHovered or ImGuiCol.Header)
        ImGui.TableSetBgColor(ImGuiTableBgTarget.CellBg, col, tbl.CurrentColumn)
    elseif bit.band(tbl.RowFlags, ImGuiTableRowFlags.Headers) == 0 then
        ImGui.TableSetBgColor(ImGuiTableBgTarget.CellBg, ImGui.GetColorU32(ImGuiCol.TableHeaderBg), tbl.CurrentColumn)
    end
    ImGui.RenderNavCursor(bb, id, ImGuiNavRenderCursorFlags.Compact, 0.0)
    if held then
        tbl.HeldHeaderColumn = column_n
    end
    window.DC.CursorPos.y = window.DC.CursorPos.y - g.Style.ItemSpacing.y * 0.5

    if held and bit.band(tbl.Flags, ImGuiTableFlags.Reorderable) ~= 0 and ImGui.IsMouseDragging(0) and not g.DragDropActive then
        tbl.InstanceInteracted = tbl.InstanceCurrent
        if g.IO.MouseDelta.x < 0.0 and g.IO.MousePos.x < cell_r.Min.x then
            if column.PrevEnabledColumn ~= -1 then
                local prev_column = tbl.Columns[column.PrevEnabledColumn]
                ImGui.TableQueueSetColumnDisplayOrder(tbl, column_n, prev_column.DisplayOrder)
            end
        end
        if g.IO.MouseDelta.x > 0.0 and g.IO.MousePos.x > cell_r.Max.x then
            if column.NextEnabledColumn ~= -1 then
                local next_column = tbl.Columns[column.NextEnabledColumn]
                ImGui.TableQueueSetColumnDisplayOrder(tbl, column_n, next_column.DisplayOrder)
            end
        end
    end

    local ellipsis_max = ImMax(cell_r.Max.x - (sort_arrow and (w_arrow + w_sort_text) or 0.0), label_pos.x)
    if bit.band(tbl.Flags, ImGuiTableFlags.Sortable) ~= 0 and bit.band(column.Flags, ImGuiTableColumnFlags.NoSort) == 0 then
        if column.SortOrder ~= -1 then
            local x = ImMax(cell_r.Min.x, cell_r.Max.x - w_arrow - w_sort_text)
            local y = label_pos.y
            if column.SortOrder > 0 then
                ImGui.PushStyleColor(ImGuiCol.Text, ImGui.GetColorU32(ImGuiCol.Text, 0.70))
                ImGui.RenderText(ImVec2(x + g.Style.ItemInnerSpacing.x, y), sort_order_suf)
                ImGui.PopStyleColor()
                x = x + w_sort_text
            end
            ImGui.RenderArrow(window.DrawList, ImVec2(x + g.FontSize * (1.0 - ARROW_SCALE) * 0.5, y), ImGui.GetColorU32(ImGuiCol.Text), column.SortDirection == ImGuiSortDirection.Ascending and ImGuiDir.Up or ImGuiDir.Down, ARROW_SCALE)
        end
        if pressed and tbl.ReorderColumn ~= column_n then
            local sort_direction = ImGui.TableGetColumnNextSortDirection(column)
            ImGui.TableSetColumnSortDirection(column_n, sort_direction, g.IO.KeyShift)
        end
    end

    ImGui.RenderTextEllipsis(window.DrawList, label_pos, ImVec2(ellipsis_max, bb.Max.y), ellipsis_max, label, label_end, label_size)
    local text_clipped = label_size.x > ellipsis_max - label_pos.x
    if text_clipped and hovered and g.ActiveId == 0 then
        ImGui.SetItemTooltip("%s", string.sub(label, 1, label_end - 1))
    end
    if ImGui.IsPopupOpenRequestForItem(ImGuiPopupFlags.None, id) then
        ImGui.TableOpenContextMenu(column_n)
    end
end

function ImGui.TableAngledHeadersRow()
    local g = GImGui
    local tbl = g.CurrentTable
    local temp_data = tbl.TempData
    local requests = temp_data.AngledHeadersRequests
    requests:resize(0)
    requests:reserve(tbl.ColumnsEnabledCount)

    local row_id = g.CurrentWindow:GetID("##AngledHeaders")
    local table_instance = ImGui.TableGetInstanceData(tbl, tbl.InstanceCurrent)
    local highlight_column_n = tbl.LastHeldHeaderColumn ~= -1 and tbl.LastHeldHeaderColumn or tbl.HighlightColumnHeader
    if highlight_column_n == -1 and tbl.HoveredColumnBody ~= -1 then
        if table_instance.HoveredRowLast == 0 and tbl.HoveredColumnBorder == -1 and (g.ActiveId == 0 or g.ActiveId == row_id or (tbl.IsActiveIdInTable or g.DragDropActive)) then
            highlight_column_n = tbl.HoveredColumnBody
        end
    end

    local col_header_bg = ImGui.GetColorU32(ImGuiCol.TableHeaderBg)
    local col_text = ImGui.GetColorU32(ImGuiCol.Text)
    for order_n = 1, tbl.ColumnsCount do
        if IM_BITARRAY_TESTBIT(tbl.EnabledMaskByDisplayOrder, order_n - 1) then
            local column_n = tbl.DisplayOrderToIndex[order_n]
            local column = tbl.Columns[column_n]
            if bit.band(column.Flags, ImGuiTableColumnFlags.AngledHeader) == 0 then
                goto __CONTINUE__
            end
            requests:resize(requests.Size + 1)
            local request = requests:back()
            request.Index = column_n
            request.TextColor = col_text
            request.BgColor0 = col_header_bg
            request.BgColor1 = column_n == highlight_column_n and ImGui.GetColorU32(ImGuiCol.Header) or 0
        end
        :: __CONTINUE__ ::
    end

    ImGui.TableAngledHeadersRowEx(row_id, g.Style.TableAngledHeadersAngle, 0.0, requests.Data, requests.Size)
end

--- @param row_id          ImGuiID
--- @param angle           float
--- @param max_label_width float
--- @param data            ImGuiTableHeaderData[]
--- @param data_count      int
function ImGui.TableAngledHeadersRowEx(row_id, angle, max_label_width, data, data_count)
    local g = GImGui
    local tbl = g.CurrentTable
    local window = g.CurrentWindow
    local draw_list = window.DrawList
    IM_ASSERT_USER_ERROR_RET(tbl ~= nil, "Call should only be done while in BeginTable() scope!")
    IM_ASSERT(tbl.CurrentRow == -1, "Must be first row")

    if max_label_width == 0.0 then
        max_label_width = ImGui.TableGetHeaderAngledMaxLabelWidth()
    end

    local flip_label = angle < 0.0
    angle = angle - IM_PI * 0.5
    local cos_a = ImCos(angle)
    local sin_a = ImSin(angle)
    local label_cos_a = flip_label and ImCos(angle + IM_PI) or cos_a
    local label_sin_a = flip_label and ImSin(angle + IM_PI) or sin_a
    local unit_right = ImVec2(cos_a, sin_a)

    local header_height = g.FontSize + g.Style.CellPadding.x * 2.0
    local row_height = math.floor(math.abs(ImRotate(ImVec2(max_label_width, flip_label and header_height or -header_height), cos_a, sin_a).y))
    tbl.AngledHeadersHeight = row_height
    tbl.AngledHeadersSlope = sin_a ~= 0.0 and (cos_a / sin_a) or 0.0
    local header_angled_vector = unit_right * (row_height / -sin_a)

    ImGui.TableNextRow(ImGuiTableRowFlags.Headers, row_height)
    ImGui.TableNextColumn()
    local row_r = ImRect(tbl.WorkRect.Min.x, tbl.BgClipRect.Min.y, tbl.WorkRect.Max.x, tbl.RowPosY2)
    tbl.DrawSplitter:SetCurrentChannel(draw_list, 0)
    local clip_rect_min_x = tbl.BgClipRect.Min.x
    if tbl.FreezeColumnsCount > 0 then
        clip_rect_min_x = ImMax(clip_rect_min_x, tbl.Columns[tbl.DisplayOrderToIndex[tbl.FreezeColumnsCount]].MaxX)
    end
    ImGui.TableSetBgColor(ImGuiTableBgTarget.RowBg0, 0)
    ImGui.PushClipRect(tbl.BgClipRect.Min, tbl.BgClipRect.Max, false)
    draw_list:AddRectFilled(ImVec2(tbl.BgClipRect.Min.x, row_r.Min.y), ImVec2(tbl.BgClipRect.Max.x, row_r.Max.y), ImGui.GetColorU32(ImGuiCol.TableHeaderBg, 0.25))
    ImGui.PushClipRect(ImVec2(clip_rect_min_x, tbl.BgClipRect.Min.y), tbl.BgClipRect.Max, true)

    ImGui.ButtonBehavior(row_r, row_id)
    ImGui.KeepAliveID(row_id)

    local ascent_scaled = g.FontBaked.Ascent * g.FontBakedScale
    local line_off_for_ascent_x = (ImMax((g.FontSize - ascent_scaled) * 0.5, 0.0) / -sin_a) * (flip_label and -1.0 or 1.0)
    local padding = ImVec2(g.Style.CellPadding.x, g.Style.CellPadding.y)
    local align = ImVec2(g.Style.TableAngledHeadersTextAlign.x, g.Style.TableAngledHeadersTextAlign.y)

    -- Draw backgrounds and labels first, then borders
    local max_x = -FLT_MAX
    for pass = 0, 1 do
        for order_n = 1, data_count do
            local request = data[order_n]
            local column_n = request.Index
            local column = tbl.Columns[column_n]

            local bg_shape = {}
            bg_shape[1] = ImVec2(column.MaxX, row_r.Max.y)
            bg_shape[2] = ImVec2(column.MinX, row_r.Max.y)
            bg_shape[3] = bg_shape[2] + header_angled_vector
            bg_shape[4] = bg_shape[1] + header_angled_vector
            if pass == 0 then
                draw_list:AddQuadFilled(bg_shape[1], bg_shape[2], bg_shape[3], bg_shape[4], request.BgColor0)
                draw_list:AddQuadFilled(bg_shape[1], bg_shape[2], bg_shape[3], bg_shape[4], request.BgColor1)
                max_x = ImMax(max_x, bg_shape[4].x)

                local label_name = ImGui.TableGetColumnNameEx(tbl, column_n)
                local label_name_end = ImGui.FindRenderedTextEnd(label_name)
                local line_off_step_x = g.FontSize / -sin_a
                local label_lines = ImStd.ImTextCountLines(label_name, label_name_end)

                local line_off_curr_x = flip_label and (label_lines - 1) * line_off_step_x or 0.0
                local line_off_for_align_x = math.floor(ImMax(((column.MaxX - column.MinX) - padding.x * 2.0) - (label_lines * line_off_step_x), 0.0) * align.x)
                line_off_curr_x = line_off_curr_x + line_off_for_align_x - line_off_for_ascent_x

                column.ContentMaxXHeadersIdeal = column.WorkMinX + ImCeil(label_lines * line_off_step_x - line_off_for_align_x)
                column.ContentMaxXHeadersUsed = column.ContentMaxXHeadersIdeal

                local label_name_begin = 1
                while label_name_begin < label_name_end do
                    local label_name_eol = string.find(label_name, "\n", label_name_begin, true) or label_name_end
                    local line = string.sub(label_name, label_name_begin, label_name_eol - 1)
                    local label_size = ImGui.CalcTextSize(line)
                    local clip_width = max_label_width - padding.y
                    local clip_height = ImMin(label_size.y, column.ClipRect.Max.x - column.WorkMinX - line_off_curr_x)
                    local clip_r = ImRect(window.ClipRect.Min.x, window.ClipRect.Min.y, window.ClipRect.Min.x + clip_width, window.ClipRect.Min.y + clip_height)
                    local vtx_idx_begin = draw_list._VtxCurrentIdx
                    ImGui.PushStyleColor(ImGuiCol.Text, request.TextColor)
                    ImGui.RenderTextEllipsis(draw_list, clip_r.Min, clip_r.Max, clip_r.Max.x, line, #line + 1, label_size)
                    ImGui.PopStyleColor()
                    local vtx_idx_end = draw_list._VtxCurrentIdx

                    local available_space = ImMax(clip_width - label_size.x + math.abs(padding.x * cos_a) * 2.0 - math.abs(padding.y * sin_a) * 2.0, 0.0)
                    local vertical_offset = available_space * align.y * (flip_label and -1.0 or 1.0)

                    local pivot_in = ImVec2(window.ClipRect.Min.x - vertical_offset, window.ClipRect.Min.y + label_size.y)
                    local pivot_out = ImVec2(column.WorkMinX, row_r.Max.y)
                    line_off_curr_x = line_off_curr_x + (flip_label and -line_off_step_x or line_off_step_x)
                    pivot_out = pivot_out + unit_right * padding.y
                    if flip_label then
                        pivot_out = pivot_out + unit_right * (clip_width - ImMax(0.0, clip_width - label_size.x))
                    end
                    pivot_out.x = pivot_out.x + (flip_label and line_off_curr_x + line_off_step_x or line_off_curr_x)
                    ImGui.ShadeVertsTransformPos(draw_list, vtx_idx_begin, vtx_idx_end, pivot_in, label_cos_a, label_sin_a, pivot_out)

                    label_name_begin = label_name_eol + 1
                end
            end
            if pass == 1 then
                draw_list:AddLine(bg_shape[1] + ImVec2(tbl.BorderSize * 0.5, 0.0), bg_shape[4] + ImVec2(tbl.BorderSize * 0.5, 0.0), TableGetColumnBorderCol(tbl, order_n, column_n), tbl.BorderSize)
            end
        end
    end
    ImGui.PopClipRect()
    ImGui.PopClipRect()
    tbl.TempData.AngledHeadersExtraWidth = ImMax(0.0, max_x - tbl.Columns[tbl.RightMostEnabledColumn].MaxX)
end

----------------------------------------------------------------
-- [SECTION] Tables: Context Menu
----------------------------------------------------------------

--- @param column_n? int # 1-based, -1 for current column
function ImGui.TableOpenContextMenu(column_n)
    if column_n == nil then column_n = -1 end

    local g = GImGui
    local tbl = g.CurrentTable
    if column_n == -1 and tbl.CurrentColumn ~= -1 then
        column_n = tbl.CurrentColumn
    end
    if column_n == tbl.ColumnsCount + 1 then
        column_n = -1
    end
    IM_ASSERT(column_n == -1 or (column_n >= 1 and column_n <= tbl.ColumnsCount))
    if bit.band(tbl.Flags, bit.bor(ImGuiTableFlags.Resizable, ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable)) ~= 0 then
        tbl.IsContextPopupOpen = true
        tbl.ContextPopupColumn = column_n
        tbl.InstanceInteracted = tbl.InstanceCurrent
        local context_menu_id = ImHashStr("##ContextMenu", nil, tbl.ID)
        ImGui.OpenPopupEx(context_menu_id, ImGuiPopupFlags.None)
    end
end

--- @param tbl ImGuiTable
--- @return bool
function ImGui.TableBeginContextMenuPopup(tbl)
    if not tbl.IsContextPopupOpen or tbl.InstanceCurrent ~= tbl.InstanceInteracted then
        return false
    end
    local context_menu_id = ImHashStr("##ContextMenu", nil, tbl.ID)
    if ImGui.BeginPopupEx(context_menu_id, bit.bor(ImGuiWindowFlags.AlwaysAutoResize, ImGuiWindowFlags.NoTitleBar, ImGuiWindowFlags.NoSavedSettings)) then
        return true
    end
    tbl.IsContextPopupOpen = false
    return false
end

--- @param label    string
--- @param selected bool
--- @param enabled  bool
--- @return bool
local function MenuItemForColumnReorder(label, selected, enabled)
    local g = GImGui
    local window = g.CurrentWindow
    local label_size = ImGui.CalcTextSize(label, nil, true)
    local offsets = window.DC.MenuColumns
    local checkmark_w = IM_TRUNC(g.FontSize * 1.20)
    local min_w = offsets:DeclColumns(0.0, label_size.x, 0.0, checkmark_w)
    local stretch_w = ImMax(0.0, ImGui.GetContentRegionAvail().x - min_w)
    local text_pos = ImVec2(window.DC.CursorPos.x, window.DC.CursorPos.y + window.DC.CurrLineTextBaseOffset)

    local id = window:GetID(label)
    local selectable_flags = bit.bor(ImGuiSelectableFlags.SelectOnRelease, ImGuiSelectableFlags.SpanAvailWidth)
    if g.ActiveId == id then
        selectable_flags = bit.bor(selectable_flags, ImGuiSelectableFlags.Highlight)
    end
    local has_been_moved = g.ActiveId == id and g.ActiveIdHasBeenEditedBefore

    ImGui.BeginDisabled(not enabled)
    local ret = ImGui.Selectable(label, false, selectable_flags, ImVec2(min_w, label_size.y)) and not has_been_moved
    if bit.band(g.LastItemData.StatusFlags, ImGuiItemStatusFlags.Visible) ~= 0 and selected then
        ImGui.RenderCheckMark(window.DrawList, text_pos + ImVec2(offsets.OffsetMark + stretch_w + g.FontSize * 0.40, g.FontSize * 0.134 * 0.5), ImGui.GetColorU32(ImGuiCol.Text), g.FontSize * 0.866)
    end
    ImGui.EndDisabled()
    return ret
end

--- @param tbl                          ImGuiTable
--- @param flags_for_section_to_display ImGuiTableFlags
function ImGui.TableDrawDefaultContextMenu(tbl, flags_for_section_to_display)
    local g = GImGui
    local window = g.CurrentWindow
    if window.SkipItems then
        return
    end

    local want_separator = false
    local context_column_n = (tbl.ContextPopupColumn >= 1 and tbl.ContextPopupColumn <= tbl.ColumnsCount) and tbl.ContextPopupColumn or -1
    local context_column = context_column_n ~= -1 and tbl.Columns[context_column_n] or nil

    -- Sizing
    if bit.band(flags_for_section_to_display, ImGuiTableFlags.Resizable) ~= 0 then
        if context_column ~= nil then
            local can_resize = bit.band(context_column.Flags, ImGuiTableColumnFlags.NoResize) == 0 and context_column.IsEnabled
            if ImGui.MenuItem(ImGui.LocalizeGetMsg(ImGuiLocKey.TableSizeOne), nil, false, can_resize) then
                ImGui.TableSetColumnWidthAutoSingle(tbl, context_column_n)
            end
        end
        local size_all_desc
        if tbl.ColumnsEnabledFixedCount == tbl.ColumnsEnabledCount and bit.band(tbl.Flags, ImGuiTableFlags.SizingMask_) ~= ImGuiTableFlags.SizingFixedSame then
            size_all_desc = ImGui.LocalizeGetMsg(ImGuiLocKey.TableSizeAllFit)
        else
            size_all_desc = ImGui.LocalizeGetMsg(ImGuiLocKey.TableSizeAllDefault)
        end
        if ImGui.MenuItem(size_all_desc, nil) then
            ImGui.TableSetColumnWidthAutoAll(tbl)
        end
        want_separator = true
    end

    -- Reset Order/Visibility
    if bit.band(flags_for_section_to_display, bit.bor(ImGuiTableFlags.Reorderable, ImGuiTableFlags.Hideable, ImGuiTableFlags.Resizable)) ~= 0 then
        if ImGui.BeginMenu(ImGui.LocalizeGetMsg(ImGuiLocKey.TableReset)) then
            if bit.band(flags_for_section_to_display, ImGuiTableFlags.Reorderable) ~= 0 then
                if ImGui.MenuItem(ImGui.LocalizeGetMsg(ImGuiLocKey.TableResetOrder), nil, false, not tbl.IsDefaultDisplayOrder) then
                    tbl.IsResetDisplayOrderRequest = true
                end
            end
            if bit.band(flags_for_section_to_display, ImGuiTableFlags.Hideable) ~= 0 then
                if ImGui.MenuItem(ImGui.LocalizeGetMsg(ImGuiLocKey.TableResetVisibility), nil, false, not tbl.IsDefaultVisibility) then
                    tbl.IsResetVisibilityRequest = true
                end
            end
            if bit.band(flags_for_section_to_display, ImGuiTableFlags.Resizable) ~= 0 then
                if ImGui.MenuItem(ImGui.LocalizeGetMsg(ImGuiLocKey.TableResetSizing), nil, false) then
                    tbl.IsResetSizesRequest = true
                end
            end
            ImGui.EndMenu()
        end
    end

    -- Hiding / Visibility
    if bit.band(flags_for_section_to_display, ImGuiTableFlags.Hideable) ~= 0 then
        if want_separator then
            ImGui.Separator()
        end
        want_separator = true

        local is_reordering = g.ActiveId ~= 0 and g.ActiveIdWindow == g.CurrentWindow and tbl.ReorderColumn ~= -1 and g.ActiveIdHasBeenEditedBefore
        local reorder_src_order = is_reordering and tbl.Columns[tbl.ReorderColumn].DisplayOrder or -1
        local reorder_min_order = is_reordering and TableGetMaxDisplayOrderAllowed(tbl, reorder_src_order, 1) or 1
        local reorder_max_order = is_reordering and TableGetMaxDisplayOrderAllowed(tbl, reorder_src_order, tbl.ColumnsCount) or tbl.ColumnsCount
        ImGui.PushItemFlag(ImGuiItemFlags.AutoClosePopups, false)
        for order_n = 1, tbl.ColumnsCount do
            local column_n = tbl.DisplayOrderToIndex[order_n]
            local column = tbl.Columns[column_n]
            if bit.band(column.Flags, ImGuiTableColumnFlags.Disabled) == 0 then
                local name = ImGui.TableGetColumnNameEx(tbl, column_n)
                if name == nil or name == "" then
                    name = "<Unknown>"
                end

                -- Make sure we can't hide the last active column
                local menu_item_enabled = bit.band(column.Flags, ImGuiTableColumnFlags.NoHide) == 0
                if column.IsUserEnabled and tbl.ColumnsEnabledCount <= 1 then
                    menu_item_enabled = false
                end
                if is_reordering and (column.DisplayOrder < reorder_min_order or column.DisplayOrder > reorder_max_order) then
                    menu_item_enabled = false
                end
                if MenuItemForColumnReorder(name, column.IsUserEnabled, menu_item_enabled) then
                    column.IsUserEnabledNextFrame = not column.IsUserEnabled
                end

                -- Drag to reorder
                if ImGui.IsItemActive() and ImGui.IsMouseDragging(0) and g.ActiveIdSource == ImGuiInputSource.Mouse and bit.band(tbl.Flags, ImGuiTableFlags.Reorderable) ~= 0 then
                    g.ActiveIdHasBeenEditedBefore = true
                    tbl.ReorderColumn = column_n
                    if not ImGui.IsItemHovered() then
                        local reorder_dir = g.IO.MousePos.y < (g.LastItemData.Rect.Min.y + g.LastItemData.Rect.Max.y) * 0.5 and -1 or 1
                        local reorder_amount = (reorder_dir < 0 and g.LastItemData.Rect.Min.y - g.IO.MousePos.y or g.IO.MousePos.y - g.LastItemData.Rect.Max.y) / g.LastItemData.Rect:GetHeight()
                        local dst_order = column.DisplayOrder + math.ceil(reorder_amount) * reorder_dir
                        ImGui.TableQueueSetColumnDisplayOrder(tbl, column_n, dst_order)
                    end
                end
            end
        end
        ImGui.PopItemFlag()
    end
end

----------------------------------------------------------------
-- [SECTION] Tables: Settings (.ini data)
----------------------------------------------------------------

--- @param settings          ImGuiTableSettings
--- @param id                ImGuiID
--- @param columns_count     int
--- @param columns_count_max int
local function TableSettingsInit(settings, id, columns_count, columns_count_max)
    settings.ID = 0
    settings.SaveFlags = ImGuiTableFlags.None
    settings.RefScale = 0.0
    settings.ColumnsCount = 0
    settings.ColumnsCountMax = 0
    ImGuiPackedDate_Copy(settings.LastUsedDate, ImGuiPackedDate())
    settings.WantApply = false
    local settings_column = settings:GetColumnSettings()
    for n = 1, columns_count_max do
        settings_column[n] = ImGuiTableColumnSettings()
    end
    settings.ID = id
    settings.ColumnsCount = columns_count
    settings.ColumnsCountMax = columns_count_max
    settings.WantApply = true
end

--- @param id            ImGuiID
--- @param columns_count int
--- @return ImGuiTableSettings
--- @return int # 1-based settings index
function ImGui.TableSettingsCreate(id, columns_count)
    local g = GImGui
    local settings, settings_index = ImGui.TableSettingsFindByID(id)
    if settings ~= nil then
        if settings.ColumnsCountMax >= columns_count then
            TableSettingsInit(settings, id, columns_count, settings.ColumnsCountMax)
            return settings, settings_index
        end
        settings.ID = 0
    end
    settings = ImGuiTableSettings()
    g.SettingsTables:push_back(settings)
    TableSettingsInit(settings, id, columns_count, columns_count)
    return settings, g.SettingsTables.Size
end

--- @param id ImGuiID
--- @return ImGuiTableSettings?
--- @return int? # 1-based settings index
function ImGui.TableSettingsFindByID(id)
    local g = GImGui
    for n, settings in g.SettingsTables:iter() do
        if settings.ID == id then
            return settings, n
        end
    end
    return nil
end

--- @param tbl ImGuiTable
--- @return ImGuiTableSettings?
function ImGui.TableGetBoundSettings(tbl)
    if tbl.SettingsOffset == -1 then
        return nil
    end
    local g = GImGui
    local settings = g.SettingsTables.Data[tbl.SettingsOffset + 1]
    IM_ASSERT(settings.ID == tbl.ID)
    return settings
end

--- @param tbl ImGuiTable
function ImGui.TableResetSettings(tbl)
    tbl.IsInitializing = true
    tbl.IsSettingsDirty = true
    tbl.IsResetAllRequest = false
    tbl.IsSettingsRequestLoad = false
    tbl.SettingsLoadedFlags = ImGuiTableFlags.None
end

--- @param tbl ImGuiTable
function ImGui.TableSaveSettings(tbl)
    tbl.IsSettingsDirty = false
    if bit.band(tbl.Flags, ImGuiTableFlags.NoSavedSettings) ~= 0 then
        return
    end

    local g = GImGui
    local settings = ImGui.TableGetBoundSettings(tbl)
    if settings ~= nil and tbl.ColumnsCount > settings.ColumnsCountMax then
        settings.ID = 0
        settings = nil
    end
    if settings == nil then
        local settings_index
        settings, settings_index = ImGui.TableSettingsCreate(tbl.ID, tbl.ColumnsCount)
        tbl.SettingsOffset = settings_index - 1
    end
    settings.ColumnsCount = tbl.ColumnsCount
    ImGuiPackedDate_Copy(settings.LastUsedDate, g.SessionDate)

    IM_ASSERT(settings.ID == tbl.ID)
    IM_ASSERT(settings.ColumnsCount == tbl.ColumnsCount and settings.ColumnsCountMax >= settings.ColumnsCount)
    local column_settings = settings:GetColumnSettings()
    local save_ref_scale = false
    settings.SaveFlags = ImGuiTableFlags.None
    for n = 1, tbl.ColumnsCount do
        local column = tbl.Columns[n]
        local column_setting = column_settings[n]
        local width_or_weight = bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) ~= 0 and column.StretchWeight or column.WidthRequest
        column_setting.ID = column.ID
        column_setting.WidthOrWeight = width_or_weight
        column_setting.Index = n
        column_setting.DisplayOrder = column.DisplayOrder
        column_setting.SortOrder = column.SortOrder
        column_setting.SortDirection = column.SortDirection
        column_setting.IsEnabled = column.IsUserEnabled and 1 or 0
        column_setting.IsStretch = bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) ~= 0 and 1 or 0
        if bit.band(column.Flags, ImGuiTableColumnFlags.WidthStretch) == 0 then
            save_ref_scale = true
        end

        if width_or_weight ~= column.InitStretchWeightOrWidth then
            settings.SaveFlags = bit.bor(settings.SaveFlags, ImGuiTableFlags.Resizable)
        end
        if column.DisplayOrder ~= n then
            settings.SaveFlags = bit.bor(settings.SaveFlags, ImGuiTableFlags.Reorderable)
        end
        if column.SortOrder ~= -1 then
            settings.SaveFlags = bit.bor(settings.SaveFlags, ImGuiTableFlags.Sortable, ImGuiTableFlags.Reorderable)
        end
        if column.IsUserEnabled ~= (bit.band(column.Flags, ImGuiTableColumnFlags.DefaultHide) == 0) then
            settings.SaveFlags = bit.bor(settings.SaveFlags, ImGuiTableFlags.Hideable)
        end
    end
    settings.SaveFlags = bit.band(settings.SaveFlags, tbl.Flags)
    settings.RefScale = save_ref_scale and tbl.RefScale or 0.0

    ImGui.MarkIniSettingsDirty()
end

--- @param tbl ImGuiTable
function ImGui.TableLoadSettings(tbl)
    local g = GImGui
    if bit.band(tbl.Flags, ImGuiTableFlags.NoSavedSettings) ~= 0 then
        tbl.IsSettingsRequestLoad = false
        return
    end

    local settings
    if tbl.SettingsOffset == -1 then
        local settings_index
        settings, settings_index = ImGui.TableSettingsFindByID(tbl.ID)
        if settings == nil then
            return
        end
        if settings.ColumnsCount ~= tbl.ColumnsCount then
            tbl.IsSettingsDirty = true
        end
        tbl.SettingsOffset = settings_index - 1
    else
        settings = ImGui.TableGetBoundSettings(tbl)
    end

    tbl.SettingsLoadedFlags = settings.SaveFlags
    tbl.RefScale = settings.RefScale
    ImGuiPackedDate_Copy(settings.LastUsedDate, g.SessionDate)
end

--- @param tbl ImGuiTable
function ImGui.TableLoadSettingsForColumns(tbl)
    for n = 1, #tbl.Columns do
        tbl.Columns[n].IsLoadedSettings = false
    end
    local settings = ImGui.TableGetBoundSettings(tbl)
    if settings == nil then
        return
    end

    tbl.SettingsLoadedFlags = bit.bor(tbl.SettingsLoadedFlags, ImGuiTableFlags.Reorderable)
    local column_settings = settings:GetColumnSettings()

    -- Fast path
    local matches = 0
    for n = 1, tbl.ColumnsCount do
        if n > settings.ColumnsCount or column_settings[n].ID ~= tbl.Columns[n].ID then
            break
        end
        ImGui.TableLoadSettingsForColumn(tbl.Columns[n], column_settings[n], settings.SaveFlags)
        matches = matches + 1
    end
    if matches == settings.ColumnsCount then
        return
    end
    local settings_start_n = matches + 1
    for n = settings_start_n, settings.ColumnsCount do
        column_settings[n].IsLoaded = false
    end

    -- Find matches for named columns
    for column_n = 1, #tbl.Columns do
        local column = tbl.Columns[column_n]
        if column.ID ~= 0 and not column.IsLoadedSettings then
            for n = settings_start_n, settings.ColumnsCount do
                if column_settings[n].ID == column.ID and not column_settings[n].IsLoaded then
                    ImGui.TableLoadSettingsForColumn(column, column_settings[n], settings.SaveFlags)
                    matches = matches + 1
                    break
                end
            end
        end
    end

    -- Remaining entries are matched sequentially
    local dst_idx = 1
    for n = settings_start_n, settings.ColumnsCount do
        if not column_settings[n].IsLoaded then
            while dst_idx <= tbl.ColumnsCount and tbl.Columns[dst_idx].IsLoadedSettings do
                dst_idx = dst_idx + 1
            end
            if dst_idx > tbl.ColumnsCount then
                break
            end
            ImGui.TableLoadSettingsForColumn(tbl.Columns[dst_idx], column_settings[n], settings.SaveFlags)
            dst_idx = dst_idx + 1
        end
    end
end

--- @param column          ImGuiTableColumn
--- @param column_settings ImGuiTableColumnSettings
--- @param load_flags      ImGuiTableFlags
function ImGui.TableLoadSettingsForColumn(column, column_settings, load_flags)
    column.IsLoadedSettings = true
    column_settings.IsLoaded = true
    if bit.band(load_flags, ImGuiTableFlags.Resizable) ~= 0 then
        if column_settings.IsStretch ~= 0 then
            column.StretchWeight = column_settings.WidthOrWeight
        else
            column.WidthRequest = column_settings.WidthOrWeight
        end
        column.AutoFitQueue = 0x00
    end
    if bit.band(load_flags, ImGuiTableFlags.Reorderable) ~= 0 then
        column.DisplayOrder = column_settings.DisplayOrder
    else
        column.DisplayOrder = column_settings.Index
    end
    if bit.band(load_flags, ImGuiTableFlags.Hideable) ~= 0 and column_settings.IsEnabled ~= -1 then
        column.IsUserEnabled = column_settings.IsEnabled == 1
        column.IsUserEnabledNextFrame = column.IsUserEnabled
    end
    column.SortOrder = column_settings.SortOrder
    column.SortDirection = column_settings.SortDirection
end

--- @class (exact) ImGuiTableFixDisplayOrderColumnData
--- @field Idx   ImGuiTableColumnIdx
--- @field Table ImGuiTable

--- @param lhs ImGuiTableFixDisplayOrderColumnData
--- @param rhs ImGuiTableFixDisplayOrderColumnData
--- @return bool
local function TableFixDisplayOrderComparer(lhs, rhs)
    local tbl = lhs.Table
    local lhs_idx = lhs.Idx
    local rhs_idx = rhs.Idx
    local order_delta = bit.band(tbl.Columns[lhs_idx].DisplayOrder, 0xFFFF) - bit.band(tbl.Columns[rhs_idx].DisplayOrder, 0xFFFF)
    if order_delta ~= 0 then
        return order_delta < 0
    end
    return lhs_idx < rhs_idx
end

--- @param tbl ImGuiTable
function ImGui.TableFixDisplayOrder(tbl)
    if bit.band(tbl.Flags, ImGuiTableFlags.Reorderable) == 0 then
        for n = 1, tbl.ColumnsCount do
            tbl.DisplayOrderToIndex[n] = n
            tbl.Columns[n].DisplayOrder = n
        end
        return
    end
    --- @type ImGuiTableFixDisplayOrderColumnData[]
    local fdo_columns = {}
    for n = 1, tbl.ColumnsCount do
        fdo_columns[n] = { Idx = n, Table = tbl }
    end
    ImStd.ImQsort(fdo_columns, 1, tbl.ColumnsCount, TableFixDisplayOrderComparer)
    for n = 1, tbl.ColumnsCount do
        tbl.Columns[fdo_columns[n].Idx].DisplayOrder = n
    end
    for n = 1, tbl.ColumnsCount do
        tbl.DisplayOrderToIndex[tbl.Columns[n].DisplayOrder] = n
    end
end

----------------------------------------------------------------
-- [SECTION] Tables: Garbage Collection
----------------------------------------------------------------

--- @param t ImGuiTable|ImGuiTableTempData
function ImGui.TableGcCompactTransientBuffers(t)
    if t.LastTimeActive == nil then
        local tbl = t --[[@as ImGuiTable]]
        local g = GImGui
        IM_ASSERT(not tbl.MemoryCompacted)
        tbl.SortSpecs.Specs = nil
        tbl.SortSpecsMulti:clear()
        tbl.IsSortSpecsDirty = true
        for n = #tbl.ColumnsNames, 1, -1 do
            tbl.ColumnsNames[n] = nil
        end
        tbl.MemoryCompacted = true
        for n = 1, tbl.ColumnsCount do
            tbl.Columns[n].NameOffset = -1
        end
        g.TablesLastTimeActive[tbl.ID] = -1.0
    else
        local temp_data = t --[[@as ImGuiTableTempData]]
        temp_data.AngledHeadersRequests:clear()
        temp_data.DrawSplitter:ClearFreeMemory()
        temp_data.LastTimeActive = -1.0
    end
end

----------------------------------------------------------------
-- [SECTION] Columns, BeginColumns, EndColumns, etc.
----------------------------------------------------------------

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