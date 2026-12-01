# 🌌 Teleport.nvim
_Easily jump to any character_ 

![teleport_demo](https://github.com/user-attachments/assets/6294df45-c2b3-4490-8884-f1ac8c9abeb8)


# TL;DR
By default pressing `t` + `character` highlights all visible matching characters with a `teleport character` beginning from cursor's current line.
Teleporting to a highlighted character is as easy as pressing the `teleport character`.

Same applies for `T` (backwards).

# Example
Lets say your cursor is here `_`, and you press `tc` to highlight all the `c` characters starting from this line. 
You could then easily jump to any highlighted character by pressing the highlighted key.
Same thing could be accomplished backwards by pressing `T{char}`.

> [!TIP]
> Pressing `qq` (by default) will cancel teleportation and reset the highlights.

# Usage:
1. In this v0, you'll just need to install the plugin and then call the setup function.

```lua
require("teleport").setup()
```

# Config

The following table represents the default config of Teleport.nvim.
The config is used if nothing is passed to the `setup` function.
If a partial config is passed, the default config is used to fill the missing options.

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

# Whats next
- Support teleport mappings in more modes than just normal
- Change highlights colors dynamically
- Currently there are 55 possible highlights, meaning that jumping to a character that appears more than 55 times will not be possible unless you come closer to it.
  Will work on this to support infinite highlights
