local vault_root = vim.fs.normalize(vim.fn.expand("~/obsidian/obsidian-vault-pessoal"))

---@param file string
---@param src string
---@return string?
local function resolve_obsidian_image(file, src)
  if src:find("^%w%w+://") or vim.startswith(src, "/") then
    return nil
  end

  local normalized_file = vim.fs.normalize(file)
  if normalized_file ~= vault_root and not vim.startswith(normalized_file, vault_root .. "/") then
    return nil
  end

  local clean_src = vim.trim((src:gsub("|.*$", "")))
  if clean_src == "" then
    return nil
  end

  local candidates = {
    vim.fs.joinpath(vim.fs.dirname(normalized_file), clean_src),
    vim.fs.joinpath(vault_root, clean_src),
    vim.fs.joinpath(vault_root, "anexos", clean_src),
    vim.fs.joinpath(vault_root, "IMGS", clean_src),
  }

  for _, path in ipairs(candidates) do
    local stat = vim.uv.fs_stat(path)
    if stat and stat.type == "file" then
      return path
    end
  end

  return nil
end

local function patch_snacks_image_terminal()
  local terminal = require("snacks.image.terminal")
  if terminal._size_patched then
    return
  end
  terminal._size_patched = true

  -- Herdr Desktop reports TERM_PROGRAM=ghostty without GHOSTTY_RESOURCES_DIR and
  -- expects inline Kitty Graphics data (t=d) instead of local file paths (t=f).
  if vim.env.TERM_PROGRAM == "ghostty" and not vim.env.GHOSTTY_RESOURCES_DIR and not vim.env.SNACKS_SSH then
    vim.env.SNACKS_SSH = "1"
  end

  -- Guard against PTYs that report 0x0 pixel dimensions in TIOCGWINSZ (which causes
  -- division by zero -> NaN aspect ratio -> 1-column-wide image placements).
  local orig_size = terminal.size
  terminal.size = function()
    local sz = orig_size()
    if not sz or sz.cell_width <= 0 or sz.cell_height <= 0 then
      local cols = (sz and sz.columns and sz.columns > 0) and sz.columns or vim.o.columns
      local rows = (sz and sz.rows and sz.rows > 0) and sz.rows or vim.o.lines
      local dw, dh = 9, 18
      return {
        width = cols * dw,
        height = rows * dh,
        columns = cols,
        rows = rows,
        cell_width = dw,
        cell_height = dh,
        scale = dw / 8,
      }
    end
    return sz
  end
end

return {
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      patch_snacks_image_terminal()
      opts.image = vim.tbl_deep_extend("force", opts.image or {}, {
        enabled = true,
        doc = {
          enabled = true,
          inline = false,
          float = true,
        },
        resolve = resolve_obsidian_image,
      })
    end,
  },
}
