' Lines of Thai that end between words (pagecraft_thai). The standard fonts have no Thai, but
' every letter has a width, and that is enough to break lines on every system.
'$IMPORT:'pagecraft'
'$IMPORT:'pagecraft_thai'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, t AS STRING
t = "คอมพิวเตอร์กรุงเทพมหานครประชาธิปไตย"

TestTiming 0
Test "a line ends between words"
Fresh
ExpectText Broken(t, PdfTextWidth("กรุงเทพมหานคร") + 1), "คอมพิวเตอร์|กรุงเทพมหานคร|ประชาธิปไตย"

Test "a word wider than the line is cut between syllables"
Fresh
ExpectText Broken("คอมพิวเตอร์", PdfTextWidth("คอมพิวเต") + 1), "คอมพิว|เตอร์"

Test "a word that was taught stays in one piece"
Fresh
ThaiAddWord "สมปองศักดิ์รักษ์"
ExpectText Broken("คุณสมปองศักดิ์รักษ์", PdfTextWidth("สมปองศักดิ์รักษ์") + 1), "คุณ|สมปองศักดิ์รักษ์"

Test "brackets and other scripts"
Fresh
ExpectText Broken("ราคา (บาท) 25", PdfTextWidth("(บาท)") + 1), "ราคา|(บาท)|25"
ExpectText Broken("one two", PdfTextWidth("one") + 1), "one|two"
ExpectText Broken("", 50), ""

Test "justified rich text goes to the right margin"
Fresh
PdfAlign "thai"
PdfRich "<link=#1>ภาษาไทยเขียนติดกัน<b>โดยไม่เว้น</b>วรรคระหว่างคำ</link>"
d = PdfData
' the link of the first line ends where the bold part begins or at the margin
Expect INSTR(d, " 190 ") > 0, "a line ends at 190"

TestDone

SUB Fresh
    PdfNew: PdfUnit "pt": PdfPageSize "200x200": PdfMargins 10, 10, 10, 10: PdfCompress 0: PdfDate "2026-12-14"
    PdfPage: PdfFont "Helvetica", 10
END SUB

' The lines of text in a box that is w wide, with | between them.
FUNCTION Broken$ (text AS STRING, w AS DOUBLE)
    DIM i AS LONG, r AS STRING
    pcWrap text, w
    FOR i = 1 TO pcgLineN
        IF i > 1 THEN r = r + "|"
        r = r + pcgLine(i)
    NEXT
    Broken$ = r
END FUNCTION
