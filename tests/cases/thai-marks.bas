' Thai on every system: what thai.bas checks in Tahoma, in a font of boxes that comes on stdin
' as hex (thai-marks.in). It has all Thai letters, GPOS anchors for the marks, and GSUB ccmp
' rules that take the tails of yo and tho than away. A Thai font of the system is used at the
' end, when there is one: Tahoma, or those of Linux and macOS that PdfFont "thai" looks for.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM l AS STRING, h AS STRING, f AS LONG, w AS DOUBLE, i AS LONG, k AS LONG, px AS DOUBLE
DO
    LINE INPUT l
    IF l = "end" THEN EXIT DO
    h = h + l
LOOP
PdfNew
PdfDate "2026-12-14"
PdfLoadFontData "boxes", Unhex(h)
PdfFont "boxes", 20
f = pcgFont
PRINT "mode (1 = GPOS):"; pcgFMode(f)

' the glyphs, by what they stand for: the letter, x and y offset in font units
DIM t(1 TO 9) AS STRING
t(1) = "ที่": t(2) = "ปี่": t(3) = "น้ำ": t(4) = "ญู": t(5) = "ฐุ": t(6) = "ญา": t(7) = "กุ้ง": t(8) = "ป่า": t(9) = "ก็"
FOR i = 1 TO 9
    w = pcShape(t(i))
    PRINT "  "; t(i); " :"; w; ":";
    FOR k = 1 TO pcgCN
        PRINT STR$(CLNG(pcgGX(k))); ","; LTRIM$(STR$(CLNG(pcgGY(k))));
    NEXT
    PRINT
NEXT
w = pcShape("ที่")
PRINT "tone above the vowel:"; Top(3) > Top(2) + 1
w = pcShape("น้ำ")
PRINT "glyphs with sara am:"; pcgCN; " tone above its ring:"; pcgGY(2) > 0
w = pcShape("ญู")
PRINT "yo without its tail:"; pcgGId(1) <> pcGid(f, &HE0D);
w = pcShape("ญา")
PRINT " and with it:"; pcgGId(1) = pcGid(f, &HE0D)
w = pcShape("ฐุ")
PRINT "tho than without its tail:"; pcgGId(1) <> pcGid(f, &HE10)
w = pcShape("ปี่"): px = pcgGX(2)
w = pcShape("บี่")
PRINT "marks further left on a tall consonant:"; px < pcgGX(2)
PRINT "zero width space has no width:"; PdfTextWidth("กา" + CHR$(&HE2) + CHR$(&H80) + CHR$(&H8B) + "กา") = PdfTextWidth("กากา")

' lines broken between syllables, never inside one
DIM s AS STRING
s = "ภาษาไทยเขียนติดกันโดยไม่เว้นวรรคระหว่างคำ การตัดบรรทัดจึงต้องอาศัยกฎของพยางค์ ๆ ปลา ตรง หมา อยู่"
PdfUnit "pt"
FOR k = 60 TO 160 STEP 50
    pcWrap s, k
    PRINT "in"; k; "points:";
    FOR i = 1 TO pcgLineN: PRINT " ["; pcgLine(i); "]";: NEXT
    PRINT
NEXT

DIM d AS STRING, p AS STRING
PdfPage: PdfPrint s, "thai": PdfCompress 0
d = PdfData
PRINT "ToUnicode:"; Copied(d)
PdfSave "thai-marks.pdf"

p = PdfFindFont("tahoma.ttf;Loma.ttf;Garuda.ttf;NotoSansThai-Regular.ttf;Thonburi.ttc;Sarabun-Regular.ttf")
i = -1: k = -1
IF LEN(p) THEN
    PdfNew: PdfCompress 0: PdfPage: PdfFont "Thai", 12: PdfPrint s: i = Copied(PdfData)
    PdfNew: PdfCompress 0: PdfPage: PdfFont "thai-bold", 12: PdfPrint s: k = Copied(PdfData)
END IF
PRINT "a Thai font of the system, where there is one:"; i; k

' the top of glyph k as drawn, in font units
FUNCTION Top# (k AS LONG)
    Top# = pcgGY(k) + pcGlyphTop(pcgFont, pcgGId(k))
END FUNCTION

' can the letters be copied from the document?
FUNCTION Copied& (d AS STRING)
    DIM i AS LONG, c AS STRING
    c = "0E200E320E290E440E170E22"
    Copied& = INSTR(d, "/Subtype /Type0") > 0
    FOR i = 1 TO LEN(c) STEP 4
        IF INSTR(d, "> <" + MID$(c, i, 4) + ">") = 0 THEN Copied& = 0
    NEXT
END FUNCTION

FUNCTION Unhex$ (h AS STRING)
    DIM r AS STRING, i AS LONG
    r = SPACE$(LEN(h) \ 2)
    FOR i = 1 TO LEN(r): ASC(r, i) = VAL("&H" + MID$(h, i * 2 - 1, 2)): NEXT
    Unhex$ = r
END FUNCTION
