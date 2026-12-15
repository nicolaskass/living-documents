// Acepta solo los pull requests de la lección 9 que agregan el archivo propio en egresados/.
// Corre con pull_request_target: no ejecuta nada del pull request, solo lee su diff por la API.
import { readFileSync } from 'node:fs'

const MAX = 80

// files: lista de /pulls/{n}/files; autor: login de quien abrió el pull request
export function evaluar(files, autor) {
  const enEgresados = files.some(f => f.filename.startsWith('egresados/'))
  if (!enEgresados) return { ok: false, ajeno: true, motivos: [] }
  const motivos = []
  const esperado = `egresados/${autor}.txt`.toLowerCase()
  if (files.length !== 1) motivos.push(['Tiene que agregar un solo archivo, y este pull request toca ' + files.length + '.', 'It must add a single file, and this pull request touches ' + files.length + '.'])
  const f = files.find(x => x.filename.toLowerCase() === esperado)
  if (!f) {
    motivos.push([`El archivo tiene que llamarse \`egresados/${autor}.txt\`, con tu usuario de GitHub.`, `The file must be named \`egresados/${autor}.txt\`, after your GitHub username.`])
    return { ok: false, ajeno: false, motivos }
  }
  if (f.status !== 'added') motivos.push(['El archivo tiene que ser nuevo, y este ya existía.', 'The file must be new, and this one already existed.'])
  const lineas = (f.patch || '').split('\n').filter(l => l.startsWith('+') && !l.startsWith('+++')).map(l => l.slice(1).trim()).filter(Boolean)
  if (lineas.length !== 1) motivos.push(['Adentro tiene que haber una sola línea, con tu nombre.', 'The file must contain a single line, with your name.'])
  else {
    const n = lineas[0]
    const largo = [...n].length
    if (largo < 2 || largo > MAX) motivos.push([`El nombre tiene que tener entre 2 y ${MAX} caracteres.`, `The name must be between 2 and ${MAX} characters long.`])
    if (/[<>]|:\/\/|www\.|[\u0000-\u001f\u007f]/i.test(n)) motivos.push(['El nombre no puede llevar enlaces ni los signos < y >.', 'The name cannot contain links or the < and > signs.'])
  }
  return { ok: motivos.length === 0, ajeno: false, motivos, nombre: lineas[0] }
}

async function api(metodo, ruta, cuerpo) {
  const r = await fetch('https://api.github.com' + ruta, {
    method: metodo,
    headers: { authorization: 'Bearer ' + process.env.GH_TOKEN, accept: 'application/vnd.github+json', 'content-type': 'application/json', 'user-agent': 'living-documents-egresados' },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  })
  const t = await r.text()
  if (!r.ok) throw new Error(`${metodo} ${ruta} → ${r.status} ${t.slice(0, 300)}`)
  return t ? JSON.parse(t) : null
}

async function main() {
  const ev = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, 'utf8'))
  const pr = ev.pull_request
  const repo = ev.repository.full_name
  const autor = process.env.AUTOR || pr.user.login
  const seco = process.env.SECO === '1'
  const files = await api('GET', `/repos/${repo}/pulls/${pr.number}/files?per_page=100`)
  const v = evaluar(files, autor)
  console.log(JSON.stringify({ pr: pr.number, autor, ...v }))
  if (seco) return
  const comentar = body => api('POST', `/repos/${repo}/issues/${pr.number}/comments`, { body })
  if (v.ok) {
    await api('PUT', `/repos/${repo}/pulls/${pr.number}/merge`, { merge_method: 'squash', sha: pr.head.sha, commit_title: `Egresado: ${autor} (#${pr.number})` })
    await comentar(`¡Listo, @${autor}! Tu nombre ya está en \`egresados/\`. Felicitaciones por llegar hasta acá.\n\nDone, @${autor}! Your name is now in \`egresados/\`. Well done for getting this far.`)
    return
  }
  await api('POST', `/repos/${repo}/issues/${pr.number}/labels`, { labels: ['revisar'] })
  if (v.ajeno) {
    await comentar('Gracias por la propuesta. Este pull request no es el de la lección 9, así que queda para revisión manual.\n\nThanks for the suggestion. This is not the lesson 9 pull request, so it will be reviewed by hand.')
    return
  }
  const es = v.motivos.map(m => '- ' + m[0]).join('\n')
  const en = v.motivos.map(m => '- ' + m[1]).join('\n')
  await comentar(`Todavía no se puede aceptar automáticamente:\n\n${es}\n\nSi lo corregís en este mismo pull request, se vuelve a revisar. Para aprobar la lección 9 alcanza con que el pull request esté abierto.\n\n---\n\nIt can't be accepted automatically yet:\n\n${en}\n\nIf you fix it in this same pull request, it's checked again. To pass lesson 9, an open pull request is enough.`)
}

if (process.env.GITHUB_EVENT_PATH) main().catch(e => { console.error(e.message); process.exit(1) })
