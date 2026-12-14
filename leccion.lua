-- Filtro de lecciones de «Documentos vivos».
--
-- En el encabezado de cada lección:
--   leccion: 3
--   tiempo: 15                      # minutos
--   instalar: "Nada"                # qué hace falta
--   evidencia:
--     tipo: taller                  # numero | texto | enlace | taller
--     etiqueta: "Pegá tu Markdown"  # opcional
--
-- El catálogo (`lecciones:`) está en _quarto-es.yml y _quarto-en.yml.
--
-- Arma:
--   * arriba, la curva con «estás acá», el tiempo y qué hace falta;
--   * `::: ld-enviar` + `:::`  -> el bloque Enviar (lo completa progress.html);
--   * `::: ld-taller` (adentro, opcional, un bloque de código con el texto inicial)
--     -> editor de Markdown con vista previa (lo completa assets/taller.js).
--     Con `docx="si"` suma el botón para traer un .docx.
--   * `::: ld-mapa` + `:::`  -> en la portada, las 12 lecciones por zona, con título
--     (progress.html marca las hechas y ofrece seguir donde quedaste).
--   * `::: ld-faq` con un `### Pregunta` por duda -> cada una plegable (<details>),
--     sin entrar al índice de la página.
--   * `::: ld-aprendiste` -> «Lo que aprendiste»: oculto hasta aprobar la lección
--     (progress.html le suma .ld-visible).

local meta = {}

local function txt(x) return x and pandoc.utils.stringify(x) or '' end
local function esc(s)
  return (s:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;'))
end
local function en() return txt(meta.lang):sub(1, 2) == 'en' end

local ZONAS = {
  es = { 'Sin instalar nada', 'Instalar tres cosas', 'Investigar' },
  en = { 'Nothing to install', 'Install three things', 'Research' },
}

local function curva(n)
  local zonas = {}
  for _, l in ipairs(meta.lecciones or {}) do
    local z = tonumber(txt(l.zona)) or 1
    zonas[z] = zonas[z] or {}
    table.insert(zonas[z], l)
  end
  local nombres = en() and ZONAS.en or ZONAS.es
  local partes = { '<nav class="ld-curva" aria-label="' .. (en() and 'Learning curve' or 'Curva de aprendizaje') .. '">' }
  for z = 1, 3 do
    if zonas[z] then
      table.insert(partes, '<div class="ld-zona ld-zona-' .. z .. '"><span class="ld-zona-nombre">' .. esc(nombres[z]) .. '</span><ol>')
      for _, l in ipairs(zonas[z]) do
        local k = tonumber(txt(l.num))
        local titulo = esc(txt(l.titulo))
        local archivo = txt(l.archivo)
        local clase = 'ld-paso' .. (k == n and ' ld-actual' or '')
        local num = '<span class="ld-num">' .. k .. '</span>'
        local cuerpo
        if k == n then
          cuerpo = num .. '<span class="ld-aca">' .. (en() and 'you are here' or 'estás acá') .. '</span>'
        elseif archivo ~= '' then
          cuerpo = '<a href="' .. esc(archivo) .. '.html" title="' .. titulo .. '">' .. num .. '</a>'
        else
          cuerpo = '<span title="' .. titulo .. '">' .. num .. '</span>'
          clase = clase .. ' ld-pronto'
        end
        table.insert(partes, '<li class="' .. clase .. '" data-lesson="' .. k .. '">' .. cuerpo .. '</li>')
      end
      table.insert(partes, '</ol></div>')
    end
  end
  table.insert(partes, '</nav>')
  local nav = table.concat(partes, '\n')
  -- cabecera (diseño océano v3): volanta, título, tiempo y qué hace falta, y la línea de subte
  local zona = 1
  for _, l in ipairs(meta.lecciones or {}) do
    if tonumber(txt(l.num)) == n then zona = tonumber(txt(l.zona)) or 1 end
  end
  local titulo = txt(meta.title):gsub('^[^·]*·%s*', '')
  local chips = {}
  local tiempo, instalar = txt(meta.tiempo), txt(meta.instalar)
  if tiempo ~= '' then table.insert(chips, '<span><i class="bi bi-clock" aria-hidden="true"></i>' .. esc(tiempo) .. ' min</span>') end
  if instalar ~= '' then
    table.insert(chips, '<span><i class="bi bi-box-seam" aria-hidden="true"></i>' .. (en() and 'You need: ' or 'Necesitás: ') .. esc(instalar) .. '</span>')
  end
  local cab = string.format(
    '<div class="m-leccion-cab ld-zona-%d" data-n="%d"><span class="m-volanta-l">%s %d · %s</span><h1>%s</h1><div class="m-chips">%s</div>%s</div>',
    zona, n, en() and 'Lesson' or 'Lección', n, esc(nombres[zona]), esc(titulo), table.concat(chips), nav)
  -- quien llega por una lección intermedia: el recorrido con certificado arranca en la 0
  return pandoc.RawBlock('html', cab .. '\n<div class="ld-recorrido" data-lesson="' .. n .. '"></div>')
end

local function mapa()
  local partes = { '<nav class="ld-curva ld-mapa" aria-label="' .. (en() and 'Lessons' or 'Lecciones') .. '">' }
  local nombres = en() and ZONAS.en or ZONAS.es
  for z = 1, 3 do
    local items = {}
    for _, l in ipairs(meta.lecciones or {}) do
      if (tonumber(txt(l.zona)) or 1) == z then
        local k = txt(l.num)
        table.insert(items, string.format(
          '<li class="ld-paso" data-lesson="%s"><a href="lessons/%s.html"><span class="ld-num">%s</span><span class="ld-titulo">%s</span></a></li>',
          esc(k), esc(txt(l.archivo)), esc(k), esc(txt(l.titulo))))
      end
    end
    if #items > 0 then
      table.insert(partes, '<div class="ld-zona ld-zona-' .. z .. '"><span class="ld-zona-nombre">' .. esc(nombres[z]) .. '</span><ol>')
      table.insert(partes, table.concat(items, '\n'))
      table.insert(partes, '</ol></div>')
    end
  end
  table.insert(partes, '</nav>')
  table.insert(partes, '<div class="ld-recorrido" data-inicio="1"></div>')
  return pandoc.RawBlock('html', table.concat(partes, '\n'))
end

local function evidencia()
  local e = meta.evidencia or {}
  return txt(e.tipo) ~= '' and txt(e.tipo) or 'texto', txt(e.etiqueta)
end

-- ---------- Portada (diseño océano v3) ----------
-- Los textos que se leen como contenido están en index.qmd / index.en.qmd, dentro de bloques:
--   ::: m-hero (con ::: m-archivos y ::: m-botones adentro)   ::: m-cifras   ::: m-lamina
--   ::: m-funciona   ::: m-autor
-- Acá solo quedan las ilustraciones (el .qmd del hero, la hoja de la lámina y el corrector),
-- que son dibujos con texto de ejemplo: van aria-hidden.
local ILU = {
  es = { qmd = 'informe.qmd', titulo = 'Pingüinos de la península', frase = 'Medimos <span class="r">`r nrow(pinguinos)`</span>\npingüinos.',
         base = 'informe', para = { 'para tu director', 'para la revista', 'para todo el mundo' },
         hoja = 'Medimos <span class="m-num">344</span> pingüinos de tres especies.', especies = { 'Adelia', 'Barbijo', 'Papúa' },
         piezas = { 'presentación', 'sitio', 'libro' },
         commits = { 'Sumo el pingüino 345', 'Corrijo la tabla 2 (revisión de JM)', 'Primer borrador' },
         envio = 'Lección 3 · tu envío', md = 'informe.md', enviar = 'Enviar',
         texto = '# Aves de Punta Lara\n\n| especie   | individuos |\n|-----------|-----------:|\n| Benteveo  |         12 |\n| Calandria |          7 |\n\nContamos **19 individuos**.[^1]\n\n[^1]: Censo del 2 de noviembre.',
         falta = 'Casi. Esto es lo que falta:',
         checks = { 'Tiene un título (# Título)', 'Tiene una tabla (| a | b |)', 'Tiene un enlace [texto](https://…)', 'Tiene una nota al pie ([^1] y su texto)' } },
  en = { qmd = 'report.qmd', titulo = 'Penguins of the peninsula', frase = 'We measured <span class="r">`r nrow(penguins)`</span>\npenguins.',
         base = 'report', para = { 'for your supervisor', 'for the journal', 'for everyone' },
         hoja = 'We measured <span class="m-num">344</span> penguins of three species.', especies = { 'Adélie', 'Chinstrap', 'Gentoo' },
         piezas = { 'slides', 'site', 'book' },
         commits = { 'Add penguin 345', 'Fix table 2 (JM’s review)', 'First draft' },
         envio = 'Lesson 3 · your submission', md = 'report.md', enviar = 'Send',
         texto = '# Birds of Punta Lara\n\n| species     | count |\n|-------------|------:|\n| Kiskadee    |    12 |\n| Mockingbird |     7 |\n\nWe counted **19 birds**.[^1]\n\n[^1]: Census of 2 November.',
         falta = 'Almost there. This is what is missing:',
         checks = { 'It has a heading (# Heading)', 'It has a table (| a | b |)', 'It has a link [text](https://…)', 'It has a footnote ([^1] and its text)' } },
}
local function ilu() return en() and ILU.en or ILU.es end

local function html(bloques) return pandoc.write(pandoc.Pandoc(bloques), 'html') end
local function html_inl(inl) return html({ pandoc.Plain(inl) }) end

-- quita «:», «;» o «.» del final de una lista de inlines (los rasgos se escriben como frase en el .qmd)
local function sin_final(inl)
  local s = html_inl(inl)
  return (s:gsub('^%s+', ''):gsub('[:;.]%s*$', ''))
end

local function hero(d)
  local t = ilu()
  local titulo = esc(txt(meta.title))
  local resaltado = txt(meta['resaltado'])
  if resaltado ~= '' then
    titulo = titulo:gsub(resaltado, '<span class="m-grad">' .. resaltado .. '</span>', 1)
  end
  local abre = '<section class="m-hero"><div class="m-hero-texto"><h1>' .. titulo .. '</h1>'
    .. '<p class="m-lead">' .. esc(txt(meta.subtitle)) .. '</p>'
  local qmd = '<div class="m-ilu" aria-hidden="true"><div class="m-qmd"><div class="m-qmd-barra"><i></i><i></i><i></i>' .. t.qmd .. '</div>'
    .. '<pre><span class="c">---</span>\n<span class="k">title:</span> <span class="s">"' .. t.titulo .. '"</span>\n'
    .. '<span class="k">format:</span> [docx, pdf, html]\n<span class="c">---</span>\n\n<span class="h">## '
    .. (en() and 'Results' or 'Resultados') .. '</span>\n\n' .. t.frase .. '<span class="m-cursor"></span></pre></div>'
    .. '<div class="m-salida s1"><b>DOCX</b><div><span>' .. t.base .. '.docx</span><small>' .. t.para[1] .. '</small></div></div>'
    .. '<div class="m-salida s2"><b>PDF</b><div><span>' .. t.base .. '.pdf</span><small>' .. t.para[2] .. '</small></div></div>'
    .. '<div class="m-salida s3"><b><i class="bi bi-globe2" style="font-size:1.1rem"></i></b><div><span>' .. t.base
    .. '.html</span><small>' .. t.para[3] .. '</small></div></div></div>'
  local out = { pandoc.RawBlock('html', abre) }
  for _, b in ipairs(d.content) do table.insert(out, b) end
  table.insert(out, pandoc.RawBlock('html', '</div>' .. qmd .. '</section>'))
  return out
end

local function cifras(d)
  local partes = { '<div class="m-cifras">' }
  for _, b in ipairs(d.content) do
    if b.t == 'BulletList' then
      for _, item in ipairs(b.content) do
        local inl = item[1].content
        local fuerte, resto = '', {}
        for i, x in ipairs(inl) do
          if i == 1 and x.t == 'Strong' then fuerte = html_inl(x.content) else table.insert(resto, x) end
        end
        table.insert(partes, '<div><strong>' .. fuerte .. '</strong><span>' .. sin_final(resto) .. '</span></div>')
      end
    end
  end
  table.insert(partes, '</div>')
  return pandoc.RawBlock('html', table.concat(partes))
end

-- cada ítem «**rasgo:** explicación;» -> <strong>rasgo</strong><span>explicación</span>
local function rasgos(d)
  local items = {}
  for _, b in ipairs(d.content) do
    if b.t == 'BulletList' then
      for _, item in ipairs(b.content) do
        local inl = item[1].content
        local fuerte, resto = '', {}
        for i, x in ipairs(inl) do
          if i == 1 and x.t == 'Strong' then fuerte = sin_final(x.content) else table.insert(resto, x) end
        end
        table.insert(items, { fuerte, sin_final(resto) })
      end
    end
  end
  return items
end

local function lamina(d)
  local t = ilu()
  local leyenda = {}
  for _, r in ipairs(rasgos(d)) do table.insert(leyenda, '<li><strong>' .. r[1] .. '</strong><span>' .. r[2] .. '</span></li>') end
  local commits = { 'a3f9c21', '7b1e04d', 'e52d9a0' }
  local hist = {}
  for i, c in ipairs(t.commits) do table.insert(hist, '<li><b>' .. commits[i] .. '</b>' .. c .. '</li>') end
  return pandoc.RawBlock('html', '<div class="m-lamina"><figure class="m-hoja f-docx" aria-hidden="true">'
    .. '<div class="m-parte"><span class="m-marca">1</span><div class="m-formatos"><span class="on">.docx</span><span>.pdf</span><span>.html</span></div></div>'
    .. '<h4>' .. t.titulo .. '</h4>'
    .. '<div class="m-parte"><span class="m-marca">2</span><p>' .. t.hoja .. '<span class="m-dato"></span></p></div>'
    .. '<div class="m-parte"><span class="m-marca">3</span><div class="m-barras"><i style="--h:88%"></i><i style="--h:40%"></i><i style="--h:72%"></i></div>'
    .. '<div class="m-ejes"><span>' .. table.concat(t.especies, '</span><span>') .. '</span></div></div>'
    .. '<div class="m-parte"><span class="m-marca">4</span><div class="m-piezas"><span>' .. table.concat(t.piezas, '</span><span>') .. '</span></div></div>'
    .. '<div class="m-parte"><span class="m-marca">5</span><ol class="m-historia">' .. table.concat(hist) .. '</ol></div>'
    .. '</figure><ol class="m-leyenda">' .. table.concat(leyenda) .. '</ol></div>')
end

local function funciona(d)
  local t = ilu()
  local puntos = {}
  for _, b in ipairs(d.content) do
    if b.t == 'BulletList' then
      for _, item in ipairs(b.content) do table.insert(puntos, html({ pandoc.Para(item[1].content) })) end
    end
  end
  local checks = { '<li class="m-resumen">' .. esc(t.falta) .. '</li>' }
  for i, c in ipairs(t.checks) do table.insert(checks, '<li' .. (i == 3 and ' class="no"' or '') .. '>' .. esc(c) .. '</li>') end
  return pandoc.RawBlock('html', '<div class="m-funciona"><div class="m-funciona-texto">' .. table.concat(puntos) .. '</div>'
    .. '<div class="m-corrector" aria-hidden="true"><div class="m-corrector-barra"><span>' .. t.envio .. '</span><span>' .. t.md .. '</span></div>'
    .. '<pre>' .. esc(t.texto) .. '</pre><div class="m-corrector-pie"><span class="m-enviar">' .. t.enviar .. '</span>'
    .. '<ul class="m-checks">' .. table.concat(checks) .. '</ul></div></div></div>')
end

local function Div(d)
  if d.classes:includes('m-archivos') then
    local codigos = {}
    d:walk({ Code = function(c) table.insert(codigos, '<code>' .. esc(c.text) .. '</code>') end })
    return pandoc.RawBlock('html', '<div class="m-archivos">' .. table.concat(codigos) .. '</div>')
  end
  if d.classes:includes('m-botones') then
    local inl = {}
    for _, b in ipairs(d.content) do
      if b.t == 'Para' or b.t == 'Plain' then for _, x in ipairs(b.content) do table.insert(inl, x) end end
    end
    return pandoc.Div({ pandoc.Plain(inl) }, d.attr)
  end
  if d.classes:includes('m-hero') then return hero(d) end
  if d.classes:includes('m-cifras') then return cifras(d) end
  if d.classes:includes('m-lamina') then return lamina(d) end
  if d.classes:includes('m-funciona') then return funciona(d) end
  if d.classes:includes('m-autor') then
    local out = { pandoc.RawBlock('html', '<div class="m-autor"><span class="m-avatar" aria-hidden="true">NK</span><div>') }
    for _, b in ipairs(d.content) do table.insert(out, b) end
    table.insert(out, pandoc.RawBlock('html', '</div></div>'))
    return out
  end
  if d.classes:includes('ld-faq') then
    local out, abierto = { pandoc.RawBlock('html', '<div class="ld-faq">') }, false
    for _, b in ipairs(d.content) do
      if b.t == 'Header' then
        if abierto then table.insert(out, pandoc.RawBlock('html', '</div></details>')) end
        table.insert(out, pandoc.RawBlock('html', '<details><summary>' .. html_inl(b.content):gsub('^<p>', ''):gsub('</p>%s*$', '') .. '</summary><div>'))
        abierto = true
      else
        table.insert(out, b)
      end
    end
    if abierto then table.insert(out, pandoc.RawBlock('html', '</div></details>')) end
    table.insert(out, pandoc.RawBlock('html', '</div>'))
    return out
  end
  if d.classes:includes('ld-aprendiste') then
    local tit = en() and 'What you learned' or 'Lo que aprendiste'
    local espera = en() and 'Pass the lesson and this section opens: a few things you did without noticing.'
      or 'Aprobá la lección y se abre esta parte: algunas cosas que hiciste sin darte cuenta.'
    local out = { pandoc.RawBlock('html', string.format(
      '<div class="ld-aprendiste" data-lesson="%s"><p class="ld-ap-tit">💡 %s</p><p class="ld-ap-espera">%s</p><div class="ld-ap-cuerpo">',
      esc(txt(meta.leccion)), tit, espera)) }
    for _, b in ipairs(d.content) do table.insert(out, b) end
    table.insert(out, pandoc.RawBlock('html', '</div></div>'))
    return out
  end
  local n = txt(meta.leccion)
  if d.classes:includes('ld-enviar') then
    local tipo, etiqueta = evidencia()
    return pandoc.RawBlock('html', string.format(
      '<div class="ld-envio" data-lesson="%s" data-tipo="%s" data-etiqueta="%s"></div>',
      esc(n), esc(tipo), esc(etiqueta)))
  end
  if d.classes:includes('ld-mapa') then
    return mapa()
  end
  if d.classes:includes('ld-taller') then
    local inicial = ''
    for _, b in ipairs(d.content) do
      if b.t == 'CodeBlock' then inicial = b.text end
    end
    return pandoc.RawBlock('html', string.format(
      '<div class="ld-taller column-page" data-lesson="%s" data-docx="%s"><textarea class="ld-inicial" hidden>%s</textarea></div>',
      esc(n), esc(d.attributes.docx or 'no'), esc(inicial)))
  end
end

return {
  { Meta = function(m) meta = m end },
  {
    Div = Div,
    Pandoc = function(doc)
      if meta.leccion then
        doc.blocks:insert(1, curva(tonumber(txt(meta.leccion))))
        doc.blocks:insert(pandoc.RawBlock('html', '<div class="ld-opinion" data-lesson="' .. tonumber(txt(meta.leccion)) .. '"></div>'))
      end
      return doc
    end,
  },
}
