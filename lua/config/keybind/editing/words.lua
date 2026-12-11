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
      local s = vim.fn.getpos("v")
      local e = vim.fn.getpos(".")
      if s[2] > e[2] or (s[2] == e[2] and s[3] > e[3]) then
        s, e = e, s
      end
      local lines = vim.api.nvim_buf_get_lines(0, s[2] - 1, e[2], false)
      lines[#lines] = lines[#lines]:sub(1, e[3])
      lines[1] = lines[1]:sub(s[3])
      vim.cmd([[execute "normal! \<Esc>"]])
      require("config.translate").translate(table.concat(lines, "\n"))
    end,
    desc = "Translate",
    mode = "x",
  },
}
