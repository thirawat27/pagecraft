' A frame of the dataframe package as a table and as a chart.
'$IMPORT:'pagecraft_data'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM f AS LONG, d AS STRING, y AS DOUBLE, e AS STRING, i AS LONG, s AS STRING
e = CHR$(10)
f = DF_ParseCSV("month,north,south" + e + "Jan,12,1234.5" + e + "Feb|x,19," + e + "Mar,8,14" + e)

TestTiming 0
Test "a table with all columns, and sums"
Fresh
PdfFrame f, "", "", "Total|{total}|{total}", 2
d = PdfData
ExpectContains d, "<" + Hexed("north") + ">"
ExpectContains d, "<" + Hexed("1,234.50") + ">"
ExpectContains d, "<" + Hexed("14.00") + ">"
ExpectContains d, "<" + Hexed("1,248.50") + ">"
ExpectContains d, "<" + Hexed("39") + ">"
ExpectContains d, Hexed("Feb") + "A6" ' a | in a cell is not the end of it

Test "some columns, in their own order"
Fresh
PdfFrame f, "south, month", "30,1*"
d = PdfData
Expect INSTR(d, Hexed("north")) = 0, "without " + Hexed("north")
Expect INSTR(d, Hexed("south")) < INSTR(d, Hexed("month"))

Test "many rows go on over pages"
s = "n" + e
FOR i = 1 TO 100: s = s + LTRIM$(STR$(i)) + e: NEXT
Fresh
PdfFrame DF_ParseCSV(s)
Expect PdfPageCount > 2
ExpectEqual Times(PdfData, "<" + Hexed("n") + ">"), PdfPageCount

Test "a chart of two columns"
Fresh
PdfFrameChart f, "bar", "month", "north, south", 15, 15, 100, 60, "Sales"
d = PdfData
ExpectContains d, Hexed("Sales")
ExpectContains d, Hexed("south")

Test "a frame without rows is its header"
Fresh
y = PdfY
PdfFrame DF_ParseCSV("a,b" + e)
ExpectNear PdfY - y, PdfLineHeight + 3, 0.01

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
