' A contact sheet: the PNG and JPEG pictures given on the command line, three to
' a row, with their names and sizes under them.
'
'   photos one.png two.jpg three.png

'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM pics(1 TO 100) AS STRING, n AS LONG, i AS LONG
DIM x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, cw AS DOUBLE, ch AS DOUBLE
FOR i = 1 TO _COMMANDCOUNT
    IF n < 100 THEN n = n + 1: pics(n) = COMMAND$(i)
NEXT
IF n = 0 THEN PRINT "Give the names of some PNG or JPEG pictures.": SYSTEM 1

PdfNew
PdfTitle "Contact sheet"
PdfFont "Helvetica", 8
PdfFooter "", "", "{page} / {pages}"
PdfPage
cw = 56: ch = 50
FOR i = 1 TO n
    IF i > 1 AND (i - 1) MOD 12 = 0 THEN PdfPage
    x = 15 + ((i - 1) MOD 3) * (cw + 6)
    y = 15 + (((i - 1) MOD 12) \ 3) * (ch + 15)
    ' as large as the cell allows, without changing its proportions
    w = cw: h = cw * PdfImageHeight(pics(i)) / PdfImageWidth(pics(i))
    IF h > ch THEN h = ch: w = ch * PdfImageWidth(pics(i)) / PdfImageHeight(pics(i))
    PdfImage pics(i), x + (cw - w) / 2, y + (ch - h), w, h
    PdfText x, y + ch + 2, pics(i)
    PdfText x, y + ch + 6, LTRIM$(STR$(PdfImageWidth(pics(i)))) + " x" + STR$(PdfImageHeight(pics(i))) + " pixels"
NEXT
PdfSave "photos.pdf"
PRINT "photos.pdf:"; n; "pictures on"; PdfPageCount; "page(s)"
