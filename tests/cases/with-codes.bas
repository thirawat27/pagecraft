' QR codes and bar codes of the codemark package, with text of siamtext, in one program.
'$IMPORT:'pagecraft_codes'
'$IMPORT:'siamtext'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, s AS STRING, x AS LONG, y AS LONG, n AS LONG, dark AS LONG

TestTiming 0
Test "a QR code covers the squares that codemark made dark"
Fresh
s = PromptPayPayload("0812345678", 125.5)
PdfQr s, 0, 0, 100, "M", 0
d = PdfData
n = QrSize
FOR y = 0 TO n - 1
    FOR x = 0 TO n - 1: IF QrDark(x, y) THEN dark = dark + 1
    NEXT
NEXT
' the rectangles of the pattern: their area is that of the dark squares
ExpectNear Area(d) / (100 / n) ^ 2, dark, 0.5

Test "EAN-13 gets its last digit"
Fresh
PdfBarcode "ean13", "885123456789", 10, 10, 95, 40
d = PdfData
ExpectContains d, Hexed("8851234567898")
ExpectContains d, "10 "

Test "Code 128 without the text under it"
Fresh
PdfBarcode "code128", "ABC-1", 10, 10, 80, 20, 0
Expect INSTR(PdfData, "BT") = 0, "without " + "BT"

Test "a receipt in words"
ExpectText BahtText(125.5), "หนึ่งร้อยยี่สิบห้าบาทห้าสิบสตางค์"

TestDone

SUB Fresh
    PdfNew: PdfUnit "pt": PdfPageSize "200x200": PdfCompress 0: PdfDate "2026-12-14": PdfPage: PdfFont "Helvetica", 8
END SUB

' The sum of the areas of the rectangles (x y w h re) in d.
FUNCTION Area# (d AS STRING)
    DIM p AS LONG, q AS LONG, i AS LONG, w AS STRING, t AS DOUBLE, h AS DOUBLE
    p = INSTR(d, " re")
    DO WHILE p
        q = _INSTRREV(p - 1, d, " "): h = VAL(MID$(d, q + 1, p - q - 1))
        i = _INSTRREV(q - 1, d, " "): w = MID$(d, i + 1, q - i - 1)
        t = t + h * VAL(w)
        p = INSTR(p + 1, d, " re")
    LOOP
    Area# = t
END FUNCTION

FUNCTION Hexed$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s): r = r + RIGHT$("0" + HEX$(ASC(s, i)), 2): NEXT
    Hexed$ = r
END FUNCTION
