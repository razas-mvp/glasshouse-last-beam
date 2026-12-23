#!/usr/bin/env python3
"""
Runs main.qml on a computer, with stand-ins for what only the TV has: LG's
window type and the level Glasshouse writes in. Needs Qt 5, which is what the
TVs run: pip install PyQt5

    tools/preview.py                      show it in a window
    tools/preview.py --dim                as at 65% brightness and below
    tools/preview.py --shot out.png 700   photograph it at 700 seconds in

With --shot, more times and files can follow in pairs. Errors in the QML or the
shaders are printed, and the exit code is 1: the TV itself only shows black.
"""
import pathlib, shutil, sys, tempfile
from PyQt5.QtCore import QTimer, QUrl, Qt, qInstallMessageHandler
from PyQt5.QtGui import QGuiApplication
from PyQt5.QtQml import QQmlApplicationEngine
from PyQt5.QtQuick import QQuickWindow  # so that the window is known as one

here = pathlib.Path(__file__).resolve().parent.parent
args = sys.argv[1:]
level = '0' if '--dim' in args else '1'
shots = args[args.index('--shot') + 1:] if '--shot' in args else []
shots = [a for a in shots if a != '--dim']
shots = list(zip(shots[::2], map(float, shots[1::2])))
errors = []

def said(kind, where, text):
    print(text, file=sys.stderr)
    errors.append(text)

qInstallMessageHandler(said)
with tempfile.TemporaryDirectory() as tmp:
    tmp = pathlib.Path(tmp)
    (tmp / 'Eos/Window').mkdir(parents=True)
    (tmp / 'Eos/Window/qmldir').write_text('module Eos.Window\nWebOSWindow 0.1 WebOSWindow.qml\n')
    (tmp / 'Eos/Window/WebOSWindow.qml').write_text(
        'import QtQuick 2.4\nimport QtQuick.Window 2.2\n'
        'Window { property string windowType; property string appId }\n')
    source = (here / 'main.qml').read_text(encoding='utf-8')
    (tmp / 'main.qml').write_text(source.replace('__TVWEB_LEVEL__', level), encoding='utf-8')
    shutil.copy(str(here / 'noise.png'), str(tmp))

    QGuiApplication.setAttribute(Qt.AA_UseDesktopOpenGL)
    app = QGuiApplication(sys.argv[:1])
    engine = QQmlApplicationEngine()
    engine.addImportPath(str(tmp))
    engine.load(QUrl.fromLocalFile(str(tmp / 'main.qml')))
    if not engine.rootObjects():
        sys.exit(1)
    win = engine.rootObjects()[0]

    def shoot(i):
        if i == len(shots):
            return app.quit()
        win.setProperty('t', shots[i][1])
        win.setProperty('rise', 1.0)
        def keep():
            win.grabWindow().scaled(1920, 1080, Qt.IgnoreAspectRatio, Qt.SmoothTransformation).save(shots[i][0])
            shoot(i + 1)
        QTimer.singleShot(400, keep)

    if shots:
        QTimer.singleShot(800, lambda: shoot(0))
    app.exec_()
    del engine
sys.exit(1 if shots and errors else 0)
