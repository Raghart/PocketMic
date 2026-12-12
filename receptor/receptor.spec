# -*- mode: python ; coding: utf-8 -*-
"""Empaqueta la versión de producción del receptor en un único .exe."""

import os
from importlib.util import find_spec

from PyInstaller.utils.hooks import collect_all

datas = []
binaries = []
hiddenimports = []

# `sounddevice` carga la DLL de PortAudio desde `_sounddevice_data` en Windows.
for package in ("sounddevice", "_sounddevice_data"):
    if find_spec(package) is None:
        continue
    package_datas, package_binaries, package_hiddenimports = collect_all(package)
    datas += package_datas
    binaries += package_binaries
    hiddenimports += package_hiddenimports

a = Analysis(
    [os.path.join(SPECPATH, "production.py")],
    pathex=[SPECPATH],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name="CellphoneSpeakerReceptor",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=False,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)
