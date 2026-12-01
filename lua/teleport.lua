local Teleport = {}

-- Helpers
local function boolean(value) return value == 1 end

local function blink_line(line_num, callback)
    local interval = 80
    local ns_id = vim.api.nvim_create_namespace('blink_line_ns')

    vim.api.nvim_buf_add_highlight(0, ns_id, 'Visual', line_num - 1, 0, -1)

    vim.defer_fn(function()
        vim.api.nvim_buf_clear_namespace(0, ns_id, 0, -1)
        if callback then callback() end
    end, interval)
end

-- available characters for higlights replacement
local replacement_char_index = 1

-- get all existing keymaps so we can restore them later
local original_mappings = {}
local all_existing_keymaps = vim.api.nvim_get_keymap("n")

-- restores the original mappings and clears the used keymaps
local function restore_mappings()
    -- clear replacement keymaps
    for char in Teleport.config.labels:gmatch(".") do
        local success = pcall(vim.api.nvim_buf_del_keymap, 0, 'n', char)
        if not success then break end
    end

    -- restore original mappings
    for _, keymap in pairs(original_mappings) do
        vim.keymap.set('n', keymap.lhs, keymap.rhs, {
            noremap = boolean(keymap.noremap),
            silent = boolean(keymap.silent),
            buffer = keymap.buffer
        })
    end
    original_mappings = {}
end

-- store every highlighted position with the associated replacement character
local highlighted_positions = {}

-- get a character from the Teleport.config.labels string. Used to replace the highlighted characters so we can jump to them
local function get_replacement_character()
    local char = Teleport.config.labels:sub(replacement_char_index,
                                            replacement_char_index)
    if replacement_char_index > #Teleport.config.labels then
        return
    else
        replacement_char_index = replacement_char_index + 1
    end
    return char
end

-- clear the highlights and virtual text
local function clear_highlights()
    vim.api.nvim_buf_clear_namespace(0, Teleport.namespace, 0, -1)
end

local function reset_highlights()
    replacement_char_index = 1
    highlighted_positions = {}
    clear_highlights()
end

-- reset the state of the plugin
Teleport.reset_state = function()
    reset_highlights()
    restore_mappings()
end

-- highlight and replace matching characters with random unique chars
local function highlight_visible_lines(char, direction)
    local is_forwards = direction == 'forwards'
    local is_mirrored = not is_forwards and Teleport.config.modes.teleport_backwards == 'mirror'

    -- get the range of visible lines
    local current_line = vim.fn.line('.')
    local start_line = vim.fn.line("w0") - 1
    local end_line = vim.fn.line("w$") - 1

    if is_forwards then
        start_line = current_line - 1
    else
        end_line = current_line - 1
        if is_mirrored then char = char:reverse() end
    end

    local lines = vim.api.nvim_buf_get_lines(0, start_line, end_line + 1, false)
    local lines_start = 1
    local lines_end = #lines
    local lines_step = 1

    if is_mirrored then
        lines_start = lines_end
        lines_end = 1
        lines_step = -1
    end

    for row = lines_start, lines_end, lines_step do
        if -1 ~= vim.fn.foldclosed(start_line + row - 1) then continue end

        local start_pos = 1
        while true do
            local line = is_mirrored and lines[row]:reverse() or lines[row]

            local start_idx, end_idx = string.find(line, char, start_pos, true)
            if not start_idx then break end

            local replacement_char = get_replacement_character()
            if not replacement_char then return end

            start_pos = end_idx + 1
            if is_mirrored then
                start_idx = line:len() - start_idx + 1
                end_idx = line:len() - end_idx + 1
            end

            -- apply highlight
            vim.api.nvim_buf_add_highlight(0, Teleport.namespace,
                                           "CharHighlight",
                                           start_line + row - 1, start_idx - 1,
                                           end_idx)

            -- add virtual text overlay with the replacement character
            vim.api.nvim_buf_set_extmark(0, Teleport.namespace,
                                         start_line + row - 1, start_idx - 1, {
                virt_text = {{replacement_char, "CharHighlight"}},
                virt_text_pos = "overlay"
            })

            -- store the position associated with the random character
            highlighted_positions[replacement_char] = {
                start_line + row - 1, start_idx - 1
            }

            -- store the previous mapping for this character so we can restore it later
            for _, keymap in ipairs(all_existing_keymaps) do
                if keymap.lhs == replacement_char and
                    not original_mappings[keymap.lhs] then
                    original_mappings[keymap.lhs] = keymap
                end
            end

            -- create a mapping to jump to this character's position
            vim.keymap.set("n", tostring(replacement_char), function()
                Teleport.jump_to_highlight(replacement_char)
                Teleport.reset_state()
            end, {noremap = true, silent = true, buffer = 0})
        end
    end

    if Teleport.config.modes.teleport_instantly_if_single and 1 == vim.tbl_count(highlighted_positions) then
        Teleport.jump_to_highlight(Teleport.config.labels:sub(1, 1))
        Teleport.reset_state()
    end
end

-- jump to a specific highlighted position
function Teleport.jump_to_highlight(replacement_char)
    local pos = highlighted_positions[replacement_char]
    if pos then
        vim.api.nvim_win_set_cursor(0, {pos[1] + 1, pos[2]})
        blink_line(pos[1] + 1)
    end
end

function Teleport.init(direction)
    local char = vim.fn.getchar()
    if type(char) == "number" then
        char = vim.fn.nr2char(char)
        if 1 ~= replacement_char_index then reset_highlights() end
        highlight_visible_lines(char, direction)
    end
end

-- initialize namespace for highlighting
Teleport.namespace = vim.api.nvim_create_namespace("highlight_char_namespace")

Teleport.setup = function(config)
    Teleport.config = vim.tbl_deep_extend('force', vim.deepcopy(Teleport.default_config), config or {})
    config = Teleport.config
    Teleport.check_config(config)

    -- command to trigger the function
    vim.api.nvim_create_user_command("Teleport", function(args)
        Teleport.init(args.args)
    end, {nargs = "*"})
    vim.api.nvim_create_user_command("TeleportExit",
                                     function() Teleport.reset_state() end,
                                     {nargs = "*"})

    -- create highlight group
    -- TODO: dynamicaly set colors
    vim.api.nvim_command('highlight CharHighlight guibg=' .. config.colors.highlights.bg .. ' guifg=' .. config.colors.highlights.fg)

    -- set keymaps
    vim.keymap.set(config.keymap.reset.mode, config.keymap.reset.key, function() Teleport.reset_state() end,
                   {noremap = true, desc = 'Teleport.nvim: cancel',})

    vim.keymap.set(config.keymap.teleport_forwards.mode, config.keymap.teleport_forwards.key, function() Teleport.init('forwards') end,
                   {noremap = false, desc = 'Teleport.nvim: teleport forwards',})
    vim.keymap.set(config.keymap.teleport_backwards.mode, config.keymap.teleport_backwards.key, function() Teleport.init('backwards') end,
                   {noremap = true, desc = 'Teleport.nvim: teleport backwards',})
end

local function check_type(value, name, type_expected, is_nil_allowed)
    local check_logic = function(value, type_expected)
        local type_actual = type(value)

        if type_actual == type(nil) and not is_nil_allowed then
            return '"' .. name .. '" was nil while nil was not allowed!'
        elseif type_actual == 'callable' and vim.is_callable(value) then
            return '"' .. name .. '" was supposed to be callable!'
        elseif type_actual ~= type_expected then
            return '"' .. name .. '" was of type "' .. type_actual .. '" while "' .. type_expected .. '" was expected!'
        else
            return true
        end
    end

    if type(type_expected) ~= 'table' then
        local result = check_logic(value, type_expected)
        if result ~= true then error(result, 4) end
    else
        local types = '{ '
        local is_ok = true
        for _, type_i in ipairs(type_expected) do
            types = types .. '"' .. type_i .. '", '
            is_ok = is_ok or true == check_logic(value, type_i)
        end

        if not is_ok then
            error('"' .. name .. '" is of type "' .. type(value) .. '" while one of ' .. types .. '} was expected!', 4)
        end
    end
end

local function check_type_error(message, level)
    error(message, level or 1)
end

local function check_enum_string(value, name, values_possible)
    local values_str = ''
    for _, value_i in pairs(values_possible) do
        if value == value_i then
            return true
        end

        values_str = values_str .. value_i .. ', '
    end

    error('"' .. name .. '" is to "' .. value .. '" while only { ' .. values_str .. ' } were allowed!', 4)
end

Teleport.check_config = function(config)
    check_type(config.keymap, 'keymap', type(Teleport.default_config.keymap), false)

    check_type(config.keymap.teleport_forwards, 'keymap.teleport_forwards', type(Teleport.default_config.keymap.teleport_forwards), false)
    check_type(config.keymap.teleport_forwards.key, 'keymap.teleport_forwards.key', type(Teleport.default_config.keymap.teleport_forwards.key), false)
    check_type(config.keymap.teleport_forwards.mode, 'keymap.teleport_forwards.mode', { 'string', 'table' }, false)

    check_type(config.keymap.teleport_backwards, 'keymap.teleport_backwards', type(Teleport.default_config.keymap.teleport_backwards), false)
    check_type(config.keymap.teleport_backwards.key, 'keymap.teleport_backwards.key', type(Teleport.default_config.keymap.teleport_backwards.key), false)
    check_type(config.keymap.teleport_backwards.mode, 'keymap.teleport_backwards.mode', { 'string', 'table' }, false)

    check_type(config.keymap.reset, 'keymap.reset', type(Teleport.default_config.keymap.reset), false)
    check_type(config.keymap.reset.key, 'keymap.reset.key', type(Teleport.default_config.keymap.reset.key), false)
    check_type(config.keymap.reset.mode, 'keymap.reset.mode', { 'string', 'table' }, false)

    check_type(config.labels, 'labels', type(Teleport.default_config.labels), false)

    check_type(config.colors, 'colors', type(Teleport.default_config.colors), false)

    check_type(config.colors.highlights, 'colors.highlights', type(Teleport.default_config.colors.highlights), false)
    check_type(config.colors.highlights.fg, 'colors.highlights.fg', type(Teleport.default_config.colors.highlights.fg), false)
    check_type(config.colors.highlights.bg, 'colors.highlights.bg', type(Teleport.default_config.colors.highlights.bg), false)

    check_type(config.modes, 'modes', type(Teleport.default_config.modes), false)

    check_type(config.modes.teleport_backwards, 'modes.teleport_backwards', type(Teleport.default_config.modes.teleport_backwards), false)
    check_enum_string(config.modes.teleport_backwards, 'modes.teleport_backwards', { 'default', 'mirror' })
    check_type(config.modes.teleport_instantly_if_single, 'modes.teleport_instantly_if_single', type(Teleport.default_config.modes.teleport_instantly_if_single), false)
end

Teleport.default_config = {
    keymap = {
        teleport_forwards = { key = 't', mode = 'n', },
        teleport_backwards = { key = 'T', mode = 'n', },
        reset = { key = 'qq', mode = 'n', },
    },
    labels = 'weasdzxcrfjklnvgbyhum12345890QWEASDZXCRFJKLNVGB6Y7UMH',
    colors = {
        highlights = { fg = '#000000', bg = '#FFD700', },
    },
    modes = {
        teleport_backwards = 'default',
        teleport_instantly_if_single = true,
    },
}

Teleport.config = nil

return {setup = Teleport.setup}
