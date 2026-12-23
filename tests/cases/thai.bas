' Thai in Tahoma, the font of Windows (so this case runs on Windows only):
' marks placed by GPOS, the substitutions of GSUB ccmp, and lines broken
' between syllables. The checks compare positions, so a newer Tahoma passes.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM fp AS STRING, f AS LONG, w AS DOUBLE, i AS LONG
fp = ENVIRON$("WINDIR") + "\Fonts\tahoma.ttf"
PdfNew
PdfDate "2026-12-14"
PdfLoadFont "tahoma", fp
PdfFont "tahoma", 20
f = pcgFont
PRINT "mode (1 = GPOS):"; pcgFMode(f)

' ที่: the tone goes above the vowel, not into it
w = pcShape("ที่")
PRINT "ที่ tone above the vowel:"; Top(3) > Top(2) + 1
' น้ำ: the tone above the nikhahit of sara am, which stays one glyph
w = pcShape("น้ำ")
PRINT "น้ำ glyphs:"; pcgCN; " tone above sara am's ring:"; pcgGY(2) > 0
' ญู ฐุ: the tail of the consonant goes away under a vowel below (GSUB ccmp)
w = pcShape("ญู")
PRINT "ญู yo without its tail:"; pcgGId(1) <> pcGid(f, &HE0D)
w = pcShape("ฐุ")
PRINT "ฐุ tho than without its tail:"; pcgGId(1) <> pcGid(f, &HE10)
' ปี่: on a tall consonant the marks move to the left
w = pcShape("ปี่")
DIM px AS DOUBLE: px = pcgGX(2)
w = pcShape("บี่")
PRINT "ปี่ marks to the left of บี่'s:"; px < pcgGX(2)
' a word space breaks; U+200B breaks and is not drawn
PRINT "zero width space has no width:"; PdfTextWidth("กา" + CHR$(&HE2) + CHR$(&H80) + CHR$(&H8B) + "กา") = PdfTextWidth("กากา")

' lines broken between syllables, never inside one
DIM t AS STRING
t = "ภาษาไทยเขียนติดกันโดยไม่เว้นวรรคระหว่างคำ การตัดบรรทัดจึงต้องอาศัยกฎของพยางค์"
PdfUnit "pt"
pcWrap t, 150
FOR i = 1 TO pcgLineN
    PRINT "  ["; pcgLine(i); "]"
NEXT

PdfPage
PdfPrint t
PdfCompress 0
DIM d AS STRING
d = PdfData
PRINT "ToUnicode has ภ า ษ ไ ท ย:"; INSTR(d, "<0E20>") > 0; INSTR(d, "<0E32>") > 0; INSTR(d, "<0E29>") > 0; INSTR(d, "<0E44>") > 0; INSTR(d, "<0E17>") > 0; INSTR(d, "<0E22>") > 0
PdfSave "thai.pdf"

' "thai" and "thai-bold" are found without a PdfLoadFont
PdfNew: PdfCompress 0: PdfPage: PdfFont "Thai", 12: PdfPrint t: PdfFont "thai-bold": PdfPrint t
d = PdfData
PRINT "found:"; INSTR(d, "+Tahoma ") > 0; INSTR(d, "+Tahoma-Bold ") > 0

' the top of glyph k as drawn, in font units
FUNCTION Top# (k AS LONG)
    Top# = pcgGY(k) + pcGlyphTop(pcgFont, pcgGId(k))
END FUNCTION
