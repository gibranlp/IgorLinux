hl.config({
    dwindle = { preserve_split = true, smart_resizing = true },
    master = { new_status = "slave", mfact = 0.5, orientation = "left" },
    -- Without this, fullscreening any window (a game, a video) drops every pinned
    -- window's pin -- the exact "picture-in-picture over a fullscreen game" case
    -- Super+Shift+Space (window-pin-toggle) exists for. This keeps pinned windows
    -- pinned through a fullscreen event instead of silently un-pinning them.
    binds = { allow_pin_fullscreen = true },
})

-- En pantallas pequeñas cada ventana nueva de Scrolling ocupa todo el ancho; en las demás, la mitad.
-- Solo cuenta al abrir la ventana, así que se respeta lo que se redimensione a mano.
local scrollingWidth = 0.5
local function fitScrollingWidth()
    local monitor = hl.get_active_monitor()
    -- Un ancho distinto al último puesto aquí es una preferencia personal.
    if not monitor or hl.get_config("scrolling.column_width") ~= scrollingWidth then return end
    local pixels = monitor.transform % 2 == 1 and monitor.height or monitor.width
    local width = pixels / monitor.scale < 1600 and 1.0 or 0.5
    if width ~= scrollingWidth then
        scrollingWidth = width
        hl.config({ scrolling = { column_width = width } })
    end
end
for _, event in ipairs({ "hyprland.start", "config.reloaded", "monitor.focused", "monitor.layout_changed" }) do
    hl.on(event, fitScrollingWidth)
end
