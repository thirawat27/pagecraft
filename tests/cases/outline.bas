' Bookmarks, headings, places that links go to, the table of contents and the labels of pages.
'$IMPORT:'pagecraft'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, i AS LONG

TestTiming 0
Test "bookmarks inside each other"
Fresh
PdfBookmark "One"
PdfBookmark "Inside", 2
PdfPage
PdfBookmark "Two"
d = PdfData
ExpectContains d, "/Type /Outlines"
ExpectContains d, "/Title (One)"
ExpectContains d, "/Title (Inside)"
ExpectContains d, "/PageMode /UseOutlines"

Test "a bookmark in Thai is UTF-16"
Fresh
PdfBookmark "กข"
ExpectContains PdfData, "FEFF0E010E02"

Test "a link to a place that comes later"
Fresh
PdfTextLink 15, 15, "to the end", "#end"
PdfPage: PdfPage
PdfAnchor "end"
d = PdfData
ExpectContains d, "/Subtype /Link"
ExpectContains d, "/XYZ"

Test "the contents are after the page they are asked for on"
Fresh
PdfPrint "cover"
PdfContents "Contents", 2
FOR i = 1 TO 3
    PdfPage
    PdfHeading "Chapter" + STR$(i)
    PdfHeading "Part", 2
    PdfHeading "Not in the contents", 3
NEXT
ExpectEqual PdfPageCount, 4, "pages of the program"
d = PdfData
ExpectContains d, "/Count 5"
ExpectEqual Times(d, "/Subtype /Link"), 6
Expect INSTR(d, Hexed("Contents")) > INSTR(d, Hexed("cover")), "after the cover"

Test "saved twice, the contents are the same"
ExpectText PdfData, d

Test "a heading goes with the text after it"
Fresh
PdfAt 15, PdfPageHeight - 24
PdfHeading "At the bottom"
ExpectEqual PdfPageNumber, 2

Test "the labels of the pages"
Fresh
PdfPageLabel "i"
PdfPage
PdfPage
PdfPageLabel "1", "A-", 5
PdfFooter "", "{label}", ""
PdfPage
d = PdfData
ExpectContains d, "/PageLabels"
ExpectContains d, "/S /r"
ExpectContains d, Hexed("ii")
ExpectContains d, Hexed("A-5")
ExpectContains d, Hexed("A-6")

TestDone

SUB Fresh
    PdfNew "A5": PdfCompress 0: PdfDate "2026-12-14": PdfPage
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
