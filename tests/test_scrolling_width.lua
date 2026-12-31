local config, handlers, monitor = {}, {}, nil

local function load()
    config, handlers = { ["scrolling.column_width"] = 0.5 }, {}
    hl = {
        config = function(value)
            if value.scrolling then config["scrolling.column_width"] = value.scrolling.column_width end
        end,
        get_config = function(key) return config[key] end,
        get_active_monitor = function() return monitor end,
        on = function(event, callback) handlers[event] = callback end,
    }
    dofile("configs/hyprland/layouts.lua")
end

local function width(value, event)
    monitor = value
    handlers[event or "monitor.focused"]()
    return config["scrolling.column_width"]
end

local small = { width = 1366, height = 768, scale = 1, transform = 0 }
local large = { width = 1920, height = 1080, scale = 1, transform = 0 }

load()
assert(width(nil, "hyprland.start") == 0.5)
assert(width(small, "config.reloaded") == 1.0)
assert(width(large) == 0.5)
assert(width(small, "monitor.layout_changed") == 1.0)
assert(width({ width = 2560, height = 1600, scale = 2, transform = 0 }) == 1.0)
assert(width({ width = 2560, height = 1440, scale = 1, transform = 1 }) == 1.0)
assert(width({ width = 3840, height = 2160, scale = 2, transform = 0 }) == 0.5)

load()
config["scrolling.column_width"] = 0.7
assert(width(small) == 0.7)
