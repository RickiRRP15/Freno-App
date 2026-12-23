# Freno

App para iPhone que pone una pausa antes de abrir Instagram, TikTok, YouTube y otras apps. Respiras unos segundos, decides para qué entras y por cuánto tiempo, o tocas «Mejor no».

Hecha para el iPhone 15 Pro. Necesita **iOS 26 o más nuevo**. Todo se guarda en el teléfono: no usa internet ni cuentas.

## Qué hace

- **Pausa con respiración.** Un orbe animado marca el ritmo y el teléfono vibra contigo. Cada vez que entras en el día, la pausa dura un poco más.
- **Pases.** Eliges el motivo y los minutos. La cuenta corre en la **isla dinámica** y se pone roja cuando se acaba.
- **Límite de aperturas por app.** Al pasarlo, la pausa dura 45 s y los pases son de 5 min o menos.
- **Modo noche**, con pausas más largas y pases más cortos.
- **Enfoque por bloques.** Pomodoro 25/5, Profundo 50/10, Ultradiano 90/20 o a tu medida, con descanso largo cada cuatro bloques y registro de distracciones. Las apps frenadas no abren durante el bloque.
- **Hábitos.** Leer, ejercicio de lunes a viernes, creatina y los que crees tú. Cada uno con su racha, sus rayitas por día y un mapa de 16 semanas. Los pendientes salen en la pausa: en vez de Instagram, te propone lo que te falta. Avisa a las 9 p. m. si falta alguno.
- **Respiración 4-7-8**, sola o antes de cada sesión.
- **Widgets** de hábitos, enfoque, frenos, límites y racha para la pantalla de inicio y la bloqueada, y un botón para el Centro de Control. Desde el widget marcas un hábito o empiezas un bloque sin abrir la app.
- **Tiempo real (opcional).** Con una segunda automatización, Freno mide cuánto duraste de verdad y te insiste si te pasas.
- **Progreso.** Frenos, aperturas, tu hora más débil, calendario de racha y para qué entrabas.
- **Tutorial guiado** la primera vez y después de cada actualización. Se repite desde Ajustes.

**Lo que no puede hacer:** sin una cuenta de desarrollador de pago, Apple no permite bloquear apps a la fuerza. Si de verdad quieres entrar, puedes.

## Instalarla

### 1. Instalar Freno desde la PC con Windows

1. Instala **iTunes** desde la Microsoft Store. Con el iPhone conectado y desbloqueado, toca **Trust / Confiar** y comprueba que iTunes lo muestre. Si no sale, reinicia la PC. La app Apple Music de Windows impide que iTunes vea el iPhone.
2. Baja **iloader** de [iloader.app](https://iloader.app) o de [su GitHub](https://github.com/nab138/iloader/releases/latest). Es de código abierto. No lo bajes de otro sitio.
3. Baja **Freno.ipa** de [la última versión](../../releases/latest).
4. Abre iloader, inicia sesión con tu Apple ID, elige tu iPhone, toca **Importar IPA** y elige `Freno.ipa`.

### 2. Permitirla en el iPhone

1. **Settings → General → VPN & Device Management** (VPN y gestión de dispositivos) → tu Apple ID → **Trust**.
2. **Settings → Privacy & Security → Developer Mode** (Modo de desarrollador) → actívalo y deja que se reinicie.

### 3. Conectar tus apps

Abre Freno y haz el tutorial. Después, una vez por cada app (nombres con el iPhone en inglés):

1. **Shortcuts → Automation → New Automation** (o **+**), busca **App**.
2. **Choose** → Instagram → ✓. Deja marcado **Is Opened**.
3. **Run Immediately** → **Next**.
4. Escribe **Freno** en el buscador y toca **Frenar Instagram**. Ya está.

Hay atajo listo para Instagram, TikTok, YouTube, Facebook, X, Threads, Snapchat y Reddit. Para las demás, los pasos están en **Ajustes → Apps frenadas**, en el idioma de tu iPhone.

## Mantenerla

- Con un Apple ID gratis, la app vence cada **7 días**. Para renovarla, conecta el iPhone y repite **Importar IPA**. Tus datos se conservan.
- Caben 3 apps instaladas así a la vez.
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
