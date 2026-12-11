local _ = require("gettext")
return {
    name = "calibretypo",
    fullname = _("Calibre typo fixes"),
    description = _([[Flag typos in EPUBs from the highlight menu. Flags are kept on the device until they can be sent to your calibre-typo server, where you type the correction and approve it into your Calibre library.]]),
}
