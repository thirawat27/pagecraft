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
| `PdfAlign how$` | `"left"` (the default), `"center"`, `"right"` or `"justify"`, for `PdfPrint`, `PdfText`, `PdfTextBox` and table cells. A justified paragraph's last line stays on the left |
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
has no other place to break. U+200B (zero width space, in
UTF-8 `CHR$(&HE2) + CHR$(&H80) + CHR$(&H8B)`) is a place to break that is not drawn. A soft
hyphen (U+00AD) is not drawn either. A word longer than the line is cut where it must be.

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

## Pictures

| | |
|---|---|
| `PdfImage file$, x, y[, w, h]` | draws a PNG or JPEG picture with its top-left corner at (x, y). With w and h it fills that box; with one of them, the other keeps the proportions; with neither, 96 pixels to the inch |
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

Up to 64 columns. Lines are drawn in the line colour and width of the moment.

## Headers, footers and links

| | |
|---|---|
| `PdfHeader left$, center$, right$` | text at the top of every page, in the top margin. `{page}` is the number of the page and `{pages}` how many there are. The font, size and colour are those of the moment `PdfHeader` is called. Three `""` remove the header |
| `PdfFooter left$, center$, right$` | the same at the bottom of every page |
| `PdfLink x, y, w, h, target$` | makes an area of the page a link: a web address (`"https://..."`, `"mailto:..."`) or a page of the document (`"#3"`). Spaces and characters outside ASCII in an address are written as `%XX` |
| `PdfTextLink x, y, text$, target$` | writes one line as `PdfText` does and makes it a link |

## The file

The file is PDF 1.7 with a cross-reference table, a document information dictionary
(title, author, subject, keywords, creator, `pagecraft 0.1.0` as producer, creation and
modification dates) and a file identifier made from its contents. Content streams, font files,
ToUnicode tables and decoded pictures are compressed with zlib deflate (`_DEFLATE$`).
