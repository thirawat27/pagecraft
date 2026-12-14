' PNG pictures of every kind (decoded by the module's inflate when they have
' transparency, are interlaced or have 16 bits) and JPEG pictures (passed
' through). The pictures come on stdin as hex (images.in) and are written to
' files first.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM nm(1 TO 20) AS STRING, n AS LONG, l AS STRING, h AS STRING, i AS LONG, f AS LONG
DO
    LINE INPUT l
    IF l = "done" THEN EXIT DO
    n = n + 1: nm(n) = l: h = ""
    DO
        LINE INPUT l
        IF l = "end" THEN EXIT DO
        h = h + l
    LOOP
    WriteFile nm(n), Unhex(h)
LOOP

PdfNew
PdfDate "2026-12-14"
PdfCompress 0
PdfPage
FOR i = 1 TO n
    PdfImage nm(i), 15 + ((i - 1) MOD 4) * 45, 15 + ((i - 1) \ 4) * 40, 40
    PRINT nm(i); ":"; PdfImageWidth(nm(i)); "x"; PdfImageHeight(nm(i))
NEXT
PdfImage nm(1), 15, 200, 20, 10       ' used again: stored once

DIM d AS STRING, p AS LONG, q AS LONG, o AS STRING, k AS LONG, s AS STRING
d = PdfData
PRINT "image objects:"; Count(d, "/Subtype /Image")
PRINT "drawn:"; Count(d, " Do" + CHR$(10))
p = INSTR(d, "/Subtype /Image")
DO WHILE p
    q = INSTR(p, d, ">>" + CHR$(10) + "stream" + CHR$(10))
    o = MID$(d, p, q - p)
    k = VAL(MID$(o, INSTR(o, "/Length ") + 8))
    s = MID$(d, q + 10, k)
    ' the dictionary without its /Length, and the bytes of the stream
    o = LEFT$(o, INSTR(o, " /Length") - 1) + MID$(o, INSTR(INSTR(o, "/Length ") + 8, o, " "))
    IF INSTR(o, "/FlateDecode") AND INSTR(o, "/DecodeParms") = 0 THEN s = pcInflate(s, -1)
    PRINT o; " | bytes:"; LEN(s); "hash "; LEFT$(pcHashHex(s), 8)
    p = INSTR(p + 1, d, "/Subtype /Image")
LOOP
PdfSave "images.pdf"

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

SUB WriteFile (f AS STRING, s AS STRING)
    DIM h AS LONG
    h = FREEFILE
    OPEN f FOR OUTPUT AS #h: CLOSE #h
    OPEN f FOR BINARY AS #h: PUT #h, , s: CLOSE #h
END SUB
