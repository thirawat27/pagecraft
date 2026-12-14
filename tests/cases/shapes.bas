' The drawing statements as the operators they write into the page, with the
' page's y axis turned (PDF counts from the bottom): colours, widths, dashes,
' lines, rectangles, rounded rectangles, circles, text and alignment.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

PdfNew "100x120"
PdfCompress 0
PdfPage
PdfLineColor 255, 0, 0
PdfLineWidth 1
PdfLine 10, 10, 90, 10
PdfFillColor 0, 128, 255
PdfRect 10, 20, 30, 10, "fill"
PdfLineColor 0, 0, 0
PdfDash 2, 1
PdfRect 50, 20, 30, 10
PdfDash 0, 0
PdfRoundRect 10, 40, 30, 20, 5, "both"
PdfCircle 70, 50, 10
PdfEllipse 50, 80, 20, 5, "fill"
PdfFont "Helvetica", 12
PdfTextColor 0, 128, 0
PdfText 10, 70, "left"
PdfAlign "right"
PdfText 90, 70, "right"
PdfAlign "center"
PdfText 50, 90, "(centre)"
PdfAlign "justify"
PdfTextBox 10, 92, 30, 0, "one two three four"

DIM d AS STRING, p AS LONG, q AS LONG
d = PdfData
p = INSTR(d, "stream" + CHR$(10)) + 7
q = INSTR(p, d, "endstream")
PRINT MID$(d, p, q - p);
