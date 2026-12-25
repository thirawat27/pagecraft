' A receipt on an A5 page: a table of items, the total in words, and a PromptPay QR code to pay with.
'
' The amount in words and what the QR code says come from siamtext, and the
' codemark package makes the code, which PdfQr draws:
' qbit install pagecraft siamtext codemark
' ../receipt.bas is the same receipt once it is paid.

'$IMPORT:'pagecraft_codes'
'$IMPORT:'siamtext_numbers'
$CONSOLE:ONLY

DIM item(1 TO 5) AS STRING, qty(1 TO 5) AS LONG, price(1 TO 5) AS DOUBLE
item(1) = "Iced coffee": qty(1) = 2: price(1) = 55
item(2) = "Thai tea frappe": qty(2) = 1: price(2) = 60
item(3) = "Toast with butter and sugar": qty(3) = 3: price(3) = 35
item(4) = "Water": qty(4) = 2: price(4) = 10
item(5) = "Mango sticky rice (in season)": qty(5) = 1: price(5) = 120

PdfNew "A5"
PdfTitle "Receipt no. 0042"
PdfAuthor "Riverside Coffee"
PdfMargins 12, 12, 12, 12

PdfFont "Helvetica", 8
PdfTextColor 110, 110, 110
PdfFooter "Thank you", "", "Page {page} of {pages}"
PdfTextColor 0, 0, 0
PdfPage

' the shop
PdfFillColor 30, 90, 160
PdfRoundRect 12, 12, PdfPageWidth - 24, 22, 3, "fill"
PdfTextColor 255, 255, 255
PdfFont "Helvetica-Bold", 16
PdfText 17, 15, "Riverside Coffee"
PdfFont "Helvetica", 9
PdfText 17, 24, "99/1 Charoen Krung Road, Bang Rak, Bangkok 10500   Tel. 02-123-4567"
PdfTextColor 0, 0, 0

PdfAt 12, 40
PdfFont "Helvetica-Bold", 13
PdfPrint "Receipt", "center"
PdfFont "Helvetica", 9
PdfPrint "No. 0042    14 December 2026, 14:35"
PdfSpace 2

' the items
DIM total AS DOUBLE, i AS LONG
PdfTableBorders "horizontal"
PdfTableHeaderFill 225, 235, 248
PdfTable "8,1*,14,18,20", "center,left,center,right,right"
PdfFont "Helvetica-Bold", 9
PdfTableHeader "#|Item|Pieces|Price|Total"
PdfFont "Helvetica", 9
FOR i = 1 TO 5
    PdfRow LTRIM$(STR$(i)) + "|" + item(i) + "|" + LTRIM$(STR$(qty(i))) + "|" + Money(price(i)) + "|" + Money(qty(i) * price(i))
    total = total + qty(i) * price(i)
NEXT
PdfTableEnd

PdfSpace 2
PdfFont "Helvetica-Bold", 11
PdfAlign "right"
PdfPrint "Total " + Money(total) + " baht"
PdfFont "Helvetica", 9
PdfPrint "(" + BahtTextEnglish(total) + ")"
PdfAlign "left"

' the QR code to pay with
DIM qx AS DOUBLE, qy AS DOUBLE
qx = (PdfPageWidth - 42) / 2: qy = PdfY + 1
PdfFillColor 0, 0, 0
PdfQr PromptPayPayload("0812345678", total), qx, qy, 42
PdfAlign "center"
PdfText PdfPageWidth / 2, qy + 41, "Scan it to pay with PromptPay"
PdfAlign "left"

PdfSave "receipt.pdf"
PRINT "receipt.pdf:"; PdfPageCount; "page(s), total"; total

FUNCTION Money$ (v AS DOUBLE)
    DIM c AS LONG
    c = CLNG(v * 100)
    Money$ = LTRIM$(STR$(c \ 100)) + "." + RIGHT$("0" + LTRIM$(STR$(c MOD 100)), 2)
END FUNCTION
