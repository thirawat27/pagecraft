' A sales report in the standard fonts: a bar chart drawn with rectangles and a
' table of 120 rows that goes on over several pages, its header row on each
' one, with "Page X of Y" at the bottom.

'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM region(1 TO 4) AS STRING, sales(1 TO 4) AS DOUBLE, i AS LONG
region(1) = "North": region(2) = "South": region(3) = "East": region(4) = "West"

PdfNew "A4"
PdfTitle "Sales report 2026"
PdfAuthor "pagecraft example"
PdfDate "2026-12-14 09:00:00"

PdfFont "Helvetica", 8
PdfTextColor 120, 120, 120
PdfHeader "Sales report 2026", "", "Northwind Trading"
PdfFooter "Made with pagecraft", "", "Page {page} of {pages}"
PdfTextColor 0, 0, 0

PdfPage
PdfFont "Helvetica-Bold", 22
PdfPrint "Sales report 2026"
PdfFont "Helvetica", 11
PdfTextColor 80, 80, 80
PdfPrint "Orders of the year by region, and every order with its amount. The numbers are made up " + _
         "by the program, the same every time it runs."
PdfTextColor 0, 0, 0
PdfSpace 4

' the orders, made up
DIM n AS LONG: n = 120
DIM ord(1 TO n) AS LONG, rg(1 TO n) AS LONG, amt(1 TO n) AS DOUBLE, seed AS LONG
seed = 7
FOR i = 1 TO n
    seed = (seed * 1103515245 + 12345) AND &H7FFFFFFF
    rg(i) = 1 + (seed \ 65536) MOD 4
    amt(i) = 100 + (seed MOD 90000) / 10
    ord(i) = 26000 + i
    sales(rg(i)) = sales(rg(i)) + amt(i)
NEXT

' the chart
DIM x0 AS DOUBLE, y0 AS DOUBLE, ch AS DOUBLE, bw AS DOUBLE, mx AS DOUBLE, h AS DOUBLE
x0 = 30: y0 = PdfY + 6: ch = 60: bw = 25
FOR i = 1 TO 4: IF sales(i) > mx THEN mx = sales(i)
NEXT
PdfLineColor 200, 200, 200: PdfLineWidth 0.2
FOR i = 0 TO 4
    PdfLine x0, y0 + ch - ch * i / 4, x0 + 150, y0 + ch - ch * i / 4
NEXT
PdfFont "Helvetica", 9
FOR i = 1 TO 4
    h = ch * sales(i) / mx
    PdfFillColor 40 + i * 40, 110, 200 - i * 30
    PdfRect x0 + 10 + (i - 1) * 36, y0 + ch - h, bw, h, "fill"
    PdfAlign "center"
    PdfText x0 + 10 + (i - 1) * 36 + bw / 2, y0 + ch + 2, region(i)
    PdfText x0 + 10 + (i - 1) * 36 + bw / 2, y0 + ch - h - 5, Money(sales(i))
    PdfAlign "left"
NEXT
PdfAt 15, y0 + ch + 12

' the table
PdfFont "Helvetica-Bold", 14
PdfPrint "Orders"
PdfSpace 1
PdfTableStripes 244, 246, 250
PdfTable "25,1*,30,35", "left,left,center,right"
PdfFont "Helvetica-Bold", 10
PdfTableHeader "Order|Customer|Region|Amount"
PdfFont "Helvetica", 10
FOR i = 1 TO n
    PdfRow "#" + LTRIM$(STR$(ord(i))) + "|Customer " + CHR$(65 + i MOD 26) + LTRIM$(STR$(i * 37 MOD 1000)) + "|" + region(rg(i)) + "|" + Money(amt(i))
NEXT
PdfFont "Helvetica-Bold", 10
PdfRow "||Total|" + Money(sales(1) + sales(2) + sales(3) + sales(4))
PdfTableEnd

PdfSpace 4
PdfFont "Helvetica", 9
PdfTextColor 0, 70, 180
PdfTextLink PdfX, PdfY, "Back to the chart on page 1", "#1"
PdfTextLink PdfX, PdfY + 5, "pagecraft on GitHub", "https://github.com/thirawat27/pagecraft"

PdfSave "report.pdf"
PRINT "report.pdf:"; PdfPageCount; "pages"

FUNCTION Money$ (v AS DOUBLE)
    DIM s AS STRING, w AS STRING, i AS LONG, c AS _INTEGER64
    c = CLNG(v * 100)
    s = LTRIM$(STR$(c \ 100))
    FOR i = LEN(s) TO 1 STEP -1
        w = MID$(s, i, 1) + w
        IF (LEN(s) - i) MOD 3 = 2 AND i > 1 THEN w = "," + w
    NEXT
    Money$ = w + "." + RIGHT$("0" + LTRIM$(STR$(c MOD 100)), 2)
END FUNCTION
