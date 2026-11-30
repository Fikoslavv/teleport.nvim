# 🌌 Teleport.nvim
_Easily jump to any character_ 

![teleport_demo](https://github.com/user-attachments/assets/6294df45-c2b3-4490-8884-f1ac8c9abeb8)


# TL;DR:
By pressing `t` + `character`, all the matching characters from the cursor's position till the last visible line will be highlighted with a `teleport character`, meaning that pressing this new character will jump to that position.

Same applies for `T` (backwards).

# Example
Lets say your cursor is here `_`, and you press `tc` to highlight all the `c` characters starting from this line. 
You could then easily jump to any highlighted character by pressing the highlighted key.
Same thing could be accomplished backwards by pressing `T{char}`.
(pressing `qq` will turn the highlights off)

# Usage:
1. In this v0, you'll just need to install the plugin and then call the setup function.

```lua
require("teleport"):setup()
```

# Config

This config will be applied automatically if setup is called with no config or if partial config is supplied.

```lua
{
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
        -- 'default' assigns labels from the top to the current line
        -- 'mirror' assigns labels from current line to the top line
        teleport_backwards = 'default',
        teleport_instantly_if_single = true,
    },
}

```

> [!CAUTION]
> The modes of keymaps are customisable but the support for that has not been added yet and therefore should be left at its default for now!

---

# Whats next:
- Support more than just normal modes in mappings
- Change highlights colors dynamically
- Currently there are 55 possible highlights, meaning that jumping to a character that appears more than 55 times will not be possible unless you come closer to it.
  Will work on this to support infinite highlights
- If there's only one occurence, we could jump straight to it
