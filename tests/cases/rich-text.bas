' Text with marks, lists, columns, keeping together, and Markdown.
'$IMPORT:'pagecraft_markdown'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, y AS DOUBLE, e AS STRING
e = CHR$(10)

TestTiming 0
Test "PdfPlain keeps signs from being marks"
Fresh
ExpectText PdfPlain("a < b & c > d"), "a &lt; b &amp; c &gt; d"

Test "bold and slanted come from the family of the font"
Fresh
PdfFont "Times-Roman", 10
PdfRich "one <b>two</b> <i>three</i> <b><i>four</i></b>"
d = PdfData
ExpectContains d, "/BaseFont /Times-Bold "
ExpectContains d, "/BaseFont /Times-Italic "
ExpectContains d, "/BaseFont /Times-BoldItalic "
Expect INSTR(d, "Helvetica") = 0, "without " + "Helvetica"

Test "colours, links and the height"
Fresh
PdfRich "<color=#ff0000>red</color> <link=https://example.com>go</link> <u>line</u>"
d = PdfData
ExpectContains d, "1 0 0 rg"
ExpectContains d, "/URI (https://example.com)"
ExpectNear PdfRichHeight(100, "one<br>two"), PdfLineHeight * 2
ExpectNear PdfRichHeight(100, "one two"), PdfTextHeight(100, "one two")

Test "a list writes its numbers"
Fresh
PdfList "1", 9
PdfItem "nine": PdfItem "ten"
PdfList "i"
PdfItem "inside"
PdfListEnd
PdfItem "eleven"
PdfListEnd
d = PdfData
ExpectContains d, Hexed("9.")
ExpectContains d, Hexed("10.")
ExpectContains d, Hexed("i.")
ExpectContains d, Hexed("11.")
ExpectNear PdfX, 15

Test "columns: down one, then the next, then a new page"
Fresh
PdfColumns 2, 10
y = PdfY
PdfPrint "left"
PdfColumnBreak
ExpectNear PdfY, y
Expect PdfX > PdfPageWidth / 2
ExpectEqual PdfPageNumber, 1
PdfColumnBreak
ExpectEqual PdfPageNumber, 2
ExpectNear PdfX, 15
PdfColumns 1

Test "the end of the columns is under the longest"
Fresh
PdfColumns 2
PdfPrint "one" + e + "two" + e + "three"
y = PdfY
PdfColumnBreak
PdfPrint "one"
PdfColumns 1
ExpectNear PdfY, y

Test "PdfKeep goes on when there is no room"
Fresh
PdfKeep 50
ExpectEqual PdfPageNumber, 1
PdfAt 15, PdfPageHeight - 40
PdfKeep 50
ExpectEqual PdfPageNumber, 2

Test "Markdown"
Fresh
PdfMarkdown "# Title" + e + e + "Some **bold** and `code` and [a link](https://example.com/a(b)c)." + e + e + "- one" + e + "- two" + e + e + "| A | B |" + e + "|--|--:|" + e + "| 1 | 2 |" + e + e + "<b>as it is</b>"
d = PdfData
ExpectContains d, "/Title (Title)"
ExpectContains d, "/BaseFont /Helvetica-Bold "
ExpectContains d, "/BaseFont /Courier "
ExpectContains d, "example.com/a\(b\)c"
ExpectContains d, Hexed("<b>as")

Test "Markdown that is not closed is text"
Fresh
PdfMarkdown "**never closed and [no link](" + e + "```" + e + "code to the end"
ExpectContains PdfData, Hexed("**never")

Test "Markdown of nothing"
Fresh
PdfMarkdown ""
ExpectEqual PdfPageCount, 1

TestDone

SUB Fresh
    PdfNew "A5": PdfCompress 0: PdfDate "2026-12-14": PdfPage: PdfFont "Helvetica", 10
END SUB

FUNCTION Hexed$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(s): r = r + RIGHT$("0" + HEX$(ASC(s, i)), 2): NEXT
    Hexed$ = r
END FUNCTION
