' The first steps: text in the standard fonts, wrapped and aligned, shapes and
' colours, a text box, a link, and a second page that lies on its side.

'$IMPORT:'pagecraft'
$CONSOLE:ONLY

PdfNew                                  ' A4, millimetres, 15 mm margins
PdfTitle "Hello, PDF"
PdfAuthor "pagecraft"
PdfPage

PdfFont "Helvetica-Bold", 24
PdfPrint "Hello, PDF"
PdfFont "Times-Roman", 12
PdfPrint "This paragraph wraps at the right margin by itself. Text in the standard fonts " + _
         "can have any letter of Western European languages: café, naïve, Größe, 5 €."
PdfSpace 3

DIM how(1 TO 4) AS STRING, i AS LONG
how(1) = "left": how(2) = "center": how(3) = "right": how(4) = "justify"
PdfFont "Helvetica", 10
FOR i = 1 TO 4
    PdfAlign how(i)
    PdfPrint UCASE$(how(i)) + ": the quick brown fox jumps over the lazy dog, and then the " + _
             "dog wakes up and jumps over the fox, again and again, until both of them are tired."
    PdfSpace 2
NEXT
PdfAlign "left"

' twelve of the 14 standard fonts (the other two are Symbol and ZapfDingbats)
DIM f(1 TO 12) AS STRING
f(1) = "Helvetica": f(2) = "Helvetica-Bold": f(3) = "Helvetica-Oblique": f(4) = "Helvetica-BoldOblique"
f(5) = "Times-Roman": f(6) = "Times-Bold": f(7) = "Times-Italic": f(8) = "Times-BoldItalic"
f(9) = "Courier": f(10) = "Courier-Bold": f(11) = "Courier-Oblique": f(12) = "Courier-BoldOblique"
FOR i = 1 TO 12
    PdfFont f(i), 11
    PdfText 15 + ((i - 1) MOD 3) * 62, PdfY + ((i - 1) \ 3) * 6, f(i)
NEXT
PdfSpace 26

' shapes
DIM y AS DOUBLE: y = PdfY
PdfLineWidth 0.5
PdfLineColor 0, 0, 0
PdfFillColor 255, 210, 60
PdfRect 15, y, 40, 25, "both"
PdfFillColor 90, 170, 250
PdfRoundRect 62, y, 40, 25, 5, "fill"
PdfLineColor 200, 30, 30
PdfCircle 125, y + 12.5, 12.5
PdfFillColor 120, 200, 120
PdfEllipse 167, y + 12.5, 22, 10, "both"
PdfLineColor 0, 0, 0
PdfDash 2, 1
PdfLine 15, y + 32, 195, y + 32
PdfDash 0, 0

' a text box, and the text that did not fit in it
PdfFont "Times-Italic", 11
PdfLineColor 150, 150, 150: PdfLineWidth 0.2
PdfRect 15, y + 40, 85, 14
PdfTextBox 17, y + 42, 81, 10, "A text box keeps its text inside it. What does not fit is given back by PdfOverflow, so it can go on in the next box, as here."
PdfRect 110, y + 40, 85, 14
PdfTextBox 112, y + 42, 81, 10, PdfOverflow

' a link
PdfFont "Helvetica", 11
PdfTextColor 0, 70, 180
PdfTextLink 15, y + 60, "github.com/thirawat27/pagecraft", "https://github.com/thirawat27/pagecraft"
PdfTextColor 0, 0, 0

' a page on its side, of another size
PdfPage "A5 landscape"
PdfFont "Helvetica-Bold", 30
PdfAlign "center"
PdfText PdfPageWidth / 2, PdfPageHeight / 2 - 10, "A5, landscape"
PdfAlign "left"

PdfSave "hello.pdf"
PRINT "hello.pdf:"; PdfPageCount; "pages"
