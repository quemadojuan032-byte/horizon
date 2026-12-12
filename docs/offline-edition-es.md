# Horizon Offline Edition

Esta variante de Horizon permite guardar un nombre de jugador por instancia y abrir mundos de un jugador con una compilación de desarrollo sin firmar. Durante la partida local, el cliente usa ese nombre sin iniciar sesión en Microsoft. Usa tu propia instalación de Minecraft Java Edition para preparar los recursos de la versión indicada en [research-lock.json](../research-lock.json).

## Instalar en Windows x64

Descarga `Horizon-Offline-Setup-x64.exe` del artefacto de GitHub Actions **Horizon Offline Windows Installer** y ábrelo. El instalador añade **Horizon Offline Edition** al menú Inicio y crea un perfil local llamado `Player`. Puedes editarlo en los ajustes de la instancia.

Al abrir Horizon por primera vez, elige la carpeta de tu instalación de Minecraft 26.3 y pulsa **Preparar**. Para esta preparación necesitas los recursos de tu copia y un JDK de Java 25. Tras la preparación, usa **Jugar sin conexión**. Los mundos se guardan en `%LOCALAPPDATA%\Horizon Offline Edition\Game`.

## Compilar e instalar

Necesitas Git, Rust, un JDK de la versión fijada en `research-lock.json` y el cliente de Minecraft instalado y abierto al menos una vez en esa versión. En Windows instala también **Desktop development with C++** en Visual Studio Build Tools. En Ubuntu, instala las bibliotecas de compilación del [workflow](../.github/workflows/offline-build.yml). Para instalar un binario compilado desde el código local, los cambios rastreados deben estar en un commit local. Ejecuta estos comandos desde la raíz de ese mismo código.

1. Instala y activa la versión de Rust de `tools/ci/rust-version`. En Bash o Git Bash puedes usar los siguientes comandos.

   ```sh
   rustup toolchain install "$(cat tools/ci/rust-version)" --component rust-src --target wasm32-unknown-unknown
   rustup override set "$(cat tools/ci/rust-version)"
   ```

2. Genera los ejecutables. Las rutas de abajo suponen el directorio de compilación de Cargo predeterminado.

   ```sh
   cargo build --release --locked --manifest-path launcher/Cargo.toml
   cargo build --release --locked -p horizon-game -p horizon-prepare -p horizon-server
   cargo build --release --locked -p horizon-client-lib --bin horizon-ctl
   cargo run --locked -p cargo-horizon-mod -- wasm-std target/release/horizon-wasm-std.wasm
   ```

   Si tienes el artefacto de GitHub Actions para tu sistema, copia sus binarios a `target/release` y copia `horizon-launcher` también a `launcher/target/release`. Usa el commit exacto indicado en `source-revision.txt`. En Linux, si el ZIP perdió los permisos ejecutables, ejecuta `chmod +x target/release/horizon-{client,prepare,server,ctl} launcher/target/release/horizon-launcher`.

3. Prepara los recursos con el JAR del servidor de la versión fijada y tu carpeta de Minecraft. El [procedimiento oficial de Horizon](native-client.md#run-from-a-checkout) explica cómo localizar el JAR y configurar Java. El preparador comprueba los archivos que importa. Sustituye las rutas del ejemplo por las tuyas.

   ```sh
   target/release/horizon-prepare --prepare --root . --minecraft-dir "/ruta/a/minecraft" --server-jar "/ruta/a/server.jar"
   target/release/horizon-prepare compile-exporters --root .
   ```

   Copia las carpetas `server` y `client` y el archivo `manifest.json` que muestra el segundo comando a una carpeta `exporters` en la raíz del código. Estos archivos contienen las clases de exportación de Horizon. Mantén los JAR, recursos preparados, mundos y demás datos del juego fuera del historial de Git.

4. Instala la compilación de desarrollo. Para guardar la configuración y los mundos de esta edición en directorios propios, usa las mismas variables cada vez que abras el launcher. En Windows puedes ejecutar el bloque en Git Bash y añadir `.exe` a los nombres de los ejecutables.

   ```sh
   export HORIZON_LAUNCHER_HOME="$HOME/HorizonOffline/launcher"
   export HORIZON_HOME="$HOME/HorizonOffline/game"
   export HORIZON_LAUNCHER_NO_SELF_UPDATE=1

   launcher/target/release/horizon-launcher developer-install . --program target/release/horizon-client --trust-unsigned --json
   ```

   Copia el valor completo de `version` de la salida para sustituir `developer-...` en los ejemplos. El instalador empaqueta y registra el ejecutable con las herramientas del mismo código fuente.

5. Prepara la versión instalada. Puedes usar **Preparar** desde el launcher con tu carpeta de Minecraft o la terminal. La preparación inicial puede requerir el JAR del servidor y herramientas locales de Java. El comando de comprobación lee los recursos existentes e indica las partes faltantes.

   ```sh
   launcher/target/release/horizon-launcher prepare --version "developer-..." --minecraft "/ruta/a/minecraft"
   launcher/target/release/horizon-launcher prepare --version "developer-..." --check
   ```

   Si ya tienes el JAR del servidor y quieres preparar sin conexión, usa `horizon-prepare --prepare --root "$HORIZON_LAUNCHER_HOME/versions/developer-..." --minecraft-dir ... --server-jar ...` con las rutas completas. El preparador usa la carpeta de esa versión directamente. Ejecuta `horizon-prepare sounds` con el mismo `--root` y `--minecraft-dir` si la comprobación indica que faltan sonidos.

## Crear un perfil y jugar

En el launcher, crea o elige una **instancia de Horizon**, asígnale la versión de desarrollo en **Instalación** y guarda un **Nombre del jugador local** en **General**. Elige **Jugar sin conexión**. El menú del juego permite crear o abrir mundos de supervivencia, creativo o extremo. La instancia conserva las carpetas de mundos y mods y los ajustes gráficos de Horizon. Usa un nombre de 3 a 16 caracteres con letras ASCII, dígitos o guiones bajos. Las instancias sirven como selector de perfiles.

También puedes configurar la instancia desde la terminal con las mismas variables de entorno.

```sh
launcher/target/release/horizon-launcher instance create "Mi partida local"
launcher/target/release/horizon-launcher instance version "Mi partida local" "developer-..."
launcher/target/release/horizon-launcher instance local-profile "Mi partida local" "MiJugador"
launcher/target/release/horizon-launcher play --instance "Mi partida local"
```

Para cambiar el nombre, edita el campo o vuelve a ejecutar `instance local-profile`. Conserva una copia de seguridad antes de cambiar el nombre de una partida en curso. Horizon deriva el UUID sin conexión del nombre y el contenido asociado al UUID, como el progreso individual, puede quedar asociado al nombre anterior. Deja el campo vacío para volver a iniciar con tu cuenta de Microsoft. Las conexiones a servidores oficiales siguen usando la autenticación habitual.

## Actualizar el fork

Mantén tus cambios en una rama propia. Añade el repositorio original como remoto una sola vez y combina las actualizaciones en esa rama.

```sh
git remote add upstream https://github.com/horizon-rust/horizon.git
git fetch upstream
git merge upstream/main
```

Vuelve a compilar, instala la nueva compilación y prueba primero con una copia de tu instancia. Horizon puede reutilizar recursos de una versión instalada compatible. Compruébalos con `prepare --check` antes de preparar de nuevo. Conserva la copia y la versión anterior hasta verificar que el mundo abre y guarda correctamente.

## Recursos alternativos

Un paquete de texturas abierto puede cambiar el aspecto del juego. Para ejecutar una variante autónoma del motor también harían falta registros de bloques, objetos y entidades, tablas de jugabilidad, datos de generación, modelos y definiciones de recursos con el esquema que el cliente consume. El preparador actual obtiene esas tablas de la versión fijada de Minecraft. Una variante autónoma requeriría un generador propio y pruebas de arranque, mundos y guardado para ese conjunto de datos.
