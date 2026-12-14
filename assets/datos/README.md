# Datos para el trabajo final / Data for the final project

Si no tenés datos propios, elegí uno de estos conjuntos. Todos se pueden usar y compartir citando la fuente; las referencias están listas en [`datos.bib`](datos.bib).
*If you don't have your own data, pick one of these. All of them can be used and shared with attribution; the references are ready in [`datos.bib`](datos.bib).*

| Archivo / File | Qué es / What it is | Filas / Rows | Licencia / License | Clave en datos.bib |
|---|---|---|---|---|
| [`../pinguinos.csv`](../pinguinos.csv) | Pingüinos de la península Antártica: especie, isla, medidas del pico y aletas, masa / Palmer penguins | 344 | CC0 | `horst2020` (en `referencias.bib`) |
| [`wine-quality.csv`](wine-quality.csv) | Vinos verdes portugueses (tintos y blancos): 11 mediciones químicas y la calidad según catadores / Portuguese vinho verde, 11 chemical measurements and tasters' quality score | 6497 | CC BY 4.0 | `cortez2009` |
| [`exoplanets.csv`](exoplanets.csv) | Exoplanetas confirmados: año y método de descubrimiento, período orbital, radio y masa (en Tierras), temperatura, distancia (pársecs) / Confirmed exoplanets | 6477 | Uso libre con agradecimiento / Free use with acknowledgment (ver abajo) | `nasaexoplanetas` |
| [`gdp-per-capita.csv`](gdp-per-capita.csv) | PIB per cápita por país y año, en dólares internacionales de 2011 / GDP per capita by country and year | 21586 | CC BY 4.0 | `bolt2024`, `owid2026pib` |

**Exoplanetas / Exoplanets.** La NASA pide este agradecimiento en todo lo que publiques con estos datos / NASA asks for this acknowledgment in anything you publish with these data:

> This research has made use of the NASA Exoplanet Archive, which is operated by the California Institute of Technology, under contract with the National Aeronautics and Space Administration under the Exoplanet Exploration Program.

**PIB / GDP.** Incluye regiones y el total mundial (filas sin `code`), además de países / Includes regions and the world total (rows without `code`) as well as countries.

**datos.gob.ar.** También podés usar cualquier conjunto del portal de datos abiertos de Argentina que tenga licencia CC BY explícita en su ficha. Citalo como dice la ficha. / You can also use any dataset from Argentina's open data portal whose page states a CC BY license.

Cómo se armaron / How they were built: vinos = los dos archivos de UCI unidos con una columna `type` (red/white), separados por comas; exoplanetas = tabla `pscomppars` del archivo de la NASA (consulta TAP, 14/12/2026); PIB = descarga de Our World in Data con las columnas renombradas.
