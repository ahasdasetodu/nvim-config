local gh = require 'config.pack'

-- Live markdown preview in the browser, including LaTeX and images.
-- The build step is in config/pack.lua and needs node.
-- Keep the preview open when switching to another buffer.
vim.g.mkdp_auto_close = 0

vim.pack.add { gh 'iamcco/markdown-preview.nvim' }

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Markdown preview keymap',
  group = vim.api.nvim_create_augroup('markdown-preview-keymap', { clear = true }),
  pattern = 'markdown',
  callback = function(ev)
    vim.keymap.set('n', '<leader>mp', '<cmd>MarkdownPreviewToggle<cr>', { buffer = ev.buf, desc = '[M]arkdown [p]review' })
  end,
})
