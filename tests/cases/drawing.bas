' Paths, polygons, arcs, transparency, colours that run into each other, turning, clipping,
' patterns, templates, and the colour and the rotation of a page: the operators they write.
'$IMPORT:'pagecraft'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, x(1 TO 3) AS DOUBLE, y(1 TO 3) AS DOUBLE

TestTiming 0
Test "a path"
Fresh
PdfMoveTo 10, 10: PdfLineTo 50, 10: PdfCurveTo 60, 10, 60, 40, 50, 40: PdfClosePath
PdfDrawPath "both"
ExpectContains PdfData, "10 190 m" + CHR$(10) + "50 190 l" + CHR$(10) + "60 190 60 160 50 160 c" + CHR$(10) + "h" + CHR$(10) + "B"

Test "a path with a hole"
Fresh
PdfMoveTo 10, 10: PdfLineTo 90, 10: PdfLineTo 50, 90: PdfDrawPath "fill", -1
ExpectContains PdfData, "f*"

Test "a polygon"
Fresh
x(1) = 10: y(1) = 20: x(2) = 30: y(2) = 20: x(3) = 20: y(3) = 40
PdfPolygon x(), y(), 3, "fill"
d = PdfData
ExpectContains d, "10 180 m"
ExpectContains d, "20 160 l"

Test "a quarter of a circle from the right to the top"
Fresh
PdfArc 50, 50, 10, 0, 90
d = PdfData
ExpectContains d, "60 150 m"
ExpectContains d, " 50 160 c"

Test "a slice of a pie goes through its centre"
Fresh
PdfPie 50, 50, 10, 0, 90, "fill"
ExpectContains PdfData, "50 150 m"

Test "transparency is a graphics state"
Fresh
PdfAlpha 0.5, "multiply"
PdfRect 10, 10, 10, 10, "fill"
d = PdfData
ExpectContains d, "/ca 0.5"
ExpectContains d, "/BM /Multiply"
ExpectContains d, " gs"

Test "colours that run into each other are a shading"
Fresh
PdfGradient "right", 255, 0, 0, 0, 0, 255
PdfRect 10, 10, 50, 10, "fill"
d = PdfData
ExpectContains d, "/ShadingType 2"
ExpectContains d, "/C0 [1 0 0] /C1 [0 0 1]"
PdfFillColor 0, 0, 0
PdfGradient "radial", 255, 0, 0, 0, 0, 255
PdfCircle 50, 50, 10, "fill"
ExpectContains PdfData, "/ShadingType 3"

Test "push and pop bring the colours back"
Fresh
PdfFillColor 255, 0, 0
PdfPush
PdfRotate 90, 50, 50
PdfFillColor 0, 255, 0
PdfRect 10, 10, 10, 10, "fill"
PdfPop
PdfRect 30, 10, 10, 10, "fill"
d = PdfData
ExpectContains d, "0 1 -1 0 "
Expect INSTR(d, "1 0 0 rg") > INSTR(d, "0 1 0 rg"), "red again after the pop"

Test "every q has its Q, also with a PdfPush left open"
Fresh
PdfPush: PdfScale 2, 2: PdfRect 10, 10, 10, 10
PdfPush: PdfMove 5, 5: PdfRect 10, 10, 10, 10
d = PdfData
ExpectNumberOf d, "q", "Q"

Test "clipping"
Fresh
PdfPush
PdfClipRect 10, 10, 20, 20
PdfRect 0, 0, 100, 100, "fill"
PdfPop
d = PdfData
ExpectContains d, "W n"

Test "a pattern joins the squares beside each other"
Fresh
PdfPattern "110" + CHR$(10) + "001", 0, 0, 30, 20
d = PdfData
ExpectContains d, "0 190 20 10 re"
ExpectContains d, "20 180 10 10 re"

Test "a template is in the file once"
Fresh
PdfTemplate "logo", 20, 10
PdfRect 0, 0, 20, 10, "fill"
PdfTemplateEnd
PdfDrawTemplate "logo", 10, 10
PdfDrawTemplate "logo", 50, 10, 40
d = PdfData
ExpectEqual Times(d, "/Subtype /Form"), 1
ExpectEqual Times(d, " Do"), 2
ExpectContains d, "2 0 0 2 "

Test "the page: turned, coloured, with a watermark"
Fresh
PdfPageRotate -90
PdfPageColor 255, 255, 0
PdfWatermark "DRAFT"
d = PdfData
ExpectContains d, "/Rotate 270"
ExpectContains d, "1 1 0 rg"
ExpectContains d, "<4452414654>"

Test "a picture from a string is in the file once"
Fresh
PdfImageData Bytes("89504E470D0A1A0A0000000D49484452000000020000000108020000007B40E8DD0000000D49444154789C63F8CF0004FF01070001FFE2239E590000000049454E44AE426082"), 10, 10
PdfImageData Bytes("89504E470D0A1A0A0000000D49484452000000020000000108020000007B40E8DD0000000D49444154789C63F8CF0004FF01070001FFE2239E590000000049454E44AE426082"), 10, 50, 40
d = PdfData
ExpectEqual Times(d, "/Subtype /Image"), 1
ExpectContains d, "/Width 2 /Height 1"
ExpectContains d, "40 0 0 20 10 130 cm"

TestDone

SUB Fresh
    PdfNew "100x200": PdfUnit "pt": PdfPageSize "100x200": PdfCompress 0: PdfDate "2026-12-14"
    PdfPage
END SUB

' The lines a and b are as many as each other in d.
SUB ExpectNumberOf (d AS STRING, a AS STRING, b AS STRING)
    DIM p AS LONG, n AS LONG, m AS LONG
    DO
        p = INSTR(p + 1, d, CHR$(10) + a + CHR$(10)): IF p THEN n = n + 1
    LOOP WHILE p
    DO
        p = INSTR(p + 1, d, CHR$(10) + b + CHR$(10)): IF p THEN m = m + 1
    LOOP WHILE p
    ExpectEqual n, m
END SUB

' The bytes that the hex digits in s are.
FUNCTION Bytes$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s) STEP 2: r = r + CHR$(VAL("&H" + MID$(s, i, 2))): NEXT
    Bytes$ = r
END FUNCTION

' How many times part is in s.
FUNCTION Times& (s AS STRING, part AS STRING)
    DIM p AS LONG, n AS LONG
    p = INSTR(s, part)
    DO WHILE p: n = n + 1: p = INSTR(p + 1, s, part): LOOP
    Times& = n
END FUNCTION
