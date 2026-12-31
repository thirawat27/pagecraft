# Changelog

All notable changes to pagecraft are in this file. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-31

### Added

- Headings, bookmarks, anchors for links, page labels and a table of contents: `PdfHeading`, `PdfHeadingStyle`, `PdfBookmark`, `PdfAnchor`, `PdfPageLabel`, `PdfContents`. Links go to a name (`"#name"`) as well as to a page.
- Text with bold, slanted, coloured and linked parts, lists and columns: `PdfRich`, `PdfRichBox`, `PdfRichHeight`, `PdfPlain$`, `PdfList`, `PdfItem`, `PdfListEnd`, `PdfColumns`, `PdfColumnBreak`, `PdfKeep`, `PdfRoom`.
- Table cells over several columns and rows with a style of their own, a foot on every page, and sums: `PdfCell`, `PdfRowEnd`, `PdfTableFoot`, `PdfTableSubtotal`.
- Paths, gradients, transparency, turning, scaling and clipping: `PdfMoveTo`, `PdfLineTo`, `PdfCurveTo`, `PdfArcTo`, `PdfClosePath`, `PdfDrawPath`, `PdfPolygon`, `PdfArc`, `PdfPie`, `PdfLineEnds`, `PdfAlpha`, `PdfGradient`, `PdfPush`, `PdfPop`, `PdfRotate`, `PdfScale`, `PdfMove`, `PdfClipRect`, `PdfClipCircle`, `PdfClipPath`, `PdfPattern`.
- Templates, page backgrounds and watermarks: `PdfTemplate`, `PdfTemplateEnd`, `PdfDrawTemplate`, `PdfPageTemplate`, `PdfPageColor`, `PdfPageRotate`, `PdfWatermark`.
- `PdfImageData` draws a picture from a string, `PdfLanguage` and `PdfMetadata` describe the document, `PdfAlign "thai"` justifies Thai between syllables, and `{label}` in headers and footers is the label of the page.
- Module `pagecraft_charts`: bar, stacked, line, pie and donut charts.
- Module `pagecraft_markdown`: `PdfMarkdown`.
- Module `pagecraft_forms`: fields to fill in, notes and attached files.
- Module `pagecraft_password`: files encrypted with AES-256.
- Module `pagecraft_codes`: QR codes and bar codes, with the package codemark.
- Module `pagecraft_data`: tables and charts of data frames, with the package dataframe.
- Module `pagecraft_thai`: lines of Thai end between words, with the package siamtext.

### Changed

- Text, tables and pictures with transparency take less time, Thai text most of all. The files are the same byte for byte.
- A long document needs less memory while it is written: 77 MB in place of 117 for 2,000 pages of text. The module is larger, so a small one needs about 5 MB more, and a large picture with transparency about 18 MB more.

### Fixed

- A font whose `head` table is too short, or that says it has no glyphs, ends the program with the message `pagecraft: ...: a broken font`. It was an unhandled error 5 inside the module.

### Upgrading

- Programs for 0.1 compile and run as before, and the same document has the same bytes, but for the version in its producer line.
- The names listed above are taken now. A program with a SUB or FUNCTION of its own that is called, for example, `PdfCell` or `PdfList` has to rename it. All names of the package start with `Pdf`, or with `pc` for its own use.
- `qbit` installs the packages codemark, dataframe, siamtext and webnest with pagecraft. A program that imports only `pagecraft` uses none of them.
- The module is larger: a program that imports it takes about a second longer to compile.

## [0.1.1] - 2026-12-23

### Added

- The fonts `"thai"` and `"thai-bold"`: a font with Thai letters of the computer, without `PdfLoadFont`.
- `PdfPrint` takes the alignment of one text as its second argument.
- A table row that is higher than a page is divided over as many pages as it needs.
- JPEG pictures are drawn upright, as their Exif orientation says.

### Changed

- Files are written faster.

### Fixed

- Broken PNG and JPEG files end the program with a message.
- `" portrait"` after a page size puts the long side up and down.

## [0.1.0] - 2026-12-14

First release: pages, the 14 standard fonts and TrueType fonts with Thai, wrapped and aligned text, shapes, PNG and JPEG pictures, tables, headers and footers, links.
