# HTML Visor para iPhone

[Abre el visor en Safari](https://breagamer.github.io/paginas-html/html-visor-ios/). Esta carpeta incluye una app web y un proyecto nativo basado en la [versión 1.2 para Android](../descargas/HTML-Visor.apk).

## Instalar desde el iPhone

1. Abre el enlace en Safari y toca **Compartir**.
2. Elige **Añadir a pantalla de inicio**. Si no aparece, busca **Editar acciones**.
3. Activa **Abrir como app web** si aparece y pulsa **Añadir**.
4. Abre **HTML Visor** desde su icono con internet la primera vez. Después puedes abrir archivos autónomos sin conexión mientras iOS conserve la caché.

## Usar el visor

- Pega una dirección y pulsa **Abrir enlace**. Si omites el protocolo, el visor usa HTTPS.
- Pulsa **Elegir archivo HTML** y selecciona un archivo .html o .htm en Archivos. Para abrir una página con imágenes, estilos o vídeos propios sin internet, integra los recursos en el HTML. El selector no importa carpetas.
- Si el HTML tiene un botón para cargar fotos, vídeos o documentos, tócalo y elige los archivos. Los formatos de vídeo dependen del dispositivo.
- Para salir de un vídeo en pantalla completa, usa su control de cierre. Para volver al menú, desliza hacia la derecha desde el borde izquierdo de la pantalla.

La app web muestra el contenido dentro de un marco. Si la página bloquea ese uso o requiere HTTP, vuelve al menú y toca **Abrir en el navegador**. Safari puede conservar los indicadores del sistema. La app web aísla el HTML local, lo que limita el almacenamiento y algunas funciones de JavaScript. La compatibilidad adicional con showOpenFilePicker se aplica a archivos locales y en la versión nativa también a enlaces.

El visor procesa el HTML localmente. El documento que abras puede ejecutar scripts, descargar recursos o enviar información por su cuenta. Elige archivos y páginas de confianza.

## Instalar la app nativa con Xcode

Esta versión usa SwiftUI y WKWebView en iPhone con iOS 16 o posterior. Carga los enlaces directamente y solicita acceso de lectura únicamente al documento local importado.

1. En un Mac con Xcode, descarga la carpeta completa. Abre HTMLVisor.xcodeproj.
2. En **Xcode → Settings → Accounts**, añade tu cuenta de Apple.
3. En el destino **HTMLVisor → Signing & Capabilities**, elige tu equipo y deja activada la firma automática. Si el identificador está ocupado, cambia com.breagamer.htmlvisor por uno único.
4. Conecta el iPhone, selecciónalo como destino y pulsa **Run**. Si iOS solicita el modo de desarrollador, sigue las indicaciones del dispositivo.

Con un equipo personal gratuito el perfil caduca a los siete días. Vuelve a compilar e instalar para renovarlo. Un IPA sin firmar requiere una firma válida antes de instalarlo.

[Instalación web en iPhone](https://support.apple.com/es-es/guide/iphone/iphea86e5236/ios) · [Firma con una cuenta de Apple](https://developer.apple.com/help/account/basics/about-your-developer-account/)

## Comprobar la compilación en un Mac

Desde esta carpeta se puede comprobar la compilación sin credenciales con el siguiente comando.

```sh
xcodebuild -project HTMLVisor.xcodeproj -target HTMLVisor -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
```

## Descarga de la compilación 1.2.0

[HTML-Visor-sin-firma.ipa](https://github.com/breagamer/paginas-html/raw/refs/heads/main/html-visor-ios/HTML-Visor-sin-firma.ipa) · [Resultado de GitHub Actions](https://github.com/breagamer/paginas-html/actions/runs/49686962952)

Paquete para iPhone arm64, iOS 16 o posterior. Para instalar desde Safari utiliza el enlace del principio. El IPA se ofrece para firmarlo con una cuenta de Apple.

SHA-256 del IPA

```text
c02915ccfcabcda79a8600badb1b48fb977bf3965f4152c790204b3accfc1e9a
```
