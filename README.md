# Freno

App personal para iPhone que pone una **pausa** antes de abrir Instagram, TikTok, YouTube y otras apps. Respiras unos segundos, decides para qué entras y por cuánto tiempo, o dices «mejor no».

Hecha para el iPhone 15 Pro de Ricky. Gratis, sin cuenta de desarrollador de pago, sin internet: todo se guarda en el teléfono.

> **Requisito:** iPhone con **iOS 26 o más nuevo** (Ajustes → General → Información → Versión de iOS).

---

## Qué hace

- **Pausa con respiración** antes de abrir una app frenada (10 s por defecto).
- **Pases de tiempo:** eliges 2, 5, 10 o 15 min. Mientras el pase dure, la app abre directo. Al acabarse te llega un aviso.
- **Motivo:** te pregunta para qué entras (mensajes, publicar, aburrimiento…).
- **Límite diario de aperturas** por app. Si lo pasas, la pausa dura más y los pases son más cortos.
- **Modo noche** (22:00–6:00 por defecto): pausa más larga y pases cortos.
- **Modo enfoque** de 25, 50 o 90 min: las apps frenadas no se abren. También se puede iniciar desde Atajos o el **botón de Acción** del 15 Pro.
- **Estadísticas:** frenos, aperturas, tiempo, tasa de freno, gráfica de 7 y 30 días, racha.
- **Tutorial guiado** al abrir por primera vez y después de cada actualización (se puede repetir en Ajustes).

**Límite honesto:** sin cuenta de pago Apple no deja bloquear apps a la fuerza. Freno funciona como freno, no como candado: si de verdad quieres entrar, puedes.

---

## Instalación (sin Mac y sin pagar)

### Paso 1 · Subir el código a GitHub

1. En github.com toca **New repository**.
2. Nombre: `freno-app`. Márcalo como **Public** (así la compilación en Mac es gratis). No marques nada más.
3. Dile a Claude el nombre y Claude sube el código.
   *(O súbelo tú: en la PC, abre el repositorio vacío → **uploading an existing file** → arrastra **todo el contenido** de esta carpeta, incluida la carpeta `.github`.)*

### Paso 2 · Esperar la compilación (≈ 5–10 min)

- En el repositorio, pestaña **Actions**: verás «Compilar Freno» trabajando.
- Cuando salga ✅, ve a **Releases → Freno · última versión** y descarga **Freno.ipa**.
- Si sale ❌, abre la ejecución, descarga **registro-compilacion** y pásaselo a Claude.

### Paso 3 · Instalar AltStore (una sola vez)

En la **PC con Windows**:
1. Instala **iTunes** e **iCloud** descargados **de la web de Apple** (no de la Microsoft Store).
2. Descarga **AltServer** desde **altstore.io** e instálalo.
3. Conecta el iPhone por cable y en iTunes activa **Sincronizar con este iPhone por Wi‑Fi**.
4. Clic en el ícono de AltServer (junto al reloj) → **Install AltStore** → tu iPhone → tu Apple ID normal.

En el **iPhone**:
5. Ajustes → General → **VPN y gestión de dispositivos** → toca tu Apple ID → **Confiar**.
6. Si te lo pide: Ajustes → Privacidad y seguridad → **Modo de desarrollador** → activar y reiniciar.

### Paso 4 · Instalar Freno

1. Descarga **Freno.ipa** desde Releases en el iPhone (Safari → se guarda en **Archivos**).
2. Abre **AltStore** → **My Apps** → **+** → elige **Freno.ipa**.
3. Con AltServer abierto en la PC y el iPhone en el mismo Wi‑Fi, se instala en segundos.

### Paso 5 · Conectar las apps con Atajos

Abre Freno, sigue el tutorial y luego, por cada app que quieras frenar:

1. **Atajos → Automatización → +**
2. **App** → **Elegir** → Instagram → solo **Se abre**
3. **Ejecutar inmediatamente** y desactiva **Notificar al ejecutar** → **Siguiente**
4. **Nueva automatización en blanco** → **Añadir acción** → busca **Freno** → **Frenar app**
5. En la acción, toca **App** → elige Instagram → **OK**

Prueba: cierra Freno y abre Instagram. Debe aparecer la pausa.

---

## Mantenimiento

- **Cada 7 días** las apps instaladas con cuenta gratis vencen. AltStore las **renueva solo** si la PC tiene AltServer abierto y el iPhone está en el mismo Wi‑Fi. También puedes abrir AltStore → **Refresh All**.
- Con cuenta gratis caben **3 apps** instaladas así (AltStore cuenta como una).
- Cada vez que Claude actualice el código, GitHub compila solo y la nueva versión aparece en Releases. En AltStore la instalas igual que la primera vez (no se borran tus datos).

---

## Estructura del proyecto

```
project.yml                  Configuración del proyecto (XcodeGen lo convierte en proyecto de Xcode)
.github/workflows/compilar.yml   Compilación automática en una Mac de GitHub
Freno/
  FrenoApp.swift             Entrada de la app, raíz y pestañas
  Intents.swift              Acciones de Atajos: Frenar app, Iniciar/Terminar enfoque
  PausaView.swift            La pantalla de pausa
  HoyView.swift              Pestaña Hoy (resumen, enfoque, apps, racha)
  ProgresoView.swift         Pestaña Progreso (gráficas)
  AppsView.swift             Pestaña Apps, límites y guía de Atajos
  AjustesView.swift          Pestaña Ajustes
  TutorialView.swift         Tutorial guiado
  Store.swift                Datos y estadísticas (guardados en el iPhone)
  Modelo.swift               Lista de apps y ajustes
  Notificaciones.swift       Avisos de fin de pase y de enfoque
  Tema.swift                 Colores y componentes visuales
  Assets.xcassets            Ícono y colores
herramientas/generar_icono.py    Script que dibuja el ícono
```
