-- ~/.config/nvim/lua/shiori/plugins/alpha.lua --

return {
  "goolord/alpha-nvim",
  dependencies = {
    "echasnovski/mini.icons",
  },

  config = function()
    local alpha = require("alpha")
    local dashboard = require("alpha.themes.dashboard")

dashboard.section.header.val = {


[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⡼⢀⠀⠀⠘]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣾⣷⡿⠀⣀⣼  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣼⢛⣵⣶⣟⣽   ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⡰⢎⣾⣿⣿⣿⣿    ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣨⣾⣿⣿⣿⣿⠟⠀⠀   ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣤⣾⣿⣿⣿⡿⠋⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠹⡢⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣰⣾⣿⣿⡿⠋⠉⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠳⡄⠙⠦⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣰⣾⣿⣿⢟⣩⣶⠤⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⢦⠀⠈⠳⣦⡄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣴⣿⣿⠿⠋⠐⠋⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⡀⠀⠈⢧⠀⠓⠿⠙⣦⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣴⣿⡿⠛⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⢀⣀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠙⢖⢤⡈⠳⡄⠀⠀⠈⢷⣧⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⢀⡀⠀⠀⢀⣴⣿⣿⡯⠖⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠙⢯⡉⠙⠒⠒⢒⣢⣤⣦⣤⠤⣀⣀⣀⣑⣼⡳⣜⣦⡀⠈⠉⠉⢣⡀⠀⠀⠀⠀⠀⠀⠀⣠⣦⠾⢉⣿⢇⠀⣴⠿⠋⠛⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀   ]],
[[⠀⠀⠀⠙⠲⣄⡘⠁⠀⠀⠀⠐⠋⠀⢠⠒⠦⢭⣙⡳⢍⣿⣶⣄⠈⠒⠵⣄⠀⠀⠀⠀⠀⠀⣾⣻⣾⣾⣧⣦⣿⣅⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠉⠓⠲⠤⠤⠔⠢⣄⠀⠀⠀⠤⢴⣿⣟⣊⣉⣛⣳⠦⢄⣈⠓⠦⢄⡀⠀⠀⢻⢱⣿⠛⢁⠉⠁⠘⠳⡦⡤⡄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠓⠤⠤⢈⣁⣀⡀⡀⠀⠀⣀⣉⠁⠒⣭⣓⠦⢌⣒⣶⠶⠿⢻⡆⠈⢿⣤⣀⣠⠇⡿⡞⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⡤⠤⠒⠊⠉⠉⠉⠉⠙⠉⠙⠋⠙⠛⣛⣓⣶⣶⣶⡶⠭⣛⣿⣦⠂⠻⣟⠀⢰⡿⣥⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⣠⣤⣖⣒⡊⣭⠄⠀⠀⢀⡠⠴⠒⠪⡿⠋⣹⣷⣤⡶⢷⣿⢿⡟⠋⣡⣴⢿⢿⣿⣿⣿⣦⣜⠷⢟⣁⣹⣝⣆⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⡠⣔⣯⡶⣂⠤⠚⠉⢀⣀⣤⠮⠗⠚⣋⠭⠚⢁⠤⠞⠋⣠⢾⣿⢱⢃⢟⣿⣿⠃⢸⣿⣷⣄⣀⣈⣍⠛⠮⠷⢲⠾⣴⡷⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⢀⣠⣔⠯⠓⢉⣽⠟⠋⠀⢀⣀⣠⢞⣵⡾⣠⠖⠈⠀⠀⠀⠀⠀⡠⣺⣵⢫⣻⠇⡼⢸⣇⢻⠀⡼⢤⠈⠑⠃⡜⠀⠀⠀⠉⠉⠉⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⢀⣤⠾⠛⠉⠀⠀⢐⣫⠴⠚⠉⠉⢉⣟⡵⠋⠞⠀⠀⠀⠀⠀⠀⢀⣠⣴⡫⡻⣣⡸⠙⠀⢻⢸⡗⢏⡾⠁⢘⠀⡀⣴⠃⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠈⠉⠀⠀⠀⠀⠴⠚⠉⠀⠀⠀⢀⡴⠋⠋⠀⠀⠀⠀⠀⣀⣠⢴⠖⠋⣴⣿⣯⢞⡽⣣⠇⡰⠏⣸⡷⠋⠀⠀⢨⡴⣩⠇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⠔⠋⠀⠀⠀⣀⣤⠶⢝⡲⣿⠟⢁⣠⣾⠟⠁⡀⠞⠁⡡⢊⣅⣼⣿⠃⠀⠀⠀⠈⡇⡏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣜⣁⠤⠴⠒⠋⠉⠁⣠⢔⣫⡾⠽⣾⡿⢋⡀⠀⠀⢉⡴⠊⠠⣨⣾⣎⢾⣝⠀⠀⢀⢀⣷⡇⠀⠀⠀⠀⢠⡇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠠⠞⠉⠠⣦⠀⣀⣤⠶⡟⣛⢩⡁⢀⣾⣏⣞⣾⣮⢴⣖⣋⠀⠴⠾⠼⠞⠁⣸⣉⣷⣴⣰⣸⣻⡇⠀⠀⡠⣤⣻⠁⣴⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀   ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠟⢰⠀⢀⣄⠧⢿⣞⡧⣿⠿⠿⠓⢝⠥⠭⠭⠭⠭⠭⠍⢔⡲⣶⣺⠫⠥⠤⢚⣛⡩⠧⢛⣒⢝⣫⡷⢆⣁⣄⠀⠀⠀⡀⣠⠀⠀⠀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⡠⢜⣒⡽⢺⣛⡽⠵⠛⠛⠉⠉⠋⠉⠀⠀⠀⠀⠀⠀⠀⠈⠀⠸⠇⠁⠉⠉⠉⠉⠚⠛⠵⢴⠹⣇⢍⣒⡢⠾⣢⢤⣀⠽⡿⣶⡤⣀⠀⠀⠀⠀⠀  ]],
[[⠀⠀⠀⠀⠀⠀⠀⢀⡠⢖⠫⢕⡺⠝⠚⠉⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠉⠈⠀⠀⠉⠉⠒⠭⣚⠽⣲⣤⣙⢦⡍⠒⠤⡀⠀  ]],
[[⠀⠀⠀⠀⢀⡤⣺⢕⣠⡿⠏⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠑⠢⣉⠚⢕⡦⣀⠀⠀⠀  ]],
[[⠀⠀⠀⠐⠁⠈⠀⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠑⠆⠉⠪⠳⠄⠀  ]],
}

-- "Projects" only with the setting folders.projects (~/.config/shiori-shell/settings.json)
local projects = require("shiori.settings").folder("projects")
dashboard.section.buttons.val = {
	dashboard.button("y", "󰍉  Browse files", ":Yazi<CR>"),
  dashboard.button("m", "  Keymaps", ":e ~/.config/nvim/KEYMAPS.md<CR>"),
  dashboard.button("r", "  Recent", ":Telescope oldfiles<CR>"),
	dashboard.button("q", "󰅙  Quit", ":q!<CR>"),
}
if projects ~= "" then
  -- (a nil inside the table above would cut the list off at that point)
  table.insert(dashboard.section.buttons.val, 3, dashboard.button("p", "  Projects", ":Telescope find_files cwd=" .. vim.fn.fnameescape(projects) .. "<cr>"))
end
-- "Project notes" before "Quit", only with the setting nvim.projectNotes (shiori/project_notes.lua)
if require("shiori.project_notes").enabled() then
  table.insert(dashboard.section.buttons.val, #dashboard.section.buttons.val,
    dashboard.button("s", "󰐕  Project notes", "<cmd>ProjectNotes<cr>"))
end

-- Your own entries, before "Quit": "nvim": { "dashboard": [ { "key", "label", "icon", "open", "project" } ] }
-- in ~/.config/shiori-shell/settings.json. "open" = a file, "project" = a folder: nvim changes into it and,
-- inside tmux, the project layout (Claude + terminal) opens there, also for a file outside the project
-- (e.g. a to-do note of the project in your notes).
local settings = require("shiori.settings")
local entries = settings.nvim("dashboard")
local taken = {}
for _, b in ipairs(dashboard.section.buttons.val) do
  taken[b.opts.shortcut] = true
end
for _, e in ipairs(type(entries) == "table" and entries or {}) do
  local key, label = e.key, e.label
  local file, project = settings.expand(e.open), settings.expand(e.project)
  if type(key) == "string" and key ~= "" and not taken[key] and type(label) == "string" and (file ~= "" or project ~= "") then
    taken[key] = true
    local icon = type(e.icon) == "string" and e.icon ~= "" and e.icon or ""
    local function run()
      if project ~= "" then
        vim.cmd.cd(vim.fn.fnameescape(project))
      end
      vim.cmd.edit(vim.fn.fnameescape(file ~= "" and file or project))
      if project ~= "" then
        require("shiori.project_layout").open(project)
      end
    end
    local button = dashboard.button(key, icon .. "  " .. label)
    button.on_press = run
    button.opts.keymap = { "n", key, run, { noremap = true, silent = true, nowait = true } }
    table.insert(dashboard.section.buttons.val, #dashboard.section.buttons.val, button)
  else
    vim.notify("dashboard: entry skipped (needs key, label and open or project; key not taken): "
      .. vim.inspect(e), vim.log.levels.WARN)
  end
end

  alpha.setup(dashboard.opts)
end,
}
