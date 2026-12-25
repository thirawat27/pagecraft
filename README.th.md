# pagecraft

สร้างเอกสาร PDF จากโปรแกรม [QBNex](https://github.com/thirawat27/QBNex) ด้วยคำสั่ง BASIC ธรรมดา
ทั้งหน้ากระดาษ ข้อความด้วยฟอนต์มาตรฐานหรือฟอนต์ TrueType ที่มีภาษาไทย ย่อหน้าที่ตัดบรรทัดและจัดแนวเอง
หัวข้อพร้อมสารบัญ รายการ คอลัมน์ และ Markdown รูปทรงและกราฟ รูปภาพ PNG และ JPEG ตาราง แบบฟอร์ม QR
ลิงก์ และรหัสผ่าน เขียนด้วยภาษา QBNex ไม่ต้องติดตั้งอะไรเพิ่มเอง ใช้ได้เหมือนกันบน Windows, Linux และ macOS

[English](README.md)

```basic
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

PdfNew                                  ' A4 หน่วยมิลลิเมตร ขอบ 15 มม.
PdfTitle "สวัสดี"
PdfPage
PdfFont "thai", 20
PdfPrint "สวัสดีครับ"
PdfFont "thai", 12
PdfPrint "ย่อหน้านี้ตัดบรรทัดที่ขอบขวาเอง และขึ้นหน้าใหม่เองเมื่อถึงขอบล่าง"
PdfFillColor 255, 210, 60
PdfRoundRect 15, 60, 80, 30, 4, "fill"
PdfSave "hello.pdf"
```

ตำแหน่งวัดจากมุมบนซ้ายของหน้า เป็นมิลลิเมตรถ้า `PdfUnit` ไม่ได้บอกเป็นอย่างอื่น และ `y` คือขอบบนของบรรทัด
ไม่ต้องสร้างออบเจกต์หรือคืนหน่วยความจำ โปรแกรมบอกตามลำดับว่าอะไรอยู่บนหน้า แล้ว `PdfSave` เขียนไฟล์

## ติดตั้ง

```sh
qbit install pagecraft          # จากทะเบียนกลาง
qbit install ./pagecraft        # หรือจากสำเนาของ repository นี้
```

## Showcase

<table align="center">
  <tr>
    <td width="33%" align="center"><a href="docs/images/report.png"><img src="docs/images/report.png" width="100%" alt="Page 1 of the report: a chart and a table"></a><br><b><a href="examples/report.bas">report</a></b><br>กราฟ และตารางยาวสี่หน้า</td>
    <td width="33%" align="center"><a href="docs/images/receipt.png"><img src="docs/images/receipt.png" width="100%" alt="A receipt"></a><br><b><a href="examples/receipt.bas">receipt</a></b><br>ตารางพร้อมยอดรวมเป็นตัวเลขและตัวหนังสือ</td>
    <td width="33%" align="center"><a href="docs/images/hello.png"><img src="docs/images/hello.png" width="100%" alt="Text, fonts and shapes"></a><br><b><a href="examples/hello.bas">hello</a></b><br>ข้อความ ฟอนต์มาตรฐาน และรูปทรง</td>
  </tr>
  <tr>
    <td width="33%" align="center"><a href="docs/images/handbook.png"><img src="docs/images/handbook.png" width="100%" alt="A page of the handbook"></a><br><b><a href="examples/handbook.bas">handbook</a></b><br>หัวข้อ สารบัญ รายการ คอลัมน์ และ Markdown</td>
    <td width="33%" align="center"><a href="docs/images/form.png"><img src="docs/images/form.png" width="100%" alt="An order form"></a><br><b><a href="examples/form.bas">form</a></b><br>ช่องกรอกข้อมูล โน้ต และบาร์โค้ด</td>
  </tr>
</table>

ภาพทั้งหมดคือไฟล์ PDF ที่ตัวอย่างสร้างขึ้น

## ตัวอย่าง

| | |
|---|---|
| [hello](examples/hello.bas) | ฟอนต์มาตรฐาน การจัดแนวทั้งสี่แบบ รูปทรง กล่องข้อความที่ต่อไปยังกล่องที่สอง ลิงก์ และหน้าแนวนอน |
| [report](examples/report.bas) | กราฟแท่งและตาราง 120 แถวยาวสี่หน้าจากเฟรมของแพ็กเกจ dataframe มีแถวหัวตารางและยอดสะสมทุกหน้า และ "Page X of Y" |
| [receipt](examples/receipt.bas) | ใบเสร็จขนาด A5 มีตาราง และยอดรวมเป็นตัวหนังสือจากแพ็กเกจ siamtext |
| [handbook](examples/handbook.bas) | ปก สารบัญ หัวข้อ รายการ คอลัมน์ ช่องที่กินหลายแถวและหลายคอลัมน์ กราฟ และ Markdown |
| [form](examples/form.bas) | ใบสั่งซื้อที่กรอกบนจอได้ มีโน้ต ไฟล์แนบ ลายน้ำ และบาร์โค้ด (แพ็กเกจ codemark) ตั้งรหัสผ่านได้จากบรรทัดคำสั่ง |
| [receipt-qr](examples/with-packages/receipt-qr.bas) | ใบเสร็จพร้อม QR พร้อมเพย์สำหรับจ่ายเงิน ใช้แพ็กเกจ siamtext และ codemark |
| [photos](examples/photos.bas) | หน้ารวมรูป PNG และ JPEG ที่ระบุทางบรรทัดคำสั่ง |

## หน้ากระดาษ

| | |
|---|---|
| `PdfNew [size$]` | เริ่มเอกสาร ถ้าไม่ระบุคือ `"A4"` |
| `PdfPage [size$]` | เพิ่มหน้าและไปที่มุมบนซ้ายของขอบ |
| `PdfPageSize size$` | ขนาดของหน้าที่จะเพิ่มต่อจากนี้ |
| `PdfMargins left, top, right, bottom` | ขอบกระดาษ ค่าเริ่มต้นด้านละ 15 มม. |
| `PdfUnit unit$` | `"mm"` (ค่าเริ่มต้น) `"cm"` `"in"` หรือ `"pt"` |
| `PdfSetPage n` | กลับไปที่หน้า n เพื่อวาดเพิ่ม |
| `PdfSave file$` | เขียนเอกสารลงไฟล์ ส่วน `PdfData$` ให้ไบต์ของไฟล์แทน |

ขนาดหน้าได้แก่ `"A3"` `"A4"` `"A5"` `"A6"` `"B5"` `"Letter"` `"Legal"` หรือ `"กว้าง x สูง"` ในหน่วยของ
`PdfUnit` เช่น `"100x150"` ต่อท้ายด้วย `" landscape"` เพื่อวางแนวนอน เช่น `PdfPage "A5 landscape"`
หน้าในเอกสารเดียวกันมีขนาดต่างกันได้ ส่วนหน้าที่เพิ่มเองเมื่อข้อความหรือตารางยาวเกินหน้าจะมีขนาดเท่าหน้าก่อนหน้า

## ข้อความ

| | |
|---|---|
| `PdfFont name$[, size]` | ฟอนต์และขนาดเป็นพอยต์ |
| `PdfPrint text$[, how$]` | เขียนจากเคอร์เซอร์ถึงขอบขวาพร้อมตัดบรรทัด ถึงขอบล่างแล้วขึ้นหน้าใหม่ `how$` จัดแนวเฉพาะข้อความนี้ (`"center"`) |
| `PdfText x, y, text$` | บรรทัดเดียว ไม่ตัดบรรทัด เคอร์เซอร์ไม่ขยับ |
| `PdfTextBox x, y, w, h, text$` | ข้อความในกล่อง ส่วนที่ไม่พอดีได้คืนจาก `PdfOverflow$` |
| `PdfAlign how$` | `"left"` `"center"` `"right"` `"justify"` หรือ `"thai"` (ข้อความไทยชิดสองขอบ) |
| `PdfVAlign how$` | `"top"` `"middle"` หรือ `"bottom"` ในกล่องข้อความ |
| `PdfLineSpacing factor` | ความสูงบรรทัดเป็นกี่เท่าของขนาดฟอนต์ (1.25) |
| `PdfTextColor r, g, b` | 0 ถึง 255 |
| `PdfAt x, y`, `PdfX`, `PdfY`, `PdfSpace h` | เคอร์เซอร์ของ `PdfPrint` |
| `PdfTextWidth(text$)`, `PdfTextHeight(w, text$)`, `PdfLineHeight` | วัดขนาดก่อนเขียน |

ข้อความเป็น UTF-8 และ `CHR$(10)` ขึ้นย่อหน้าใหม่ บรรทัดตัดที่ช่องว่าง และในภาษาไทยตัดระหว่างพยางค์
อักขระ U+200B (zero width space) บอกตำแหน่งที่ตัดได้โดยไม่แสดงผล

## ฟอนต์

ฟอนต์มาตรฐาน 14 แบบของ PDF ไม่ต้องใช้ไฟล์ ได้แก่ `Helvetica` `Helvetica-Bold` `Helvetica-Oblique`
`Helvetica-BoldOblique` `Times-Roman` `Times-Bold` `Times-Italic` `Times-BoldItalic` `Courier`
`Courier-Bold` `Courier-Oblique` `Courier-BoldOblique` `Symbol` และ `ZapfDingbats`
ฟอนต์เหล่านี้ไม่ได้ฝังลงไฟล์ และมีเฉพาะตัวอักษรของภาษายุโรปตะวันตก (Windows-1252)

ภาษาไทยใช้ฟอนต์ `"thai"` หรือ `"thai-bold"` ได้เลย ซึ่งเป็นฟอนต์ที่มีตัวอักษรไทยในเครื่องนั้น
ส่วนฟอนต์อื่นให้โหลดไฟล์ TrueType:

```basic
PdfFont "thai", 14
PdfPrint "สวัสดีครับ น้ำใจ ผู้ใหญ่ ปั้น ฟื้นฟู"
PdfLoadFont "mine", PdfFindFont("Sarabun-Regular.ttf;segoeui.ttf;DejaVuSans.ttf")
PdfFont "mine", 14
```

`PdfFindFont` ค้นในโฟลเดอร์ฟอนต์ของ Windows, Linux และ macOS และคืนไฟล์แรกในรายการที่พบ (`""` ถ้าไม่พบ)
ฟอนต์ถูกฝังลง PDF เฉพาะตัวอักษรที่เอกสารใช้ (`PdfLoadFont name$, file$, "full"` ฝังทั้งฟอนต์)
พร้อมตารางที่บอกโปรแกรมอ่าน PDF ว่าแต่ละตัวคืออักขระอะไร จึงคัดลอกและค้นหาข้อความได้
ใช้ได้กับไฟล์ `.ttf` และฟอนต์แรกในไฟล์ `.ttc` แต่ใช้ฟอนต์เส้นแบบ PostScript (`.otf` แบบ CFF) ไม่ได้
และใช้ฟอนต์ที่สัญญาอนุญาตห้ามฝังไม่ได้

### วรรณยุกต์และสระบนล่าง

สระและวรรณยุกต์ที่อยู่บนและล่างพยัญชนะถูกวางตามที่ฟอนต์กำหนด:

- **GPOS** (ฟอนต์ส่วนใหญ่ในช่วง 15 ปีหลัง เช่น Tahoma, Leelawadee, Noto Sans Thai, Sarabun, Krub,
  Kanit, Prompt): เครื่องหมายไปอยู่ที่จุดยึด (anchor) ของฟีเจอร์ `mark` และ `mkmk` วรรณยุกต์ซ้อนบนสระ
  และทำการแทนที่ของ `ccmp` ใน GSUB (ตัด "เชิง" ของ ญ และ ฐ เมื่อมีสระล่าง และฟอนต์อย่าง Tahoma
  เปลี่ยนรูปวรรณยุกต์ที่อยู่บนสระ) วรรณยุกต์ของ น้ำ อยู่เหนือวงกลมของสระอำ ซึ่งยังเป็นอักขระเดียว
  เพื่อให้คัดลอกข้อความได้ถูกต้อง
- **รูปเลื่อน** (ฟอนต์ Windows รุ่นเก่าที่มีรูปอักษรที่ U+F700 ถึง U+F71A เช่น TH Sarabun New):
  ใช้รูปที่ต่ำลง เลื่อนซ้าย และไม่มีเชิงแบบที่ Windows เคยทำ
- **ไม่มีทั้งสองแบบ**: เลื่อนเครื่องหมายตามกรอบของรูปอักษร คือยกขึ้นเหนือสระ และเลื่อนซ้ายบนพยัญชนะหางยาว
  (ป ฝ ฟ ฬ)

ไม่ทำ kerning, ligature และฟีเจอร์ OpenType อื่น การตัดบรรทัดภาษาไทยใช้กฎของพยางค์ ไม่ใช้พจนานุกรม
จึงไม่ตัดกลางพยางค์ แต่อาจตัดระหว่างพยางค์ของคำเดียวกัน ใส่ U+200B ตรงที่ตัดได้เพื่อเลือกตำแหน่งเอง
หรือ import `pagecraft_thai` เพื่อตัดบรรทัดระหว่างคำด้วยพจนานุกรม

## รูปทรงและรูปภาพ

| | |
|---|---|
| `PdfLine x1, y1, x2, y2` | |
| `PdfRect x, y, w, h[, style$]` | style: `""` (เส้นขอบ) `"fill"` หรือ `"both"` |
| `PdfRoundRect x, y, w, h, r[, style$]` | มุมโค้งรัศมี r |
| `PdfCircle x, y, r[, style$]`, `PdfEllipse x, y, rx, ry[, style$]` | (x, y) คือจุดศูนย์กลาง |
| `PdfLineColor r, g, b`, `PdfFillColor r, g, b` | 0 ถึง 255 |
| `PdfLineWidth w`, `PdfDash dash, gap` | `PdfDash 0, 0` กลับเป็นเส้นทึบ |
| `PdfImage file$, x, y[, w, h]` | รูป PNG หรือ JPEG ถ้าให้แค่ w หรือ h อีกค่าจะคงสัดส่วน |
| `PdfImageData bytes$, x, y[, w, h]` | เหมือนกัน แต่รูป PNG หรือ JPEG อยู่ในสตริง |
| `PdfImageWidth(file$)`, `PdfImageHeight(file$)` | ขนาดรูปเป็นพิกเซล ตามทิศที่วาดจริง |

ใช้ PNG ได้ทุกแบบ ทั้งขาวดำ สี พาเลต 1 ถึง 16 บิต ความโปร่งใส (alpha หรือสีโปร่งใส) และแบบ interlace
ส่วน JPEG (เทา RGB และ CMYK) ใส่ลง PDF ตามเดิม และถ้ากล้องระบุไว้ว่าภาพหมุนอยู่ (ค่า orientation ใน Exif)
รูปจะถูกวาดให้ตั้งตรง รูปที่วาดหลายครั้งเก็บไว้ครั้งเดียว โดยอ่านไฟล์แค่ครั้งแรก
ถ้าเนื้อหาของไฟล์เปลี่ยนระหว่างทาง ให้ใช้ชื่อไฟล์ใหม่สำหรับแต่ละรูป

## ตาราง

```basic
PdfTable "20,1*,25,30", "left,left,center,right"   ' ความกว้าง: มม. หรือส่วนแบ่งของที่เหลือ
PdfTableHeader "รหัส|รายการ|จำนวน|ราคา"
FOR i = 1 TO 100
    PdfRow code$(i) + "|" + item$(i) + "|" + STR$(qty(i)) + "|" + amount$(i)
NEXT
PdfTableEnd
```

ข้อความในช่องตัดบรรทัดภายในคอลัมน์ และแถวสูงเท่าช่องที่สูงที่สุด แถวที่ไม่พอดีจะไปหน้าถัดไป
โดยมีแถวหัวตารางเขียนซ้ำให้ ส่วนแถวที่สูงเกินหนึ่งหน้าจะแบ่งต่อไปหลายหน้าเท่าที่ต้องใช้
`PdfTableBorders` (`"all"` `"horizontal"` `"none"`) `PdfTablePadding`
`PdfTableHeaderFill` และ `PdfTableStripes` เปลี่ยนหน้าตาของตาราง ฟอนต์และสีใช้ค่าในขณะนั้น

## เอกสารยาว

```basic
'$IMPORT:'pagecraft_markdown'
PdfPage
PdfFont "thai", 11
PdfContents "สารบัญ"                      ' สร้างตอนเขียนไฟล์ พร้อมลิงก์
PdfPage
PdfHeading "เมล็ดกาแฟ"                    ' เป็นบุ๊กมาร์กและเป็นบรรทัดในสารบัญ
PdfRich "คำ <b>ตัวหนา</b> คำ <color=#b04020>สีแดง</color> และ <link=#brew>ลิงก์</link>"
PdfList "๑"
PdfItem "บด": PdfItem "ริน"
PdfListEnd
PdfAnchor "brew"
PdfHeading "การชง", 2
PdfColumns 2
PdfPrint "ข้อความที่ไหลจากคอลัมน์หนึ่งไปอีกคอลัมน์", "thai"
PdfColumns 1
PdfMarkdown "## จากไฟล์" + CHR$(10) + "- ใช้ **Markdown** ก็ได้"
```

ข้อความที่มาจากภายนอกให้ผ่าน `PdfPlain$` ก่อนส่งให้ `PdfRich` ส่วน `PdfKeep h` ทำให้สิ่งที่ตามมาไม่ถูกแบ่งข้ามหน้า
`PdfPageLabel "i"` ใช้เลขหน้าแบบโรมัน และ `PdfAlign "thai"` จัดข้อความไทยให้ชิดทั้งสองขอบ

## วาดรูปและกราฟ

```basic
'$IMPORT:'pagecraft_charts'
PdfGradient "down", 40, 90, 200, 160, 200, 255
PdfRect 15, 15, 60, 30, "fill"
PdfPush
PdfAlpha 0.5: PdfRotate 30, 100, 40       ' มีผลจนถึง PdfPop
PdfPie 100, 40, 20, 0, 120, "fill"
PdfPop
PdfMoveTo 15, 60: PdfCurveTo 40, 40, 60, 90, 90, 60: PdfDrawPath
PdfFont "thai", 10
PdfChart "ยอดขาย", "ม.ค.|ก.พ.|มี.ค."
PdfChartSeries "เหนือ", "12|19|8"
PdfChartSeries "ใต้", "9|14|17"
PdfChartDraw "bar", 15, 80, 120, 60, "values"   ' หรือ stacked, line, pie, donut
```

`PdfTemplate` เก็บภาพวาดไว้ใช้ซ้ำ (เช่นหัวจดหมายหลังทุกหน้าด้วย `PdfPageTemplate`)
และ `PdfWatermark "ร่าง"` เขียนลายน้ำทับทุกหน้า

## ช่องตารางและผลรวม

```basic
PdfFont "thai", 11
PdfTable "40,30,30", "left,right,right"
PdfCell "ภาค", 1, 2, "bold;middle"        ' กินสองแถว
PdfCell "ยอดขาย", 2, 1, "bold;center"     ' กินสองคอลัมน์
PdfRowEnd "header"
PdfCell "2568": PdfCell "2569": PdfRowEnd "header"
PdfTableFoot "รวม|{total}|{total}"         ' อยู่ท้ายตารางทุกหน้า
PdfRow "เหนือ|1,200.00|1,350.50"
PdfRow "ใต้|980.00|1,020.00"
PdfTableEnd
```

## แบบฟอร์มและรหัสผ่าน

```basic
'$IMPORT:'pagecraft_forms'
'$IMPORT:'pagecraft_password'
PdfFieldText "name", 50, 40, 80, 7
PdfFieldTick "agree", 50, 50, 5
PdfFieldChoice "size", 50, 60, 40, 7, "S|M|L", "M"
PdfNote 135, 40, "ชื่อและนามสกุล"
PdfAttachData "prices.csv", "S,10" + CHR$(10) + "M,12"
PdfPassword "a long password", "", "all"  ' AES-256
```

กุญแจของไฟล์ที่เข้ารหัสเป็นค่าสุ่มจากระบบ (ผ่าน [webnest](https://github.com/thirawat27/webnest))
และมีรหัสผ่านป้องกันอีกชั้น จึงควรตั้งรหัสผ่านให้ยาว

## โมดูล

`pagecraft` อย่างเดียวมีหน้า ข้อความ ตาราง รูปทรง และรูปภาพ ส่วนที่เหลือแยกเป็นโมดูล
เพื่อให้โปรแกรมเล็กคอมไพล์เร็ว ทุกโมดูล import `pagecraft` ให้เอง

| `'$IMPORT:'...'` | |
|---|---|
| `pagecraft_charts` | `PdfChart`, `PdfChartSeries`, `PdfChartDraw` |
| `pagecraft_markdown` | `PdfMarkdown` |
| `pagecraft_forms` | `PdfFieldText`, `PdfFieldTick`, `PdfFieldRadio`, `PdfFieldChoice`, `PdfNote`, `PdfAttach`, `PdfAttachData` |
| `pagecraft_password` | `PdfPassword` |
| `pagecraft_codes`, `pagecraft_data`, `pagecraft_thai` | ดูหัวข้อถัดไป |

## ใช้กับแพ็กเกจอื่น

มีสามโมดูลที่ใช้แพ็กเกจอื่น โดย `qbit` ติดตั้ง
[codemark](https://github.com/thirawat27/codemark)
[dataframe](https://github.com/thirawat27/dataframe) และ
[siamtext](https://github.com/thirawat27/siamtext) มาให้พร้อมกัน

```basic
'$IMPORT:'pagecraft_codes'
'$IMPORT:'pagecraft_data'
PdfPage
PdfFont "thai", 11
PdfQr "https://example.com", 15, 15, 30
PdfBarcode "ean13", "885123456789", 60, 15, 45, 20
sales& = DF_ParseCSV("เดือน,ยอด" + CHR$(10) + "ม.ค.,12" + CHR$(10) + "ก.พ.,19")
PdfAt 15, 50
PdfFrame sales&, "", "", "รวม|{total}"
PdfFrameChart sales&, "line", "เดือน", "ยอด", 15, 100, 120, 60
PdfSave "codes.pdf"
```

`'$IMPORT:'pagecraft_thai'` ไม่มีคำสั่งให้เรียก แค่ import บรรทัดภาษาไทยก็จะตัดระหว่างคำ

## หัวกระดาษ ท้ายกระดาษ และลิงก์

```basic
PdfFont "thai", 8
PdfHeader "รายงานยอดขาย", "", "บริษัทตัวอย่าง"
PdfFooter "", "", "หน้า {page} จาก {pages}"
PdfLink 15, 100, 50, 10, "https://example.com"     ' พื้นที่บนหน้า
PdfTextLink 15, 120, "กลับไปหน้าแรก", "#1"          ' ข้อความที่ลิงก์ไปหน้า 1
```

หัวและท้ายกระดาษอยู่ทุกหน้าในขอบบนและขอบล่าง `{page}` และ `{pages}` ถูกเติมตอนเขียนไฟล์
ชื่อเรื่อง ผู้เขียน หัวข้อ และคำค้นของเอกสารตั้งด้วย `PdfTitle` `PdfAuthor` `PdfSubject` และ `PdfKeywords`

## ไฟล์

หน้า ฟอนต์ และรูปถูกบีบอัด (`PdfCompress 0` ไม่บีบอัดหน้าและฟอนต์ เพื่อเปิดอ่านด้วย text editor ได้) วันที่สร้างคือเวลาที่เรียก `PdfSave` ส่วน `PdfDate "2026-12-14 09:00:00"` กำหนดวันที่ตายตัว
ทำให้โปรแกรมเดิมเขียนไบต์เหมือนเดิมทุกครั้ง ยกเว้นไฟล์ที่มีรหัสผ่าน ไฟล์เป็น PDF 1.7

[docs/reference.md](docs/reference.md) มีทุกคำสั่งและฟังก์ชัน (ภาษาอังกฤษ)

## ข้อจำกัด

- เขียนเอกสารใหม่เท่านั้น เปิดหรือแก้ไฟล์ PDF ที่มีอยู่แล้วไม่ได้
- เอกสารอยู่ในหน่วยความจำจนกว่าโปรแกรมจะจบหรือเรียก `PdfNew`
- ข้อความเขียนจากซ้ายไปขวา ไม่ปรับช่องไฟระหว่างคู่อักษร (kerning) และไม่รวมอักษร (ligature)
  ภาษาที่ต้องเชื่อมหรือสลับลำดับตัวอักษร (อาหรับ ฮินดี) จึงแสดงผิด
- ฟอนต์ใช้ได้เฉพาะแบบ TrueType ไม่รวม `.otf` แบบ CFF ส่วนรูปภาพใช้ได้เฉพาะ PNG และ JPEG
- ตารางมีได้ไม่เกิน 64 คอลัมน์ และกราฟไม่เกิน 8 ชุดข้อมูล
- ไฟล์ไม่มีแท็กสำหรับโปรแกรมอ่านหน้าจอ (PDF/UA) ไม่ใช่ PDF/A และลงลายมือชื่อดิจิทัลไม่ได้

## การทดสอบ

`tests/cases` รันด้วย conformance runner ของ QBNex ไม่ต้องใช้ฟอนต์ของระบบ เพราะฟอนต์ทดสอบขนาดเล็กสามตัว
(รูปอักษรเป็นกล่อง ทำขึ้นสำหรับการทดสอบนี้ ใช้สัญญาอนุญาต MIT เช่นเดียวกับส่วนอื่น) ส่งเข้าทาง stdin ใน
`fonts.in` ตัวหนึ่งมี anchor ของ GPOS ตัวหนึ่งมีรูปเลื่อน และอีกตัวไม่มีทั้งสองแบบ มีเพียง `thai.bas`
ที่ใช้ Tahoma ซึ่งรันบน Windows เท่านั้น ส่วน `thai-marks.bas`
ตรวจภาษาไทยบนทุกระบบด้วยฟอนต์ที่ทำขึ้นเอง ชุดทดสอบใหม่ใช้แพ็กเกจ qbtest ด้วย
(`qbit install qbtest`)

## สัญญาอนุญาต

MIT
