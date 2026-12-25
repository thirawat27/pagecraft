'===============================================================================
' pagecraft_thai ('$IMPORT:'pagecraft_thai')
'===============================================================================
' Lines of Thai that end between words, not only between syllables:
'
'   '$IMPORT:'pagecraft_thai'
'   PdfPage
'   PdfFont "thai", 12
'   PdfPrint "ข้อความยาวที่ต้องตัดบรรทัด"
'   PdfSave "thai.pdf"
'
' Nothing else changes: PdfPrint, tables, PdfRich, PdfMarkdown and justified Thai
' (PdfAlign "thai") take the words from the siamtext package by themselves, and
' ThaiAddWord of siamtext_words teaches them a name. It is a module of its own
' because of the list of words (80 KB); the order of the imports does not matter.
'===============================================================================

$LET PAGECRAFT_WORDS = 1

'$IMPORT:'siamtext_words'
'$IMPORT:'pagecraft'
