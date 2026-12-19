local function expand_snippet(body)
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
      if node.type == node_type.Snippet then
        for _, child in ipairs(node.data.children) do
          collect_placeholders(child)
        end
      elseif node.type == node_type.Placeholder then
        if placeholders[node.data.tabstop] == nil then
          placeholders[node.data.tabstop] = tostring(node.data.value)
        end
        collect_placeholders(node.data.value)
      elseif node.type == node_type.Variable and node.data.default then
        collect_placeholders(node.data.default)
      end
    end

    local function record_tabstop(index)
      if not tabstops[index] then
        tabstops[index] = current_pos()
      end
    end

    local function visit(node)
      if node.type == node_type.Snippet then
        for _, child in ipairs(node.data.children) do
          visit(child)
        end
      elseif node.type == node_type.Text then
        append_text(node.data.text)
      elseif node.type == node_type.Tabstop then
        record_tabstop(node.data.tabstop)
        local mirrored = placeholders[node.data.tabstop]
        if mirrored then
          append_text(mirrored)
        end
      elseif node.type == node_type.Placeholder then
        record_tabstop(node.data.tabstop)
        visit(node.data.value)
      elseif node.type == node_type.Choice then
        record_tabstop(node.data.tabstop)
        append_text(node.data.values[1] or "")
      elseif node.type == node_type.Variable and node.data.default then
        visit(node.data.default)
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

return {
  {
    "saghen/blink.cmp",
    opts = function(_, opts)
      opts.completion = opts.completion or {}
      opts.completion.documentation = opts.completion.documentation or {}

      opts.completion.accept = opts.completion.accept or {}
      opts.completion.accept.auto_brackets = {
        enabled = false,
      }

      opts.completion.documentation.auto_show = false -- Desativa a janela de documentação automática

      opts.appearance = opts.appearance or {}
      opts.appearance.nerd_font_variant = "mono"

      opts.keymap = opts.keymap or {}
      opts.keymap.preset = "enter"
      opts.keymap["<C-y>"] = { "select_and_accept", "fallback" }
      opts.keymap["<C-j>"] = { "select_next", "fallback" }
      opts.keymap["<C-k>"] = { "select_prev", "fallback" }
      opts.keymap["<CR>"] = { "select_and_accept", "fallback" }
      opts.keymap["<Tab>"] = {
        "select_and_accept",
        LazyVim.cmp.map({ "snippet_forward", "ai_nes", "ai_accept" }),
        "fallback",
      }

      opts.sources = opts.sources or {}
      opts.sources.default = opts.sources.default or {}

      for _, source in ipairs({ "lsp", "path" }) do
        if not vim.tbl_contains(opts.sources.default, source) then
          table.insert(opts.sources.default, source)
        end
      end

      opts.sources.default = vim.tbl_filter(function(source)
        return source ~= "snippets" and source ~= "buffer"
      end, opts.sources.default)
      opts.sources.providers = opts.sources.providers or {}
      opts.sources.providers.snippets = { enabled = false }

      opts.completion.ghost_text = opts.completion.ghost_text or {}
      opts.completion.ghost_text.enabled = false -- Desativa o ghost text no blink
      opts.completion.list = opts.completion.list or {}
      opts.completion.list.selection = { preselect = false, auto_insert = false }

      -- Some servers send snippets even when snippetSupport is false,
      -- and Emmet/CSS/vtsls send snippets intentionally. Expand text and position
      -- the cursor at the first edit point without starting a snippet session.
      opts.snippets = opts.snippets or {}
      opts.snippets.expand = expand_snippet

      return opts
    end,
  },
}
