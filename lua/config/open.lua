-- Open files that need real pixels (images, PDFs, ...) outside Neovim.
-- On WSL they go to the default Windows app, elsewhere to `vim.ui.open`.
local M = {}

-- Images opened automatically instead of being loaded as text. SVG is left out: it is editable text.
local image_exts = { 'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp', 'ico', 'tif', 'tiff' }

-- Opened without asking. Anything else needs confirmation, because Windows runs
-- some file types (.js, .bat, .py, ...) instead of showing them.
local safe_exts = { 'svg', 'pdf', 'html', 'htm', 'txt', 'md', 'csv', 'docx', 'xlsx', 'pptx', 'mp4', 'mp3', 'wav' }
vim.list_extend(safe_exts, image_exts)

local function launch(target)
  if vim.fn.has 'wsl' == 1 then
    -- explorer.exe exits with 1 even on success, so its exit code is useless.
    local ok, err = pcall(vim.system, { 'explorer.exe', target }, { detach = true })
    if not ok then vim.notify('Could not start explorer.exe: ' .. err, vim.log.levels.ERROR) end
    return
  end
  local _, err = vim.ui.open(target)
  if err then vim.notify(err, vim.log.levels.ERROR) end
end

---@param path string
function M.open(path)
  path = vim.fn.fnamemodify(path, ':p')
  local is_dir = vim.fn.isdirectory(path) == 1
  if not is_dir and not vim.list_contains(safe_exts, vim.fn.fnamemodify(path, ':e'):lower()) then
    local question = ('Open %s in its default app? Scripts may be run.'):format(vim.fn.fnamemodify(path, ':t'))
    if vim.fn.confirm(question, '&Yes\n&No', 2) ~= 1 then return end
  end

  if vim.fn.has 'wsl' == 1 then
    local result = vim.system({ 'wslpath', '-w', path }, { text = true }):wait()
    if result.code ~= 0 then
      vim.notify('wslpath failed: ' .. result.stderr, vim.log.levels.ERROR)
      return
    end
    path = vim.trim(result.stdout)
  end
  launch(path)
end

-- Open the file or URL under the cursor. Relative paths are tried from the
-- current file's directory first, then from the working directory.
function M.open_under_cursor()
  local target = vim.fn.expand '<cfile>'
  if target:match '^https?://' then return launch(target) end
  if target ~= '' then
    for _, path in ipairs { vim.fs.joinpath(vim.fn.expand '%:p:h', target), vim.fn.expand(target) } do
      if vim.uv.fs_stat(path) then return M.open(path) end
    end
  end
  vim.notify('No file under the cursor', vim.log.levels.WARN)
end

vim.keymap.set('n', '<leader>o', M.open_under_cursor, { desc = '[O]pen file under cursor externally' })

local patterns = {}
for _, ext in ipairs(image_exts) do
  vim.list_extend(patterns, { '*.' .. ext, '*.' .. ext:upper() })
end

vim.api.nvim_create_autocmd('BufReadCmd', {
  desc = 'Open images in an external viewer',
  group = vim.api.nvim_create_augroup('open-images-externally', { clear = true }),
  pattern = patterns,
  callback = function(ev)
    local path = vim.fn.fnamemodify(ev.match, ':p')
    -- Never let a stray `:w` overwrite the image with this empty buffer.
    vim.bo[ev.buf].buftype = 'nofile'
    if vim.fn.filereadable(path) == 0 then return end

    -- Wait until `:edit` is finished, then go back to the previous buffer.
    vim.schedule(function()
      M.open(path)
      if not vim.api.nvim_buf_is_valid(ev.buf) then return end
      for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
        vim.api.nvim_win_call(win, function()
          local alt = vim.fn.bufnr '#'
          if alt > 0 and alt ~= ev.buf and vim.bo[alt].buflisted then
            vim.api.nvim_win_set_buf(win, alt)
          else
            vim.cmd.enew()
          end
        end)
      end
      if vim.api.nvim_buf_is_valid(ev.buf) then vim.api.nvim_buf_delete(ev.buf, { force = true }) end
    end)
  end,
})

return M
