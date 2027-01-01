# 🧩 EbonAPI

**Servicios comunes para los addons de Ebonhold.**

[EbonAPI](https://github.com/Siphelis/EbonAPI) es un addon diseñado para ofrecer funciones comunes que otros addons pueden usar directamente.

Proporciona, entre otros, servicios para comunicarse con el servidor, intercambiar datos entre jugadores, gestionar los datos guardados, compartir un idioma común, detectar actualizaciones o supervisar el rendimiento.

Los addons pueden usar solo los servicios que necesitan. Conservan sus funciones y sus datos, y pueden confiar toda o parte de su interfaz a la ventana de [EbonAPI](https://github.com/Siphelis/EbonAPI).

[EbonAPI](https://github.com/Siphelis/EbonAPI) incluye nueve módulos. Cada uno es un addon propio: active los que quiera y los demás nunca se cargan.

| Módulo                                                                   | Qué hace                                                                                                                                        |
| ------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| [AutoCallboard](https://github.com/Siphelis/autocallboard)               | Toma los contratos que quiera del Tablón de Llamada del Héroe, le lleva hasta ellos y graba sus rutas.                                          |
| [EbonBuilds](https://github.com/Siphelis/EbonBuilds)                     | Valora los ecos para sus builds, los elige por usted y comparte sus builds con otros jugadores.                                                 |
| [SkillTreeAutoLoad](https://github.com/Siphelis/SkillTreeAutoLoad)       | Guarda sus configuraciones del Árbol de Cenizas y restaura una con un solo clic.                                                                |
| [ActionBars](https://siphelis.github.io/EbonAPI/modules/actionbars/)     | Hasta diez barras de acción extra de doce botones, colocadas donde quiera y asignadas a sus propias teclas.                                     |
| [EbonRoad](https://siphelis.github.io/EbonAPI/modules/ebonroad/)         | En tierra, la flecha de AutoCallboard toma el camino más rápido hacia su objetivo: caminos, puentes, ascensores, o a nado cuando ahorra tiempo. |
| [EbonSpecs](https://siphelis.github.io/EbonAPI/modules/ebonspecs/)       | Muestra en la ventana de talentos los árboles y glifos que usan otros jugadores.                                                                |
| [EbonVault](https://siphelis.github.io/EbonAPI/modules/ebonvault/)       | Una ventana para todas sus bolsas y otra para cada uno de sus bancos, con búsqueda y filtros.                                                   |
| [MerchantTabs](https://siphelis.github.io/EbonAPI/modules/merchanttabs/) | Abre los mercaderes con varios menús en una sola ventana: cada menú se convierte en una pestaña.                                                |
| [Toolbelt](https://siphelis.github.io/EbonAPI/modules/toolbelt/)         | Ventanas para el Vendedor y el Ojo del carroñero del Estuche de herramientas.                                                                   |

[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md)

Desarrolladores: la [documentación para desarrolladores](https://siphelis.github.io/EbonAPI/), en inglés, explica cómo conectar un addon a [EbonAPI](https://github.com/Siphelis/EbonAPI).

---

## Tabla de contenidos

- [Por qué EbonAPI](#-por-qué-ebonapi)
- [Características](#-características)
- [Instalación](#-instalación)
- [La ventana de EbonAPI](#-la-ventana-de-ebonapi)
- [Anatomía del código](#-anatomía-del-código--cómo-funciona)
- [Idiomas](#-idiomas)
- [Licencia y créditos](#-licencia-y-créditos)

---

## 🔥 Por qué EbonAPI

Varios addons pueden necesitar las mismas funciones: comunicarse con el servidor de Ebonhold, enviar datos a otros jugadores, gestionar un idioma común, guardar datos o comprobar si hay una nueva versión disponible.

[EbonAPI](https://github.com/Siphelis/EbonAPI) reúne estas funciones y las pone a disposición de los addons que quieran usarlas.

Así, un addon puede conectarse a los servicios que ofrece [EbonAPI](https://github.com/Siphelis/EbonAPI) en lugar de tener que crear su propia gestión de estas funciones.

[EbonAPI](https://github.com/Siphelis/EbonAPI) se encarga entonces de su funcionamiento común: recepción de los mensajes del servidor, gestión de las colas de envío, intercambios entre jugadores, datos compartidos, idioma, diagnóstico y avisos de actualización.

Cada addon sigue siendo independiente en su funcionamiento y elige qué servicios de [EbonAPI](https://github.com/Siphelis/EbonAPI) quiere usar.

Cuando varios addons usan el mismo servicio, [EbonAPI](https://github.com/Siphelis/EbonAPI) también puede gestionarlo de forma centralizada. Un mensaje común del servidor, por ejemplo, puede procesarse una sola vez y transmitirse después a los addons afectados.

## ✨ Características

### Comunicación con el servidor

[EbonAPI](https://github.com/Siphelis/EbonAPI) ofrece a los addons una interfaz común para comunicarse con las funciones que ponen a su disposición el servidor de Ebonhold y ProjectEbonhold.

[EbonAPI](https://github.com/Siphelis/EbonAPI) puede procesar los datos recibidos y ponerlos a disposición de los addons que los necesitan.

Esto incluye, entre otros, datos relacionados con las runs, los builds de ecos, las cenizas y las demás funciones que ofrece el servidor.

### Comunicación entre jugadores

Los addons pueden usar [EbonAPI](https://github.com/Siphelis/EbonAPI) para intercambiar datos con otros jugadores que usan las mismas funciones.

[AutoCallboard](https://github.com/Siphelis/autocallboard) usa especialmente este servicio para compartir las rutas guardadas por los jugadores con los demás usuarios del addon.

[EbonAPI](https://github.com/Siphelis/EbonAPI) se encarga de transmitir esos datos y de entregarlos al addon correspondiente.

Los intercambios técnicos siguen siendo invisibles en las ventanas de chat del jugador.

### Gestión de los envíos

Los mensajes que envían los addons pasan por una cola común gestionada por [EbonAPI](https://github.com/Siphelis/EbonAPI).

Los envíos se acompasan para respetar los límites anti-flood de World of Warcraft y evitar que varios addons envíen a la vez sus propios flujos de mensajes.

### Datos compartidos

[EbonAPI](https://github.com/Siphelis/EbonAPI) puede conservar y poner a disposición ciertos datos comunes para que varios addons puedan usarlos sin que cada uno tenga que obtenerlos o procesarlos por separado.

Aun así, cada addon conserva sus propios datos cuando solo afectan a su funcionamiento.

### Idioma común

Los addons pueden usar el sistema de idioma que ofrece [EbonAPI](https://github.com/Siphelis/EbonAPI).

Sigue el idioma de su cliente de juego, para todos los addons que usan este servicio.

Si un addon no tiene traducción a ese idioma, usa automáticamente el inglés sin cambiar el idioma de los demás addons.

### Avisos de actualización

Un addon puede declarar a [EbonAPI](https://github.com/Siphelis/EbonAPI) su versión y su enlace de descarga.

[EbonAPI](https://github.com/Siphelis/EbonAPI) puede entonces detectar cuándo circula entre los jugadores una versión más reciente y mostrar un aviso de actualización.

Este aviso solo se muestra una vez por sesión para cada nueva versión detectada.

### Builds de ecos

[EbonAPI](https://github.com/Siphelis/EbonAPI) puede ofrecer a los addons las funciones necesarias para obtener e intercambiar la información relacionada con los builds de ecos.

[EbonBuilds](https://github.com/Siphelis/EbonBuilds) usa este servicio, en particular, para compartir la clase y los builds de un jugador con los demás usuarios.

La información solo se vuelve a enviar cuando se detecta un cambio.

### Interfaz común

[EbonAPI](https://github.com/Siphelis/EbonAPI) tiene su propia ventana de ajustes, que se abre desde el menú del juego.

Los addons pueden mostrar allí sus ajustes, con la misma apariencia para todos, o conservar su propia interfaz y seguir la apariencia elegida en [EbonAPI](https://github.com/Siphelis/EbonAPI): colores, escala, opacidad, sombra, esquinas y lado de las pestañas.

Sus elecciones siempre prevalecen sobre los valores que un addon define para sí mismo.

### Diagnóstico y rendimiento

[EbonAPI](https://github.com/Siphelis/EbonAPI) incluye varias herramientas para comprobar su funcionamiento y el de los addons que usan sus servicios.

La página **Rendimiento** muestra el tiempo de CPU y la memoria que usan la interfaz y sus addons.

La página **Problemas** enumera lo que [EbonAPI](https://github.com/Siphelis/EbonAPI) y sus addons rechazaron o no pudieron hacer.

## 📦 Instalación

1. Descargue la última versión de [**EbonAPI**](https://github.com/Siphelis/EbonAPI/releases/latest).
2. Descomprima **todas** las carpetas del archivo en:
   `Interface/AddOns/`
3. En la pantalla de selección de AddOns de World of Warcraft, compruebe que **[EbonAPI](https://github.com/Siphelis/EbonAPI)** esté activado.
4. En el juego, abra la ventana de [EbonAPI](https://github.com/Siphelis/EbonAPI) (**Esc → EbonAPI**), pestaña **Addons**. Marque **Activado** en los módulos que quiera y haga clic en **Recargar la interfaz**.

La carpeta `EbonAPI` es el addon en sí. Las carpetas `EbonAPI-*` son sus módulos.

[EbonAPI](https://github.com/Siphelis/EbonAPI) pone sus funciones a disposición de los addons instalados que quieran usarlas. Sus ajustes están en su propia ventana: consulte [La ventana de EbonAPI](#-la-ventana-de-ebonapi).

Los addons compatibles detectan [EbonAPI](https://github.com/Siphelis/EbonAPI) y pueden conectarse entonces a los servicios que admiten.

## 🪟 La ventana de EbonAPI

[EbonAPI](https://github.com/Siphelis/EbonAPI) no tiene comandos slash: todo pasa por su ventana.

Ábrala desde el menú del juego (**Esc → EbonAPI**) o desde las opciones de interfaz, pestaña AddOns.

Los addons son pestañas en la parte inferior de la ventana. **Rendimiento**, **Cola de envío** y **Problemas** son botones redondos en el lateral.

| Pestaña o botón    | Contenido                                                                                                                                                                                                                                                                                                                                                                                                                   |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Addons**         | Los addons que usan [EbonAPI](https://github.com/Siphelis/EbonAPI) y sus versiones. Los módulos incluidos con [EbonAPI](https://github.com/Siphelis/EbonAPI) también tienen una casilla para activarlos o desactivarlos.                                                                                                                                                                                                    |
| **EbonAPI**        | El botón de [EbonAPI](https://github.com/Siphelis/EbonAPI) en el minimapa, las opciones de visualización del diario de ProjectEbonhold, la velocidad de carrera y los fotogramas por segundo en la ventana de [AutoCallboard](https://github.com/Siphelis/autocallboard), el skin y sus animaciones, colores, escala, opacidad, sombra bajo las ventanas, esquinas, lado de los botones redondos y bloqueo de las ventanas. |
| Las demás pestañas | Los ajustes que cada addon confía a [EbonAPI](https://github.com/Siphelis/EbonAPI).                                                                                                                                                                                                                                                                                                                                         |
| **Rendimiento**    | El tiempo de CPU y la memoria que usan la interfaz y sus addons.                                                                                                                                                                                                                                                                                                                                                            |
| **Cola de envío**  | Los mensajes en espera de envío y los ya enviados.                                                                                                                                                                                                                                                                                                                                                                          |
| **Problemas**      | Lo que [EbonAPI](https://github.com/Siphelis/EbonAPI) y sus addons rechazaron o no pudieron hacer.                                                                                                                                                                                                                                                                                                                          |

Cuatro iconos arriba a la derecha muestran los ajustes de una página como lista, mosaico, mazo de cartas o cartas volteables. Cada página conserva su elección. El cuadro de búsqueda encuentra un ajuste en todas las pestañas.

Para informar de un problema, adjunte una captura de la página **Problemas**.

Muestra qué addon está implicado, su versión y qué salió mal.

## 🧠 Anatomía del código — cómo funciona

[EbonAPI](https://github.com/Siphelis/EbonAPI) está organizado en varios módulos que corresponden a los servicios que pone a disposición de los addons.

| Carpeta / archivo       | Función                                                                                                                                                                                                         |
| ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Core/`                 | Funciones comunes de [EbonAPI](https://github.com/Siphelis/EbonAPI): eventos, temporizadores, datos guardados, registro interno y medición del rendimiento.                                                     |
| `Server/`               | Servicios de comunicación con el servidor de Ebonhold y ProjectEbonhold, y gestión de los datos del servidor que pueden ponerse a disposición de los addons: runs, builds, cenizas, etc.                        |
| `Net/`                  | Servicios de comunicación entre jugadores: cola de envío, susurros, perfiles de ecos, datos compartidos entre addons y avisos de actualización.                                                                 |
| `Language/`, `Locales/` | Gestión del servicio de idioma común y de las traducciones propias de [EbonAPI](https://github.com/Siphelis/EbonAPI).                                                                                           |
| `UI/`                   | La ventana de [EbonAPI](https://github.com/Siphelis/EbonAPI): su aspecto, los ajustes de apariencia comunes, los ajustes de los addons y las páginas propias de [EbonAPI](https://github.com/Siphelis/EbonAPI). |
| `Boot.lua`              | Inicialización de [EbonAPI](https://github.com/Siphelis/EbonAPI) y puesta en marcha de sus servicios.                                                                                                           |
| `EbonAPI.toc`           | Manifiesto del addon: metadatos, variable guardada `EbonAPIDB` y orden de carga de los archivos.                                                                                                                |

Así, los addons que usan [EbonAPI](https://github.com/Siphelis/EbonAPI) pueden conectarse a los distintos servicios según sus necesidades, sin tener que ocuparse de su funcionamiento interno.

## 🌍 Idiomas

[EbonAPI](https://github.com/Siphelis/EbonAPI) está disponible por completo en:

- inglés
- francés
- alemán
- español

El idioma es el de su cliente de juego: no hay nada que elegir. Con un cliente en otro idioma, [EbonAPI](https://github.com/Siphelis/EbonAPI) se muestra en inglés.

También ofrece un servicio de idioma que pueden usar otros addons.

Si un addon no tiene traducción a su idioma, usa automáticamente su versión inglesa.

## 📜 Licencia y créditos

Addon desarrollado por **Siphelis**.

Diseñado para ProjectEbonhold, la interfaz del cliente del servidor Ebonhold.

[EbonAPI](https://github.com/Siphelis/EbonAPI) se distribuye bajo la [PolyForm Strict License 1.0.0](LICENSE).

Puede usarlo con fines no comerciales, pero **no puede venderlo, modificarlo ni redistribuirlo**.

Esto incluye, en particular:

- publicarlo en un sitio de addons
- incluirlo en un pack de addons
- redistribuir una copia
- difundir una versión modificada

Cualquier uso de este tipo requiere un permiso previo.
