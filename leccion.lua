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
  local tiempo, instalar = txt(meta.tiempo), txt(meta.instalar)
  local datos = {}
  if tiempo ~= '' then table.insert(datos, '⏱ ' .. esc(tiempo) .. ' min') end
  if instalar ~= '' then table.insert(datos, (en() and 'You need: ' or 'Necesitás: ') .. esc(instalar)) end
  if #datos > 0 then
    table.insert(partes, '<p class="ld-datos">' .. table.concat(datos, ' · ') .. '</p>')
  end
  -- quien llega por una lección intermedia: el recorrido con certificado arranca en la 0
  table.insert(partes, '<div class="ld-recorrido" data-lesson="' .. n .. '"></div>')
  return pandoc.RawBlock('html', table.concat(partes, '\n'))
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

local function Div(d)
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
      end
      return doc
    end,
  },
}
