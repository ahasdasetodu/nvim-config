-- Neo-tree is a Neovim plugin to browse the file system
-- https://github.com/nvim-neo-tree/neo-tree.nvim

vim.pack.add {
  { src = 'https://github.com/nvim-neo-tree/neo-tree.nvim', version = vim.version.range '*' },
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/MunifTanjim/nui.nvim',
}

vim.keymap.set('n', '\\', '<Cmd>Neotree reveal<CR>', { desc = 'NeoTree reveal', silent = true })
vim.keymap.set('n', '<leader>e','<Cmd>Neotree toggle<CR>', { desc = 'NeoTree toggle', silent = true })

require('neo-tree').setup {
  filesystem = {
    -- Rescan when files are created, deleted, or renamed outside Neovim.
    use_libuv_file_watcher = true,
    window = {
      mappings = {
        ['<leader>e'] = 'close_window',
        ['<leader>o'] = {
          function(state) require('config.open').open(state.tree:get_node().path) end,
          desc = 'open externally',
        },
      },
    },
  },
}
