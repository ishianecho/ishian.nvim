return {
  {
    "]]",
    function()
      vim.fn.search("\\<" .. vim.fn.expand("<cword>") .. "\\>", "W")
    end,
    desc = "Next Reference",
    mode = { "n", "t" },
  },
  {
    "[[",
    function()
      vim.fn.search("\\<" .. vim.fn.expand("<cword>") .. "\\>", "bW")
    end,
    desc = "Prev Reference",
    mode = { "n", "t" },
  },
  {
    "<leader>t",
    function()
      vim.cmd([[execute "normal! \<Esc>"]])
      vim.cmd("'<,'>Translate")
    end,
    desc = "Translate",
    mode = "x",
  },
}
