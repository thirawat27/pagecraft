' A whole document read back: the cross-reference table, the pages, the
' document info, links, headers and footers with page X of Y, and the same
' document compressed, whose streams inflate to the ones written plainly.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM plain AS STRING, packed AS STRING, n AS LONG, i AS LONG, o AS STRING

MakeDoc 0
PdfSave "document.pdf"
plain = ReadFile("document.pdf")
PRINT "saved = PdfData:"; plain = PdfData
PRINT "starts: "; LEFT$(plain, 8); "  ends with %%EOF:"; RIGHT$(plain, 6) = "%%EOF" + CHR$(10)
n = XrefCheck(plain)
PRINT "objects in the xref, each where it says:"; n
PRINT "pages:"; PdfPageCount; " /Count"; VAL(After(plain, "/Count "))
PRINT "page objects:"; Count(plain, "/Type /Page /")
PRINT "first MediaBox: "; Between(plain, "/MediaBox [", "]")
PRINT "link annotations:"; Count(plain, "/Subtype /Link")
PRINT "uri: "; Between(plain, "/URI (", ")")
PRINT "go to page:"; Count(plain, "/Dest [")
PRINT "info: "; Between(plain, "/Title ", " /Author")
PRINT "author: "; Between(plain, "/Author ", " /Creator")
PRINT "dates: "; Between(plain, "/CreationDate ", " /ModDate")
PRINT "fonts:"; Count(plain, "/Subtype /Type1"); " "; Between(plain, "/BaseFont /", " ")
' the footer: Page 1 of 3 ... as hex strings in the content
FOR i = 1 TO PdfPageCount
    o = "Page" + STR$(i) + " of" + STR$(PdfPageCount)
    PRINT o; ":"; INSTR(plain, "<" + HexOf(o) + ">") > 0
NEXT
PRINT "header on every page:"; Count(plain, "<" + HexOf("Quarterly") + ">")
PRINT "table header rows:"; Count(plain, "<" + HexOf("Amount") + ">")
PRINT "rectangles:"; Count(plain, " re ")
PRINT "same bytes again:"; PdfData = plain

MakeDoc -1
packed = PdfData
PRINT "compressed smaller:"; LEN(packed) < LEN(plain)
PRINT "compressed xref:"; XrefCheck(packed)
PRINT "flate streams:"; Count(packed, "/Filter /FlateDecode")
' every stream of the compressed file inflates to the stream of the plain one
DIM a AS STRING, b AS STRING, same AS LONG, k AS LONG
same = 0
FOR k = 1 TO n - 1
    a = StreamOf(plain, k): b = StreamOf(packed, k)
    IF LEN(a) THEN
        IF INSTR(ObjOf(packed, k), "/FlateDecode") THEN b = pcInflate(b, -1)
        IF a = b THEN same = same + 1 ELSE PRINT "stream"; k; "differs"
    END IF
NEXT
PRINT "streams that match:"; same

' -------------------------------------------------------------------------
SUB MakeDoc (zip AS LONG)
    DIM i AS LONG
    PdfNew
    PdfCompress zip
    PdfDate "2026-12-14 09:30:00"
    PdfTitle "Quarterly report"
    PdfAuthor "pagecraft tests"
    PdfFont "Helvetica", 8
    PdfHeader "Quarterly", "", ""
    PdfFooter "", "", "Page {page} of {pages}"
    PdfPage
    PdfFont "Times-Bold", 18
    PdfPrint "Quarterly report"
    PdfFont "Helvetica", 10
    PdfTextLink 15, 30, "example.com", "https://example.com/a?b=1"
    PdfTextLink 80, 30, "to page 2", "#2"
    PdfAt 15, 40
    PdfTable "20,1*,30", "left,left,right"
    PdfTableHeader "Code|Item|Amount"
    FOR i = 1 TO 100
        PdfRow "A" + LTRIM$(STR$(i)) + "|Item number" + STR$(i) + "|" + LTRIM$(STR$(i * 10))
    NEXT
    PdfTableEnd
END SUB

' Checks every offset of the xref table; the number of objects, or -1.
FUNCTION XrefCheck& (d AS STRING)
    DIM p AS LONG, n AS LONG, i AS LONG, ofs AS LONG, e AS STRING
    p = VAL(After(d, "startxref" + CHR$(10)))
    IF MID$(d, p + 1, 5) <> "xref" + CHR$(10) THEN XrefCheck = -1: EXIT FUNCTION
    n = VAL(MID$(d, INSTR(p + 1, d, " ") + 1))
    p = INSTR(p + 6, d, CHR$(10))
    FOR i = 0 TO n - 1
        e = MID$(d, p + 1 + i * 20, 20)
        IF i > 0 THEN
            ofs = VAL(LEFT$(e, 10))
            IF MID$(d, ofs + 1, LEN(LTRIM$(STR$(i))) + 6) <> LTRIM$(STR$(i)) + " 0 obj" THEN XrefCheck = -1: EXIT FUNCTION
        END IF
    NEXT
    XrefCheck = n
END FUNCTION

FUNCTION ObjOf$ (d AS STRING, k AS LONG)
    DIM p AS LONG, q AS LONG
    p = INSTR(d, CHR$(10) + LTRIM$(STR$(k)) + " 0 obj" + CHR$(10))
    q = INSTR(p + 1, d, CHR$(10) + "endobj")
    ObjOf = MID$(d, p + 1, q - p)
END FUNCTION

FUNCTION StreamOf$ (d AS STRING, k AS LONG)
    DIM o AS STRING, p AS LONG, ln AS LONG
    o = ObjOf(d, k)
    p = INSTR(o, ">>" + CHR$(10) + "stream" + CHR$(10))
    IF p = 0 THEN EXIT FUNCTION
    ln = VAL(After(o, "/Length "))
    StreamOf = MID$(o, p + 10, ln)
END FUNCTION

FUNCTION After$ (d AS STRING, k AS STRING)
    DIM p AS LONG
    p = INSTR(d, k)
    IF p THEN After = MID$(d, p + LEN(k), 40)
END FUNCTION

FUNCTION Between$ (d AS STRING, a AS STRING, b AS STRING)
    DIM p AS LONG, q AS LONG
    p = INSTR(d, a)
    IF p = 0 THEN EXIT FUNCTION
    q = INSTR(p + LEN(a), d, b)
    Between = MID$(d, p + LEN(a), q - p - LEN(a))
END FUNCTION

FUNCTION Count& (d AS STRING, k AS STRING)
    DIM p AS LONG, n AS LONG
    p = INSTR(d, k)
    DO WHILE p
        n = n + 1: p = INSTR(p + 1, d, k)
    LOOP
    Count = n
END FUNCTION

FUNCTION HexOf$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s): r = r + RIGHT$("0" + HEX$(ASC(s, i)), 2): NEXT
    HexOf = r
END FUNCTION

FUNCTION ReadFile$ (f AS STRING)
    DIM h AS LONG, s AS STRING
    h = FREEFILE
    OPEN f FOR BINARY AS #h
    s = SPACE$(LOF(h))
    GET #h, , s
    CLOSE #h
    ReadFile = s
END FUNCTION
