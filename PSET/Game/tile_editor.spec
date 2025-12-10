# -*- mode: python ; coding: utf-8 -*-


a = Analysis(
    ['tile_editor.py'],
    pathex=[],
    binaries=[],
<<<<<<< HEAD
    datas=[('assets', 'assets')],
    hiddenimports=[],
=======
    datas=[('assets', 'assets'), ('qt.conf', '.'), ('/Users/microbmr501/.venvs/tile_editor/lib/python3.9/site-packages/PyQt6', 'PyQt6'), ('/Users/microbmr501/.venvs/tile_editor/lib/python3.9/site-packages/PyQt6/Qt6/plugins', 'plugins')],
    hiddenimports=['PyQt6', 'PyQt6.QtCore', 'PyQt6.QtGui', 'PyQt6.QtWidgets', 'PyQt6.QtSvg'],
>>>>>>> d9ec854b06bb1613bd0afc7cd0da3eb93db6c69d
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name='tile_editor',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
<<<<<<< HEAD
    console=True,
=======
    console=False,
>>>>>>> d9ec854b06bb1613bd0afc7cd0da3eb93db6c69d
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)
coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=True,
    upx_exclude=[],
    name='tile_editor',
)
<<<<<<< HEAD
=======
app = BUNDLE(
    coll,
    name='tile_editor.app',
    icon=None,
    bundle_identifier=None,
)
>>>>>>> d9ec854b06bb1613bd0afc7cd0da3eb93db6c69d
