from setuptools import setup

APP = ["tile_editor.py"]

setup(
    app=APP,
    options={
        "py2app": {
            "argv_emulation": False,
            "packages": ["PyQt6"],
            "includes": ["PIL"],
            "resources": [
                ("assets", "assets"),
                ("qt.conf", "qt.conf"),
            ]
        }
    },
    setup_requires=["py2app"],
)
