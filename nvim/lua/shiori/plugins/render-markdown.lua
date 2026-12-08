-- ~/.config/nvim/lua/shiori/plugins/render-markdown.lua --

-- Renders Markdown in the buffer, close to Obsidian's reading view but kept calm: headings without
-- background bars, small bullets, finished checkboxes dimmed so the open ones stand out, wrapped lines
-- broken between words and indented under their list item. Rendered in every mode (preset "obsidian");
-- only the line under the cursor shows the raw text. Space tm switches back to the raw view, which also
-- brings back line numbers and the sign column. Parsers markdown + markdown_inline come from treesitter.lua.
--
-- Colors only link to groups pywal.lua sets: pywal recolours those groups frame by frame during a
-- wallpaper change without firing ColorScheme, so a fixed color here would not fade along.

-- Groups of our own: only attributes, the color comes from treesitter (headings) or the link
local function define_highlights()
  vim.api.nvim_set_hl(0, "ShioriMdHeading", { bold = true })
  vim.api.nvim_set_hl(0, "ShioriMdDone", { link = "Comment" })
end

return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter", "echasnovski/mini.icons" },
  ft = { "markdown" },
  keys = {
    { "<leader>tm", function() require("render-markdown").toggle() end, desc = "Markdown rendering" },
  },
  config = function()
    define_highlights()
    -- :colorscheme clears every group, ours included
    local group = vim.api.nvim_create_augroup("ShioriMarkdown", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_highlights })
    -- Wrapped list items continue under their text instead of at column 0 (breakindentopt list:-1):
    -- the built-in pattern knows "- " but not the checkbox after it
    local function list_pattern(buf)
      vim.bo[buf].formatlistpat = [[^\s*\d\+[.)]\s\+\|^\s*[-*+]\s\+\(\[.\]\s\+\)\=]]
    end
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = "markdown",
      callback = function(args) list_pattern(args.buf) end,
    })
    -- The first buffer: its FileType fired before this plugin loaded
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[buf].filetype == "markdown" then
        list_pattern(buf)
      end
    end

    require("render-markdown").setup({
      preset = "obsidian",
      heading = {
        sign = false,
        position = "inline",
        icons = { "◆ ", "◇ ", "› " },
        -- No background bar: the line only turns bold, its color stays the heading color
        backgrounds = { "ShioriMdHeading" },
        foregrounds = { "Title", "Title", "Comment" },
      },
      bullet = {
        icons = { "•", "◦" },
        highlight = "Comment",
      },
      checkbox = {
        -- The rendered "- [x] " must stay as wide as the raw one (6 columns): breakindent measures the
        -- raw text, so wrapped lines only line up with the item's text this way
        left_pad = 2,
        right_pad = 2,
        checked = { highlight = "Comment", scope_highlight = "ShioriMdDone" },
      },
      code = {
        sign = false,
      },
      -- Only while rendered; the raw view (Space tm) gets your normal settings back
      win_options = {
        number = { default = vim.o.number, rendered = false },
        relativenumber = { default = vim.o.relativenumber, rendered = false },
        signcolumn = { default = vim.o.signcolumn, rendered = "no" },
        linebreak = { default = vim.o.linebreak, rendered = true },
        breakindent = { default = vim.o.breakindent, rendered = true },
        breakindentopt = { default = vim.o.breakindentopt, rendered = "list:-1" },
      },
    })
  end,
}
