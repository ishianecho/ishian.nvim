local M = {}

local function is_chinese(text)
  return text:find("[\224-\233][\128-\191][\128-\191]") ~= nil
end

local function open_float(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line))
  end
  width = math.min(math.max(width + 4, 20), math.floor(vim.o.columns * 0.8))

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "cursor",
    row = 1,
    col = 0,
    width = width,
    height = #lines,
    style = "minimal",
    border = "single",
  })

  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
    end, { buffer = buf, silent = true })
  end
end

function M.translate(text)
  if text == "" then
    vim.notify("Translate: nothing to translate", vim.log.levels.WARN)
    return
  end

  local target = is_chinese(text) and "en" or "zh"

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
      "tl=" .. target,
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
        local segments = {}
        for _, seg in ipairs(data[1]) do
          table.insert(segments, seg[1])
        end
        open_float(vim.split(table.concat(segments), "\n"))
      end)
    end)
end

function M.setup()
  vim.api.nvim_create_user_command("Translate", function(args)
    local text
    if args.args ~= "" then
      text = args.args
    elseif args.range ~= 0 then
      local s = vim.fn.getpos("'<")
      local e = vim.fn.getpos("'>")
      local lines = vim.api.nvim_buf_get_lines(0, args.line1 - 1, args.line2, false)
      if s[2] == args.line1 and e[2] == args.line2 and vim.fn.visualmode() == "v" then
        lines[#lines] = lines[#lines]:sub(1, e[3])
        lines[1] = lines[1]:sub(s[3])
      end
      text = table.concat(lines, "\n")
    else
      text = vim.fn.expand("<cword>")
    end
    M.translate(text)
  end, { nargs = "?", range = true, desc = "Translate selection/word to Chinese or English" })
end

return M
