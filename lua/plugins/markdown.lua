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
    },
  },
}
