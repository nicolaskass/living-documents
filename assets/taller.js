// Taller de «Documentos vivos»: editor de Markdown con vista previa al lado.
// Con data-docx="si", suma «Traer mi .docx»: pandoc (versión para navegador) lo convierte
// en la compu de la persona, sin subirlo a ningún lado. Se ve el original, el Markdown
// para editar y la vista previa, y «Ver cambios» compara lo editado con la conversión automática.
//
// Lo usa progress.html: window.ldTaller.valor(n) devuelve el Markdown del taller de la lección n.

const BASE = new URL('./', import.meta.url)            // .../assets/
const EN = (document.documentElement.lang || '').startsWith('en')
const T = EN ? {
  md: 'Markdown (edit here)', vista: 'Preview', original: 'Your .docx',
  traer: 'Bring my .docx', cargando: 'Loading pandoc (about 17 MB, only the first time)…',
  convirtiendo: 'Converting…', listo: 'Converted on your computer: the file was not uploaded anywhere.',
  error: 'Could not convert this file.', cambios: 'Show changes', vistaBtn: 'Show preview',
  sinCambios: 'No changes yet compared with the automatic conversion.',
  guardado: 'Saved in this browser.',
} : {
  md: 'Markdown (editá acá)', vista: 'Vista previa', original: 'Tu .docx',
  traer: 'Traer mi .docx', cargando: 'Cargando pandoc (unos 17 MB, solo la primera vez)…',
  convirtiendo: 'Convirtiendo…', listo: 'Convertido en tu compu: el archivo no se subió a ningún lado.',
  error: 'No se pudo convertir este archivo.', cambios: 'Ver cambios', vistaBtn: 'Ver vista previa',
  sinCambios: 'Todavía no hay cambios respecto de la conversión automática.',
  guardado: 'Guardado en este navegador.',
}

function cargarScript(src) {
  return new Promise((ok, mal) => {
    const s = document.createElement('script'); s.src = src; s.onload = ok; s.onerror = mal
    document.head.appendChild(s)
  })
}
const listas = Promise.all([
  cargarScript(new URL('vendor/markdown-it.min.js', BASE)),
  cargarScript(new URL('vendor/diff.min.js', BASE)),
  cargarScript(new URL('vendor/temml.min.js', BASE)),
  cargarScript(new URL('vendor/texmath.js', BASE)),
]).then(() => cargarScript(new URL('vendor/markdown-it-footnote.min.js', BASE)))
// ecuaciones: Temml las pasa a MathML, que el navegador dibuja solo
const css = document.createElement('link'); css.rel = 'stylesheet'; css.href = new URL('vendor/Temml-Local.css', BASE)
document.head.appendChild(css)

// ---------- pandoc en el navegador ----------
let moduloPandoc
async function pandoc(bytes, args) {
  const { WASI, File, OpenFile, ConsoleStdout, PreopenDirectory } = await import(new URL('vendor/wasi/index.js', BASE))
  if (!moduloPandoc) {
    // una sola copia para los dos idiomas: /en/assets/ usa la de /assets/
    const url = new URL('../pandoc/pandoc.wasm', BASE.href.replace(/\/en\/assets\/$/, '/assets/'))
    moduloPandoc = WebAssembly.compileStreaming(fetch(url))
      .catch(async () => WebAssembly.compile(await (await fetch(url)).arrayBuffer()))
  }
  const mod = await moduloPandoc
  const salida = new File([])
  let errores = ''
  const fds = [
    new OpenFile(new File([])),
    ConsoleStdout.lineBuffered(() => {}),
    ConsoleStdout.lineBuffered(l => { errores += l + '\n' }),
    new PreopenDirectory('/', new Map([['in.docx', new File(bytes)], ['out', salida]])),
  ]
  const wasi = new WASI(['pandoc', ...args, '/in.docx', '-o', '/out'], [], fds, { debug: false })
  const inst = await WebAssembly.instantiate(mod, { wasi_snapshot_preview1: wasi.wasiImport })
  const codigo = wasi.start(inst)
  if (codigo) throw new Error(errores || `pandoc salió con ${codigo}`)
  return new TextDecoder().decode(salida.data)
}
// Markdown de pandoc con tablas de barras (las que entiende todo el mundo)
const A_MD = ['-f', 'docx', '-t', 'markdown-simple_tables-multiline_tables-grid_tables+pipe_tables', '--wrap=none']
const A_HTML = ['-f', 'docx', '-t', 'html']

// ---------- interfaz ----------
function el(tag, clase, texto) {
  const e = document.createElement(tag)
  if (clase) e.className = clase
  if (texto) e.textContent = texto
  return e
}

function armar(caja) {
  const n = caja.dataset.lesson
  const clave = 'ld-taller-' + n
  const conDocx = caja.dataset.docx === 'si'
  const inicial = caja.querySelector('.ld-inicial')?.value || ''
  caja.innerHTML = ''

  const barra = el('div', 'ld-taller-barra')
  const estado = el('span', 'ld-chico')
  const paneles = el('div', 'ld-taller-paneles')
  const pOriginal = el('section', 'ld-panel ld-panel-original'); pOriginal.hidden = true
  const pMd = el('section', 'ld-panel')
  const pVista = el('section', 'ld-panel')
  pOriginal.append(el('h4', '', T.original), el('div', 'ld-original'))
  const area = el('textarea', 'ld-md form-control'); area.spellcheck = false
  area.setAttribute('aria-label', T.md)
  pMd.append(el('h4', '', T.md), area)
  const tituloVista = el('h4', '', T.vista)
  const vista = el('div', 'ld-vista')
  pVista.append(tituloVista, vista)
  paneles.append(pOriginal, pMd, pVista)
  caja.append(barra, paneles)

  let automatico = null       // Markdown que salió de pandoc, para comparar
  let modoCambios = false
  let md

  // Los comentarios <!-- … --> no salen en el documento generado: la vista previa tampoco los muestra.
  // Se respetan los que estén dentro de código (bloques con ``` o ~~~, o entre comillas invertidas).
  function sinComentarios(t) {
    return t.split(/(^(?:```|~~~)[^\n]*\n[\s\S]*?^(?:```|~~~)[ \t]*$)/m).map((parte, i) => i % 2 ? parte
      : parte.split(/(`[^`\n]*`)/).map((x, j) => j % 2 ? x : x.replace(/<!--[\s\S]*?-->/g, '')).join('')).join('')
  }

  function pintar() {
    if (!md) return
    if (modoCambios && automatico !== null) {
      const partes = Diff.diffWordsWithSpace(automatico, area.value)
      vista.replaceChildren(...partes.map(p => {
        const s = el(p.added ? 'ins' : p.removed ? 'del' : 'span', '', p.value)
        return s
      }))
      if (!partes.some(p => p.added || p.removed)) vista.replaceChildren(el('p', 'ld-chico', T.sinCambios))
      vista.classList.add('ld-diff')
    } else {
      vista.innerHTML = md.render(sinComentarios(area.value))
      vista.classList.remove('ld-diff')
    }
  }
  let espera
  area.addEventListener('input', () => {
    clearTimeout(espera)
    espera = setTimeout(() => { pintar(); localStorage.setItem(clave, area.value); estado.textContent = T.guardado }, 250)
  })

  if (conDocx) {
    const entrada = el('input'); entrada.type = 'file'; entrada.accept = '.docx'; entrada.hidden = true
    const btn = el('button', 'btn btn-outline-primary btn-sm', T.traer); btn.type = 'button'
    const btnCambios = el('button', 'btn btn-outline-secondary btn-sm', T.cambios); btnCambios.type = 'button'
    btnCambios.hidden = true
    btn.addEventListener('click', () => entrada.click())
    btnCambios.addEventListener('click', () => {
      modoCambios = !modoCambios
      btnCambios.textContent = modoCambios ? T.vistaBtn : T.cambios
      tituloVista.textContent = modoCambios ? T.cambios : T.vista
      pintar()
    })
    entrada.addEventListener('change', async () => {
      const f = entrada.files[0]; if (!f) return
      btn.disabled = true
      estado.textContent = moduloPandoc ? T.convirtiendo : T.cargando
      try {
        const bytes = new Uint8Array(await f.arrayBuffer())
        const [mdTexto, html] = [await pandoc(bytes, A_MD), await pandoc(bytes, A_HTML)]
        automatico = mdTexto
        area.value = mdTexto
        localStorage.setItem(clave, mdTexto)
        const original = pOriginal.querySelector('.ld-original')
        original.innerHTML = html      // salida de pandoc sobre un archivo propio, en la compu de la persona
        pOriginal.hidden = false
        paneles.classList.add('ld-tres')
        btnCambios.hidden = false
        estado.textContent = T.listo
        pintar()
      } catch (e) {
        console.error(e)
        estado.textContent = T.error
      } finally { btn.disabled = false; entrada.value = '' }
    })
    barra.append(btn, btnCambios, entrada)
  }
  barra.append(estado)

  area.value = localStorage.getItem(clave) ?? inicial
  listas.then(() => {
    md = window.markdownit({ html: false, linkify: true, typographer: true }).use(window.markdownitFootnote).use(window.texmath, { engine: window.temml, delimiters: 'dollars' })
    pintar()
  })
  return { valor: () => area.value, inicial }
}

const valores = {}
document.querySelectorAll('.ld-taller').forEach(caja => { valores[caja.dataset.lesson] = armar(caja) })
window.ldTaller = {
  valor: n => (valores[n] ? valores[n].valor() : null),
  // ¿es el texto de ejemplo sin tocar? (espacios aparte)
  esEjemplo: n => !!valores[n] && valores[n].valor().replace(/\s+/g, '') === valores[n].inicial.replace(/\s+/g, ''),
}
