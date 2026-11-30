# Mis Préstamos: cómo rentarla por $199 al mes (sin Play Store)

## Cómo funciona

1. Tu cliente (un prestamista) descarga la app desde tu link (APK para Android o app web para iPhone) y **crea su cuenta**. Tiene **7 días gratis**.
2. Antes de que se le acabe la prueba, le cobras **por fuera de la app**: transferencia, depósito OXXO, link de Mercado Pago o efectivo.
3. Entras a tu **panel de administrador** y le das **+1 mes** (o 3, o 12).
4. Si no paga, al vencer su fecha la app se bloquea sola. Sus datos se quedan guardados y vuelven en cuanto lo reactivas.

Cuando a un cliente le faltan 5 días o menos, la app le muestra un aviso con un botón de **Renovar por WhatsApp** que te llega con su correo. Al vencer, la pantalla de bloqueo le muestra el precio y ese mismo botón.

Vas a usar dos servicios, los dos gratis para empezar:
- **Supabase**: base de datos y cuentas de usuario.
- **GitHub**: guarda el proyecto, compila el APK y publica la app web con el link de descarga.

---

## Paso 1. Base de datos en Supabase (15 min)

1. Entra a **supabase.com**, crea una cuenta y luego **New project**. Elige una región cercana, por ejemplo *East US*, y guarda la contraseña que te pida.
2. Abre **SQL Editor › New query**, pega todo el contenido de `supabase/esquema.sql` y presiona **Run**. Debe decir *Success*.
3. Ve a **Project Settings › API** y copia dos datos:
   - **Project URL**, que se ve como `https://abcd.supabase.co`
   - **anon public key**, una clave larga. Esta clave es pública por diseño y las reglas de la base de datos protegen la información.
4. En **Authentication › Sign In / Providers › Email**, decide si pides confirmación de correo:
   - Si **apagas "Confirm email"**, el cliente entra en cuanto crea su cuenta. Es lo más fácil para empezar.
   - Si la dejas prendida, tiene que abrir un correo antes de poder entrar.

## Paso 2. Proyecto en GitHub (15 min, mejor desde computadora)

1. Crea una cuenta en **github.com** y luego **New repository**. Ponle de nombre `mis-prestamos` y déjalo **Public**, porque así la versión web en GitHub Pages es gratis.
2. Usa **Add file › Upload files** y arrastra **todo el contenido** de esta carpeta, incluida la carpeta oculta `.github`.
   - En Mac, la tecla `Cmd + Shift + .` muestra los archivos ocultos.
   - **No subas** `upload.jks` ni `SECRETOS-GITHUB.txt`. Esos vienen en un zip aparte y no deben estar en esta carpeta.
3. Ve a **Settings › Pages** y en *Source* elige **GitHub Actions**. Tu app web quedará en
   `https://TU-USUARIO.github.io/mis-prestamos/`
4. Ve a **Settings › Secrets and variables › Actions › New repository secret** y crea los **4 secretos** que vienen en `SECRETOS-GITHUB.txt`.
5. Abre `web/config.js` en GitHub (ícono de lápiz para editar) y llena:
   - `SUPABASE_URL` y `SUPABASE_KEY`, los del paso 1.
   - `WHATSAPP_VENTAS`, tu WhatsApp a 10 dígitos.
   - `CORREO_SOPORTE` y `RESPONSABLE`, tu correo y tu nombre o el de tu negocio.
   - `URL_WEB`, la dirección de GitHub Pages del punto 3.

   Presiona **Commit changes**. Cada vez que guardas un cambio, GitHub vuelve a compilar la app y a publicar la web.
6. En Supabase, entra a **Authentication › URL Configuration** y en **Site URL** pega esa misma dirección de GitHub Pages.

## Paso 3. Revisa que se publique

Ve a la pestaña **Actions** del repositorio. El proceso **Publicar app (web + APK)** tarda unos 5 minutos. Cuando tenga palomita verde, abre tu link de GitHub Pages: ahí ya están la app web y el APK.

## Paso 4. Conviértete en administrador

1. Abre tu app web (la dirección de GitHub Pages) y **crea tu cuenta**.
2. En Supabase, ve a **SQL Editor**, cambia el correo por el tuyo en esta línea y ejecútala:
   ```sql
   update public.cuentas set es_admin = true, activo_hasta = now() + interval '100 years'
   where email = 'tu-correo@ejemplo.com';
   ```
3. Tu panel queda en `https://TU-USUARIO.github.io/mis-prestamos/admin.html`. También aparece un botón para abrirlo en **Reportes › Mi cuenta** de la versión web.

## Paso 5. Reparte la app a tus clientes

Cada vez que guardas un cambio en GitHub, se publican dos cosas:
- **App web** (iPhone y computadora): `https://TU-USUARIO.github.io/mis-prestamos/`. En iPhone conviene abrirla en Safari y usar **Compartir › Agregar a inicio**.
- **App Android (APK)**: `https://TU-USUARIO.github.io/mis-prestamos/MisPrestamos.apk`. Si alguien abre la app web desde un Android, también le aparece el botón **Descargar la app para Android**.

Manda esos links por WhatsApp o ponlos en tus redes. Al instalar el APK, Android le va a pedir a tu cliente **permitir instalar apps de este origen**, y Play Protect puede mostrar un aviso de "app desconocida". Es normal en apps que no vienen de Play Store: el cliente toca **Instalar de todas formas**. Las actualizaciones se instalan encima y no se pierde nada, porque todo está guardado en su cuenta.

> **Ojo para 2027:** Google va a pedir que las apps instaladas fuera de Play Store estén registradas por un desarrollador verificado. Por ahora solo aplica en Brasil, Indonesia, Singapur y Tailandia, y Google dice que lo extenderá a todo el mundo en 2027. Cuando llegue a México, registra tu app en el **Android Developer Console** con el mismo nombre de paquete. Pídeme ayuda con ese paso.

## Tu día a día

- **Te pagan**: abre el panel, busca al cliente y toca **+1 mes**. Si el monto fue distinto al precio, escríbelo antes de tocar el botón.
- **Vencen en 5 días**: ese filtro del panel te dice a quién cobrarle. El botón **Recordar por WhatsApp** le manda un mensaje con el precio.
- **Error al registrar un pago**: en la lista de pagos del cliente, toca **Deshacer**.
- **Cliente problemático**: usa **Suspender cuenta**. Se bloquea aunque todavía le queden días.
- **Cambiar el precio**: cambia `PRECIO` en `web/config.js`.
- **Cambiar los días de prueba**: cambia `DIAS_PRUEBA` en `web/config.js` y el `7 days` en `esquema.sql` (vuelve a ejecutar esa parte en Supabase).

## Importante

- Guarda `upload.jks` y `SECRETOS-GITHUB.txt` en un lugar seguro. Con esa llave se firma el APK. **Si la pierdes, tus clientes tendrían que desinstalar e instalar de nuevo** para recibir actualizaciones (sus datos no se pierden, están en su cuenta).
- Antes de repartir el APK por primera vez, si quieres cambia el identificador `com.misprestamos.app` en `app/build.gradle` por uno tuyo (ej. `com.tunegocio.prestamos`). Después ya no lo cambies.
- El aviso de privacidad (`web/privacidad.html`) es una base general. Revísalo con un abogado antes de vender, sobre todo porque tus clientes van a guardar datos de terceros.
- Plan gratis de Supabase: si un proyecto pasa una semana sin uso, se pausa. Con clientes usando la app a diario no pasa, pero cuando tengas clientes pagando conviene el plan Pro de Supabase.
