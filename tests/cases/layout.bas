' Units, page sizes, text widths in the standard fonts, wrapping, text boxes,
' and the cursor of PdfPrint running onto new pages.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

PdfNew
PRINT "A4 mm"; PdfPageWidth; PdfPageHeight
PdfPageSize "A5 landscape": PRINT "A5 landscape"; PdfPageWidth; PdfPageHeight
PdfPageSize "Letter": PRINT "Letter"; PdfPageWidth; PdfPageHeight
PdfUnit "in": PRINT "Letter in"; PdfPageWidth; PdfPageHeight
PdfUnit "pt": PRINT "Letter pt"; PdfPageWidth; PdfPageHeight
PdfUnit "cm": PdfPageSize "10x15": PRINT "10x15 cm"; PdfPageWidth; PdfPageHeight
PdfUnit "mm": PdfPageSize "10x15 landscape": PRINT "10x15 mm landscape"; PdfPageWidth; PdfPageHeight
PdfPageSize "A4"

' widths from the font metrics: "Hello" in Helvetica is 2278/1000 of the size
PdfUnit "pt"
PdfFont "Helvetica", 10: PRINT "Hello Helvetica 10pt:"; PdfTextWidth("Hello")
PdfFont "Helvetica-Bold", 10: PRINT "Hello Helvetica-Bold 10pt:"; PdfTextWidth("Hello")
PdfFont "Times-Roman", 12: PRINT "Hello Times 12pt:"; PdfTextWidth("Hello")
PdfFont "Courier", 10: PRINT "Courier 10 letters:"; PdfTextWidth("abcdefghij")
PdfFont "helvetica", 10: PRINT "euro and e-acute:"; PdfTextWidth("€é")
PRINT "a soft hyphen has no width:"; PdfTextWidth("co" + CHR$(&HC2) + CHR$(&HAD) + "op") = PdfTextWidth("coop")
PdfFont "Times-Roman", 10: PdfLineSpacing 1.2: PRINT "line height:"; PdfLineHeight
PdfLineSpacing 1.25

' wrapping: the same text in narrower and narrower columns
DIM t AS STRING, w AS LONG
t = "The quick brown fox jumps over the lazy dog. Pack my box with five dozen liquor jugs."
PdfFont "Helvetica", 10
FOR w = 400 TO 100 STEP -100
    PRINT "lines at width"; w; ":"; PdfTextHeight(w, t) / PdfLineHeight
NEXT
PRINT "two paragraphs:"; PdfTextHeight(400, "one" + CHR$(10) + "two") / PdfLineHeight
PRINT "empty line between:"; PdfTextHeight(400, "one" + CHR$(10) + CHR$(10) + "two") / PdfLineHeight
PRINT "a word longer than the line:"; PdfTextHeight(30, "abcdefghijklmnopqrstuvwxyz") / PdfLineHeight

' a text box with room for two lines gives the rest back
PdfPage
PdfTextBox 50, 50, 150, PdfLineHeight * 2, t
PRINT "overflow: ["; PdfOverflow; "]"
PdfTextBox 50, 150, 150, 0, PdfOverflow
PRINT "after it: ["; PdfOverflow; "]"

' PdfPrint goes on to new pages by itself
PdfUnit "mm"
PdfAt 15, 15
DIM i AS LONG
FOR i = 1 TO 120
    PdfPrint "Line" + STR$(i)
NEXT
PRINT "pages after 120 lines:"; PdfPageCount; "on page"; PdfPageNumber
PRINT "cursor x:"; PdfX
PdfSetPage 1
PRINT "back on page"; PdfPageNumber; "of"; PdfPageCount
PdfPage "A6"
PRINT "A6 page"; PdfPageNumber; PdfPageWidth; PdfPageHeight

' an alignment for one PdfPrint: the ones after it are as before
DIM a AS STRING, b AS STRING
FOR i = 1 TO 2
    PdfNew: PdfDate "2026-12-14": PdfCompress 0: PdfPage
    IF i = 1 THEN
        PdfPrint "one", "center": PdfPrint "two": PdfAlign "right": PdfPrint "three", "LEFT": PdfPrint "four"
        a = PdfData
    ELSE
        PdfAlign "center": PdfPrint "one": PdfAlign "left": PdfPrint "two": PdfPrint "three": PdfAlign "right": PdfPrint "four"
        b = PdfData
    END IF
NEXT
PRINT "the same as PdfAlign around it:"; a = b
