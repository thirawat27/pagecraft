' Fields, notes, attachments, the language and XMP metadata.
'$IMPORT:'pagecraft_forms'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING

TestTiming 0
Test "fields"
Fresh
PdfFieldText "name", 15, 15, 50, 7, "Somchai", "required;max=20"
PdfFieldTick "yes", 15, 25, 5, -1
PdfFieldRadio "size", "small", 15, 35, 5
PdfFieldRadio "size", "large", 25, 35, 5, -1
PdfFieldChoice "town", 15, 45, 50, 7, "Bangkok|Chiang Mai", "Chiang Mai"
d = PdfData
ExpectContains d, "/AcroForm"
ExpectContains d, "/FT /Tx"
ExpectContains d, "/MaxLen 20"
ExpectContains d, "/V (Somchai)"
ExpectEqual Times(d, "/FT /Btn"), 2
ExpectContains d, "/V /large"
ExpectContains d, "/FT /Ch"
ExpectContains d, "/V (Chiang Mai)"

Test "a note and an attachment"
Fresh
PdfNote 10, 10, "Look here", "Ann", "help"
PdfAttachData "a.csv", "1,2,3", "numbers"
d = PdfData
ExpectContains d, "/Subtype /Text"
ExpectContains d, "/Name /Help"
ExpectContains d, "/EmbeddedFiles"
ExpectContains d, "1,2,3"

Test "language and metadata"
Fresh
PdfTitle "A <b> & c"
PdfLanguage "th-TH"
PdfMetadata -1
d = PdfData
ExpectContains d, "/Lang (th-TH)"
ExpectContains d, "/Subtype /XML"
ExpectContains d, "A &lt;b&gt; &amp; c"

TestDone

SUB Fresh
    PdfNew "A5": PdfCompress 0: PdfDate "2026-12-14": PdfPage: PdfFont "Helvetica", 10
END SUB

' How many times part is in s.
FUNCTION Times& (s AS STRING, part AS STRING)
    DIM p AS LONG, n AS LONG
    p = INSTR(s, part)
    DO WHILE p: n = n + 1: p = INSTR(p + 1, s, part): LOOP
    Times& = n
END FUNCTION
