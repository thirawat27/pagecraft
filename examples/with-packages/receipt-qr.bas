' A Thai receipt on an A5 page: a TrueType font with Thai letters, a table of
' items, the total in words, and a PromptPay QR code to pay with.
'
' The amount in words and the date come from siamtext and the QR code from
' codemark: qbit install siamtext codemark. pagecraft itself needs neither;
' ../receipt.bas is the same receipt with pagecraft alone.

'$IMPORT:'pagecraft'
'$IMPORT:'siamtext'
'$IMPORT:'codemark'
$CONSOLE:ONLY

DIM font AS STRING, bold AS STRING
' Tahoma on Windows, Loma or Garuda on Linux, Thonburi on macOS
font = PdfFindFont("tahoma.ttf;Loma.ttf;Garuda.ttf;NotoSansThai-Regular.ttf;Thonburi.ttc;Sarabun-Regular.ttf")
bold = PdfFindFont("tahomabd.ttf;Loma-Bold.ttf;Garuda-Bold.ttf;NotoSansThai-Bold.ttf;Sarabun-Bold.ttf")
IF font = "" THEN PRINT "No font with Thai letters was found.": SYSTEM 1
IF bold = "" THEN bold = font

DIM item(1 TO 5) AS STRING, qty(1 TO 5) AS LONG, price(1 TO 5) AS DOUBLE
item(1) = "กาแฟเย็น": qty(1) = 2: price(1) = 55
item(2) = "ชาไทยปั่น": qty(2) = 1: price(2) = 60
item(3) = "ขนมปังปิ้งเนยน้ำตาล": qty(3) = 3: price(3) = 35
item(4) = "น้ำดื่ม": qty(4) = 2: price(4) = 10
item(5) = "ข้าวเหนียวมะม่วง (ฤดูกาล)": qty(5) = 1: price(5) = 120

PdfNew "A5"
PdfTitle "ใบเสร็จรับเงิน เลขที่ 0042"
PdfAuthor "ร้านกาแฟริมน้ำ"
PdfLoadFont "thai", font
PdfLoadFont "thai-bold", bold
PdfMargins 12, 12, 12, 12

PdfFont "thai", 8
PdfTextColor 110, 110, 110
PdfFooter "ขอบคุณที่อุดหนุน", "", "หน้า {page} จาก {pages}"
PdfTextColor 0, 0, 0
PdfPage

' the shop
PdfFillColor 30, 90, 160
PdfRoundRect 12, 12, PdfPageWidth - 24, 22, 3, "fill"
PdfTextColor 255, 255, 255
PdfFont "thai-bold", 16
PdfText 17, 15, "ร้านกาแฟริมน้ำ"
PdfFont "thai", 9
PdfText 17, 24, "99/1 ถนนเจริญกรุง แขวงบางรัก กรุงเทพฯ 10500  โทร. 02-123-4567"
PdfTextColor 0, 0, 0

PdfAt 12, 40
PdfFont "thai-bold", 13
PdfAlign "center"
PdfPrint "ใบเสร็จรับเงิน"
PdfAlign "left"
PdfFont "thai", 9
PdfPrint "เลขที่ 0042    วันที่ " + ThaiDate("2026-12-14") + "  เวลา 14:35 น."
PdfSpace 2

' the items
DIM total AS DOUBLE, i AS LONG
PdfTableBorders "horizontal"
PdfTableHeaderFill 225, 235, 248
PdfTable "8,1*,14,18,20", "center,left,center,right,right"
PdfFont "thai-bold", 9
PdfTableHeader "#|รายการ|จำนวน|ราคา|รวม"
PdfFont "thai", 9
FOR i = 1 TO 5
    PdfRow LTRIM$(STR$(i)) + "|" + item(i) + "|" + LTRIM$(STR$(qty(i))) + "|" + Money(price(i)) + "|" + Money(qty(i) * price(i))
    total = total + qty(i) * price(i)
NEXT
PdfTableEnd

PdfSpace 2
PdfFont "thai-bold", 11
PdfAlign "right"
PdfPrint "รวมทั้งสิ้น " + Money(total) + " บาท"
PdfFont "thai", 9
PdfPrint "(" + BahtText(total) + ")"
PdfAlign "left"

' the QR code to pay with, drawn as squares
DIM qx AS DOUBLE, qy AS DOUBLE, m AS DOUBLE, x AS LONG, y AS LONG
IF QrMake(PromptPayPayload("0812345678", total), "M") THEN
    m = 1.1: qx = (PdfPageWidth - QrSize * m) / 2: qy = PdfY + 4
    PdfFillColor 0, 0, 0
    FOR y = 0 TO QrSize - 1
        FOR x = 0 TO QrSize - 1
            IF QrDark(x, y) THEN PdfRect qx + x * m, qy + y * m, m, m, "fill"
        NEXT
    NEXT
    PdfAlign "center"
    PdfText PdfPageWidth / 2, qy + QrSize * m + 2, "สแกนจ่ายด้วยพร้อมเพย์"
    PdfAlign "left"
END IF

PdfSave "receipt.pdf"
PRINT "receipt.pdf:"; PdfPageCount; "page(s), total"; total

FUNCTION Money$ (v AS DOUBLE)
    DIM c AS LONG
    c = CLNG(v * 100)
    Money$ = LTRIM$(STR$(c \ 100)) + "." + RIGHT$("0" + LTRIM$(STR$(c MOD 100)), 2)
END FUNCTION
