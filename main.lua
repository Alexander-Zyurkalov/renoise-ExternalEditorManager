-- External Editor Manager Plugin for Renoise
-- Shows only open external editors and allows focusing them

local tool_name = "External Editor Manager"
local dialog = nil
local device_list = {}
local current_vb = nil
local last_update_time = nil

-- Function to collect all audio devices with open external editors
local function collect_open_external_editor_devices()
    device_list = {}

    local song = renoise.song()

    -- Iterate through all tracks
    for track_index = 1, #song.tracks do
        local track = song.tracks[track_index]

        -- Iterate through all devices in the track
        for device_index = 1, #track.devices do
            local device = track.devices[device_index]

            -- Check if device has external editor available AND visible
            if device.external_editor_available and device.external_editor_visible then
                table.insert(device_list, {
                    device = device,
                    track_index = track_index,
                    device_index = device_index,
                    track_name = track.name,
                    device_name = device.display_name
                })
            end
        end
    end
end

-- Function to focus external editor for a device and close dialog
local function focus_external_editor(device_info)
    local device = device_info.device
    if device.external_editor_available and device.external_editor_visible then
        -- Focus the external editor window
        device.external_editor_visible = false
        device.external_editor_visible = true

        -- Close the dialog after focusing
        if dialog and dialog.visible then
            dialog:close()
        end
    end
end

-- Function to create the device list view
local function create_device_list_view()
    local list_items = {}

    for i, device_info in ipairs(device_list) do
        local item_text = string.format("%d. %s - %s [OPEN]",
                i,
                device_info.track_name,
                device_info.device_name
        )
        table.insert(list_items, item_text)
    end

    if #list_items == 0 then
        return "No open external editors found"
    end

    return table.concat(list_items, "\n")
end

-- Function to update the device list view
function update_device_list_view()
    if dialog and dialog.visible and current_vb then
        collect_open_external_editor_devices()
        local list_text = create_device_list_view()
        current_vb.views.device_list.text = list_text
        current_vb.views.info_text.text = string.format("Found %d open external editor(s)", #device_list)
    end
end

-- Function to handle key presses
local function handle_key_press(dialog, key)
    local key_number = tonumber(key.name)

    if key_number and key_number >= 1 and key_number <= #device_list then
        focus_external_editor(device_list[key_number])
        return true -- Key handled
    elseif key.name == "esc" then
        dialog:close()
        return true -- Key handled
    elseif key.name == "f5" then
        update_device_list_view()
        return true -- Key handled
    end

    return false -- Key not handled
end

-- Function to create and show the dialog
local function show_external_editor_manager()
    if dialog and dialog.visible then
        dialog:show()
        return
    end

    -- Create a new ViewBuilder instance each time
    current_vb = renoise.ViewBuilder()
    local vb  = current_vb

    -- Collect open devices first
    collect_open_external_editor_devices()

    -- Create the GUI
    local content_view = current_vb:column {
        margin = 10,
        spacing = 5,

        vb:text {
            text = "External Editor Manager",
            font = "big",
            style = "strong"
        },

        vb:text {
            id = "info_text",
            text = string.format("Found %d open external editor(s)", #device_list)
        },

        vb:space { height = 10 },

        vb:text {
            text = "Press number keys (1-9) to focus external editors:",
            style = "strong"
        },

        vb:multiline_textfield {
            id = "device_list",
            width = 500,
            height = 200,
            text = create_device_list_view(),
            active = false
        },

        vb:space { height = 10 },

        vb:horizontal_aligner {
            mode = "distribute",

            vb:button {
                text = "Refresh (F5)",
                width = 100,
                notifier = function()
                    update_device_list_view()
                end
            },

            vb:button {
                text = "Close (ESC)",
                width = 100,
                notifier = function()
                    dialog:close()
                end
            }
        },

        vb:space { height = 5 },

        vb:text {
            text = "Tip: Select an editor to focus it and close this dialog"
        }
    }

    -- Create and show dialog
    dialog = renoise.app():show_custom_dialog(tool_name, content_view, handle_key_press)
end

-- Register menu entry
renoise.tool():add_menu_entry {
    name = "Main Menu:Tools:" .. tool_name,
    invoke = show_external_editor_manager
}

-- Register keybinding
renoise.tool():add_keybinding {
    name = "Global:Tools:" .. tool_name,
    invoke = show_external_editor_manager
}

-- Update device list when song changes
renoise.tool().app_new_document_observable:add_notifier(function()
    update_device_list_view()
end)

-- Update when devices are added/removed
renoise.tool().app_idle_observable:add_notifier(function()
    if dialog and dialog.visible then
        -- Check periodically for changes (throttled)
        local current_time = os.clock()
        if not last_update_time or (current_time - last_update_time) > 1.0 then
            update_device_list_view()
            last_update_time = current_time
        end
    end
end)

print("External Editor Manager plugin loaded successfully!")