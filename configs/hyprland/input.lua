hl.config({
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            tap_to_click = true,
            middle_button_emulation = true,
        },
    },
    gestures = {
        -- Igor usa seis espacios fijos; deslizar más allá del último no debe crear otro.
        workspace_swipe_create_new = false,
    },
})

-- Cuatro dedos a los lados cambian de espacio en cualquier touchpad multitáctil compatible.
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
-- Tres dedos recorren las ventanas del mismo espacio; solo actúa en el layout Scrolling.
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })

local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
for _, name in ipairs({ "mouse.lua", "mouse-cursor.lua" }) do
    local path = config_home .. "/spectrumos/" .. name
    local file = io.open(path, "r")
    if file then
        file:close()
        dofile(path)
    end
end
