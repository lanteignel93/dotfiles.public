-- If LuaRocks is installed, make sure that packages installed through it are
-- found (e.g. lgi). If LuaRocks is not installed, do nothing.
pcall(require, "luarocks.loader")

-- Standard awesome library
local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")
-- https://github.com/Elv13/collision
require("collision")()
-- Widget and layout library
local wibox = require("wibox")
-- Theme handling library
local beautiful = require("beautiful")
-- Notification library
local naughty = require("naughty")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")

-- {{{ Memory: make freed image memory go back to the OS
-- awesome draws every notification icon, wallpaper and client icon as a cairo
-- surface. Freed surfaces were never returned: glibc raises its mmap threshold
-- after the first large free, so later surfaces came from the heap and stayed
-- there. Each burst became a permanent floor and RSS crept to ~4.7 GB in 4 days
-- (measured 2026-09-18: 40 notifications took RSS 141 -> 467 MB, and a full GC
-- only got it back to 380 MB; with the threshold pinned, 45 -> 370 -> 49 MB).
-- glibc reads MALLOC_MMAP_THRESHOLD_ once, at exec, and gdm launches awesome
-- directly, so set it and re-exec once. Then drop it from our environment:
-- everything spawned from here inherits it, and a fixed threshold slows
-- programs that churn big buffers (numpy temporaries).
do
    local GLib = require("lgi").GLib
    if GLib.getenv("MALLOC_MMAP_THRESHOLD_") then
        GLib.unsetenv("MALLOC_MMAP_THRESHOLD_")
        GLib.unsetenv("AWESOME_MALLOC_REEXEC")
    elseif GLib.getenv("AWESOME_MALLOC_REEXEC") then
        -- We already re-exec'd and it didn't stick: give up rather than loop.
        GLib.unsetenv("AWESOME_MALLOC_REEXEC")
    else
        GLib.setenv("MALLOC_MMAP_THRESHOLD_", "131072", true)
        GLib.setenv("AWESOME_MALLOC_REEXEC", "1", true)
        gears.timer.delayed_call(awesome.restart)
    end
end
-- }}}
-- Enable hotkeys help widget for VIM and other apps
-- when client with a matching name is opened:
require("awful.hotkeys_popup.keys")

-- Load Debian menu entries
local debian = require("debian.menu")
local has_fdo, freedesktop = pcall(require, "freedesktop")

-- Load the widget.
local screenshot = require("screenshot")

-- {{{ Error handling
-- Check if awesome encountered an error during startup and fell back to
-- another config (This code will only ever execute for the fallback config)
if awesome.startup_errors then
    naughty.notify({
        preset = naughty.config.presets.critical,
        title = "Oops, there were errors during startup!",
        text = awesome.startup_errors,
    })
end

-- Handle runtime errors after startup
do
    local in_error = false
    awesome.connect_signal("debug::error", function(err)
        -- Make sure we don't go into an endless error loop
        if in_error then
            return
        end
        in_error = true

        naughty.notify({
            preset = naughty.config.presets.critical,
            title = "Oops, an error happened!",
            text = tostring(err),
        })
        in_error = false
    end)
end
-- }}}

-- {{{ Variable definitions
-- Themes define colours, icons, font and wallpapers.
local theme_path = gears.filesystem.get_configuration_dir() .. "themes/"
beautiful.init(theme_path .. "gruvbox/theme.lua")

-- This is used later as the default terminal and editor to run.
-- terminal = "alacritty"
terminal = "/home/laurent/.local/kitty.app/bin/kitty"
editor = os.getenv("nvim") or "editor"
editor_cmd = terminal .. " -e " .. editor

-- Default modkey.
-- Usually, Mod4 is the key with a logo between Control and Alt.
-- If you do not like this or do not have such a key,
-- I suggest you to remap Mod4 to another key using xmodmap or other tools.
-- However, you can use another modifier like Mod1, but it may interact with others.
modkey = "Mod4"

-- Table of layouts to cover with awful.layout.inc, order matters.
awful.layout.layouts = {
    -- awful.layout.suit.floating,
    awful.layout.suit.tile,
    -- awful.layout.suit.tile.left,
    awful.layout.suit.tile.bottom,
    -- awful.layout.suit.tile.top,
    -- awful.layout.suit.fair,
    -- awful.layout.suit.fair.horizontal,
    -- awful.layout.suit.spiral,
    -- awful.layout.suit.spiral.dwindle,
    -- awful.layout.suit.max,
    -- awful.layout.suit.max.fullscreen,
    -- awful.layout.suit.magnifier,
    -- awful.layout.suit.corner.nw,
    -- awful.layout.suit.corner.ne,
    -- awful.layout.suit.corner.sw,
    -- awful.layout.suit.corner.se,
}
-- }}}

-- {{{ Menu
-- Create a launcher widget and a main menu
myawesomemenu = {
    {
        "hotkeys",
        function()
            hotkeys_popup.show_help(nil, awful.screen.focused())
        end,
    },
    { "manual",      terminal .. " -e man awesome" },
    { "edit config", editor_cmd .. " " .. awesome.conffile },
    { "restart",     awesome.restart },
    {
        "quit",
        function()
            awesome.quit()
        end,
    },
}

local menu_awesome = { "awesome", myawesomemenu, beautiful.awesome_icon }
local menu_terminal = { "open terminal", terminal }

if has_fdo then
    mymainmenu = freedesktop.menu.build({
        before = { menu_awesome },
        after = { menu_terminal },
    })
else
    mymainmenu = awful.menu({
        items = {
            menu_awesome,
            { "Debian", debian.menu.Debian_menu.Debian },
            menu_terminal,
        },
    })
end

-- mylauncher = awful.widget.launcher({ image = beautiful.awesome_icon, menu = mymainmenu })

-- Menubar configuration
menubar.utils.terminal = terminal -- Set the terminal for applications that require it
-- }}}

-- awful.keyboard.append_global_keybinds({
--     -- Configure the hotkeys.
--     awful.key({}, "Print", scrot_full, { description = "Take a screenshot of entire screen", group = "screenshot" }),
--     awful.key(
--         { modkey },
--         "Print",
--         scrot_selection,
--         { description = "Take a screenshot of selection", group = "screenshot" }
--     ),
--     awful.key(
--         { "Shift" },
--         "Print",
--         scrot_window,
--         { description = "Take a screenshot of focused window", group = "screenshot" }
--     ),
--     awful.key({ "Ctrl" }, "Print", scrot_delay, { description = "Take a screenshot of delay", group = "screenshot" }),
-- })
-- -- Keyboard map indicator and switcher
-- mykeyboardlayout = awful.widget.keyboardlayout()
--
-- -- {{{ Wibar
-- -- Create a textclock widget
-- mytextclock = wibox.widget.textclock()
--
-- -- Create a wibox for each screen and add it
-- local taglist_buttons = gears.table.join(
--     awful.button({}, 1, function(t)
--         t:view_only()
--     end),
--     awful.button({ modkey }, 1, function(t)
--         if client.focus then
--             client.focus:move_to_tag(t)
--         end
--     end),
--     awful.button({}, 3, awful.tag.viewtoggle),
--     awful.button({ modkey }, 3, function(t)
--         if client.focus then
--             client.focus:toggle_tag(t)
--         end
--     end),
--     awful.button({}, 4, function(t)
--         awful.tag.viewnext(t.screen)
--     end),
--     awful.button({}, 5, function(t)
--         awful.tag.viewprev(t.screen)
--     end)
-- )
--
-- local tasklist_buttons = gears.table.join(
--     awful.button({}, 1, function(c)
--         if c == client.focus then
--             c.minimized = true
--         else
--             c:emit_signal("request::activate", "tasklist", { raise = true })
--         end
--     end),
--     awful.button({}, 3, function()
--         awful.menu.client_list({ theme = { width = 250 } })
--     end),
--     awful.button({}, 4, function()
--         awful.client.focus.byidx(1)
--     end),
--     awful.button({}, 5, function()
--         awful.client.focus.byidx(-1)
--     end)
-- )
--
local function set_wallpaper(s)
    -- Wallpaper
    if beautiful.wallpaper then
        local wallpaper = beautiful.wallpaper
        -- If wallpaper is a function, call it with the screen
        if type(wallpaper) == "function" then
            wallpaper = wallpaper(s)
        end
        gears.wallpaper.maximized(wallpaper, s, true)
    end
    -- Release the cairo surface immediately so it doesn't accumulate on property::geometry (wallpaper leak fix)
    collectgarbage("collect")
end

-- Re-set wallpaper when a screen's geometry changes (e.g. different resolution)
screen.connect_signal("property::geometry", set_wallpaper)

awful.screen.connect_for_each_screen(function(s)
    -- Wallpaper
    set_wallpaper(s)

    -- Each screen has its own tag table.
    if s.geometry.width >= s.geometry.height then
        awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }, s, awful.layout.layouts[1])
    else
        awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }, s, awful.layout.layouts[2])
    end

    -- -- Create a promptbox for each screen
    -- s.mypromptbox = awful.widget.prompt()
    -- -- Create an imagebox widget which will contain an icon indicating which layout we're using.
    -- -- We need one layoutbox per screen.
    -- s.mylayoutbox = awful.widget.layoutbox(s)
    -- s.mylayoutbox:buttons(gears.table.join(
    --     awful.button({}, 1, function()
    --         awful.layout.inc(1)
    --     end),
    --     awful.button({}, 3, function()
    --         awful.layout.inc(-1)
    --     end),
    --     awful.button({}, 4, function()
    --         awful.layout.inc(1)
    --     end),
    --     awful.button({}, 5, function()
    --         awful.layout.inc(-1)
    --     end)
    -- ))
    -- -- Create a taglist widget
    -- s.mytaglist = awful.widget.taglist({
    --     screen = s,
    --     filter = awful.widget.taglist.filter.all,
    --     buttons = taglist_buttons,
    -- })
    --
    -- -- Create a tasklist widget
    -- s.mytasklist = awful.widget.tasklist({
    --     screen = s,
    --     filter = awful.widget.tasklist.filter.currenttags,
    --     buttons = tasklist_buttons,
    -- })
    --
    -- -- Create the wibox
    -- s.mywibox = awful.wibar({ position = "top", screen = s })
    --
    -- -- Add widgets to the wibox
    -- s.mywibox:setup({
    --     layout = wibox.layout.align.horizontal,
    --     { -- Left widgets
    --         layout = wibox.layout.fixed.horizontal,
    --         mylauncher,
    --         s.mytaglist,
    --         s.mypromptbox,
    --     },
    --     s.mytasklist, -- Middle widget
    --     {       -- Right widgets
    --         layout = wibox.layout.fixed.horizontal,
    --         mykeyboardlayout,
    --         wibox.widget.systray(),
    --         mytextclock,
    --         s.mylayoutbox,
    --     },
    -- })
end)
-- }}}

-- {{{ Mouse bindings
root.buttons(gears.table.join(
    awful.button({}, 3, function()
        mymainmenu:toggle()
    end),
    awful.button({}, 4, awful.tag.viewnext),
    awful.button({}, 5, awful.tag.viewprev)
))
-- }}}

-- {{{ Key bindings
globalkeys = gears.table.join(
    awful.key({ modkey }, "s", hotkeys_popup.show_help, { description = "show help", group = "awesome" }),
    -- awful.key({ modkey }, "Left", awful.tag.viewprev, { description = "view previous", group = "tag" }),
    -- awful.key({ modkey }, "Right", awful.tag.viewnext, { description = "view next", group = "tag" }),
    awful.key({ modkey }, "Escape", awful.tag.history.restore, { description = "go back", group = "tag" }),
    awful.key({ modkey }, "j", function()
        awful.client.focus.byidx(1)
    end, { description = "focus next by index", group = "client" }),
    awful.key({ modkey }, "k", function()
        awful.client.focus.byidx(-1)
    end, { description = "focus previous by index", group = "client" }),
    awful.key({ modkey }, "w", function()
        mymainmenu:show()
    end, { description = "show main menu", group = "awesome" }),

    -- Layout manipulation
    awful.key({ modkey, "Shift" }, "j", function()
        awful.client.swap.byidx(1)
    end, { description = "swap with next client by index", group = "client" }),
    awful.key({ modkey, "Shift" }, "k", function()
        awful.client.swap.byidx(-1)
    end, { description = "swap with previous client by index", group = "client" }),
    awful.key({ modkey, "Control" }, "j", function()
        awful.screen.focus_relative(1)
    end, { description = "focus the next screen", group = "screen" }),
    awful.key({ modkey, "Control" }, "k", function()
        awful.screen.focus_relative(-1)
    end, { description = "focus the previous screen", group = "screen" }),
    awful.key({ modkey }, "u", awful.client.urgent.jumpto, { description = "jump to urgent client", group = "client" }),
    awful.key({ modkey }, "Tab", function()
        awful.client.focus.history.previous()
        if client.focus then
            client.focus:raise()
        end
    end, { description = "go back", group = "client" }),

    -- Standard program
    awful.key({ modkey }, "Return", function()
        awful.spawn(terminal)
    end, { description = "open a terminal", group = "launcher" }),
    awful.key({ modkey, "Control" }, "r", awesome.restart, { description = "reload awesome", group = "awesome" }),
    awful.key({ modkey, "Shift" }, "q", awesome.quit, { description = "quit awesome", group = "awesome" }),
    awful.key({ modkey }, "l", function()
        awful.tag.incmwfact(0.05)
    end, { description = "increase master width factor", group = "layout" }),
    awful.key({ modkey }, "h", function()
        awful.tag.incmwfact(-0.05)
    end, { description = "decrease master width factor", group = "layout" }),
    awful.key({ modkey, "Shift" }, "h", function()
        awful.tag.incnmaster(1, nil, true)
    end, { description = "increase the number of master clients", group = "layout" }),
    awful.key({ modkey, "Shift" }, "l", function()
        awful.tag.incnmaster(-1, nil, true)
    end, { description = "decrease the number of master clients", group = "layout" }),
    awful.key({ modkey, "Control" }, "h", function()
        awful.tag.incncol(1, nil, true)
    end, { description = "increase the number of columns", group = "layout" }),
    awful.key({ modkey, "Control" }, "l", function()
        awful.tag.incncol(-1, nil, true)
    end, { description = "decrease the number of columns", group = "layout" }),
    awful.key({ modkey }, "space", function()
        awful.layout.inc(1)
    end, { description = "select next", group = "layout" }),
    awful.key({ modkey, "Shift" }, "space", function()
        awful.layout.inc(-1)
    end, { description = "select previous", group = "layout" }),

    awful.key({ modkey, "Control" }, "n", function()
        local c = awful.client.restore()
        -- Focus restored client
        if c then
            c:emit_signal("request::activate", "key.unminimize", { raise = true })
        end
    end, { description = "restore minimized", group = "client" }),

    -- Prompt
    awful.key({ modkey }, "r", function()
        awful.util.spawn("dmenu_run")
    end, { description = "run dmenu", group = "launcher" }),

    -- Application
    awful.key({ modkey }, "b", function()
        awful.util.spawn("firefox")
    end, { description = "firefox", group = "Application" }),

    awful.key({ modkey }, "o", function()
        awful.util.spawn("obsidian")
    end, { description = "obsidian", group = "Application" }),

    -- awful.key({ modkey }, "x", function()
    --     awful.prompt.run({
    --         prompt = "Run Lua code: ",
    --         textbox = awful.screen.focused().mypromptbox.widget,
    --         exe_callback = awful.util.eval,
    --         history_path = awful.util.get_cache_dir() .. "/history_eval",
    --     })
    -- end, { description = "lua execute prompt", group = "awesome" }),
    -- Menubar
    awful.key({ modkey }, "p", function()
        menubar.show()
    end, { description = "show the menubar", group = "launcher" }),
    awful.key({}, "Print", function()
        awful.util.spawn_with_shell(
            "gnome-screenshot -acf /tmp/my-screenshot && cat /tmp/my-screenshot | xclip -i -selection clipboard -target image/png"
        )
    end, { description = "Take a screenshot of entire screen", group = "screenshot" }),

    -- Laptop keys. On the desktop nothing sends these, so they stay inert there.
    awful.key({}, "XF86MonBrightnessUp", function()
        awful.spawn("brightnessctl -q set 5%+")
    end, { description = "brightness up", group = "laptop" }),
    awful.key({}, "XF86MonBrightnessDown", function()
        awful.spawn("brightnessctl -q --min-value=1 set 5%-")
    end, { description = "brightness down", group = "laptop" }),
    awful.key({}, "XF86AudioRaiseVolume", function()
        awful.spawn("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+")
    end, { description = "volume up", group = "laptop" }),
    awful.key({}, "XF86AudioLowerVolume", function()
        awful.spawn("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
    end, { description = "volume down", group = "laptop" }),
    awful.key({}, "XF86AudioMute", function()
        awful.spawn("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
    end, { description = "mute", group = "laptop" }),
    awful.key({}, "XF86AudioMicMute", function()
        awful.spawn("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
    end, { description = "mic mute", group = "laptop" }),
    awful.key({}, "XF86AudioPlay", function()
        awful.spawn("playerctl play-pause")
    end, { description = "play/pause", group = "laptop" }),
    awful.key({}, "XF86AudioNext", function()
        awful.spawn("playerctl next")
    end, { description = "next track", group = "laptop" }),
    awful.key({}, "XF86AudioPrev", function()
        awful.spawn("playerctl previous")
    end, { description = "previous track", group = "laptop" }),
    -- xss-lock (started in autostart.sh) answers logind's lock signal.
    awful.key({ modkey }, "x", function()
        awful.spawn("loginctl lock-session")
    end, { description = "lock the screen", group = "awesome" })
)

clientkeys = gears.table.join(
    awful.key({ modkey }, "f", function(c)
        c.fullscreen = not c.fullscreen
        c:raise()
    end, { description = "toggle fullscreen", group = "client" }),
    awful.key({ modkey }, "q", function(c)
        c:kill()
    end, { description = "close", group = "client" }),
    awful.key(
        { modkey, "Control" },
        "space",
        awful.client.floating.toggle,
        { description = "toggle floating", group = "client" }
    ),
    awful.key({ modkey, "Control" }, "Return", function(c)
        c:swap(awful.client.getmaster())
    end, { description = "move to master", group = "client" }),
    awful.key({ modkey }, "o", function(c)
        c:move_to_screen()
    end, { description = "move to screen", group = "client" }),
    awful.key({ modkey }, "t", function(c)
        c.ontop = not c.ontop
    end, { description = "toggle keep on top", group = "client" }),
    awful.key({ modkey }, "n", function(c)
        -- The client currently has the input focus, so it cannot be
        -- minimized, since minimized clients can't have the focus.
        c.minimized = true
    end, { description = "minimize", group = "client" }),
    awful.key({ modkey }, "m", function(c)
        c.maximized = not c.maximized
        c:raise()
    end, { description = "(un)maximize", group = "client" }),
    awful.key({ modkey, "Control" }, "m", function(c)
        c.maximized_vertical = not c.maximized_vertical
        c:raise()
    end, { description = "(un)maximize vertically", group = "client" }),
    awful.key({ modkey, "Shift" }, "m", function(c)
        c.maximized_horizontal = not c.maximized_horizontal
        c:raise()
    end, { description = "(un)maximize horizontally", group = "client" })
)

-- Bind all key numbers to tags.
-- Be careful: we use keycodes to make it work on any keyboard layout.
-- This should map on the top row of your keyboard, usually 1 to 9.
for i = 1, 9 do
    globalkeys = gears.table.join(
        globalkeys,
        -- View tag only.
        awful.key({ modkey }, "#" .. i + 9, function()
            local screen = awful.screen.focused()
            local tag = screen.tags[i]
            if tag then
                tag:view_only()
            end
        end, { description = "view tag #" .. i, group = "tag" }),
        -- Toggle tag display.
        awful.key({ modkey, "Control" }, "#" .. i + 9, function()
            local screen = awful.screen.focused()
            local tag = screen.tags[i]
            if tag then
                awful.tag.viewtoggle(tag)
            end
        end, { description = "toggle tag #" .. i, group = "tag" }),
        -- Move client to tag.
        awful.key({ modkey, "Shift" }, "#" .. i + 9, function()
            if client.focus then
                local tag = client.focus.screen.tags[i]
                if tag then
                    client.focus:move_to_tag(tag)
                end
            end
        end, { description = "move focused client to tag #" .. i, group = "tag" }),
        -- Toggle tag on focused client.
        awful.key({ modkey, "Control", "Shift" }, "#" .. i + 9, function()
            if client.focus then
                local tag = client.focus.screen.tags[i]
                if tag then
                    client.focus:toggle_tag(tag)
                end
            end
        end, { description = "toggle focused client on tag #" .. i, group = "tag" })
    )
end

clientbuttons = gears.table.join(
    awful.button({}, 1, function(c)
        c:emit_signal("request::activate", "mouse_click", { raise = true })
    end),
    awful.button({ modkey }, 1, function(c)
        c:emit_signal("request::activate", "mouse_click", { raise = true })
        awful.mouse.client.move(c)
    end),
    awful.button({ modkey }, 3, function(c)
        c:emit_signal("request::activate", "mouse_click", { raise = true })
        awful.mouse.client.resize(c)
    end)
)

-- Obsidian popouts on their own tags (laptop only; the desktop keeps its
-- dashboards on the portrait monitor). Built by
-- ~/Downloads/x1-setup/add_obsidian_dashboard.py:
--   tag 7  Today: Calendar over Today's Agenda, beside the daily note
--   tag 8  Stats: Calendars (the heatmaps) beside Health over Activities
--   tag 9  Currents Projects (the canvas)
-- A popout's title is the note it shows (its first pane, when Obsidian starts).
-- Each new Obsidian window is placed once by its settled title; a window that
-- shows these notes later (the main window, say) is left alone. Super+d jumps
-- to tag 7 and back.
if awesome.hostname == "laurent-x1-carbon" then
    local obsidian_homes = {
        { title = "Calendar", tag = 7 },
        { title = "Calendars", tag = 8 },
        { title = "Health", tag = 8 },
        { title = "Activities", tag = 8 },
        { title = "Currents Projects", tag = 9 },
    }
    local function obsidian_home(c)
        if not (c.class or ""):lower():find("obsidian", 1, true) then
            return nil
        end
        for _, h in ipairs(obsidian_homes) do
            if (c.name or ""):find("^" .. h.title .. " %- Personal %- Obsidian") then
                return h.tag
            end
        end
    end
    client.connect_signal("manage", function(c)
        if not (c.class or ""):lower():find("obsidian", 1, true) then
            return
        end
        -- While a vault loads, Obsidian retitles its windows several times, and
        -- every window briefly shows the same note. So wait until the title has
        -- been stable for 3 s, then place the window once by that final title.
        local settle = gears.timer({ timeout = 3, single_shot = true })
        local function title_changed()
            settle:again()
        end
        settle:connect_signal("timeout", function()
            if not c.valid then
                return
            end
            c:disconnect_signal("property::name", title_changed)
            local tag = obsidian_home(c)
            if tag and c.screen.tags[tag] then
                -- Remembered, so Super+d still knows this window when its title
                -- later shows another pane (the daily note, say).
                c.obsidian_home = tag
                c:move_to_tag(c.screen.tags[tag])
                c.maximized = true
            end
        end)
        c:connect_signal("property::name", title_changed)
        settle:start()
    end)
    -- Super+d: every dashboard window back to its tag (7, 8, 9), maximized,
    -- then show tag 7 (Today). If Obsidian isn't open, start it; the manage
    -- handler above places its popouts as they appear. Pressed on tag 7, it
    -- goes back instead.
    globalkeys = gears.table.join(
        globalkeys,
        awful.key({ modkey }, "d", function()
            local s = awful.screen.focused()
            local today = s.tags[7]
            if today and today.selected then
                awful.tag.history.restore(s)
                return
            end
            local obsidian_open = false
            for _, c in ipairs(client.get()) do
                if (c.class or ""):lower():find("obsidian", 1, true) then
                    obsidian_open = true
                end
                local tag = c.obsidian_home or obsidian_home(c)
                if tag and c.screen.tags[tag] then
                    c.obsidian_home = tag
                    c:move_to_tag(c.screen.tags[tag])
                    c.maximized = true
                end
            end
            if not obsidian_open then
                awful.spawn("obsidian")
            end
            if today then
                today:view_only()
            end
        end, { description = "Obsidian dashboards on tags 7/8/9 (starts Obsidian), show 7; again: back", group = "launcher" })
    )
end

-- Set keys
root.keys(globalkeys)
-- }}}

-- {{{ Rules
-- Rules to apply to new clients (through the "manage" signal).
awful.rules.rules = {
    -- All clients will match this rule.
    {
        rule = {},
        properties = {
            border_width = beautiful.border_width,
            border_color = beautiful.border_normal,
            focus = awful.client.focus.filter,
            raise = true,
            keys = clientkeys,
            buttons = clientbuttons,
            screen = awful.screen.preferred,
            placement = awful.placement.no_overlap + awful.placement.no_offscreen,
        },
    },

    -- Floating clients.
    {
        rule_any = {
            instance = {
                "DTA",   -- Firefox addon DownThemAll.
                "copyq", -- Includes session name in class.
                "pinentry",
            },
            class = {
                "Arandr",
                "Blueman-manager",
                "Gpick",
                "Kruler",
                "MessageWin",  -- kalarm.
                "Sxiv",
                "Tor Browser", -- Needs a fixed window size to avoid fingerprinting by screen size.
                "Wpa_gui",
                "veromix",
                "xtightvncviewer",
            },

            -- Note that the name property shown in xprop might be set slightly after creation of the client
            -- and the name shown there might not match defined rules here.
            name = {
                "Event Tester", -- xev.
            },
            role = {
                "AlarmWindow",   -- Thunderbird's calendar.
                "ConfigManager", -- Thunderbird's about:config.
                "pop-up",        -- e.g. Google Chrome's (detached) Developer Tools.
            },
        },
        properties = { floating = true },
    },

    -- Add titlebars to normal clients and dialogs
    { rule_any = { type = { "normal", "dialog" } }, properties = { titlebars_enabled = false } },

    -- Set Firefox to always map on the tag named "2" on screen 1.
    -- { rule = { class = "Firefox" },
    --   properties = { screen = 1, tag = "2" } },
}
-- }}}

-- {{{ Signals
-- Signal function to execute when a new client appears.
client.connect_signal("manage", function(c)
    -- Set the windows at the slave,
    -- i.e. put it at the end of others instead of setting it master.
    -- if not awesome.startup then awful.client.setslave(c) end

    if awesome.startup and not c.size_hints.user_position and not c.size_hints.program_position then
        -- Prevent clients from being unreachable after screen count changes.
        awful.placement.no_offscreen(c)
    end
end)

-- Add a titlebar if titlebars_enabled is set to true in the rules.
client.connect_signal("request::titlebars", function(c)
    -- buttons for the titlebar
    local buttons = gears.table.join(
        awful.button({}, 1, function()
            c:emit_signal("request::activate", "titlebar", { raise = true })
            awful.mouse.client.move(c)
        end),
        awful.button({}, 3, function()
            c:emit_signal("request::activate", "titlebar", { raise = true })
            awful.mouse.client.resize(c)
        end)
    )

    awful.titlebar(c):setup({
        { -- Left
            awful.titlebar.widget.iconwidget(c),
            buttons = buttons,
            layout = wibox.layout.fixed.horizontal,
        },
        {     -- Middle
            { -- Title
                align = "center",
                widget = awful.titlebar.widget.titlewidget(c),
            },
            buttons = buttons,
            layout = wibox.layout.flex.horizontal,
        },
        { -- Right
            awful.titlebar.widget.floatingbutton(c),
            awful.titlebar.widget.maximizedbutton(c),
            awful.titlebar.widget.stickybutton(c),
            awful.titlebar.widget.ontopbutton(c),
            awful.titlebar.widget.closebutton(c),
            layout = wibox.layout.fixed.horizontal(),
        },
        layout = wibox.layout.align.horizontal,
    })
end)

-- Enable sloppy focus, so that focus follows mouse.
-- client.connect_signal("mouse::enter", function(c)
--     c:emit_signal("request::activate", "mouse_enter", { raise = false })
-- end)

client.connect_signal("focus", function(c)
    c.border_color = beautiful.border_focus
end)
client.connect_signal("unfocus", function(c)
    c.border_color = beautiful.border_normal
end)
-- }}}
-- Gaps
beautiful.useless_gap = 10

-- Collect garbage every minute. Lua paces its GC by Lua allocations, but a
-- surface is a few hundred bytes of Lua in front of megabytes of pixels, so
-- dead surfaces piled up for a long time before a cycle ran. With the mmap
-- threshold above, collecting them hands the memory straight back to the OS.
gears.timer({ timeout = 60, autostart = true, callback = function() collectgarbage("collect") end })
-- Quitting (not restarting) ends the systemd session target autostart.sh
-- starts on the laptop, so a GNOME login afterwards starts clean. A no-op
-- where the target doesn't exist.
awesome.connect_signal("exit", function(restarting)
    if not restarting then
        os.execute("systemctl --user stop awesome-session.target 2>/dev/null")
    end
end)
-- Autostart Application (the screen layout is set per machine in autostart.sh)
awful.spawn.with_shell("/home/laurent/.config/awesome/autostart.sh")
awful.spawn.with_shell("/home/laurent/.config/polybar/launch.sh")
