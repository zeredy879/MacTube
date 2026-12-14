<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <strong>Español</strong></p>

<p align="center"><img src="../assets/mactube.svg" alt="MacTube · macOS 14+ · Apple silicon + Intel" width="100%"></p>

<h2 align="center">YouTube en su propia ventana en tu Mac.</h2>

<p align="center">
  <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/MacTube-1.0.0-macOS-universal.zip"><strong>↓ Descargar para macOS · 1.0.0</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/tag/v1.0.0">Novedades</a>
  &nbsp; · &nbsp; <a href="https://github.com/zeredy879/MacTube/releases/download/v1.0.0/SHA256SUMS">SHA-256</a>
</p>

Abre MacTube para ver las recomendaciones de YouTube. Pulsa **⌘K** para buscar, pegar un enlace o abrir una lista de reproducción. Los vídeos, los Shorts, los directos y los comentarios comparten la misma ventana de WebKit.

## Primeros pasos

1. Descomprime el ZIP, arrastra `MacTube.app` a **Aplicaciones** y ábrela. La misma descarga funciona en equipos Mac con chip de Apple o procesador Intel y macOS 14 o posterior.
2. Haz clic en **Iniciar sesión** en YouTube. La página de Google se abrirá en la misma ventana. No necesitas una clave de API ni configurar Google Cloud. MacTube guarda los datos del sitio por separado de Safari y Chrome.
3. Elige el idioma de la app en **Ajustes del Sistema → General → Idioma y región → Aplicaciones**. Puedes cambiar el idioma de la web en el menú de YouTube.

> La app lleva una firma ad hoc y no se ha sometido a la notarización de Apple. Si macOS bloquea la descarga, puedes compilarla desde el código fuente.

## Atajos de teclado

| Teclas | Acción |
| --- | --- |
| <kbd>⌘K</kbd> | Buscar en YouTube o abrir un enlace |
| <kbd>⌘O</kbd> | Abrir un enlace del portapapeles |
| <kbd>⇧⌘C</kbd> | Copiar el enlace actual |
| <kbd>⌘[</kbd> / <kbd>⌘]</kbd> | Atrás / Adelante |
| <kbd>⌘R</kbd> | Recargar |
| <kbd>⌘1</kbd> / <kbd>⌘2</kbd> | Inicio / Suscripciones |
| <kbd>⌘3</kbd> / <kbd>⌘4</kbd> | Ver más tarde / Vídeos que me gustan |
| <kbd>⌘5</kbd> / <kbd>⌘6</kbd> | Historial / Listas de reproducción |
| <kbd>⇧⌘P</kbd> | Reproducir o pausar |
| <kbd>⌘=</kbd> / <kbd>⌘−</kbd> / <kbd>⌘0</kbd> | Ampliar / Reducir / Tamaño real |
| <kbd>⇧⌘B</kbd> | Abrir en el navegador |
| <kbd>⌘,</kbd> | Ajustes |

## Preguntas frecuentes

<details>
<summary>¿Por qué no veo recomendaciones al inicio?</summary>

YouTube decide qué aparece en la página de inicio. Al abrir una sesión nueva, puede pedirte que busques o veas algún vídeo primero.

</details>

<details>
<summary>¿Qué hago si Google no me permite iniciar sesión?</summary>

Google puede [restringir el acceso desde navegadores integrados](https://support.google.com/accounts/answer/7675428?hl=es). Pulsa **⇧⌘B** para abrir YouTube en el navegador predeterminado. La sesión del navegador es independiente de la de MacTube.

</details>

<details>
<summary>¿Dónde están los datos de las versiones preliminares?</summary>

Pulsa **⇧⌘L** para consultar la biblioteca local de la primera versión preliminar en modo de solo lectura. Esta versión ya no usa el cliente OAuth ni los tokens de la tercera versión preliminar. Puedes [revocar el acceso anterior](https://myaccount.google.com/connections?hl=es) por separado.

</details>

## Compilar desde el código fuente

Instala Xcode o las Command Line Tools con el SDK de macOS 14 o posterior y ejecuta estos comandos en el directorio del proyecto.

```sh
./test.sh
./build.sh --run
```

[Guía de compilación y publicación](../Development.md) · [Mejorar una traducción](../../CONTRIBUTING.md) · [Informar de un problema](https://github.com/zeredy879/MacTube/issues/new/choose)

---

MacTube es un proyecto independiente sin afiliación con Google ni YouTube. [Términos del Servicio](https://www.youtube.com/t/terms?hl=es) · [Política de Privacidad](https://policies.google.com/privacy?hl=es)
