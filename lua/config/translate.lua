local M = {}

local ns = vim.api.nvim_create_namespace("user_translate")

function M.translate(text, row, col)
  if text == "" then
    vim.notify("Translate: nothing to translate", vim.log.levels.WARN)
    return
  end

  local buf = vim.api.nvim_get_current_buf()

  vim.system({
    "curl",
    "-s",
    "--connect-timeout",
    "5",
    "--max-time",
    "15",
    "--retry",
    "2",
    "--retry-delay",
    "1",
    "-G",
    "https://translate.googleapis.com/translate_a/single",
    "--data-urlencode",
    "client=gtx",
    "--data-urlencode",
    "sl=auto",
    "--data-urlencode",
    "tl=" .. (text:find("[\224-\233][\128-\191][\128-\191]") and "en" or "zh"),
    "--data-urlencode",
    "dt=t",
    "--data-urlencode",
    "q=" .. text,
  }, { text = true }, function(obj)
    vim.schedule(function()
      if obj.code ~= 0 then
        vim.notify("Translate: curl failed (code " .. obj.code .. ")", vim.log.levels.ERROR)
        return
      end
      local ok, data = pcall(vim.json.decode, obj.stdout)
      if not ok or type(data[1]) ~= "table" then
        vim.notify("Translate: failed to parse response", vim.log.levels.ERROR)
        return
      end
      row = math.min(math.max(row, 0), vim.api.nvim_buf_line_count(buf) - 1)
      local pad = (" "):rep(
        vim.fn.strdisplaywidth(vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]:sub(1, math.max(col - 1, 0)))
      )
      local virt = {}
      for _, line in
        ipairs(vim.split(
          table.concat(vim.tbl_map(function(seg)
            return seg[1]
          end, data[1])),
          "\n"
        ))
      do
        table.insert(virt, { { pad .. line, "Comment" } })
      end
      vim.api.nvim_buf_set_extmark(buf, ns, row, 0, { virt_lines = virt, virt_lines_above = true })
    end)
  end)
end

function M.clear()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  end
end

function M.setup()
  vim.api.nvim_create_user_command("TranslateClear", function()
    M.clear()
  end, { desc = "Clear translation virtual lines" })

  vim.api.nvim_create_user_command("Translate", function(args)
    local text
    local row = vim.fn.line(".") - 1
    local col = vim.fn.col(".")
    if args.args ~= "" then
      text = args.args
    elseif args.range ~= 0 then
      local s = vim.fn.getpos("'<")
      local e = vim.fn.getpos("'>")
      local lines = vim.api.nvim_buf_get_lines(0, args.line1 - 1, args.line2, false)
      if s[2] == args.line1 and e[2] == args.line2 and vim.fn.visualmode() == "v" then
        lines[#lines] = lines[#lines]:sub(1, e[3])
        lines[1] = lines[1]:sub(s[3])
        col = s[3]
      end
      text = table.concat(lines, "\n")
      row = args.line1 - 1
    else
      text = vim.fn.expand("<cword>")
      col = vim.fn.matchstrpos(vim.fn.getline("."), "\\<" .. vim.fn.escape(text, "\\"))[2] + 1
    end
    M.translate(text, row, col)
  end, { nargs = "?", range = true, desc = "Translate selection/word to Chinese or English" })
end

return M
