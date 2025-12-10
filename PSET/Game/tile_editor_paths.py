import sys
import os

if getattr(sys, "frozen", False):
    BASE_DIR = sys._MEIPASS
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))

ASSETS_DIR = os.path.join(BASE_DIR, "assets")

def asset(*paths):
    """Return an absolute path to an asset, works frozen or not."""
    return os.path.join(ASSETS_DIR, *paths)