import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import CoreTransferable

/// Immutable, already bounded pixel surfaces. The app wraps these CGImages
/// in UIImage on the main actor; it never caches the picker-sized original.
struct FocusBackgroundThumbnail: @unchecked Sendable {
    let image: CGImage
}

struct FocusBackgroundDecodedPhoto: @unchecked Sendable {
    let active: CGImage
    let thumbnail: CGImage?
    let isDark: Bool
}

struct FocusBackgroundPreparedPhoto: @unchecked Sendable {
    let decoded: FocusBackgroundDecodedPhoto
    let jpegData: Data
}

/// Native ImageIO decode/encode. No UIImage(point-size) renderer: the
/// budget is applied directly to actual source and output pixel dimensions.
enum FocusBackgroundImageCodec {
    private struct Source {
        let imageSource: CGImageSource
        let index: Int
        let width: Int
        let height: Int
    }

    private static func open(_ url: URL) -> Source? {
        guard let properties = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]),
              properties.isRegularFile == true, properties.isSymbolicLink != true,
              let bytes = properties.fileSize, FocusBackgroundPhotoBudget.permitsSourceBytes(bytes) else { return nil }
        let options = [kCGImageSourceShouldCache as String: false,
                       kCGImageSourceShouldAllowFloat as String: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options),
              CGImageSourceGetCount(source) > 0,
              let identifier = CGImageSourceGetType(source),
              let type = UTType(identifier as String), type.conforms(to: .image) else { return nil }
        let index = CGImageSourceGetPrimaryImageIndex(source)
        guard index >= 0, index < CGImageSourceGetCount(source),
              let metadata = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any],
              let width = (metadata[kCGImagePropertyPixelWidth as String] as? NSNumber)?.intValue,
              let height = (metadata[kCGImagePropertyPixelHeight as String] as? NSNumber)?.intValue,
              FocusBackgroundPhotoBudget.permitsSource(width: width, height: height) else { return nil }
        return Source(imageSource: source, index: index, width: width, height: height)
    }

    private static func boundedImage(_ source: Source, limit: Int) -> CGImage? {
        guard let pixelSize = FocusBackgroundPhotoBudget.targetPixelSize(
            width: source.width, height: source.height, limit: limit) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways as String: true,
            kCGImageSourceCreateThumbnailWithTransform as String: true,
            kCGImageSourceThumbnailMaxPixelSize as String: pixelSize,
            kCGImageSourceShouldCacheImmediately as String: true,
            kCGImageSourceShouldAllowFloat as String: false
        ] as CFDictionary
        guard let image = CGImageSourceCreateThumbnailAtIndex(source.imageSource, source.index, options),
              FocusBackgroundPhotoBudget.permitsOutput(width: image.width, height: image.height, limit: pixelSize)
        else { return nil }
        return boundedEightBit(image)
    }

    /// Most SDR thumbnails already use <=32 bits per pixel. Keep their
    /// color space; unusual high-bit-depth sources are converted only after
    /// the native smaller thumbnail has been created, not at source size.
    private static func boundedEightBit(_ image: CGImage) -> CGImage? {
        if image.bitsPerComponent <= 8, image.bitsPerPixel <= 32 { return image }
        guard let sRGB = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let preferred = image.colorSpace?.model == .rgb ? image.colorSpace ?? sRGB : sRGB
        func context(_ colorSpace: CGColorSpace) -> CGContext? {
            CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                      bytesPerRow: 0, space: colorSpace,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        }
        guard let drawing = context(preferred) ?? context(sRGB) else { return nil }
        drawing.interpolationQuality = .high
        drawing.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return drawing.makeImage()
    }

    private static func jpeg(_ image: CGImage) -> Data? {
        guard FocusBackgroundPhotoBudget.permitsOutput(width: image.width, height: image.height,
                                                        limit: FocusBackgroundPhotoBudget.maximumActivePixels) else { return nil }
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data as CFMutableData, UTType.jpeg.identifier as CFString,
                                                           1, nil) else { return nil }
        // The orientation is now in the pixels. Do not copy the source's
        // EXIF/GPS metadata into the new app-local background derivative.
        CGImageDestinationAddImage(target, image,
            [kCGImageDestinationLossyCompressionQuality as String: 0.86] as CFDictionary)
        guard CGImageDestinationFinalize(target), data.length > 0,
              data.length <= FocusBackgroundPhotoBudget.maximumEncodedBytes else { return nil }
        return data as Data
    }

    static func isDark(_ image: CGImage, threshold: Double = 0.50) -> Bool {
        let width = 16, height = 16
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return false }
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        var total = 0.0
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[offset]) / 255, g = Double(pixels[offset + 1]) / 255, b = Double(pixels[offset + 2]) / 255
            total += 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }
        return total / Double(width * height) < threshold
    }

    private static func selected(_ source: Source) -> FocusBackgroundDecodedPhoto? {
        guard let active = boundedImage(source, limit: FocusBackgroundPhotoBudget.maximumActivePixels) else { return nil }
        let thumbnail = boundedImage(source, limit: FocusBackgroundPhotoBudget.maximumThumbnailPixels)
        return FocusBackgroundDecodedPhoto(active: active, thumbnail: thumbnail, isDark: isDark(thumbnail ?? active))
    }

    static func decodeSelected(at url: URL) -> FocusBackgroundDecodedPhoto? {
        guard let source = open(url) else { return nil }
        return selected(source)
    }

    static func decodeThumbnail(at url: URL) -> FocusBackgroundThumbnail? {
        guard let source = open(url),
              let image = boundedImage(source, limit: FocusBackgroundPhotoBudget.maximumThumbnailPixels) else { return nil }
        return FocusBackgroundThumbnail(image: image)
    }

    static func prepareImport(at url: URL) -> FocusBackgroundPreparedPhoto? {
        guard let source = open(url), let decoded = selected(source),
              let encoded = jpeg(decoded.active) else { return nil }
        return FocusBackgroundPreparedPhoto(decoded: decoded, jpegData: encoded)
    }
}

/// Serialize native decode work away from the main actor. A superseded
/// request that is still queued must not allocate another full background.
actor FocusBackgroundPhotoDecoder {
    static let shared = FocusBackgroundPhotoDecoder()

    func prepareImport(at url: URL) -> FocusBackgroundPreparedPhoto? {
        guard !Task.isCancelled else { return nil }
        let result = autoreleasepool { FocusBackgroundImageCodec.prepareImport(at: url) }
        return Task.isCancelled ? nil : result
    }

    func selectedPhoto(at url: URL) -> FocusBackgroundDecodedPhoto? {
        guard !Task.isCancelled else { return nil }
        let result = autoreleasepool { FocusBackgroundImageCodec.decodeSelected(at: url) }
        return Task.isCancelled ? nil : result
    }

    func thumbnail(at url: URL) -> FocusBackgroundThumbnail? {
        guard !Task.isCancelled else { return nil }
        let result = autoreleasepool { FocusBackgroundImageCodec.decodeThumbnail(at: url) }
        return Task.isCancelled ? nil : result
    }
}

/// File-first PhotosPicker transfer: the URL supplied by the provider is
/// only valid in the representation's importing closure. Copy into our
/// protected temporary directory, not the persistent gallery. Deinit also
/// removes a superseded/cancelled transfer that never reaches app state.
final class FocusBackgroundPhotoImport: Transferable, @unchecked Sendable {
    private static let prefix = "focusclock-bg-import-"
    let url: URL

    private init(url: URL) { self.url = url }
    deinit { removeTemporaryCopy() }

    func removeTemporaryCopy() {
        try? FileManager.default.removeItem(at: url)
    }

    enum ImportFailure: Error { case invalidFile }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation<FocusBackgroundPhotoImport>(importedContentType: .image, shouldAttemptToOpenInPlace: false) { received in
            try FocusBackgroundPhotoImport.copyFile(received.file)
        }
        // Some providers expose only an encoded Data representation. Keep
        // it a strictly bounded temporary-file fallback, not a UIImage decode.
        DataRepresentation<FocusBackgroundPhotoImport>(importedContentType: .image) { data in
            try FocusBackgroundPhotoImport.copyData(data)
        }
    }

    private static var directory: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("FocusClockBackgroundImports", isDirectory: true)
    }

    private static func makeDestination() throws -> URL {
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let values = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isDirectory == true, values.isSymbolicLink != true else { throw ImportFailure.invalidFile }
#if os(iOS)
        try manager.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                  ofItemAtPath: directory.path)
#endif
        return directory.appendingPathComponent(prefix + UUID().uuidString + ".source", isDirectory: false)
    }

    static func copyFile(_ source: URL) throws -> FocusBackgroundPhotoImport {
        let properties = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard properties.isRegularFile == true, properties.isSymbolicLink != true,
              let bytes = properties.fileSize, FocusBackgroundPhotoBudget.permitsSourceBytes(bytes) else {
            throw ImportFailure.invalidFile
        }
        let destination = try makeDestination()
        do {
            try FileManager.default.copyItem(at: source, to: destination)
            guard let copiedBytes = try destination.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                  FocusBackgroundPhotoBudget.permitsSourceBytes(copiedBytes) else { throw ImportFailure.invalidFile }
#if os(iOS)
            try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                                  ofItemAtPath: destination.path)
#endif
            return FocusBackgroundPhotoImport(url: destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    static func copyData(_ data: Data) throws -> FocusBackgroundPhotoImport {
        guard FocusBackgroundPhotoBudget.permitsSourceBytes(data.count) else { throw ImportFailure.invalidFile }
        let destination = try makeDestination()
        do {
#if os(iOS)
            try data.write(to: destination, options: [.withoutOverwriting, .completeFileProtectionUntilFirstUserAuthentication])
#else
            try data.write(to: destination, options: .withoutOverwriting)
#endif
            return FocusBackgroundPhotoImport(url: destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    /// Single root launch, before any picker can run. Only our own abandoned
    /// temporary import copies are eligible, never original or gallery photos.
    static func cleanupAbandonedCopies() {
        let manager = FileManager.default
        guard let values = try? directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
              values.isDirectory == true, values.isSymbolicLink != true,
              let files = try? manager.contentsOfDirectory(at: directory,
                includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey]) else { return }
        for file in files where file.lastPathComponent.hasPrefix(prefix) && file.pathExtension == "source" {
            let name = file.deletingPathExtension().lastPathComponent
            guard UUID(uuidString: String(name.dropFirst(prefix.count))) != nil,
                  let values = try? file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
                  values.isRegularFile == true, values.isSymbolicLink != true else { continue }
            try? manager.removeItem(at: file)
        }
    }
}
