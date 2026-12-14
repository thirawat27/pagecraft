' Embedded TrueType fonts, without the fonts of the system: three small test
' fonts come on stdin as hex (fonts.in). They have boxes for letters, Latin and
' Thai, and differ in how Thai marks are placed:
'   gpos   GPOS mark and mkmk anchors and a GSUB ccmp rule (yo loses its tail)
'   pua    the shifted forms at U+F700... of the older Windows Thai fonts
'   plain  neither: the marks are moved by the boxes of the glyphs
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM nm(1 TO 3) AS STRING, fd(1 TO 3) AS STRING, n AS LONG, l AS STRING, h AS STRING, i AS LONG
DO
    LINE INPUT l
    IF l = "done" THEN EXIT DO
    n = n + 1: nm(n) = l: h = ""
    DO
        LINE INPUT l
        IF l = "end" THEN EXIT DO
        h = h + l
    LOOP
    fd(n) = Unhex(h)
LOOP

PdfNew
PdfDate "2026-12-14"
PdfUnit "pt"
FOR i = 1 TO n
    PdfLoadFontData nm(i), fd(i)
NEXT
PdfLoadFontData "full", fd(1), "full"

DIM f AS LONG, s AS STRING, t(1 TO 6) AS STRING, k AS LONG
' Hello: H 600 + e 500 + l 260 + l 260 + o 500 = 2120 units of 1000
FOR i = 1 TO n
    PdfFont nm(i), 10
    PRINT nm(i); ": mode"; pcgFMode(pcgFont); " Hello at 10 pt:"; PdfTextWidth("Hello"); " Thai:"; PdfTextWidth("ที่น้ำ")
NEXT

' the glyphs and where they go: glyph id, x and y offset in font units
t(1) = "ที่": t(2) = "ปี่": t(3) = "น้ำ": t(4) = "ญุ": t(5) = "ทุ่": t(6) = "กิ้"
FOR i = 1 TO n
    PdfFont nm(i), 10
    f = pcgFont
    PRINT nm(i)
    FOR k = 1 TO 6
        s = "  " + t(k) + " :"
        h = STR$(pcShape(t(k)))
        PRINT s; Glyphs$
    NEXT
NEXT

' a document with the four fonts, then read back
PdfPage
FOR i = 1 TO n
    PdfFont nm(i), 20
    PdfPrint "Hello ที่ น้ำ ญุ ปี่"
NEXT
PdfFont "full", 20
PdfPrint "Hello"
PdfCompress 0
DIM d AS STRING, p AS LONG, o AS STRING
d = PdfData
PRINT "Type0 fonts:"; Count(d, "/Subtype /Type0"); " CIDFontType2:"; Count(d, "/Subtype /CIDFontType2"); " Identity-H:"; Count(d, "/Encoding /Identity-H")
PRINT "ToUnicode:"; Count(d, "/ToUnicode"); " W arrays:"; Count(d, "/W [")
p = INSTR(d, "/BaseFont /")
DO WHILE p
    o = MID$(d, p + 11, INSTR(p + 11, d, " ") - p - 11)
    IF INSTR(o, "/") = 0 AND INSTR(MID$(d, p - 40, 40), "Type0") THEN PRINT "  font "; o
    p = INSTR(p + 1, d, "/BaseFont /")
LOOP
' the font programs: the whole font as it was, and subsets of the same size
' (glyph ids stay) with the glyphs that are not used emptied
p = INSTR(d, "/Length1 ")
DO WHILE p
    k = VAL(MID$(d, p + 9))
    o = MID$(d, INSTR(p, d, "stream" + CHR$(10)) + 7, k)
    PRINT "  font program:"; k; "bytes, the full font:"; (o = fd(1)); " tables"; TableList(o); " glyphs with outlines"; Outlined(o)
    p = INSTR(p + 1, d, "/Length1 ")
LOOP
PRINT "ToUnicode of tho, mai ek, sara am:"; INSTR(d, "> <0E17>") > 0; INSTR(d, "> <0E48>") > 0; INSTR(d, "> <0E33>") > 0
PdfSave "fonts.pdf"

' the shaped glyphs of pcShape
FUNCTION Glyphs$
    DIM i AS LONG, r AS STRING, x0 AS DOUBLE
    FOR i = 1 TO pcgCN
        r = r + STR$(pcgGId(i)) + "@" + LTRIM$(STR$(CLNG(pcgGX(i)))) + "," + LTRIM$(STR$(CLNG(pcgGY(i))))
    NEXT
    Glyphs$ = r
END FUNCTION

FUNCTION TableList$ (o AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 0 TO pcU16(o, 4) - 1
        r = r + " " + RTRIM$(MID$(o, 13 + i * 16, 4))
    NEXT
    TableList$ = r
END FUNCTION

FUNCTION Outlined& (o AS STRING)
    DIM i AS LONG, lo AS LONG, ng AS LONG, c AS LONG, a AS LONG, b AS LONG, lf AS LONG
    FOR i = 0 TO pcU16(o, 4) - 1
        SELECT CASE MID$(o, 13 + i * 16, 4)
            CASE "loca": lo = pcU32(o, 12 + i * 16 + 8)
            CASE "maxp": ng = pcU16(o, pcU32(o, 12 + i * 16 + 8) + 4)
            CASE "head": lf = pcU16(o, pcU32(o, 12 + i * 16 + 8) + 50)
        END SELECT
    NEXT
    FOR i = 0 TO ng - 1
        IF lf THEN a = pcU32(o, lo + 4 * i): b = pcU32(o, lo + 4 * i + 4) ELSE a = 2 * pcU16(o, lo + 2 * i): b = 2 * pcU16(o, lo + 2 * i + 2)
        IF b > a THEN c = c + 1
    NEXT
    Outlined& = c
END FUNCTION

FUNCTION Count& (d AS STRING, k AS STRING)
    DIM p AS LONG, n AS LONG
    p = INSTR(d, k)
    DO WHILE p
        n = n + 1: p = INSTR(p + 1, d, k)
    LOOP
    Count = n
END FUNCTION

FUNCTION Unhex$ (h AS STRING)
    DIM r AS STRING, i AS LONG
    r = SPACE$(LEN(h) \ 2)
    FOR i = 1 TO LEN(h) \ 2
        ASC(r, i) = VAL("&H" + MID$(h, i * 2 - 1, 2))
    NEXT
    Unhex = r
END FUNCTION
