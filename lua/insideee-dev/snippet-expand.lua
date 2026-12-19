local M = {}

local function walk_children(node, node_type, visitor)
  if node.type == node_type.Snippet then
    for _, child in ipairs(node.data.children) do
      visitor(child)
    end
  elseif node.type == node_type.Placeholder then
    visitor(node.data.value)
  elseif node.type == node_type.Variable and node.data.default then
    visitor(node.data.default)
  end
end

--- Expand an LSP snippet into the current buffer without starting a snippet session,
--- positioning the cursor at the first edit point ($1+, then $0, then end of text).
---@param body string
function M.expand(body)
  if type(body) ~= "string" or body == "" then
    return
  end

  local parsed = require("blink.cmp.sources.snippets.utils").safe_parse(body)
  local node_type = vim.lsp._snippet_grammar.NodeType
  local cursor = vim.api.nvim_win_get_cursor(0)
  local start_row, start_col = cursor[1] - 1, cursor[2]
  local base_indent = vim.api.nvim_get_current_line():match("^%s*") or ""
  local tab_replacement = vim.bo[0].expandtab and (" "):rep(vim.fn.shiftwidth()) or nil
  local lines = { "" }
  local tabstops = {}

  local function current_pos()
    local row_offset = #lines - 1
    local col = row_offset == 0 and (start_col + #lines[1]) or #lines[#lines]
    return { start_row + row_offset + 1, col }
  end

  local function append_text(text)
    if tab_replacement then
      text = text:gsub("\t", tab_replacement)
    end
    local parts = vim.split(text, "\n", { plain = true })
    lines[#lines] = lines[#lines] .. parts[1]
    for i = 2, #parts do
      lines[#lines + 1] = base_indent .. parts[i]
    end
  end

  if parsed then
    local placeholders = {}
    local function collect_placeholders(node)
      if node.type == node_type.Placeholder and placeholders[node.data.tabstop] == nil then
        placeholders[node.data.tabstop] = tostring(node.data.value)
      end
      walk_children(node, node_type, collect_placeholders)
    end

    local function record_tabstop(index)
      if not tabstops[index] then
        tabstops[index] = current_pos()
      end
    end

    local function visit(node)
      if node.type == node_type.Text then
        append_text(node.data.text)
      elseif node.type == node_type.Tabstop then
        record_tabstop(node.data.tabstop)
        local mirrored = placeholders[node.data.tabstop]
        if mirrored then
          append_text(mirrored)
        end
      elseif node.type == node_type.Placeholder then
        record_tabstop(node.data.tabstop)
        walk_children(node, node_type, visit)
      elseif node.type == node_type.Choice then
        record_tabstop(node.data.tabstop)
        append_text(node.data.values[1] or "")
      else
        walk_children(node, node_type, visit)
      end
    end

    collect_placeholders(parsed)
    visit(parsed)
  else
    append_text(body)
  end

  local best_index
  for index in pairs(tabstops) do
    if index >= 1 and (not best_index or index < best_index) then
      best_index = index
    end
  end

  local target = (best_index and tabstops[best_index]) or tabstops[0] or current_pos()
  vim.api.nvim_buf_set_text(0, start_row, start_col, start_row, start_col, lines)
  vim.api.nvim_win_set_cursor(0, target)
end

return M
