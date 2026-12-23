# Freno

App para iPhone que pone una pausa antes de abrir Instagram, TikTok, YouTube y otras apps. Respiras unos segundos, decides para qué entras y por cuánto tiempo, o tocas «Mejor no».

Hecha para el iPhone 15 Pro. Necesita **iOS 26 o más nuevo**. Todo se guarda en el teléfono: no usa internet ni cuentas.

## Qué hace

- **Pausa con respiración.** Un orbe animado marca el ritmo y el teléfono vibra contigo. Cada vez que entras en el día, la pausa dura un poco más.
- **Pases.** Eliges el motivo y los minutos. La cuenta corre en la **isla dinámica** y se pone roja cuando se acaba.
- **Límite de aperturas por app.** Al pasarlo, la pausa dura 45 s y los pases son de 5 min o menos.
- **Modo noche**, con pausas más largas y pases más cortos.
- **Enfoque por bloques.** Pomodoro 25/5, Profundo 50/10, Ultradiano 90/20 o a tu medida, con descanso largo cada cuatro bloques y registro de distracciones. Las apps frenadas no abren durante el bloque.
- **Respiración 4-7-8**, sola o antes de cada sesión.
- **Widgets** de enfoque, frenos, límites y racha para la pantalla de inicio y la bloqueada, y un botón para el Centro de Control. Se puede empezar un bloque desde el widget.
- **Tiempo real (opcional).** Con una segunda automatización, Freno mide cuánto duraste de verdad y te insiste si te pasas.
- **Progreso.** Frenos, aperturas, tu hora más débil, calendario de racha y para qué entrabas.
- **Tutorial guiado** la primera vez y después de cada actualización. Se repite desde Ajustes.

**Lo que no puede hacer:** sin una cuenta de desarrollador de pago, Apple no permite bloquear apps a la fuerza. Si de verdad quieres entrar, puedes.

## Instalarla

### 1. AltStore (una sola vez, desde la PC con Windows)

1. Instala **iTunes** desde la Microsoft Store.
2. Baja **AltServer para Windows** en [altstore.io](https://altstore.io), descomprímelo y ejecuta `Setup.exe`.
3. Busca AltServer en Windows y ábrelo con «Ejecutar como administrador». Si pide acceso a la red privada, acéptalo.
4. Conecta el iPhone por cable, desbloquéalo y toca **Trust / Confiar**.
5. En iTunes, inicia sesión con tu Apple ID y activa la sincronización por Wi-Fi con tu iPhone.
6. Clic en el ícono de AltServer, junto al reloj → **Install AltStore** → tu iPhone → tu Apple ID.
7. En el iPhone: **Settings → General → VPN & Device Management** (Ajustes → General → VPN y gestión de dispositivos) → tu Apple ID → **Trust**.
8. En el iPhone: **Settings → Privacy & Security → Developer Mode** (Privacidad y seguridad → Modo de desarrollador) → actívalo.

### 2. Freno

1. En el iPhone, abre [la última versión](../../releases/latest) y baja **Freno.ipa**.
2. Abre **AltStore → My Apps → +** y elige **Freno.ipa**. La PC debe tener AltServer abierto y estar en el mismo Wi-Fi.
3. Si AltStore pregunta por las extensiones de la app, **consérvalas** (Keep App Extensions): de ahí salen los widgets y la isla dinámica.

### 3. Conectar tus apps

Abre Freno, haz el tutorial y entra en la pestaña **Apps**. Los pasos de Atajos salen con los nombres en el idioma de tu iPhone.

## Mantenerla

- Con un Apple ID gratis, la app vence cada **7 días**. AltStore la renueva sola si la PC tiene AltServer abierto en el mismo Wi-Fi. También puedes tocar **Refresh All**.
- Caben 3 apps instaladas así a la vez, y AltStore cuenta como una.
- Para actualizar, instala el nuevo `Freno.ipa` encima. Tus datos se conservan.

## El código

| Carpeta | Qué contiene |
|---|---|
| `Freno/` | La app: pausa, pestañas, datos, acciones de Atajos |
| `FrenoIsla/` | Los widgets, la isla dinámica y el Centro de Control |
| `Compartido/` | Lo que usan las dos: datos, acciones y vistas de los widgets |
| `FrenoPruebas/` | Pruebas que usan la app en un simulador |
| `.github/workflows/` | Compila, prueba y publica en cada cambio |

Las capturas de la última compilación están en la rama [`capturas`](../../tree/capturas).
