'===============================================================================
' pagecraft_codes ('$IMPORT:'pagecraft_codes')
'===============================================================================
' QR codes and bar codes on the pages of pagecraft, from the text they say:
'
'   '$IMPORT:'pagecraft_codes'
'   PdfPage
'   PdfQr "https://example.com", 20, 20, 30
'   PdfBarcode "ean13", "885123456789", 60, 20, 40, 18
'   PdfSave "codes.pdf"
'
' The codemark package makes the codes; they are drawn as shapes, sharp at any
' size. It is a module of its own so that programs without codes do not carry it.
'===============================================================================

'$IMPORT:'pagecraft'
'$IMPORT:'codemark'

' Draws the QR code of text in the square at (x, y), size wide and high, in the fill colour.
' level: how much of it can be lost, "L" (7%), "M" (15%, the default), "Q" or "H" (30%). border:
' how many squares around it stay free, inside size (readers want 4).
SUB PdfQr (text AS STRING, x AS DOUBLE, y AS DOUBLE, size AS DOUBLE, OPTIONAL level AS STRING = "M", OPTIONAL border AS LONG = 4)
    DIM n AS LONG, i AS LONG, j AS LONG, s AS STRING, m AS DOUBLE
    IF size <= 0 OR border < 0 OR border > 100 THEN pcFail "PdfQr: the code needs a size, and a border of 0 to 100"
    IF INSTR("|L|M|Q|H|", "|" + UCASE$(level) + "|") = 0 THEN pcFail "PdfQr: L, M, Q or H, not " + level
    IF QrMake(text, UCASE$(level)) = 0 THEN pcFail "PdfQr: " + CodeError
    n = QrSize
    m = size / (n + 2 * border)
    FOR j = 0 TO n - 1
        FOR i = 0 TO n - 1
            IF QrDark(i, j) THEN s = s + "1" ELSE s = s + "0"
        NEXT
        s = s + CHR$(10)
    NEXT
    PdfPattern s, x + border * m, y + border * m, n * m, n * m
END SUB

' Draws a bar code in the box at (x, y), w wide and h high, in the fill colour. kind: "ean13",
' "ean8", "upca" (digits; the last one, which checks them, may be left out) or "code128"
' (letters, digits and signs). caption -1 (the default) writes what it says under the bars,
' inside h, in the font of this moment. Leave room free on its left and right.
SUB PdfBarcode (kind AS STRING, text AS STRING, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, OPTIONAL caption AS LONG = -1)
    DIM bars AS STRING, under AS STRING, lh AS DOUBLE, al AS LONG, n AS LONG
    IF w <= 0 OR h <= 0 THEN pcFail "PdfBarcode: the code needs a width and a height"
    under = text
    SELECT CASE LCASE$(LTRIM$(RTRIM$(kind)))
        CASE "ean13", "ean-13": bars = Ean13Bars(text): n = 13
        CASE "ean8", "ean-8": bars = Ean8Bars(text): n = 8
        CASE "upca", "upc-a", "upc": bars = UpcaBars(text): n = 12
        CASE "code128", "code-128": bars = Code128Bars(text)
        CASE ELSE: pcFail "PdfBarcode: ean13, ean8, upca or code128, not " + kind
    END SELECT
    IF LEN(bars) = 0 THEN pcFail "PdfBarcode: " + CodeError
    IF LEN(text) = n - 1 THEN under = text + LTRIM$(STR$(EanCheckDigit(text)))
    IF caption THEN
        lh = PdfLineHeight
        IF lh >= h THEN pcFail "PdfBarcode: there is no room for the text under the bars"
    END IF
    PdfPattern bars, x, y, w, h - lh
    IF caption THEN
        al = pcgAlign: pcgAlign = 1
        PdfText x + w / 2, y + h - lh, under
        pcgAlign = al
    END IF
END SUB
