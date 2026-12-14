' A Thai receipt on an A5 page: a TrueType font with Thai letters, a table of
' items, and the total in figures and in words. with-packages/receipt-qr.bas is
' the same receipt with a PromptPay QR code, made with the siamtext and codemark
' packages.

'$IMPORT:'pagecraft'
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
PdfPrint "เลขที่ 0042    วันที่ " + "14 ธันวาคม 2569" + "  เวลา 14:35 น."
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

' a stamp
PdfSpace 6
PdfLineColor 0, 140, 60: PdfLineWidth 0.6
PdfTextColor 0, 140, 60
PdfRoundRect PdfPageWidth - 62, PdfY, 50, 12, 2
PdfFont "thai-bold", 12
PdfAlign "center"
PdfText PdfPageWidth - 37, PdfY + 2.5, "ชำระเงินแล้ว"
PdfAlign "left"

PdfSave "receipt.pdf"
PRINT "receipt.pdf:"; PdfPageCount; "page(s), total"; total

' An amount in Thai words, as on a receipt: 415 is สี่ร้อยสิบห้าบาทถ้วน.
' (siamtext's BahtText does this for every amount, satang included.)
FUNCTION BahtText$ (v AS DOUBLE)
    DIM digit(0 TO 9) AS STRING, place(0 TO 6) AS STRING, s AS STRING, r AS STRING, i AS LONG, d AS LONG, k AS LONG
    s = "ศูนย์,หนึ่ง,สอง,สาม,สี่,ห้า,หก,เจ็ด,แปด,เก้า"
    FOR i = 0 TO 9: k = INSTR(s, ","): IF k = 0 THEN k = LEN(s) + 1
        digit(i) = LEFT$(s, k - 1): s = MID$(s, k + 1)
    NEXT
    place(1) = "สิบ": place(2) = "ร้อย": place(3) = "พัน": place(4) = "หมื่น": place(5) = "แสน"
    s = LTRIM$(STR$(INT(v)))
    IF LEN(s) > 6 THEN BahtText$ = s + " บาท": EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        d = VAL(MID$(s, i, 1)): k = LEN(s) - i
        IF d THEN
            IF k = 0 AND d = 1 AND LEN(s) > 1 THEN
                r = r + "เอ็ด"
            ELSEIF k = 1 AND d = 1 THEN
                r = r + place(1)
            ELSEIF k = 1 AND d = 2 THEN
                r = r + "ยี่" + place(1)
            ELSE
                r = r + digit(d) + place(k)
            END IF
        END IF
    NEXT
    IF r = "" THEN r = digit(0)
    BahtText$ = r + "บาทถ้วน"
END FUNCTION

FUNCTION Money$ (v AS DOUBLE)
    DIM c AS LONG
    c = CLNG(v * 100)
    Money$ = LTRIM$(STR$(c \ 100)) + "." + RIGHT$("0" + LTRIM$(STR$(c MOD 100)), 2)
END FUNCTION
