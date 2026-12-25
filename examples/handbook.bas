' A small handbook: a cover, a table of contents with links, headings that readers
' show as bookmarks, lists, bold and coloured words, two columns, a table with
' cells over rows and columns, a chart, a part written in Markdown, and page
' numbers that are Roman before the first chapter.

'$IMPORT:'pagecraft_charts'
'$IMPORT:'pagecraft_markdown'
$CONSOLE:ONLY

PdfNew "A5"
PdfTitle "The Coffee Handbook"
PdfAuthor "pagecraft example"
PdfLanguage "en"
PdfDate "2026-12-14 09:00:00"
PdfMetadata -1

' the cover: a colour that runs into another, circles you can see through, and a cup
PdfPage
PdfPageLabel "i"
PdfGradient "down", 92, 58, 38, 214, 160, 104
PdfRect 0, 0, PdfPageWidth, PdfPageHeight, "fill"
PdfAlpha 0.15
PdfFillColor 255, 255, 255
PdfCircle 120, 30, 45, "fill"
PdfCircle 20, 190, 60, "fill"
PdfAlpha 1
Cup 49, 95
PdfTextColor 255, 255, 255
PdfAt 15, 40
PdfFont "Helvetica-Bold", 28
PdfPrint "The Coffee Handbook", "center"
PdfFont "Helvetica", 12
PdfPrint "From the bean to the cup", "center"
PdfTextColor 0, 0, 0

' the contents come after the cover, whatever is written below
PdfFont "Helvetica", 10
PdfContents "Contents", 2

' every page from here on has this strip behind it and a footer
PdfTemplate "strip"
PdfFillColor 214, 160, 104
PdfRect 0, 0, 4, PdfPageHeight, "fill"
PdfTemplateEnd
PdfPage
PdfPageTemplate "strip"
PdfPageLabel "1"
PdfFont "Helvetica", 8
PdfFooter "", "{label}", ""

PdfFont "Times-Roman", 11
PdfHeadingStyle 1, "Helvetica-Bold", 18, 92, 58, 38
PdfHeadingStyle 2, "Helvetica-Bold", 13, 92, 58, 38

PdfHeading "Beans"
PdfRich "Two kinds of coffee are grown almost everywhere: <b>arabica</b>, which is <i>sweeter</i>, and " + _
        "<b>robusta</b>, which has more <color=#b04020>caffeine</color>. How to brew them is in " + _
        "<link=#brew><u>the next chapter</u></link>.", "justify"
PdfSpace 2
PdfHeading "What to look for", 2
PdfList
PdfItem "a date of roasting, not only a date to use it by"
PdfItem "whole beans:"
PdfList "a"
PdfItem "they keep for weeks,"
PdfItem "ground coffee for days"
PdfListEnd
PdfItem "a bag that closes"
PdfListEnd
PdfSpace 2

PdfHeading "Roasts", 2
PdfTable "26,1*,1*", "left,center,center"
PdfFont "Times-Roman", 10
PdfCell "Roast", 1, 2, "bold;middle"
PdfCell "In the cup", 2, 1, "bold;center"
PdfRowEnd "header"
PdfCell "Body", 1, 1, "bold"
PdfCell "Acidity", 1, 1, "bold"
PdfRowEnd "header"
PdfRow "Light|low|high"
PdfRow "Medium|medium|medium"
PdfCell "Dark"
PdfCell "high", 1, 1, "fill=#5c3a26;color=#ffffff"
PdfCell "low"
PdfRowEnd
PdfTableEnd
PdfFont "Times-Roman", 11

PdfPage
PdfAnchor "brew"
PdfHeading "Brewing"
PdfColumns 2, 6
PdfPrint "Water just off the boil, 92 to 96 degrees, takes the taste out of the coffee without making it " + _
         "bitter. Pour a little first and wait half a minute: fresh coffee swells and lets its gas go.", "justify"
PdfColumnBreak
PdfPrint "Then pour the rest slowly, in circles. The whole of it takes three to four minutes. When it " + _
         "runs faster the coffee is ground too coarse, and when it runs slower too fine.", "justify"
PdfColumns 1
PdfSpace 4
PdfHeading "How much coffee", 2
PdfFont "Helvetica", 8
PdfChart "Grams of coffee for a cup", "Drip|French press|Espresso|Cold brew"
PdfChartSeries "Small cup", "12|14|8|16"
PdfChartSeries "Large cup", "18|22|16|26"
PdfChartDraw "bar", 15, PdfY, PdfPageWidth - 30, 55, "values;unit= g"
PdfSpace 60

PdfPage
PdfFont "Times-Roman", 11
DIM t AS STRING, e AS STRING: e = CHR$(10)
t = "# Care" + e + "This chapter is written in **Markdown**, as text that a program reads from a file would be." + e + e
t = t + "1. Rinse the pot with hot water." + e + "2. Once a week use a spoon of `soda`." + e + "3. Dry it *open*." + e + e
t = t + "| Part | Clean |" + e + "|:--|--:|" + e + "| Filter | every day |" + e + "| Grinder | every month |" + e + e
t = t + "> Old oil is what makes good coffee taste stale." + e + e
t = t + "More about PDF: [pagecraft](https://github.com/thirawat27/pagecraft)."
PdfMarkdown t

PdfSave "handbook.pdf"
PRINT "handbook.pdf:"; PdfPageCount; "pages and the contents"

' A cup with its top-left corner at (x, y), drawn as paths; the steam is Bezier curves.
SUB Cup (x AS DOUBLE, y AS DOUBLE)
    DIM i AS LONG
    PdfPush
    PdfLineColor 255, 255, 255: PdfFillColor 255, 255, 255
    PdfLineWidth 3: PdfLineEnds "round", "round"
    PdfArc x + 40, y + 34, 9, -90, 90
    PdfMoveTo x, y + 20
    PdfLineTo x + 40, y + 20
    PdfCurveTo x + 40, y + 60, x + 28, y + 58, x + 20, y + 58
    PdfCurveTo x + 12, y + 58, x, y + 60, x, y + 20
    PdfClosePath
    PdfDrawPath "fill"
    PdfLineWidth 1.6
    FOR i = 0 TO 2
        PdfMoveTo x + 10 + i * 10, y + 14
        PdfCurveTo x + 4 + i * 10, y + 9, x + 16 + i * 10, y + 5, x + 10 + i * 10, y
        PdfDrawPath
    NEXT
    PdfPop
END SUB
