import AppKit

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIcon.png"
let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
NSGraphicsContext.current?.imageInterpolation = .high

let background = NSBezierPath(
    roundedRect: NSRect(x: 42, y: 42, width: 940, height: 940),
    xRadius: 220,
    yRadius: 220
)
NSGradient(colors: [
    NSColor(calibratedRed: 0.24, green: 0.78, blue: 0.86, alpha: 1),
    NSColor(calibratedRed: 0.28, green: 0.30, blue: 0.88, alpha: 1),
    NSColor(calibratedRed: 0.55, green: 0.20, blue: 0.72, alpha: 1)
])!.draw(in: background, angle: -35)

NSColor.white.withAlphaComponent(0.10).setFill()
NSBezierPath(ovalIn: NSRect(x: 120, y: 530, width: 720, height: 360)).fill()

let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.24)
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.set()

let backCard = NSBezierPath(
    roundedRect: NSRect(x: 196, y: 224, width: 632, height: 508),
    xRadius: 54,
    yRadius: 54
)
NSColor.white.withAlphaComponent(0.30).setFill()
backCard.fill()

let card = NSBezierPath(
    roundedRect: NSRect(x: 166, y: 190, width: 632, height: 508),
    xRadius: 54,
    yRadius: 54
)
NSColor.white.setFill()
card.fill()
shadow.shadowColor = .clear

let photoRect = NSRect(x: 204, y: 228, width: 556, height: 394)
let photoPath = NSBezierPath(roundedRect: photoRect, xRadius: 30, yRadius: 30)
NSGradient(colors: [
    NSColor(calibratedRed: 0.25, green: 0.72, blue: 0.95, alpha: 1),
    NSColor(calibratedRed: 0.66, green: 0.50, blue: 0.90, alpha: 1)
])!.draw(in: photoPath, angle: -90)

NSColor(calibratedRed: 1.0, green: 0.82, blue: 0.32, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: 574, y: 474, width: 92, height: 92)).fill()

let farMountain = NSBezierPath()
farMountain.move(to: NSPoint(x: 204, y: 390))
farMountain.line(to: NSPoint(x: 364, y: 550))
farMountain.line(to: NSPoint(x: 474, y: 430))
farMountain.line(to: NSPoint(x: 570, y: 530))
farMountain.line(to: NSPoint(x: 760, y: 350))
farMountain.line(to: NSPoint(x: 760, y: 228))
farMountain.line(to: NSPoint(x: 204, y: 228))
farMountain.close()
NSColor(calibratedRed: 0.30, green: 0.36, blue: 0.62, alpha: 0.8).setFill()
farMountain.fill()

let nearMountain = NSBezierPath()
nearMountain.move(to: NSPoint(x: 204, y: 228))
nearMountain.line(to: NSPoint(x: 204, y: 330))
nearMountain.line(to: NSPoint(x: 362, y: 470))
nearMountain.line(to: NSPoint(x: 510, y: 320))
nearMountain.line(to: NSPoint(x: 636, y: 408))
nearMountain.line(to: NSPoint(x: 760, y: 288))
nearMountain.line(to: NSPoint(x: 760, y: 228))
nearMountain.close()
NSColor(calibratedRed: 0.12, green: 0.22, blue: 0.38, alpha: 1).setFill()
nearMountain.fill()

NSColor.white.withAlphaComponent(0.7).setFill()
NSBezierPath(ovalIn: NSRect(x: 452, y: 256, width: 16, height: 16)).fill()
NSBezierPath(ovalIn: NSRect(x: 480, y: 256, width: 16, height: 16)).fill()
NSBezierPath(ovalIn: NSRect(x: 508, y: 256, width: 16, height: 16)).fill()

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let representation = NSBitmapImageRep(data: tiff),
      let data = representation.representation(using: .png, properties: [:]) else {
    exit(1)
}
try data.write(to: URL(fileURLWithPath: outputPath))
