# pagecraft

PDF documents from [QBNex](https://github.com/thirawat27/QBNex) programs, as plain BASIC
statements: pages, text in the standard fonts or in a TrueType font with Thai, wrapped and
aligned paragraphs, headings with a table of contents, lists, columns and Markdown, shapes and
charts, PNG and JPEG pictures, tables, forms, QR codes, links and passwords. Written in QBNex
BASIC with nothing else to install by hand, the same on Windows, Linux and macOS.

[ภาษาไทย](README.th.md)

```basic
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

PdfNew                                  ' A4, millimetres, 15 mm margins
PdfTitle "Hello"
PdfPage
PdfFont "Helvetica-Bold", 20
PdfPrint "Hello, PDF"
PdfFont "Times-Roman", 12
PdfPrint "A paragraph that wraps at the right margin by itself, and goes on to a new page " + _
         "when it reaches the bottom one."
PdfFillColor 255, 210, 60
PdfRoundRect 15, 60, 80, 30, 4, "fill"
PdfSave "hello.pdf"
```

Positions are measured from the top-left corner of the page, in millimetres unless `PdfUnit`
says otherwise, and `y` is the top of a line of text. There are no objects to create and nothing
to free: a program says what goes on the page, in order, and `PdfSave` writes the file.

## Install

```sh
qbit install pagecraft          # from the registry
qbit install ./pagecraft        # or from a copy of this repository
```

## Showcase

<table align="center">
  <tr>
    <td width="33%" align="center"><a href="docs/images/report.png"><img src="docs/images/report.png" width="100%" alt="Page 1 of the report: a chart and a table"></a><br><b><a href="examples/report.bas">report</a></b><br>A chart, and a table over four pages</td>
    <td width="33%" align="center"><a href="docs/images/receipt.png"><img src="docs/images/receipt.png" width="100%" alt="A receipt"></a><br><b><a href="examples/receipt.bas">receipt</a></b><br>A table with its total in figures and words</td>
    <td width="33%" align="center"><a href="docs/images/hello.png"><img src="docs/images/hello.png" width="100%" alt="Text, fonts and shapes"></a><br><b><a href="examples/hello.bas">hello</a></b><br>Text, the standard fonts and shapes</td>
  </tr>
  <tr>
    <td width="33%" align="center"><a href="docs/images/handbook.png"><img src="docs/images/handbook.png" width="100%" alt="A page of the handbook"></a><br><b><a href="examples/handbook.bas">handbook</a></b><br>Headings, contents, lists, columns, Markdown</td>
    <td width="33%" align="center"><a href="docs/images/form.png"><img src="docs/images/form.png" width="100%" alt="An order form"></a><br><b><a href="examples/form.bas">form</a></b><br>Fields to fill in, a note, a bar code</td>
  </tr>
</table>

The pages are the PDF files of the examples.

## Examples

| | |
|---|---|
| [hello](examples/hello.bas) | the standard fonts, the four alignments, shapes, a text box that goes on in a second one, a link, a page on its side |
| [report](examples/report.bas) | a bar chart and a table of 120 rows over four pages from a frame of the dataframe package, its header row and the sum so far on each, with "Page X of Y" |
| [receipt](examples/receipt.bas) | a receipt on A5: a table, and the total in words from the siamtext package |
| [handbook](examples/handbook.bas) | a cover, a table of contents, headings, lists, columns, cells over rows and columns, a chart, Markdown |
| [form](examples/form.bas) | an order form with a note, an attachment, a watermark and a bar code (codemark package); a password from the command line |
| [receipt-qr](examples/with-packages/receipt-qr.bas) | the receipt with a PromptPay QR code to pay with, using the siamtext and codemark packages |
| [photos](examples/photos.bas) | a contact sheet of the PNG and JPEG pictures named on the command line |

## Pages

| | |
|---|---|
| `PdfNew [size$]` | starts a document; `"A4"` when left out |
| `PdfPage [size$]` | adds a page and goes to its top-left margin |
| `PdfPageSize size$` | the size of the pages added from now on |
| `PdfMargins left, top, right, bottom` | 15 mm each by default |
| `PdfUnit unit$` | `"mm"` (the default), `"cm"`, `"in"` or `"pt"` |
| `PdfSetPage n` | goes back to page n to add to it |
| `PdfSave file$` | writes the document; `PdfData$` gives its bytes instead |

Sizes are `"A3"`, `"A4"`, `"A5"`, `"A6"`, `"B5"`, `"Letter"`, `"Legal"` or `"W x H"` in the
units of `PdfUnit` (`"100x150"`), with `" landscape"` after them for the long side across:
`PdfPage "A5 landscape"`. Pages of one document can have different sizes; a page
added because text or a table goes on has the size of the page before it.

## Text

| | |
|---|---|
| `PdfFont name$[, size]` | the font, and its size in points |
| `PdfPrint text$[, how$]` | wrapped from the cursor to the right margin; a new page begins at the bottom margin. `how$` aligns this text only (`"center"`) |
| `PdfText x, y, text$` | one line, not wrapped; the cursor does not move |
| `PdfTextBox x, y, w, h, text$` | wrapped in a box; `PdfOverflow$` is the text that did not fit |
| `PdfAlign how$` | `"left"`, `"center"`, `"right"`, `"justify"` or `"thai"` (justified Thai) |
| `PdfVAlign how$` | `"top"`, `"middle"` or `"bottom"` in a text box |
| `PdfLineSpacing factor` | the height of a line as a multiple of the font size (1.25) |
| `PdfTextColor r, g, b` | 0 to 255 each |
| `PdfAt x, y`, `PdfX`, `PdfY`, `PdfSpace h` | the cursor of `PdfPrint` |
| `PdfTextWidth(text$)`, `PdfTextHeight(w, text$)`, `PdfLineHeight` | to measure before writing |

Text is UTF-8. `CHR$(10)` starts a new paragraph. Lines break at spaces and, in Thai, between
syllables; U+200B (zero width space) marks a place to break that is not drawn.

## Fonts

The 14 standard fonts of PDF need no file: `Helvetica`, `Helvetica-Bold`, `Helvetica-Oblique`,
`Helvetica-BoldOblique`, `Times-Roman`, `Times-Bold`, `Times-Italic`, `Times-BoldItalic`,
`Courier`, `Courier-Bold`, `Courier-Oblique`, `Courier-BoldOblique`, `Symbol` and
`ZapfDingbats`. They are not put in the file and have the letters of Western European
languages only (Windows-1252).

For Thai, use the font `"thai"` or `"thai-bold"`: a font with Thai letters of this computer. For
anything else, load a TrueType font:

```basic
PdfFont "thai", 14
PdfPrint "สวัสดีครับ น้ำใจ ผู้ใหญ่ ปั้น ฟื้นฟู"
PdfLoadFont "mine", PdfFindFont("segoeui.ttf;DejaVuSans.ttf;Arial.ttf")
PdfFont "mine", 14
PdfPrint "Ελληνικά, Русский"
```

`PdfFindFont` looks in the font folders of Windows, Linux and macOS and gives the first file of
the list it finds (`""` when none). The font goes into the PDF with only the letters the
document uses (`PdfLoadFont name$, file$, "full"` puts in all of it), with a table that tells
readers which characters the letters are, so text can be copied and searched. `.ttf` files and
the first font of a `.ttc` file can be used; fonts with PostScript outlines (`.otf` with CFF)
cannot, and nor can fonts whose licence forbids embedding.

### Thai marks

Thai vowels and tone marks above and below a consonant are placed the way the font says:

- **GPOS** (most fonts made in the last 15 years: Tahoma, Leelawadee, Noto Sans Thai, Sarabun,
  Krub, Kanit, Prompt...): the marks go to the anchors of the `mark` and `mkmk` features, a tone
  mark sits on the vowel under it, and the `ccmp` substitutions of GSUB are made (the tail of ญ
  and ฐ goes away above a vowel below, and fonts like Tahoma change the tone mark that goes on
  a vowel). The tone mark of น้ำ goes above the circle of sara am, which stays one letter so
  that the text copies right.
- **Shifted forms** (older Windows fonts with the letters at U+F700 to U+F71A, such as TH Sarabun
  New): the lowered, left-shifted and tail-less forms are used, as Windows did.
- **Neither**: the marks are moved by the boxes of the glyphs: up above a vowel, to the left on
  a tall consonant (ป ฝ ฟ ฬ).

Kerning, ligatures and the other OpenType features are not applied. Line breaking in Thai is by
rules of syllables, not by a dictionary: it never breaks inside a syllable, but may break
between two syllables of one word. Put U+200B where a line may break to choose the places, or import
`pagecraft_thai`, which breaks between the words of a dictionary.

## Shapes and pictures

| | |
|---|---|
| `PdfLine x1, y1, x2, y2` | |
| `PdfRect x, y, w, h[, style$]` | style: `""` (an outline), `"fill"` or `"both"` |
| `PdfRoundRect x, y, w, h, r[, style$]` | corners of radius r |
| `PdfCircle x, y, r[, style$]`, `PdfEllipse x, y, rx, ry[, style$]` | (x, y) is the centre |
| `PdfLineColor r, g, b`, `PdfFillColor r, g, b` | 0 to 255 each |
| `PdfLineWidth w`, `PdfDash dash, gap` | `PdfDash 0, 0` for solid lines |
| `PdfImage file$, x, y[, w, h]` | a PNG or JPEG picture; one of w, h keeps the proportions |
| `PdfImageData bytes$, x, y[, w, h]` | the same for a PNG or JPEG in a string |
| `PdfImageWidth(file$)`, `PdfImageHeight(file$)` | its size in pixels, as it is drawn |

PNG pictures of every kind can be used: grey, colour, palette, 1 to 16 bits, transparency
(alpha, or a transparent colour), interlaced. JPEG pictures (grey, RGB and CMYK) go into the
PDF as they are, and one that a camera has marked as turned (the Exif orientation) is drawn
upright. A picture drawn more than once is stored once: its file is read the first time only,
so give a file whose contents change a new name for each picture.

## Tables

```basic
PdfTable "20,1*,25,30", "left,left,center,right"   ' widths: mm, or shares of the rest
PdfTableHeader "Code|Item|Qty|Amount"
FOR i = 1 TO 100
    PdfRow code$(i) + "|" + item$(i) + "|" + STR$(qty(i)) + "|" + amount$(i)
NEXT
PdfTableEnd
```

The text of a cell wraps in its column, and a row is as high as its highest cell. A row that
does not fit goes to the next page, where the header row is written again; a row that is
higher than a whole page is divided over as many as it needs. `PdfTableBorders` (`"all"`,
`"horizontal"`, `"none"`), `PdfTablePadding`, `PdfTableHeaderFill` and `PdfTableStripes`
change how tables look; the font and colour are the ones of the moment.

## Long documents

```basic
'$IMPORT:'pagecraft_markdown'
PdfPage
PdfContents "Contents"                    ' made when the file is written, with links
PdfPage
PdfHeading "Beans"                        ' a bookmark, and a line of the contents
PdfRich "A <b>bold</b> word, a <color=#b04020>red</color> one and a <link=#brew>link</link>."
PdfList "1"
PdfItem "Grind": PdfItem "Pour"
PdfListEnd
PdfAnchor "brew"
PdfHeading "Brewing", 2
PdfColumns 2
PdfPrint "Text that flows from one column into the next."
PdfColumns 1
PdfMarkdown "## From a file" + CHR$(10) + "- **Markdown** works too"
```

`PdfPlain$` makes text from outside safe for `PdfRich`. `PdfKeep h` keeps what follows in one
piece, `PdfPageLabel "i"` numbers pages in Roman, and `PdfAlign "thai"` justifies Thai text.

## Drawing and charts

```basic
'$IMPORT:'pagecraft_charts'
PdfGradient "down", 40, 90, 200, 160, 200, 255
PdfRect 15, 15, 60, 30, "fill"
PdfPush
PdfAlpha 0.5: PdfRotate 30, 100, 40       ' until PdfPop
PdfPie 100, 40, 20, 0, 120, "fill"
PdfPop
PdfMoveTo 15, 60: PdfCurveTo 40, 40, 60, 90, 90, 60: PdfDrawPath
PdfChart "Sales", "Jan|Feb|Mar"
PdfChartSeries "North", "12|19|8"
PdfChartSeries "South", "9|14|17"
PdfChartDraw "bar", 15, 80, 120, 60, "values"   ' or stacked, line, pie, donut
```

`PdfTemplate` keeps a drawing to use again (a letterhead behind every page with
`PdfPageTemplate`), and `PdfWatermark "DRAFT"` writes over every page.

## Cells and sums

```basic
PdfTable "40,30,30", "left,right,right"
PdfCell "Region", 1, 2, "bold;middle"     ' over two rows
PdfCell "Sales", 2, 1, "bold;center"      ' over two columns
PdfRowEnd "header"
PdfCell "2025": PdfCell "2026": PdfRowEnd "header"
PdfTableFoot "Total|{total}|{total}"      ' at the bottom of every page
PdfRow "North|1,200.00|1,350.50"
PdfRow "South|980.00|1,020.00"
PdfTableEnd
```

## Forms and passwords

```basic
'$IMPORT:'pagecraft_forms'
'$IMPORT:'pagecraft_password'
PdfFieldText "name", 50, 40, 80, 7
PdfFieldTick "agree", 50, 50, 5
PdfFieldChoice "size", 50, 60, 40, 7, "S|M|L", "M"
PdfNote 135, 40, "Your full name"
PdfAttachData "prices.csv", "S,10" + CHR$(10) + "M,12"
PdfPassword "a long password", "", "all"  ' AES-256
```

The key of an encrypted file is random (from the system, through
[webnest](https://github.com/thirawat27/webnest)), and the password guards it: use a long one.

## Modules

`pagecraft` alone has the pages, text, tables, shapes and pictures. The rest is in modules of
its own, so that small programs compile fast; each of them brings `pagecraft` along.

| `'$IMPORT:'...'` | |
|---|---|
| `pagecraft_charts` | `PdfChart`, `PdfChartSeries`, `PdfChartDraw` |
| `pagecraft_markdown` | `PdfMarkdown` |
| `pagecraft_forms` | `PdfFieldText`, `PdfFieldTick`, `PdfFieldRadio`, `PdfFieldChoice`, `PdfNote`, `PdfAttach`, `PdfAttachData` |
| `pagecraft_password` | `PdfPassword` |
| `pagecraft_codes`, `pagecraft_data`, `pagecraft_thai` | see below |

## With other packages

Three of the modules use other packages: [codemark](https://github.com/thirawat27/codemark),
[dataframe](https://github.com/thirawat27/dataframe) and
[siamtext](https://github.com/thirawat27/siamtext). `qbit` installs them with pagecraft.

```basic
'$IMPORT:'pagecraft_codes'
'$IMPORT:'pagecraft_data'
PdfPage
PdfQr "https://example.com", 15, 15, 30
PdfBarcode "ean13", "885123456789", 60, 15, 45, 20
sales& = DF_ParseCSV("month,north" + CHR$(10) + "Jan,12" + CHR$(10) + "Feb,19")
PdfAt 15, 50
PdfFrame sales&, "", "", "Total|{total}"
PdfFrameChart sales&, "line", "month", "north", 15, 100, 120, 60
PdfSave "codes.pdf"
```

`'$IMPORT:'pagecraft_thai'` has nothing to call: with it, lines of Thai end between words.

## Headers, footers and links

```basic
PdfFont "Helvetica", 8
PdfHeader "Sales report", "", "Northwind"
PdfFooter "", "", "Page {page} of {pages}"
PdfLink 15, 100, 50, 10, "https://example.com"     ' an area of the page
PdfTextLink 15, 120, "Back to the start", "#1"      ' text that links to page 1
```

Headers and footers go on every page, in the top and bottom margins, and `{page}` and `{pages}`
are filled in when the file is written. The title, author, subject and keywords of the
document are set with `PdfTitle`, `PdfAuthor`, `PdfSubject` and `PdfKeywords`.

## The file

Pages, fonts and pictures are compressed (`PdfCompress 0` leaves the pages and fonts as they
are, to read in a text editor). The creation date is the time of
`PdfSave`; `PdfDate "2026-12-14 09:00:00"` fixes it, and then the same program writes the same
bytes every time, unless it has a password. The file is PDF 1.7.

[docs/reference.md](docs/reference.md) has every statement and function.

## Limits

- It writes new documents; it does not open or change PDF files that are there.
- The document stays in memory until the program ends or `PdfNew`.
- Text runs from left to right. Kerning and ligatures are not applied, and scripts that need
  their letters joined or put in another order (Arabic, Hindi) come out wrong.
- Fonts: TrueType outlines only, not `.otf` with CFF. Pictures: PNG and JPEG only.
- Tables have up to 64 columns, and charts up to 8 series.
- Files are not tagged for screen readers (PDF/UA), not PDF/A, and cannot be signed.

## Tests

`tests/cases` are run by the QBNex conformance runner. They need no fonts of the system: three
small test fonts (boxes for letters, made for these tests and MIT like the rest) come on stdin
in `fonts.in`, one with GPOS anchors, one with the shifted forms and one with neither. Only
`thai.bas`, which uses Tahoma, runs on Windows alone; `thai-marks.bas` checks Thai on every system
with a font made for it. The newer cases also use the package qbtest:
`qbit install qbtest`.

## License

MIT
