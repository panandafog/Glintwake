"""Store order shared by FramePilot presets, image export and Apple uploads."""

SCENES = ("gameplay", "planning", "appearance", "victory", "difficulty")


def screenshot_name(scene):
    return f"{SCENES.index(scene) + 1:02d}-{scene}.png"
