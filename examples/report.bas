' A sales report in the standard fonts: a bar chart and a table of 120 rows that
' goes on over several pages, its header row on each one, with "Page X of Y" at
' the bottom. The orders are a frame of the dataframe package, which adds them up
' by region too: qbit install pagecraft dataframe

'$IMPORT:'pagecraft_data'
$CONSOLE:ONLY

DIM region(1 TO 4) AS STRING, i AS LONG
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
DIM csv AS STRING, orders AS LONG, sales AS LONG, seed AS LONG
csv = "Order,Customer,Region,Amount" + CHR$(10)
seed = 7
FOR i = 1 TO 120
    seed = (seed * 1103515245 + 12345) AND &H7FFFFFFF
    csv = csv + "#" + LTRIM$(STR$(26000 + i)) + ",Customer " + CHR$(65 + i MOD 26) + LTRIM$(STR$(i * 37 MOD 1000)) + "," + _
          region(1 + (seed \ 65536) MOD 4) + "," + LTRIM$(STR$(100 + (seed MOD 90000) / 10)) + CHR$(10)
NEXT
orders = DF_ParseCSV(csv)

' the chart
sales = DF_GroupBy(orders, "Region", "Amount:sum as Sales")
PdfHeading "Sales by region", 2
PdfFrameChart sales, "bar", "Region", "Sales", 15, PdfY, 180, 62, "", "values;min=0"
PdfSpace 67

' the table, with the sum so far at the foot of every page
PdfHeading "Orders", 2
PdfFont "Helvetica", 10
PdfTableStripes 244, 246, 250
PdfFrame orders, "", "25,1*,30,35", "||So far|{total}", 2

PdfSpace 4
PdfFont "Helvetica", 9
PdfTextColor 0, 70, 180
PdfTextLink PdfX, PdfY, "Back to the chart on page 1", "#1"
PdfTextLink PdfX, PdfY + 5, "pagecraft on GitHub", "https://github.com/thirawat27/pagecraft"

PdfSave "report.pdf"
PRINT "report.pdf:"; PdfPageCount; "pages"
