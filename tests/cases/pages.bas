' What is on a page: colours and lines after going back to a page or after saving,
' web addresses, tables and texts that go over pages, text boxes, page sizes in words.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM d AS STRING, i AS LONG, t AS STRING, r AS STRING, n AS LONG

' back on page 1, where red was the last colour: black is set again
PdfNew: PdfCompress 0
PdfPage: PdfFillColor 255, 0, 0: PdfRect 10, 10, 20, 20, "fill"
PdfPage: PdfFillColor 0, 0, 0
PdfSetPage 1: PdfRect 10, 40, 20, 20, "fill"
d = Page$(PdfData, 1)
PRINT "back on a page: red"; INSTR(d, "1 0 0 rg") > 0; " then black"; INSTR(d, "0 0 0 rg") > INSTR(d, "1 0 0 rg")

' the same after the document was made once
PdfNew: PdfCompress 0: PdfUnit "pt": PdfPage
PdfLineWidth 5: PdfLine 10, 100, 100, 100
d = PdfData
PdfLineWidth 1: PdfLine 10, 120, 100, 120
d = Page$(PdfData, 1)
PRINT "after PdfData: 5 pt"; INSTR(d, "5 w") > 0; " then 1 pt"; INSTR(d, CHR$(10) + "1 w") > INSTR(d, "5 w")

' a web address is ASCII in a PDF
PdfNew: PdfCompress 0: PdfPage
PdfTextLink 10, 10, "link", "https://example.com/ก (1)?q=50%25"
d = PdfData
PRINT "address: "; MID$(d, INSTR(d, "/URI ("), INSTR(INSTR(d, "/URI ("), d, ">>") - INSTR(d, "/URI ("))

' a row higher than the page goes on over the next ones, each with the header row
PdfNew: PdfCompress 0: PdfUnit "pt": PdfPageSize "300x300": PdfMargins 30, 30, 30, 30
PdfFont "Courier", 10: PdfPage
PdfPrint "above"
PdfTable "60,1*": PdfTableHeader "Head|Text"
t = "": FOR i = 1 TO 50: t = t + "line" + STR$(i): IF i < 50 THEN t = t + CHR$(10)
NEXT
PdfRow "a|short": PdfRow "tall|" + t: PdfRow "z|last"
PdfTableEnd
d = PdfData
PRINT "a tall row: pages"; PdfPageCount; " headers"; Count(d, Shown$("Head")); " cells"; Count(d, Shown$("tall")); Count(d, Shown$("last")); " lines"; Count(d, "<" + Hexed$("line ")); " below the margin"; Below(d, 30)

' a header row does not stay behind alone at the bottom of a page
PdfNew: PdfCompress 0: PdfUnit "pt": PdfPageSize "300x300": PdfMargins 30, 30, 30, 30
PdfFont "Courier", 10: PdfPage
PdfAt 30, 240: PdfTable "1*": PdfTableHeader "Head": PdfRow "row": PdfTableEnd
d = PdfData
PRINT "a header at the bottom: pages"; PdfPageCount; " on page 1"; Count(Page$(d, 1), Shown$("Head")); " on page 2"; Count(Page$(d, 2), Shown$("Head")); Count(Page$(d, 2), Shown$("row"))

' a long text through small boxes comes out as it does in one piece
PdfNew: PdfUnit "pt": PdfFont "Helvetica", 10: PdfPage
t = "": FOR i = 1 TO 1500: t = t + "word" + STR$(i) + " of the text ": IF i MOD 400 = 0 THEN t = t + CHR$(10) + CHR$(10)
NEXT
i = CLNG(PdfTextHeight(120, t) / PdfLineHeight): r = t: n = 0
DO
    PdfTextBox 10, 10, 120, PdfLineHeight * 7, r: r = PdfOverflow: n = n + 1
LOOP WHILE LEN(r) > 0 AND n < 1000
PRINT "boxes of 7 lines:"; n; " for"; i; "lines:"; ABS(n - i / 7) < 2

' a page added for a table or a text that goes on has the size of the page before it, not the
' one of PdfPageSize: the columns and lines were made for that size
PdfNew: PdfCompress 0: PdfUnit "pt": PdfPageSize "200x300": PdfMargins 30, 30, 30, 30
PdfFont "Courier", 10: PdfPage "400x100"
PdfTable "3*,1*": PdfTableHeader "Head|End": FOR i = 1 TO 4: PdfRow "a|b": NEXT: PdfTableEnd
PRINT "a table goes on:"; PdfPageCount; "pages, the last"; CLNG(PdfPageWidth); "x"; CLNG(PdfPageHeight);
PdfPage: PRINT " and after PdfPage"; CLNG(PdfPageWidth); "x"; CLNG(PdfPageHeight)
t = "": FOR i = 1 TO 40: t = t + "word ": NEXT
PdfPage "400x100": PdfPrint t
PRINT "a text goes on:"; PdfPageCount; "pages, the last"; CLNG(PdfPageWidth); "x"; CLNG(PdfPageHeight); " widest line"; Widest(PdfData)

' a PdfPageSize after the page was added is for the pages after it
PdfPage "400x100": PdfPageSize "300x300": PdfPrint t
PRINT "PdfPageSize since then:"; PdfPageCount; "pages, the last"; CLNG(PdfPageWidth); "x"; CLNG(PdfPageHeight)

' on a next page that is there already and has another width, a text is wrapped to that width
PdfNew: PdfCompress 0: PdfUnit "pt": PdfMargins 30, 30, 30, 30: PdfFont "Courier", 10
PdfPage "400x100": PdfPage "160x300": PdfSetPage 1: PdfAt 30, 30
t = "": FOR i = 1 TO 40: t = t + "w" + LTRIM$(STR$(100 + i)) + " ": IF i = 35 THEN t = t + CHR$(10) + CHR$(10)
NEXT
PdfPrint t: d = PdfData
PRINT "a narrower page: pages"; PdfPageCount; " widest lines"; Widest(Page$(d, 1)); Widest(Page$(d, 2)); " words";
n = 0: FOR i = 1 TO 40: n = n + Count(d, Hexed$("w" + LTRIM$(STR$(100 + i)))): NEXT
PRINT n

PdfNew "200x100 portrait": PRINT "200x100 portrait:"; CLNG(PdfPageWidth); "x"; CLNG(PdfPageHeight)
PdfNew "200x100": PRINT "200x100:"; CLNG(PdfPageWidth); "x"; CLNG(PdfPageHeight)

' the content of page n of a document that is not compressed
FUNCTION Page$ (d AS STRING, n AS LONG)
    DIM p AS LONG, i AS LONG
    FOR i = 1 TO n: p = INSTR(p + 1, d, "stream" + CHR$(10) + "q" + CHR$(10)): NEXT
    Page$ = MID$(d, p, INSTR(p, d, "endstream") - p)
END FUNCTION

' a text as the content has it (Courier: no kerning inside)
FUNCTION Shown$ (s AS STRING)
    Shown$ = "[<" + Hexed$(s) + ">] TJ"
END FUNCTION

FUNCTION Hexed$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s): r = r + RIGHT$("0" + HEX$(ASC(s, i)), 2): NEXT
    Hexed$ = r
END FUNCTION

' how many texts start lower than m points above the bottom of the page
FUNCTION Below& (d AS STRING, m AS LONG)
    DIM p AS LONG, b AS LONG, n AS LONG
    p = INSTR(d, " Td ")
    DO WHILE p
        b = _INSTRREV(p - 1, d, " ")
        IF VAL(MID$(d, b + 1, p - b - 1)) < m THEN n = n + 1
        p = INSTR(p + 1, d, " Td ")
    LOOP
    Below& = n
END FUNCTION

' the letters in the longest text
FUNCTION Widest& (d AS STRING)
    DIM p AS LONG, n AS LONG, most AS LONG
    p = INSTR(d, "[<")
    DO WHILE p
        n = (INSTR(p, d, ">") - p - 2) \ 2
        IF n > most THEN most = n
        p = INSTR(p + 1, d, "[<")
    LOOP
    Widest& = most
END FUNCTION

FUNCTION Count& (d AS STRING, k AS STRING)
    DIM p AS LONG, n AS LONG
    p = INSTR(d, k)
    DO WHILE p
        n = n + 1: p = INSTR(p + 1, d, k)
    LOOP
    Count& = n
END FUNCTION
