# Uso: quarto pandoc -o ref.docx --print-default-data-file reference.docx
#      python3 hacer_plantilla.py ref.docx assets/plantilla.docx es-AR
#      python3 hacer_plantilla.py ref.docx assets/template.docx en-GB
# Plantilla genérica del curso: parte del reference.docx de pandoc y cambia
# letras (Georgia en el texto, Arial en los títulos), color de títulos, tamaño,
# idioma y página A4 con márgenes de 2,5 cm.
import sys, zipfile, re
src, dst, lang = sys.argv[1], sys.argv[2], sys.argv[3]
zin = zipfile.ZipFile(src)
zout = zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED)
for it in zin.infolist():
    d = zin.read(it.filename)
    if it.filename == 'word/theme/theme1.xml':
        t = d.decode()
        t = t.replace('<a:latin typeface="Aptos Display"', '<a:latin typeface="Arial"', 1)
        t = t.replace('<a:latin typeface="Aptos"', '<a:latin typeface="Georgia"', 1)
        t = re.sub(r'(<a:accent1>\s*<a:srgbClr val=")[0-9A-F]{6}', r'\g<1>2E6B4F', t)
        d = t.encode()
    elif it.filename == 'word/styles.xml':
        t = d.decode()
        t = t.replace('<w:sz w:val="24" />\n        <w:szCs w:val="24" />\n        <w:lang w:val="en-US"',
                      f'<w:sz w:val="22" />\n        <w:szCs w:val="22" />\n        <w:lang w:val="{lang}"', 1)
        assert f'w:val="{lang}"' in t
        t = t.replace('w:val="0F4761"', 'w:val="22503B"')
        d = t.encode()
    elif it.filename == 'word/document.xml':
        t = d.decode()
        t = t.replace('<w:sectPr>', '<w:sectPr><w:pgSz w:w="11906" w:h="16838" /><w:pgMar w:top="1418" w:right="1418" w:bottom="1418" w:left="1418" w:header="709" w:footer="709" w:gutter="0" />', 1)
        d = t.encode()
    zout.writestr(it, d)
zout.close()
