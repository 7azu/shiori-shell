-- Hyprland for the login screen of shiori-shell (greetd runs it as the user "greeter", see session.sh).
-- Nothing but a surface for Quickshell: no keybindings, no windows, no animations.
--
-- Keyboard layout and monitor arrangement come from the copy that sync.sh keeps of whoever logged in last
-- (plain "key=value" and "|"-separated lines, read as data: these files belong to that user, this one
-- to root). Without a copy: the keyboard layout of the console, every monitor in its preferred mode.

local look = os.getenv("SHIORI_GREETER_LOOK") or ""
local here = os.getenv("SHIORI_GREETER_DIR") or ""

local function lines(path)
  local out = {}
  local f = io.open(path, "r")
  if not f then return out end
  for line in f:lines() do out[#out + 1] = line end
  f:close()
  return out
end

-- key=value lines, values may be quoted (as in /etc/vconsole.conf)
local function pairs_of(path)
  local out = {}
  for _, line in ipairs(lines(path)) do
    local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
    if key then out[key] = value:gsub('^"(.*)"$', "%1") end
  end
  return out
end

-- only what an XKB name can contain
local function xkb(value)
  if value and value:match("^[%w_,:%-%+%(%)%.]*$") then return value end
  return ""
end

-- ┌────────────────────────────────────────────────────────────┐
-- │  KEYBOARD                                                  │
-- └────────────────────────────────────────────────────────────┘
-- The password has to be typed in the layout its owner is used to
local kb = pairs_of(look .. "/keyboard")
if not kb.layout or kb.layout == "" then
  local vc = pairs_of("/etc/vconsole.conf")
  kb = { layout = vc.XKBLAYOUT, variant = vc.XKBVARIANT, options = vc.XKBOPTIONS }
end
-- "custom:" options live in the user's own ~/.config/xkb, which this session does not have: with one of
-- them the whole keymap would fail to compile
local options = {}
for option in xkb(kb.options):gmatch("[^,]+") do
  if not option:match("^custom:") then options[#options + 1] = option end
end

hl.config({
  input = {
    kb_layout  = xkb(kb.layout) ~= "" and xkb(kb.layout) or "us",
    kb_variant = xkb(kb.variant),
    kb_options = table.concat(options, ","),
  },
  misc = {
    disable_hyprland_logo    = true,
    disable_splash_rendering = true,
    force_default_wallpaper  = 0,
    background_color         = 0x000000,
  },
  animations = { enabled = false },
  -- nothing here needs X11
  xwayland = { enabled = false },
  ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- ┌────────────────────────────────────────────────────────────┐
-- │  MONITORS                                                  │
-- └────────────────────────────────────────────────────────────┘
-- The same places, scale and rotation as in the session, but every monitor in the mode of the CONSOLE:
-- the console shows for a moment before and after this screen, and every change of mode in between
-- costs time. A DisplayPort monitor that goes from 60 to 240 Hz even drops its link for seconds.
-- The console runs each monitor in its preferred mode, unless the kernel command line says otherwise
-- (video=DP-2:2560x1440@240); then that mode is taken here, too.
local console_mode = {}
for _, line in ipairs(lines("/proc/cmdline")) do
  for name, mode in line:gmatch("video=([%w%-]+):(%d+x%d+@%d+)") do console_mode[name] = mode end
end

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
local placed = {}
for _, line in ipairs(lines(look .. "/monitors")) do
  local name, position, scale, transform =
    line:match("^([%w%-_%.]+)|%d+x%d+@[%d%.]+|(%-?%d+x%-?%d+)|([%d%.]+)|(%d)$")
  if name then
    placed[name] = true
    hl.monitor({
      output = name, mode = console_mode[name] or "preferred", position = position,
      scale = tonumber(scale), transform = tonumber(transform),
    })
  end
end
-- a monitor the copy does not know keeps its automatic place
for name, mode in pairs(console_mode) do
  if not placed[name] then hl.monitor({ output = name, mode = mode, position = "auto", scale = "auto" }) end
end

hl.on("hyprland.start", function()
  hl.exec_cmd(here .. "/run.sh")
end)
