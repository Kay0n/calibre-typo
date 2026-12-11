"""Development only: lets a device update its plugin in place from the menu.

Enabled by CALIBRE_TYPO_DEV_PLUGIN_UPDATE=1. To remove, delete this file, the
two lines that register it in web/__init__.py, and calibretypo/devupdate.lua.
"""

from __future__ import annotations

import os

from flask import Blueprint, jsonify

from ..services import plugin_bundle
from ..state import get_state
from .security import device_required

ENV_FLAG = "CALIBRE_TYPO_DEV_PLUGIN_UPDATE"

bp = Blueprint("dev_plugin", __name__, url_prefix="/api/v1/dev")


def enabled() -> bool:
    return os.environ.get(ENV_FLAG, "") not in ("", "0")


@bp.get("/plugin")
@device_required
def plugin_files():
    plugin_dir = get_state().settings.plugin_dir
    files = {}
    for path in sorted(plugin_dir.rglob("*")):
        # config.lua holds the device's own token, so the device keeps its copy
        if path.is_file() and path.name != "config.lua":
            try:
                files[path.relative_to(plugin_dir).as_posix()] = path.read_text()
            except UnicodeDecodeError:
                continue
    return jsonify(version=plugin_bundle.plugin_version(plugin_dir), files=files)
