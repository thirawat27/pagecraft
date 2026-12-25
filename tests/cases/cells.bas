' Cells over columns and rows, the foot of a table, sums, and charts.
'$IMPORT:'pagecraft_charts'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, i AS LONG, y AS DOUBLE

TestTiming 0
Test "a cell over two columns and one over two rows"
Fresh
PdfTable "20,20,20"
y = PdfY
PdfCell "tall", 1, 2, "bold;middle"
PdfCell "wide", 2, 1, "center;fill=#ff0000"
PdfRowEnd
PdfCell "b": PdfCell "c"
PdfRowEnd
PdfTableEnd
d = PdfData
ExpectContains d, "113.386 "
ExpectContains d, "1 0 0 rg"
ExpectNear PdfY - y, 2 * (PdfLineHeight + 3), 0.01
ExpectNear PdfX, 15

Test "sums at the foot of each page"
Fresh
PdfTable "40,40", "left,right"
PdfTableHeader "Name|Amount"
PdfTableFoot "Sum|{pagesum} of {total}"
FOR i = 1 TO 50
    PdfRow "row|1,000.50"
NEXT
PdfTableEnd
ExpectEqual PdfPageCount, 3
d = PdfData
ExpectContains d, Hexed("50,025.00")
ExpectEqual Times(d, Hexed("Sum")), 3

Test "subtotals begin again after each"
Fresh
PdfTable "40,40"
PdfRow "a|1": PdfRow "a|2"
PdfTableSubtotal "sum of a|={sum}"
PdfRow "b|10": PdfRow "b|not a number"
PdfTableSubtotal "sum of b|={sum}"
PdfTableSubtotal "all|={total}"
PdfTableEnd
d = PdfData
ExpectContains d, "<" + Hexed("=3") + ">"
ExpectContains d, "<" + Hexed("=10") + ">"
ExpectContains d, "<" + Hexed("=13") + ">"

Test "every kind of chart"
FOR i = 1 TO 5
    Fresh
    PdfChart "Title", "a|b|c"
    PdfChartSeries "s", "1|2.5|"
    IF i < 4 THEN PdfChartSeries "t", "-3|4|5"
    PdfChartDraw MID$("bar    stackedline   pie    donut  ", i * 7 - 6, 7), 15, 15, 100, 60, "values;unit=%"
    d = PdfData
    ExpectContains d, Hexed("Title")
    ' (on a stacked bar: 2.5 and 4 together)
    IF i = 2 THEN ExpectContains d, Hexed("6.5%") ELSE ExpectContains d, Hexed("2.5%")
NEXT

Test "a chart of zeros"
Fresh
PdfChart "", "a|b": PdfChartSeries "s", "0|0"
PdfChartDraw "bar", 15, 15, 100, 60
PdfChart "", "a|b": PdfChartSeries "s", "0|0"
PdfChartDraw "pie", 15, 80, 100, 60
Expect INSTR(PdfData, "INF") = 0, "without " + "INF"

TestDone

SUB Fresh
    PdfNew "A5": PdfCompress 0: PdfDate "2026-12-14": PdfPage: PdfFont "Helvetica", 10
END SUB

FUNCTION Hexed$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s): r = r + RIGHT$("0" + HEX$(ASC(s, i)), 2): NEXT
    Hexed$ = r
END FUNCTION

' How many times part is in s.
FUNCTION Times& (s AS STRING, part AS STRING)
    DIM p AS LONG, n AS LONG
    p = INSTR(s, part)
    DO WHILE p: n = n + 1: p = INSTR(p + 1, s, part): LOOP
    Times& = n
END FUNCTION
