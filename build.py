"""Build the portable Windows copy with only the Python standard library."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
NAME = 'Luma-PC-Doctor'
BANNER = r"""@echo off
setlocal DisableDelayedExpansion
title Luma PC-Doctor
echo.
echo    Luma PC-Doctor   /   Windows 11
echo    Der Check aendert keine Einstellungen und loescht nichts.
echo    Bitte kurz warten. Dein Bericht oeffnet sich im Browser.
echo.
set "LUMA_SOURCE=%~f0"
"""
END = r"""
if errorlevel 1 (
  echo.
  echo Der Check konnte nicht abgeschlossen werden.
  echo Falls oben ein Pfad steht, oeffne die HTML-Datei dort.
  echo Bitte keine Windows-Schutzfunktionen ausschalten.
  if not defined LUMA_TEST pause
  exit /b 1
)
exit /b 0
"""


def build():
    code = (ROOT / 'src/check.ps1').read_text(encoding='ascii').splitlines()
    html = (ROOT / 'src/report.html').read_text(encoding='utf-8')
    assert html.startswith('<!doctype html>') and html.count('<!doctype html>') == 1
    assert html.count('LUMA_DATA_HERE') == 1
    launcher = r'"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command'
    parts = []
    for line in code:
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        if '"' in line or '%' in line or line.endswith('\\'):
            raise ValueError(f'Unquotable shell argument: {line}')
        parts.append(line.strip())
    command = launcher + ' "' + ' '.join(parts) + '"'
    if len(command) > 7600:
        raise ValueError('Command too long for cmd.exe')
    body = (BANNER + command + END + html).replace('\n', '\r\n').encode('utf-8')
    folder = ROOT / 'dist'
    folder.mkdir(exist_ok=True)
    (folder / (NAME + '.cmd')).write_bytes(body)
    with ZipFile(folder / (NAME + '.zip'), 'w', compression=ZIP_DEFLATED) as z:
        z.writestr(NAME + '.cmd', body)
        z.writestr('Anleitung.txt', (ROOT / 'Anleitung.txt').read_text(encoding='utf-8')
                   .replace('\n', '\r\n').encode('utf-8-sig'))
    print(f'Created {NAME}.zip ({len(command)} characters in Windows command)')


if __name__ == '__main__':
    build()
