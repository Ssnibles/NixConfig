-- UI base: notification provider, icons, statusline and rendering plugins.

require("ui.notify")

local icons = require("mini.icons")
icons.setup()
icons.mock_nvim_web_devicons()

require("ui.statusline")
-- Disabled until wanted; the files and highlights stay in place.
-- require("ui.tabline")
-- require("ui.starter")
require("ui.cmdline")
require("ui.msg")
require("ui.render")
require("ui.flash")
require("ui.splits")
require("ui.dial")
require("ui.no_neck_pain")
