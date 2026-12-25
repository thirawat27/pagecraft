' An order form that is filled in on the screen: text, ticks, choices, a note, the
' price list as an attachment, a watermark and a bar code of its number. Give a
' password on the command line to encrypt the file with it.
'
' The bar code comes from the codemark package, the random bytes of the password
' from webnest: qbit install pagecraft codemark webnest

'$IMPORT:'pagecraft_forms'
'$IMPORT:'pagecraft_password'
'$IMPORT:'pagecraft_codes'
$CONSOLE:ONLY

PdfNew "A5"
PdfTitle "Order form"
PdfLanguage "en"
PdfFont "Helvetica-Bold", 40
PdfWatermark "SAMPLE", 45, 0, 0.06

PdfPage
PdfFont "Helvetica-Bold", 16
PdfPrint "Order form"
PdfFont "Helvetica", 9
PdfPrint "14 December 2026"
PdfFont "Courier", 8
PdfBarcode "code128", "ORDER-0042", PdfPageWidth - 60, 14, 45, 14

PdfFont "Helvetica", 10
PdfLineColor 150, 150, 150
PdfFillColor 0, 0, 0
PdfText 15, 41, "Name"
PdfFieldText "name", 50, 40, 80, 7, "", "required"
PdfText 15, 51, "Address"
PdfFieldText "address", 50, 50, 80, 20, "", "multiline"
PdfText 15, 75, "Coffee"
PdfFieldChoice "coffee", 50, 74, 80, 7, "Light|Medium|Dark", "Medium"
PdfText 15, 85, "Size"
PdfFieldRadio "size", "250 g", 50, 85, 5, -1
PdfText 57, 85, "250 g"
PdfFieldRadio "size", "1 kg", 80, 85, 5
PdfText 87, 85, "1 kg"
PdfFieldTick "ground", 50, 95, 5
PdfText 57, 95, "Ground"

PdfFont "Helvetica", 8
PdfTextColor 90, 90, 90
PdfAt 15, 110
PdfPrint "The coffee is roasted every Monday and Thursday and sent within two working days of the payment. If it is damaged on its way, please take a picture and tell the shop within seven days: you get new coffee for free."
PdfTextColor 0, 0, 0

PdfFillColor 255, 210, 60
PdfNote 132, 41, "The name of who receives it", "Shop", "help"
PdfAttachData "prices.csv", "coffee,250 g,1 kg" + CHR$(10) + "Light,190,690" + CHR$(10) + "Medium,180,650" + CHR$(10) + "Dark,180,650" + CHR$(10), "The prices"

IF LEN(COMMAND$) THEN PdfPassword COMMAND$
PdfSave "form.pdf"
PRINT "form.pdf:"; PdfPageCount; "page(s)"
