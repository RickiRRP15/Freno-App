#!/bin/bash
# Prueba Freno en el simulador del iPhone 15 Pro y guarda capturas de cada pantalla.
set -u
APP=build/Build/Products/Debug-iphonesimulator/Freno.app
ID=com.rickyricardo.freno
mkdir -p capturas

RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys; r=[x for x in json.load(sys.stdin)['runtimes'] if x['isAvailable'] and x['platform']=='iOS']; print(sorted(r,key=lambda x:[int(n) for n in x['version'].split('.')])[-1]['identifier'])")
UDID=$(xcrun simctl create Freno15Pro com.apple.CoreSimulator.SimDeviceType.iPhone-15-Pro "$RUNTIME")
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 || true
xcrun simctl install "$UDID" "$APP"

# Isla dinámica: se abre un pase y se pasa a otra app.
xcrun simctl launch "$UDID" $ID -demo isla > /dev/null; sleep 10
xcrun simctl launch "$UDID" com.apple.Preferences > /dev/null; sleep 4
xcrun simctl io "$UDID" screenshot capturas/isla.png 2>/dev/null
# El pase «vencido» dura 1 minuto y luego la isla debe ponerse roja sola.
xcrun simctl launch --terminate-running-process "$UDID" $ID -demo vencido > /dev/null; sleep 5
xcrun simctl launch "$UDID" com.apple.Preferences > /dev/null; sleep 125
xcrun simctl io "$UDID" screenshot capturas/isla-vencida.png 2>/dev/null
xcrun simctl uninstall "$UDID" $ID

# La primera vez Atajos tarda mucho en abrir: se abre antes para que no cuente como fallo.
xcrun simctl launch "$UDID" com.apple.shortcuts > /dev/null; sleep 45
xcrun simctl terminate "$UDID" com.apple.shortcuts || true

# Prueba de uso completa.
xcodebuild -project Freno.xcodeproj -scheme Freno -destination "id=$UDID" -derivedDataPath build \
  ARCHS=arm64 ${PRUEBAS:-} test-without-building > capturas/pruebas-completo.txt 2>&1
ESTADO=$?
grep -E "Test Case.*(passed|failed)|error:|\*\* TEST" capturas/pruebas-completo.txt | sort -u | tee capturas/pruebas.txt
rm capturas/pruebas-completo.txt
cp /tmp/freno-capturas/* capturas/ 2>/dev/null
for f in capturas/*.png; do sips -Z 1000 "$f" > /dev/null; done
ls "$HOME/Library/Logs/DiagnosticReports" 2>/dev/null | grep -i freno > capturas/cierres.txt
exit $ESTADO
