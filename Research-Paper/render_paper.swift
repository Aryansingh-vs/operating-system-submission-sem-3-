import AppKit
import CoreGraphics
import CoreText
import Foundation

func drawLine(_ text: String, at point: CGPoint, in context: CGContext) {
    let font = CTFontCreateWithName("Helvetica" as CFString, 8, nil)
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0.35, alpha: 1)
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    context.textPosition = point
    CTLineDraw(line, context)
}

guard CommandLine.arguments.count == 3 else {
    fputs("Usage: render_paper.swift input.html output.pdf\n", stderr)
    exit(2)
}

let inputURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2])
let html = try Data(contentsOf: inputURL)
let manuscript = try NSAttributedString(
    data: html,
    options: [
        .documentType: NSAttributedString.DocumentType.html,
        .characterEncoding: String.Encoding.utf8.rawValue
    ],
    documentAttributes: nil
)

let framesetter = CTFramesetterCreateWithAttributedString(manuscript)
var mediaBox = CGRect(x: 0, y: 0, width: 612, height: 792)
guard let context = CGContext(outputURL as CFURL, mediaBox: &mediaBox, nil) else {
    fputs("Could not create output PDF at \(outputURL.path)\n", stderr)
    exit(1)
}

let contentRect = CGRect(x: 54, y: 52, width: 504, height: 684)
var location = 0
var pageNumber = 0

while location < manuscript.length {
    context.beginPDFPage(nil)
    pageNumber += 1
    drawLine("R17 · PAGE REPLACEMENT UNDER LOCALITY", at: CGPoint(x: 54, y: 765), in: context)
    context.setStrokeColor(CGColor(gray: 0.78, alpha: 1))
    context.setLineWidth(0.5)
    context.move(to: CGPoint(x: 54, y: 754))
    context.addLine(to: CGPoint(x: 558, y: 754))
    context.strokePath()

    let path = CGPath(rect: contentRect, transform: nil)
    let frame = CTFramesetterCreateFrame(
        framesetter,
        CFRange(location: location, length: 0),
        path,
        nil
    )
    CTFrameDraw(frame, context)
    let visible = CTFrameGetVisibleStringRange(frame)
    guard visible.length > 0 else {
        fputs("PDF pagination stopped before the end of the manuscript.\n", stderr)
        exit(1)
    }
    location += visible.length

    context.setStrokeColor(CGColor(gray: 0.78, alpha: 1))
    context.move(to: CGPoint(x: 54, y: 40))
    context.addLine(to: CGPoint(x: 558, y: 40))
    context.strokePath()
    drawLine("Aryan Singh · 25BTLCL006", at: CGPoint(x: 54, y: 25), in: context)
    drawLine("Page \(pageNumber)", at: CGPoint(x: 525, y: 25), in: context)
    context.endPDFPage()
}

context.closePDF()
print("Created \(outputURL.path) (\(pageNumber) pages)")
