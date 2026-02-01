-- resolve.nvim plugin entry point
-- This file is automatically sourced by Neovim

-- Prevent loading the plugin twice
if vim.g.loaded_resolve then
  return
end
vim.g.loaded_resolve = true

local subcommands = {
  next = { impl = function() require("resolve").next_conflict() end },
  prev = { impl = function() require("resolve").prev_conflict() end },
  ours = { impl = function() require("resolve").choose_ours() end },
  theirs = { impl = function() require("resolve").choose_theirs() end },
  both = {
    impl = function(args)
      if args[1] == "theirs" then
        require("resolve").choose_both_reverse()
      else
        require("resolve").choose_both()
      end
    end,
    complete = function() return { "ours", "theirs" } end,
  },
  base = { impl = function() require("resolve").choose_base() end },
  none = { impl = function() require("resolve").choose_none() end },
  list = { impl = function() require("resolve").list_conflicts() end },
  detect = { impl = function() require("resolve").detect_conflicts() end },
  diff = {
    impl = function(args)
      local resolve = require("resolve")
      if #args == 0 then
        resolve.show_diff_both()
      elseif #args == 1 then
        if args[1] == "ours" then
          resolve.show_diff_ours()
        elseif args[1] == "theirs" then
          resolve.show_diff_theirs()
        else
          vim.notify("Unknown diff target: " .. args[1], vim.log.levels.ERROR)
        end
      elseif #args == 2 then
        if args[1] == "ours" and args[2] == "theirs" then
          resolve.show_diff_ours_vs_theirs()
        elseif args[1] == "theirs" and args[2] == "ours" then
          resolve.show_diff_theirs_vs_ours()
        else
          vim.notify("Invalid diff comparison: " .. args[1] .. " " .. args[2], vim.log.levels.ERROR)
        end
      else
        vim.notify("Too many arguments for diff", vim.log.levels.ERROR)
      end
    end,
    complete = function(args)
      if #args == 0 then
        return { "ours", "theirs" }
      elseif #args == 1 then
        if args[1] == "ours" then
          return { "theirs" }
        elseif args[1] == "theirs" then
          return { "ours" }
        end
      end
      return {}
    end,
  },
}

local subcommand_names = vim.tbl_keys(subcommands)
table.sort(subcommand_names)

local function complete(_, cmdline, _)
  local parts = vim.split(cmdline, "%s+", { trimempty = true })
  table.remove(parts, 1)

  if #parts == 0 then
    return subcommand_names
  end

  local subcmd = parts[1]
  local sub = subcommands[subcmd]

  if not sub then
    return vim.tbl_filter(function(name)
      return name:find("^" .. vim.pesc(subcmd))
    end, subcommand_names)
  end

  if sub.complete then
    local args = { unpack(parts, 2) }
    return sub.complete(args)
  end

  return {}
end

vim.api.nvim_create_user_command("Resolve", function(opts)
  local args = opts.fargs
  local subcmd = args[1] or "detect"
  local sub = subcommands[subcmd]

  if not sub then
    vim.notify("Unknown subcommand: " .. subcmd, vim.log.levels.ERROR)
    return
  end

  local subargs = { unpack(args, 2) }
  sub.impl(subargs)
end, {
  nargs = "*",
  complete = complete,
  desc = "Resolve merge conflicts",
})
