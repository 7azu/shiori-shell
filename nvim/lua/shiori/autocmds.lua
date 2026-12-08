-- ~/.config/nvim/lua/shiori/autocmds.lua --

-- As soon as a language server attaches to a buffer
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("ShioriLspAttach", { clear = true }),
  callback = function(event)
    local buf = event.buf
    local client = vim.lsp.get_client_by_id(event.data.client_id)

    -- gd: jump to the definition (the other LSP keys like grn, gra, grr, K are built into nvim)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = buf, desc = "Go to definition" })

    -- Inlay hints: show inferred types/parameter names in gray in the code
    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = buf })
      vim.keymap.set("n", "<leader>th", function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), { bufnr = buf })
      end, { buffer = buf, desc = "Toggle inlay hints" })
    end
  end,
})

-- Files changed by another program (an agent in the next tmux pane, a sync, a script) show up right away,
-- also while this pane has no focus: one file watcher per open file reloads the buffer. Never over unsaved
-- changes of your own: such a buffer waits, and nvim asks as usual once you come back to it.
vim.o.autoread = true
do
  -- Kept across a re-source (:source this file), so old watchers are stopped instead of piling up
  local state = _G.ShioriFileWatch or { watchers = {}, timers = {} }
  _G.ShioriFileWatch = state

  local function unwatch(buf)
    local w = state.watchers[buf]
    if w then
      state.watchers[buf] = nil
      if not w:is_closing() then w:close() end
    end
  end

  local function reload(buf)
    if vim.api.nvim_buf_is_valid(buf) and not vim.bo[buf].modified then
      vim.cmd("silent! checktime " .. buf)
    end
  end

  local watch
  watch = function(buf)
    unwatch(buf)
    if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then return end
    local path = vim.api.nvim_buf_get_name(buf)
    if path == "" or vim.fn.filereadable(path) == 0 then return end
    local w = vim.uv.new_fs_event()
    if not w then return end
    state.watchers[buf] = w
    w:start(path, {}, function()
      -- One save often brings several events (write, chmod, rename): settle for 100 ms, then reload once.
      -- Watch again every time: programs that save by renaming a new file over the old one replace the
      -- watched file, and the old watcher would never fire again.
      vim.schedule(function()
        local t = state.timers[buf]
        if t then t:stop() else t = vim.uv.new_timer(); state.timers[buf] = t end
        t:start(100, 0, vim.schedule_wrap(function()
          watch(buf)
          reload(buf)
        end))
      end)
    end)
  end

  local group = vim.api.nvim_create_augroup("ShioriFileWatch", { clear = true })
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "BufFilePost" }, {
    group = group,
    callback = function(event) watch(event.buf) end,
  })
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(event)
      unwatch(event.buf)
      local t = state.timers[event.buf]
      if t then state.timers[event.buf] = nil; t:stop(); t:close() end
    end,
  })
  -- Coming back to nvim (tmux passes focus events on) or to a buffer: the usual check as a safety net
  vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, {
    group = group,
    callback = function(event) reload(event.buf) end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then watch(buf) end
  end
end

-- Shell scripts: 4 spaces (otherwise 2 globally)
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("ShioriIndent", { clear = true }),
  pattern = { "sh", "bash" },
  callback = function()
    vim.bo.shiftwidth = 4
    vim.bo.tabstop = 4
  end,
})

-- Fetch inlay hints again when the server is done indexing.
-- Otherwise nvim only asks once right at the start (answer: empty) and only shows something after the first change.
vim.api.nvim_create_autocmd("LspProgress", {
  group = vim.api.nvim_create_augroup("ShioriInlayRefresh", { clear = true }),
  pattern = "end",
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if not client then return end
    for buf in pairs(client.attached_buffers) do
      if vim.lsp.inlay_hint.is_enabled({ bufnr = buf }) then
        vim.lsp.inlay_hint.enable(false, { bufnr = buf })
        vim.lsp.inlay_hint.enable(true, { bufnr = buf })
      end
    end
  end,
})
