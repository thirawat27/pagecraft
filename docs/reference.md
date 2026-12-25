# Reference

Every statement and function of pagecraft. `[...]` may be left out. Names that start with `pc`
are the module's own and may change.

Positions and sizes are in the unit of `PdfUnit` (millimetres unless it is changed), measured
from the top-left corner of the page; `y` grows downwards. Font sizes are always in points.
Colours are red, green and blue from 0 to 255. Text is UTF-8. A statement used wrongly (a size
that is not a size, a font that was not loaded, a picture that cannot be read) ends the program
with a message that starts with `pagecraft:` and exit code 1.

## The document

| | |
|---|---|
| `PdfNew [size$]` | starts a new document and forgets the one before. The page size is `"A4"` when left out. Statements used before `PdfNew` start a document by themselves |
| `PdfPageSize size$` | the size of the pages added from now on |
| `PdfUnit unit$` | `"mm"`, `"cm"`, `"in"` or `"pt"` (1/72 inch) for every position and size from now on |
| `PdfMargins left, top, right, bottom` | the margins of the pages (15 mm each). Text wraps between left and right; `PdfPrint` and tables go to a new page at the bottom one. Headers and footers are written in the top and bottom margins |
| `PdfPage [size$]` | adds a page at the end, of size$ or of `PdfPageSize`, and puts the cursor at its top-left margin |
| `PdfSetPage n` | goes back to page n (1 to `PdfPageCount`) to draw on it |
| `PdfPageCount` | how many pages there are |
| `PdfPageNumber` | the page being drawn on; 0 before the first `PdfPage` |
| `PdfPageWidth`, `PdfPageHeight` | of the page being drawn on (of the next page before the first one) |
| `PdfTitle t$`, `PdfAuthor t$`, `PdfSubject t$`, `PdfKeywords t$` | shown by readers in the document's properties |
| `PdfCreator t$` | the program that made the document (`"pagecraft"`) |
| `PdfDate when$` | the creation date written in the file: `"2026-12-14"` or `"2026-12-14 09:30:00"`. `""` (the default) is the local time of `PdfSave`. With a fixed date the same program writes the same bytes |
| `PdfCompress onOff` | -1 (the default) compresses pages, fonts and pictures; 0 leaves the pages and fonts as they are |
| `PdfSave file$` | writes the document (a file that is there is replaced). The document stays and can still be changed and saved again |
| `PdfData$` | the bytes of the PDF file, without writing it |

Page sizes: `"A3"`, `"A4"`, `"A5"`, `"A6"`, `"B5"`, `"Letter"`, `"Legal"`, or `"W x H"` (also
`"WxH"`, `"W*H"`) in the unit of `PdfUnit`. `" landscape"` after any of them puts the long side
across, `" portrait"` up and down. Letters may be in any case.

## Text

| | |
|---|---|
| `PdfFont name$[, size]` | the font from now on (a standard font, or one loaded with `PdfLoadFont`), and its size in points; the size stays when it is left out. 11 point Helvetica at the start. `"thai"` and `"thai-bold"` need no `PdfLoadFont`: they are a font with Thai letters of this computer (Tahoma, Loma, Garuda, Noto Sans Thai, Thonburi or Sarabun, the first one found; the plain one when there is no bold). The program ends with a message when there is none |
| `PdfFontSize size` | the size alone |
| `PdfTextColor r, g, b` | |
| `PdfAlign how$` | `"left"` (the default), `"center"`, `"right"`, `"justify"` or `"thai"`, for `PdfPrint`, `PdfText`, `PdfTextBox` and table cells. A justified paragraph's last line stays on the left. `"thai"` justifies Thai: the lines are widened between the syllables too, not only at spaces |
| `PdfVAlign how$` | `"top"` (the default), `"middle"` or `"bottom"`: where the lines of `PdfTextBox` go when they take less room than the box |
| `PdfLineSpacing factor` | the height of a line as a multiple of the font size (1.25) |
| `PdfLineHeight` | the height of a line in the current font, size and spacing |
| `PdfPrint text$[, how$]` | writes text from the cursor to the right margin, wrapped and aligned (by `how$`, for this text only, or else by `PdfAlign`), and moves the cursor to the start of the next line. At the bottom margin it goes on at the top of the next page (adding one of the same size when there is none, or of the size of a `PdfPageSize` since this page was added; a next page of another width that is there already has the rest wrapped to its width). `""` is an empty line |
| `PdfText x, y, text$` | one line with its top at y; x is its left end, its middle with `PdfAlign "center"`, its right end with `"right"`. No wrapping; the cursor does not move |
| `PdfTextBox x, y, w, h, text$` | text wrapped in the box with its top-left corner at (x, y), w wide and h high. The lines that do not fit are not written. `h = 0`: as high as the text needs. The cursor does not move |
| `PdfOverflow$` | the text that the last `PdfTextBox` had no room for; `""` when it all fitted. Give it to the next box to go on |
| `PdfAt x, y` | moves the cursor |
| `PdfX`, `PdfY` | where the cursor is |
| `PdfSpace h` | moves the cursor down by h (up when h < 0) |
| `PdfTextWidth(text$)` | the width of one line of text |
| `PdfTextHeight(w, text$)` | the height text takes when wrapped to width w |

`CHR$(10)` (and `CHR$(13) + CHR$(10)`) in text starts a new paragraph. Lines break after spaces,
hyphens and slashes, before and after Chinese and Japanese letters, and in Thai between
syllables, by these rules: never before a vowel or a tone mark, never after a leading vowel
(เ แ โ ใ ไ), and between the two consonants of a cluster such as หม or กร only when the line
has no other place to break. With the module [pagecraft_thai](#thai-words-pagecraft_thai) they
break between words. U+200B (zero width space, in
UTF-8 `CHR$(&HE2) + CHR$(&H80) + CHR$(&H8B)`) is a place to break that is not drawn. A soft
hyphen (U+00AD) is not drawn either. A word longer than the line is cut where it must be.

## Headings, bookmarks and contents

| | |
|---|---|
| `PdfHeading text$[, level]` | a heading of level 1 (the default) to 6 at the cursor. It becomes a bookmark and a line of the contents, and goes to the next page with the text after it when it would stand alone at the bottom |
| `PdfHeadingStyle level, font$[, size, r, g, b]` | how the headings of a level look; `""` is the bold font of the text's family, size 0 one that goes with the text, and without a colour they have the text's |
| `PdfContents [title$, levels]` | a table of contents on pages of its own after the page being written (before the first page: at the start), with links, of the headings of levels 1 to levels (3). It is made when the file is written, so it can be asked for first. `PdfPageCount` does not count its pages; `{page}` and `{pages}` do. The font and colour are those of this moment, and the last `PdfContents` counts |
| `PdfBookmark title$[, level, y]` | a bookmark in the outline beside the pages, to the cursor or to y on this page |
| `PdfAnchor name$[, y]` | names a place for links (`"#name"`), which may come before it |
| `PdfPageLabel style$[, prefix$, start]` | how readers number the pages from this one on: `"1"`, `"i"`, `"I"`, `"a"`, `"A"` or `""` for no number |

## Rich text, lists and columns

| | |
|---|---|
| `PdfRich text$[, how$]` | as `PdfPrint`, with marks: `<b>`, `<i>`, `<u>`, `<s>`, `<sup>`, `<sub>`, `<code>`, `<color=#rrggbb>`, `<size=14>`, `<font=name>`, `<mark=#ffff00>` (a colour behind the text), `<link=target>`, each ended by `</...>`, and `<br>`. `&lt;`, `&gt;` and `&amp;` are the signs |
| `PdfRichBox x, y, w, text$` | the same in a box w wide; the cursor does not move |
| `PdfRichHeight(w, text$)` | the height it takes in width w |
| `PdfPlain$(text$)` | text whose `<`, `>` and `&` are not marks: use it for text that comes from outside |
| `PdfList [style$, start]` | starts a list, or one inside the list there is (up to 9). style$: `"bullet"`, `"dash"`, `"1"`, `"a"`, `"A"`, `"i"`, `"I"`, `"ก"`, `"๑"`, or a text that stands before each item |
| `PdfItem text$[, how$]` | an item; how$ `"rich"` for text with marks |
| `PdfListEnd` | ends the innermost list |
| `PdfColumns n[, gap]` | text and tables flow in n columns from the cursor down; a full column goes on in the next, the last on a new page. The columns are not made equally long. `PdfColumns 1` ends them, under the longest |
| `PdfColumnBreak` | goes to the next column (the next page after the last) |
| `PdfKeep h` | goes on to the next column or page when less than h is left |
| `PdfRoom` | what is left above the bottom margin |

A font that has no bold or slanted one with it (`name-bold`, `name-italic` and `name-bolditalic`
loaded with `PdfLoadFont`) is made thicker or slanted by drawing.

## Fonts

| | |
|---|---|
| `PdfLoadFont name$, file$[, embed$]` | loads a TrueType font (`.ttf`, or the first font of a `.ttc`) and calls it name$ for `PdfFont`. embed$: `"subset"` (the default) puts only the letters the document uses into the PDF, `"full"` the whole font. Loading another font under a name that is in use makes the name stand for the new font from then on; text written before keeps the old one |
| `PdfLoadFontData name$, data$[, embed$]` | the same, with the bytes of the font file |
| `PdfFindFont$(files$)` | the full path of the first of the files (separated by `;`) found as it is written or in a font folder: Windows (also the fonts of the user), `/usr/share/fonts/...`, `~/.fonts`, `~/.local/share/fonts`, `/Library/Fonts`, `/System/Library/Fonts` and `~/Library/Fonts`; `""` when none is there |

The 14 standard fonts are `Helvetica`, `Helvetica-Bold`, `Helvetica-Oblique`,
`Helvetica-BoldOblique`, `Times-Roman`, `Times-Bold`, `Times-Italic`, `Times-BoldItalic`,
`Courier`, `Courier-Bold`, `Courier-Oblique`, `Courier-BoldOblique`, `Symbol` and
`ZapfDingbats` (`Arial` and `Times` are taken as Helvetica and Times-Roman). Every PDF reader
has them, so they are not embedded. Their text is written in Windows-1252: a character outside
it is written as `?`. Their widths are those of the Adobe font metrics.

A TrueType font is embedded as a CIDFontType2 font with Identity-H encoding, a /W array of the
widths of the letters used, and a ToUnicode table. Text is copied from the PDF by glyph: a tab
as a space, and characters that share a glyph in the font (a space and a no-break space, `-` and
U+2010) as the plainer one when the document has both. A subset keeps the glyph numbers of the
font and empties the glyphs that are not used (and that no used glyph is made of); its tables
are `OS/2`, `cvt `, `fpgm`, `glyf`, `head`, `hhea`, `hmtx`, `loca`, `maxp`, `post` and `prep`. A
font whose licence allows embedding only as a whole (fsType 0x0100) is embedded whole; a font
whose licence forbids embedding (fsType 2) is refused, and so are fonts with PostScript outlines
(CFF).

How the marks of Thai (and of other scripts with combining marks) are placed:

1. GSUB: the lookups of the `ccmp` feature of the Thai script (for Thai text) or of the default,
   Latin, Cyrillic and Greek scripts (for other text with combining marks): single
   substitution and chained context substitution (formats 2 and 3), also through extension
   lookups, with the lookup flags that skip marks.
2. GPOS: mark-to-base and mark-to-mark attachment, from the lookups of the `mark`, `mkmk`,
   `abvm` and `blwm` features, also through extension lookups. A mark is attached to the mark
   before it when the font has an anchor for that, else to the base. For sara am (ำ), which
   stays one glyph so that the text copies as it was written, a tone mark before it is placed
   as if on a nikhahit (the ring of sara am) attached to the base; when the font has no such
   anchor it goes above the top of sara am.
3. A font without GPOS marks but with the shifted forms at U+F700 to U+F71A (the older Thai
   fonts of Windows): those forms are used for tall consonants (ป ฝ ฟ ฬ), for tone marks with
   no vowel above, and for ญ and ฐ with a vowel below.
4. A font with neither: marks above are moved up so that they do not touch the vowel under
   them, and to the left on a tall consonant, by the boxes of the glyphs.

Kerning (`kern`, GPOS pair adjustment), ligatures and the other features of GSUB (types 2, 3,
4, 5 and 8) are not applied, and text is written left to right.

## Shapes

| | |
|---|---|
| `PdfLineColor r, g, b` | the colour of lines and outlines (black) |
| `PdfFillColor r, g, b` | the colour that shapes are filled with (black) |
| `PdfLineWidth w` | the width of lines (0.2 mm) |
| `PdfDash dash, gap` | dashed lines from now on; `PdfDash 0, 0` for solid ones |
| `PdfLine x1, y1, x2, y2` | |
| `PdfRect x, y, w, h[, style$]` | top-left corner (x, y) |
| `PdfRoundRect x, y, w, h, r[, style$]` | corners rounded to radius r |
| `PdfEllipse x, y, rx, ry[, style$]` | centre (x, y) |
| `PdfCircle x, y, r[, style$]` | centre (x, y) |

style$: `""` or `"line"` draws the outline, `"fill"` fills the shape, `"both"` does both.

### Paths, transparency and turning

| | |
|---|---|
| `PdfMoveTo x, y` | starts a path |
| `PdfLineTo x, y` | a line of the path |
| `PdfCurveTo x1, y1, x2, y2, x, y` | a Bezier curve to (x, y) with the control points (x1, y1) and (x2, y2) |
| `PdfArcTo x, y, r, a1, a2` | an arc around (x, y); angles in degrees, 0 to the right, 90 up |
| `PdfClosePath` | a line back to the start |
| `PdfDrawPath [style$, evenOdd]` | draws the path. evenOdd -1 leaves holes where it goes around a place twice |
| `PdfPolygon x(), y(), n[, style$]` | the corners 1 to n |
| `PdfArc x, y, r, a1, a2[, style$]`, `PdfPie x, y, r, a1, a2[, style$]` | a part of a circle; a slice |
| `PdfLineEnds ends$[, corners$]` | `"butt"`, `"round"` or `"square"`; `"miter"`, `"round"` or `"bevel"` |
| `PdfAlpha alpha[, blend$]` | how solid what is drawn from now on is, 1 to 0. blend$: `"normal"`, `"multiply"`, `"screen"`, `"overlay"`, `"darken"`, `"lighten"` |
| `PdfGradient how$, r1, g1, b1, r2, g2, b2` | shapes are filled from the first colour to the second: `"right"`, `"down"`, `"diagonal"` or `"radial"`. `PdfFillColor` ends it |
| `PdfPush`, `PdfPop` | keep and bring back colours, font, lines and transparency; what follows ends at `PdfPop`. Up to 32 inside each other |
| `PdfRotate angle, x, y` | turns what is drawn around (x, y), against the clock, until `PdfPop` |
| `PdfScale sx, sy[, x, y]` | makes it wider and higher; (x, y) stays. Less than 0 mirrors |
| `PdfMove dx, dy` | moves it |
| `PdfClipRect x, y, w, h`, `PdfClipCircle x, y, r`, `PdfClipPath [evenOdd]` | only what is inside is drawn, until `PdfPop` |
| `PdfPattern rows$, x, y, w, h` | squares of a pattern: rows of `1` and `0` with `CHR$(10)` between them; one row makes bars |

### Charts: pagecraft_charts

`'$IMPORT:'pagecraft_charts'` instead of (or beside) `pagecraft`. `pagecraft_data` has them too.

| | |
|---|---|
| `PdfChart title$, names$` | starts a chart; the names of its columns, points or slices, separated by `\|` |
| `PdfChartSeries name$, numbers$` | a number for each name, separated by `\|` or commas; an empty one is not known. Up to 8 series |
| `PdfChartDraw kind$, x, y, w, h[, options$]` | `"bar"`, `"stacked"`, `"line"`, `"pie"` or `"donut"`, in the font of the moment. options$, separated by `;`: `values`, `nolegend`, `min=0`, `max=100`, `unit=%` |

## Pictures

| | |
|---|---|
| `PdfImage file$, x, y[, w, h]` | draws a PNG or JPEG picture with its top-left corner at (x, y). With w and h it fills that box; with one of them, the other keeps the proportions; with neither, 96 pixels to the inch |
| `PdfImageData bytes$, x, y[, w, h]` | the same for a picture in a string: the bytes of a PNG or JPEG, such as `DF_ChartPNG` of dataframe gives. The same bytes again are stored once |
| `PdfImageWidth(file$)`, `PdfImageHeight(file$)` | the size of the picture in pixels, as it is drawn (after the Exif orientation) |

PNG: grey, grey with alpha, RGB, RGBA and palette pictures, of 1, 2, 4, 8 and 16 bits, plain or
interlaced. A picture with no transparency that is not interlaced goes into the PDF with its
compressed data as it is, after a check that the data is whole. The others are decoded and
written again; alpha becomes a soft mask (/SMask), a palette with transparent entries too, and a
transparent colour of a grey or RGB picture becomes a colour key mask (/Mask).

JPEG: baseline and progressive, grey, RGB and CMYK (Adobe's inverted CMYK is turned the right
way with /Decode). The file goes into the PDF as it is (DCTDecode). When its Exif data says the
camera was held turned or the picture is mirrored (orientation 2 to 8), it is drawn upright.
Only its head is read: that the picture in it is whole is not checked.

The same file drawn again is stored once. It is read the first time its name is used in a
document; if the program writes another picture to the same file after that, the first one is
drawn. Use another file name for each picture. A picture that is only measured is not stored.

## Tables

| | |
|---|---|
| `PdfTable widths$[, aligns$]` | starts a table at the cursor. widths$: the widths of the columns separated by commas; `"N*"` is N shares of the room left to the right margin (`"*"` is `"1*"`). aligns$: `left`, `center`, `right` or `justify` for each column, separated by commas |
| `PdfTableHeader cells$` | the header row, cells separated by `\|`; written now, on the header fill, and again at the top of every page the table goes on to, in the font, size and colour of this moment |
| `PdfRow cells$` | a row. The text of each cell wraps in its column, and the row is as high as its highest cell. A row that does not fit above the bottom margin goes to the next page (after the header row), which gets the size of this page when it is added; on a next page that is there already the columns keep their widths. A row that is higher than a whole page is divided between lines over as many pages as it needs |
| `PdfTableEnd` | ends the table; the cursor is under it, at its left edge |
| `PdfTableBorders style$` | `"all"` (the default), `"horizontal"` or `"none"` |
| `PdfTablePadding p` | the room between a cell's lines and its text (1.5 mm) |
| `PdfTableHeaderFill r, g, b` | the colour behind the header row (light grey); -1, -1, -1 for none |
| `PdfTableStripes r, g, b` | the colour of every second row; -1, -1, -1 (the default) for none |

### Cells, foot and sums

| | |
|---|---|
| `PdfCell text$[, cols, rows, style$]` | a cell of the row being made, over cols columns and rows rows. style$, separated by `;`: `bold`, `italic`, `left`, `center`, `right`, `justify`, `thai`, `top`, `middle`, `bottom`, `rich`, `color=#rrggbb`, `fill=#rrggbb` (`fill=header`), `size=9`, `font=name`, `border=none` or sides (`border=top+bottom`) |
| `PdfRowEnd [kind$]` | writes the row. `"header"`: a header row, which comes back on every page; there can be more than one. Rows that a cell joins stay on one page |
| `PdfTableFoot cells$[, style$]` | a row at the bottom of the table on every page. Call it before the rows |
| `PdfTableSubtotal cells$[, style$]` | a row with the sums since the last one |

In a foot and a subtotal, `{sum}` is the sum of the numbers of the column since the last
subtotal, `{pagesum}` of those on this page and `{total}` of all so far, with the decimals and
commas that the numbers have. Text that is not a number adds nothing.

Up to 64 columns. Lines are drawn in the line colour and width of the moment.

## Headers, footers and links

| | |
|---|---|
| `PdfHeader left$, center$, right$` | text at the top of every page, in the top margin. `{page}` is the number of the page and `{pages}` how many there are; `{label}` is the page's own label (`PdfPageLabel`). The font, size and colour are those of the moment `PdfHeader` is called. Three `""` remove the header |
| `PdfFooter left$, center$, right$` | the same at the bottom of every page |
| `PdfLink x, y, w, h, target$` | makes an area of the page a link: a web address (`"https://..."`, `"mailto:..."`) or a page of the document (`"#3"`) or a place named with `PdfAnchor` (`"#name"`; a name that no place has goes to page 1). Spaces and characters outside ASCII in an address are written as `%XX` |
| `PdfTextLink x, y, text$, target$` | writes one line as `PdfText` does and makes it a link |

## Every page

| | |
|---|---|
| `PdfTemplate name$[, w, h]` ... `PdfTemplateEnd` | what is drawn between them goes into a template (a form XObject) with its top-left corner at 0, 0, of the size of the page when left out |
| `PdfDrawTemplate name$, x, y[, w, h]` | draws it; it is in the file once however often |
| `PdfPageTemplate name$` | the template behind the pages from this one on; `""` for none |
| `PdfPageColor r, g, b` | the colour of the pages from this one on; -1, -1, -1 for none |
| `PdfPageRotate degrees` | shows and prints this page turned by 90, 180 or 270 degrees with the clock |
| `PdfWatermark text$[, angle, size, alpha]` | text over every page, in the font and colour of the moment: 45 degrees, as large as fits, 0.15 solid when left out; `""` for none |

## Forms, notes and attachments: pagecraft_forms

`'$IMPORT:'pagecraft_forms'` instead of (or beside) `pagecraft`.

| | |
|---|---|
| `PdfFieldText name$, x, y, w, h[, value$, options$]` | a field to type into. options$, separated by `;`: `multiline`, `password`, `required`, `readonly`, `max=20` |
| `PdfFieldTick name$, x, y, size[, ticked, options$]` | a box to tick |
| `PdfFieldRadio name$, value$, x, y, size[, chosen, options$]` | round buttons: those with the same name are one field, whose value is that of the one chosen |
| `PdfFieldChoice name$, x, y, w, h, items$[, value$, options$]` | a list to choose from, items separated by `\|`; `edit` lets other text be typed |
| `PdfNote x, y, text$[, author$, icon$]` | a sign that opens a note: `"note"`, `"comment"`, `"help"`, `"key"`, `"insert"` or `"paragraph"` |
| `PdfAttach file$[, name$, about$]`, `PdfAttachData name$, bytes$[, about$]` | puts a file into the document |

A field shows its value in the font, size and colours of the moment. Text typed into it later is
written by the reader: in that font when it is a standard one, else in Helvetica (a loaded font
has only the letters the document uses), and for Thai in a font that the reader chooses.

## Language and metadata

| | |
|---|---|
| `PdfLanguage code$` | the language of the document: `"th-TH"`, `"en"` |
| `PdfMetadata onOff` | -1 writes the title, author and the rest as XMP metadata too |

The PDF is not a tagged one (PDF/UA).

## Password: pagecraft_password

`'$IMPORT:'pagecraft_password'` instead of (or beside) `pagecraft`.

| | |
|---|---|
| `PdfPassword user$[, owner$, allow$]` | encrypts the file. user$ opens it (`""`: anyone can); owner$ may do everything; allow$ is what the user may do: `"all"`, `"none"` or some of `print`, `copy`, `edit`, `notes`, `fill`. ASCII only, up to 127 letters; `PdfPassword ""` takes it off |

The encryption is AES-256 of ISO 32000-2 (security handler revision 6); very old
readers do not open it. The key of the file, the salts of the passwords and the starting blocks
are random, so the same program writes other bytes every time, also with `PdfDate`. The key is in the file only
encrypted with the slow hash of a password: the file is as safe as its password, so use a long one.
What the user may do is a request to the reader, not a lock: only a password to open the file
keeps others out.

Text, pictures, fonts, titles, names of fields and attachments are encrypted. As in every encrypted PDF, the
structure is not: how many pages there are and their size, where links and fields are, the
names of the fonts, the widths of the letters used from a loaded font, the values of round buttons,
and how long everything is.

The random bytes are those of `RandomBytes` in the webnest package: `BCryptGenRandom` on Windows,
`/dev/urandom` on Linux and macOS. If the call fails on Windows, or a system has no `/dev`,
webnest makes them from the clock with SHA-256, without saying so: they can be guessed, and the
encryption is weak then.

## QR codes and bar codes: pagecraft_codes

`'$IMPORT:'pagecraft_codes'` instead of (or beside) `pagecraft`. The codemark package makes the codes.

| | |
|---|---|
| `PdfQr text$, x, y, size[, level$, border]` | a QR code in the square at (x, y), in the fill colour. level$: `"L"`, `"M"` (the default), `"Q"` or `"H"`. border: the free squares around it, inside size (4) |
| `PdfBarcode kind$, text$, x, y, w, h[, caption]` | `"ean13"`, `"ean8"`, `"upca"` or `"code128"`. caption 0 leaves out the text under the bars |

## Markdown: pagecraft_markdown

`'$IMPORT:'pagecraft_markdown'` instead of (or beside) `pagecraft`.

| | |
|---|---|
| `PdfMarkdown text$[, folder$]` | writes Markdown: headings, `**bold**`, `*slanted*`, `~~struck out~~`, `` `code` ``, links, lists (also numbered and of tasks), quotations, tables, code blocks, lines, and pictures that are alone on a line, read from folder$ (without folder$ their text is written). HTML is shown as text. It is the common part of Markdown, not all of CommonMark |

## Frames: pagecraft_data

`'$IMPORT:'pagecraft_data'`: tables and charts of the frames of the dataframe package.

| | |
|---|---|
| `PdfFrame df[, cols$, widths$, foot$, decimals]` | the frame as a table at the cursor. cols$: which columns (`"name, price"`); widths$ as for `PdfTable` (`""` measures the text); foot$ as for `PdfTableFoot`; decimals: 0 to 6 writes the columns with fractions with that many and with commas. A `\|` in a cell is written as a broken bar |
| `PdfFrameChart df, kind$, x$, y$, x, y, w, h[, title$, options$]` | a chart: x$ is the column with the names, y$ the columns with the numbers (`"north, south"`) |

## Thai words: pagecraft_thai

`'$IMPORT:'pagecraft_thai'` instead of (or beside) `pagecraft`, in any order. There is nothing to call:
all lines of Thai (`PdfPrint`, text boxes, tables, `PdfRich`, lists, Markdown) then end between words,
and `PdfAlign "thai"` widens lines between words, not syllables. The words come from the list of
the siamtext package, which makes the program about 100 KB larger. `ThaiAddWord "word"` of siamtext teaches it a name
that should stay in one piece; a word wider than the line is still cut between syllables.

## The file

The file is PDF 1.7 (2.0 with a password) with a cross-reference table, a document information dictionary
(title, author, subject, keywords, creator, `pagecraft` and its version as producer, creation and
modification dates) and a file identifier made from its contents (random in a file with a password). Content streams, font files,
ToUnicode tables and decoded pictures are compressed with zlib deflate (`_DEFLATE$`).
