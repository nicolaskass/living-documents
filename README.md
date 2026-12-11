# Living documents / Documentos vivos

A free course, in English and Spanish, on writing research documents in plain text with git and Quarto. Twelve short lessons, at your own pace, for people who write in Word and don't come from computing. You keep sending `.docx` files: what changes is where they come from.

Un curso gratuito, en español y en inglés, para escribir documentos de investigación en texto plano con git y Quarto. Doce lecciones cortas, a tu ritmo, para quien escribe en Word y no viene de la informática. Vas a seguir mandando `.docx`: lo que cambia es de dónde salen.

**→ [nicolaskass.github.io/living-documents](https://nicolaskass.github.io/living-documents/)**

Questions / preguntas: [Discussions](https://github.com/nicolaskass/living-documents/discussions).

## Build the site / Armar el sitio

You need [Quarto](https://quarto.org) and R with the [babelquarto](https://docs.ropensci.org/babelquarto/) package. / Hace falta Quarto y R con el paquete babelquarto.

```r
babelquarto::render_website(preview = FALSE)
```

The site is written to `_site/`; on every push to `main`, a GitHub Action builds it and publishes it to Pages. Spanish is the source: each `*.en.qmd` file is a translation of its `.qmd` and records the Spanish version it comes from in `translated-from`. / El sitio queda en `_site/`; con cada push a `main`, una GitHub Action lo arma y lo publica en Pages. El español es la fuente: cada `*.en.qmd` es la traducción de su `.qmd` y anota en `translated-from` de qué versión sale.

## License / Licencia

Lessons: CC BY-NC-SA 4.0. Code and examples: MIT. Details in [LICENSE.md](LICENSE.md). / Lecciones: CC BY-NC-SA 4.0. Código y ejemplos: MIT. Detalle en [LICENSE.md](LICENSE.md).

© 2026 Nicolás Kass
