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

function ImGui.EndTable()
    -- TODO:
end

function ImGui.TableNextColumn()
    -- TODO:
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