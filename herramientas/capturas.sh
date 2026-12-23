#!/bin/bash
# Abre cada pantalla de Freno en el simulador del iPhone 15 Pro y guarda una captura.
set -u
APP=build/Build/Products/Debug-iphonesimulator/Freno.app
ID=com.rickyricardo.freno
mkdir -p capturas

RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys; r=[x for x in json.load(sys.stdin)['runtimes'] if x['isAvailable'] and x['platform']=='iOS']; print(sorted(r,key=lambda x:[int(n) for n in x['version'].split('.')])[-1]['identifier'])")
echo "Runtime: $RUNTIME"
UDID=$(xcrun simctl create Freno15Pro com.apple.CoreSimulator.SimDeviceType.iPhone-15-Pro "$RUNTIME")
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 || true
xcrun simctl install "$UDID" "$APP"

captura() { # pantalla, segundos, nombre
  xcrun simctl terminate "$UDID" $ID 2>/dev/null
  xcrun simctl launch "$UDID" $ID -demo "$1" > /dev/null
  sleep "$2"
  xcrun simctl io "$UDID" screenshot "capturas/$3.png" 2>/dev/null
  sips -Z 1000 "capturas/$3.png" > /dev/null
}

captura hoy 9 00-calentar && rm -f capturas/00-calentar.png
captura hoy 4 01-hoy
captura nuevo 4 02-hoy-nuevo
captura pausa 4 03-pausa
captura elegir 4 04-elegir
captura frenado 1.3 05-frenado
captura enfoque 4 06-enfoque
captura progreso 4 07-progreso
captura apps 4 08-apps
captura ajustes 4 09-ajustes
captura tutorial 4 10-tutorial
captura recorrido 4 11-recorrido
captura recorrido2 4 12-recorrido-progreso

# Isla dinámica: se abre un pase y se va a la pantalla de inicio.
captura isla 4 13-pase-activo
xcrun simctl launch "$UDID" com.apple.Preferences > /dev/null
sleep 3
xcrun simctl io "$UDID" screenshot capturas/14-isla.png
sips -Z 1000 capturas/14-isla.png > /dev/null

xcrun simctl spawn "$UDID" log show --last 5m --predicate 'process == "Freno" AND (messageType == error OR messageType == fault)' 2>/dev/null | tail -60 > capturas/errores.txt
ls "$HOME/Library/Logs/DiagnosticReports" 2>/dev/null | grep -i freno > capturas/cierres.txt
ls capturas
