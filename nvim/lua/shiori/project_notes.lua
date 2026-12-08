-- ~/.config/nvim/lua/shiori/project_notes.lua --
-- Project notes: a Markdown file whose frontmatter names a folder (`project: ~/code/my-project`) belongs
-- to that project, wherever it lies (e.g. a to-do note of the project in your notes).
--   * Opening such a note: nvim changes into the folder and opens the project layout
--     (Claude + terminal, shiori.project_layout), as for a file inside the project.
--   * :ProjectNotes [folder]: Telescope list of only the notes under the folder that name a project.
--   * Start screen: key "s" = :ProjectNotes (added in plugins/alpha.lua).
-- Only with the setting "nvim": { "projectNotes": "<notes folder>" } in ~/.config/shiori-shell/settings.json.
-- Without it everything is off: no button, no command, no check when files are opened.

local M = {}

local settings = require("shiori.settings")
local folder = settings.expand(settings.nvim("projectNotes"))

function M.enabled()
  return folder ~= ""
end

-- Folder named by "project:" in the frontmatter of a Markdown file, or nil. Reads only the
-- frontmatter (the lines between the first two "---"), at most 40 lines.
local function frontmatter_root(file)
  if not file:match("%.md$") then
    return
  end
  local f = io.open(file, "r")
  if not f then
    return
  end
  local value
  if f:read("*l") == "---" then
    for _ = 1, 40 do
      local line = f:read("*l")
      if not line or line == "---" then
        break
      end
      value = line:match("^project:%s*(.-)%s*$") or value
    end
  end
  f:close()
  if not value then
    return
  end
  local root = settings.expand((value:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")))
  if root ~= "" and vim.fn.isdirectory(root) == 1 then
    return vim.fn.resolve(root)
  end
end

-- Markdown files under a folder (up to 4 levels, hidden folders skipped) that name a project,
-- sorted by name: { { file = ..., name = <file name without .md>, project = ... }, ... }
local function notes(dir)
  local list = {}
  for path, kind in vim.fs.dir(dir, { depth = 4, skip = function(name) return not name:match("^%.") end }) do
    if kind == "file" and path:match("%.md$") then
      local file = dir .. "/" .. path
      local project = frontmatter_root(file)
      if project then
        table.insert(list, { file = file, name = vim.fn.fnamemodify(file, ":t:r"), project = project })
      end
    end
  end
  table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
  return list
end

local function pick(dir)
  local list = vim.fn.isdirectory(dir) == 1 and notes(dir) or {}
  if #list == 0 then
    vim.notify("ProjectNotes: no notes with \"project:\" in their frontmatter under " .. dir, vim.log.levels.WARN)
    return
  end
  local conf = require("telescope.config").values
  require("telescope.pickers").new({}, {
    prompt_title = "Project notes",
    finder = require("telescope.finders").new_table({
      results = list,
      entry_maker = function(n)
        -- path/filename: the default action opens the note with :edit (-> BufEnter below), the previewer shows it
        return { value = n, display = n.name, ordinal = n.name, path = n.file, filename = n.file }
      end,
    }),
    sorter = conf.generic_sorter({}),
    previewer = conf.file_previewer({}),
  }):find()
end

function M.setup()
  if not M.enabled() then
    return
  end

  vim.api.nvim_create_user_command("ProjectNotes", function(opts)
    pick(opts.args ~= "" and settings.expand(opts.args) or folder)
  end, { nargs = "?", complete = "dir", desc = "Notes that name a project in their frontmatter" })

  local seen = {} -- once per project and nvim instance, like the project layout
  vim.api.nvim_create_autocmd("BufEnter", {
    group = vim.api.nvim_create_augroup("ProjectNotes", { clear = true }),
    callback = function(args)
      if vim.bo[args.buf].buftype ~= "" then
        return
      end
      local file = vim.api.nvim_buf_get_name(args.buf)
      if file == "" then
        return
      end
      local root = frontmatter_root(vim.fn.resolve(file))
      if not root or seen[root] then
        return
      end
      seen[root] = true
      vim.schedule(function()
        -- The note lies outside the project: change into it, so Telescope, :Yazi etc. start there
        vim.cmd.cd(vim.fn.fnameescape(root))
        require("shiori.project_layout").open(root)
      end)
    end,
  })
end

return M
