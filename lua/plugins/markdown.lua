return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown",
    cmd = "RenderMarkdown",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" },
    keys = {
      {
        "<leader>um",
        "<cmd>RenderMarkdown buf_toggle<cr>",
        ft = "markdown",
        desc = "Markdown: alternar renderização",
      },
      {
        "<leader>cp",
        function()
          local preview = require("render-markdown.core.preview")
          local src_buf = vim.api.nvim_get_current_buf()
          if preview.get(src_buf) then
            vim.cmd("tabclose")
            return
          end
          -- Full-tab preview in a temporary tab, so the original layout stays untouched.
          vim.cmd("tab split")
          local src_win = vim.api.nvim_get_current_win()
          -- Runs after the TabNewEntered handler in neotree.lua, which shows the file tree for the source file.
          vim.schedule(function()
            if not vim.api.nvim_win_is_valid(src_win) then
              return
            end
            vim.api.nvim_set_current_win(src_win)
            preview.open(src_buf)
            local dst_buf = preview.buffers[src_buf]
            if not dst_buf then
              vim.cmd("tabclose")
              return
            end
            -- Show the preview in the source window (Neo-tree returns focus to it) and drop the extra split.
            local dst_win = vim.fn.win_findbuf(dst_buf)[1]
            vim.api.nvim_win_set_buf(src_win, dst_buf)
            vim.api.nvim_win_close(dst_win, true)
            vim.keymap.set("n", "<esc>", "<cmd>tabclose<cr>", { buffer = dst_buf, desc = "Markdown: fechar prévia" })
          end)
        end,
        ft = "markdown",
        desc = "Markdown: prévia em tela cheia (estilo VSCode)",
      },
      {
        "<leader>uM",
        function()
          local previous_breakat = vim.o.breakat
          require("zen-mode").toggle({
            window = {
              width = 88,
              options = {
                wrap = true,
                linebreak = true,
                number = false,
                relativenumber = false,
                signcolumn = "no",
                foldcolumn = "0",
                list = false,
                cursorline = false,
              },
            },
            -- Neovim 0.12 can wrap at hidden URL punctuation; prefer spaces while reading.
            on_open = function()
              vim.o.breakat = " \t"
            end,
            on_close = function()
              vim.o.breakat = previous_breakat
            end,
          })
        end,
        ft = "markdown",
        desc = "Markdown: modo de leitura",
      },
    },
    opts = {
      render_modes = { "n", "c" },
      heading = { sign = false, width = "block", backgrounds = {} },
      code = { sign = false, style = "language", width = "block", language_border = "─" },
      sign = { enabled = false },
      -- Keep source text visible when editing or disabling the renderer.
      win_options = { conceallevel = { default = 0, rendered = 3 } },
      -- Side preview (VSCode-like): clean reading window synced with the source buffer.
      overrides = {
        preview = {
          render_modes = true,
          -- Keep the cursor line rendered like the rest of the preview.
          anti_conceal = { enabled = false },
          win_options = {
            concealcursor = { default = "", rendered = "nvic" },
            number = { default = true, rendered = false },
            relativenumber = { default = true, rendered = false },
            signcolumn = { default = "yes", rendered = "no" },
            foldcolumn = { default = "0", rendered = "0" },
            wrap = { default = true, rendered = true },
            linebreak = { default = true, rendered = true },
            list = { default = false, rendered = false },
            cursorline = { default = true, rendered = false },
          },
        },
      },
    },
  },
}
