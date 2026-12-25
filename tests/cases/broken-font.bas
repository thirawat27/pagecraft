' A font with a short head table, and one that says it has no glyphs: an error of pagecraft and
' not of QBNex. The program runs itself once for each, as the error ends it.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM n AS LONG, t AS STRING, c AS LONG
IF LEN(COMMAND$) THEN
    PdfNew: PdfPage
    IF VAL(COMMAND$) = 1 THEN PdfLoadFontData "x", Font$(20, 5) ELSE PdfLoadFontData "x", Font$(54, 0)
    PdfFont "x", 12: PdfPrint "a": PRINT LEN(PdfData): SYSTEM
END IF
FOR n = 1 TO 2
    c = SHELL(CHR$(34) + COMMAND$(0) + CHR$(34) + STR$(n) + " > broken-font.txt 2>&1")
    OPEN "broken-font.txt" FOR INPUT AS #1: LINE INPUT #1, t: CLOSE #1
    PRINT "exit"; c; " "; t
NEXT

' a font with the tables it needs, all of zeros but for these two
FUNCTION Font$ (headLen AS LONG, glyphs AS LONG)
    DIM tags AS STRING, i AS LONG, r AS STRING, body AS STRING, tb AS STRING
    tags = "cmapglyfhheahmtxlocamaxphead"
    r = pcBE32(&H10000) + pcBE16(7) + STRING$(6, 0)
    FOR i = 1 TO 25 STEP 4
        SELECT CASE MID$(tags, i, 4)
            CASE "cmap" ' one group: the letter a is glyph 1
                tb = pcBE32(1) + pcBE16(3) + pcBE16(10) + pcBE32(12) + pcBE16(12) + pcBE16(0) + pcBE32(28) + pcBE32(0) + pcBE32(1) + pcBE32(97) + pcBE32(97) + pcBE32(1)
            CASE "maxp": tb = pcBE32(&H10000) + pcBE16(glyphs)
            CASE "head": tb = STRING$(headLen, 0)
            CASE ELSE: tb = STRING$(36, 0)
        END SELECT
        r = r + MID$(tags, i, 4) + pcBE32(0) + pcBE32(12 + 7 * 16 + LEN(body)) + pcBE32(LEN(tb))
        body = body + tb
    NEXT
    Font$ = r + body
END FUNCTION
