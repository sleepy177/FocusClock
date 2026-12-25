import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Genuine macOS ImageIO processing with synthetic images and a private
/// temporary directory. No picker UI, user photograph, network or simulator.
@main
struct FocusBackgroundPhotoCheck {
    private static var count = 0

    static func require(_ condition: Bool, _ detail: String) {
        precondition(condition, detail)
        count += 1
    }

    static func makeJPEG(_ url: URL, width: Int, height: Int, orientation: Int, withGPS: Bool) throws {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            preconditionFailure("synthetic RGB image context")
        }
        // Four distinct synthetic regions; no personal picture or screenshot.
        for (x, y, r, g, b) in [(0, 0, 0.8, 0.1, 0.1), (1, 0, 0.1, 0.8, 0.1),
                                (0, 1, 0.1, 0.1, 0.8), (1, 1, 0.7, 0.7, 0.1)] {
            context.setFillColor(red: r, green: g, blue: b, alpha: 1)
            context.fill(CGRect(x: x * width / 2, y: y * height / 2, width: width / 2, height: height / 2))
        }
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            preconditionFailure("synthetic JPEG destination")
        }
        var properties: [String: Any] = [
            kCGImagePropertyOrientation as String: orientation,
            kCGImageDestinationLossyCompressionQuality as String: 0.90
        ]
        if withGPS {
            properties[kCGImagePropertyGPSDictionary as String] = [
                kCGImagePropertyGPSLatitude as String: 1.0,
                kCGImagePropertyGPSLatitudeRef as String: "N",
                kCGImagePropertyGPSLongitude as String: 1.0,
                kCGImagePropertyGPSLongitudeRef as String: "E"
            ]
        }
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        require(CGImageDestinationFinalize(destination), "real synthetic JPEG written")
    }

    static func metadata(_ source: CGImageSource) -> [String: Any] {
        (CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any]) ?? [:]
    }

    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(
            "focusclock-photo-fixtures-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let manager = FileManager.default
        let budget = FocusBackgroundPhotoBudget.self
        require(budget.maximumActivePixels == 2_880 && budget.maximumThumbnailPixels == 320 &&
                budget.maximumThumbnailCount == 8, "explicit high-quality active and small preview pixel budgets")
        require(budget.permitsSource(width: 8_064, height: 6_048), "ordinary 48MP phone photo remains eligible")
        require(!budget.permitsSource(width: 20_000, height: 20_000), "excessive pixel metadata rejected")
        require(!budget.permitsSource(width: Int.max, height: Int.max), "overflow-safe source limits")
        require(!budget.permitsSource(width: 0, height: 100), "zero width rejected")
        require(!budget.permitsSourceBytes(0) && !budget.permitsSourceBytes(budget.maximumSourceBytes + 1),
                "empty/excessive compressed input rejected")
        require(budget.targetPixelSize(width: 120, height: 80, limit: budget.maximumActivePixels) == 120,
                "never request an upscaled small source")

        let original = folder.appendingPathComponent("synthetic-original.jpg")
        try makeJPEG(original, width: 4_200, height: 3_150, orientation: 6, withGPS: true)
        let originalBytes = try Data(contentsOf: original)
        let originalSource = CGImageSourceCreateWithURL(original as CFURL, nil)!
        let originalProperties = metadata(originalSource)
        require((originalProperties[kCGImagePropertyOrientation as String] as? NSNumber)?.intValue == 6,
                "independent synthetic orientation fixture set")
        require(originalProperties[kCGImagePropertyGPSDictionary as String] != nil,
                "independent synthetic GPS fixture set")

        // Exercise the actual file-first representation's copy routine, not a
        // mock image or a real PhotosPicker service. The provider's source is
        // kept intact and only our temporary derivative is removable.
        let transfer = try FocusBackgroundPhotoImport.copyFile(original)
        defer { transfer.removeTemporaryCopy() }
        require(transfer.url != original && manager.fileExists(atPath: transfer.url.path),
                "selected file is transferred to an owned temporary copy")
        require(try Data(contentsOf: transfer.url) == originalBytes, "temporary copy keeps original encoded bytes")
        guard let imported = await FocusBackgroundPhotoDecoder.shared.prepareImport(at: transfer.url) else {
            preconditionFailure("actual bounded native ImageIO prepared photo")
        }
        let active = imported.decoded.active
        guard let thumb = imported.decoded.thumbnail else { preconditionFailure("actual native gallery thumbnail") }
        require(max(active.width, active.height) <= budget.maximumActivePixels &&
                max(active.width, active.height) >= budget.maximumActivePixels - 1,
                "large image is truly bounded at native active pixel limit")
        require(active.height > active.width && abs(Double(active.width) / Double(active.height) - 0.75) < 0.01,
                "ImageIO applies portrait EXIF orientation and aspect")
        require(max(thumb.width, thumb.height) <= budget.maximumThumbnailPixels &&
                max(thumb.width, thumb.height) >= budget.maximumThumbnailPixels - 1 && thumb.height > thumb.width,
                "gallery never retains full-resolution pixels")
        require(active.bitsPerComponent <= 8 && active.bitsPerPixel <= 32 &&
                thumb.bitsPerComponent <= 8 && thumb.bitsPerPixel <= 32, "bounded standard decoded pixel format")
        let activeBytes = active.bytesPerRow * active.height
        let previewBytes = thumb.bytesPerRow * thumb.height
        require(activeBytes <= (budget.maximumActivePixels * 4 + 128) * budget.maximumActivePixels,
                "actual retained active pixel buffer respects policy")
        require(previewBytes <= (budget.maximumThumbnailPixels * 4 + 128) * budget.maximumThumbnailPixels,
                "actual retained thumbnail pixel buffer respects policy")
        require(imported.jpegData.count <= budget.maximumEncodedBytes && !imported.jpegData.isEmpty,
                "real JPEG derivative is bounded and encodable")
        let encoded = CGImageSourceCreateWithData(imported.jpegData as CFData, nil)!
        let props = metadata(encoded)
        require((props[kCGImagePropertyPixelWidth as String] as? NSNumber)?.intValue == active.width &&
                (props[kCGImagePropertyPixelHeight as String] as? NSNumber)?.intValue == active.height,
                "new JPEG stores actual bounded oriented pixel dimensions, not display points")
        require(props[kCGImagePropertyGPSDictionary as String] == nil,
                "new derivative does not copy original GPS metadata")
        require(((props[kCGImagePropertyOrientation as String] as? NSNumber)?.intValue ?? 1) == 1,
                "orientation is already in pixels, no second rotation")
        transfer.removeTemporaryCopy()
        require(!manager.fileExists(atPath: transfer.url.path) && manager.fileExists(atPath: original.path),
                "temporary transfer cleanup does not delete source")
        require(try Data(contentsOf: original) == originalBytes, "original photo remains byte-for-byte unchanged")
        print("Host actual ImageIO oriented synthetic 4200x3150: active \(active.width)x\(active.height) \(activeBytes) pixel bytes; thumbnail \(thumb.width)x\(thumb.height) \(previewBytes) pixel bytes; JPEG \(imported.jpegData.count) bytes.")

        let dataFallback = try FocusBackgroundPhotoImport.copyData(originalBytes)
        require(try Data(contentsOf: dataFallback.url) == originalBytes, "bounded data-only provider uses owned temp copy")
        dataFallback.removeTemporaryCopy()
        require(!manager.fileExists(atPath: dataFallback.url.path), "data fallback temp cleaned")

        let temporaryFolder = transfer.url.deletingLastPathComponent()
        let orphan = temporaryFolder.appendingPathComponent("focusclock-bg-import-" + UUID().uuidString + ".source")
        let unrelated = temporaryFolder.appendingPathComponent("unrelated-synthetic-" + UUID().uuidString)
        defer { try? manager.removeItem(at: orphan); try? manager.removeItem(at: unrelated) }
        try originalBytes.write(to: orphan)
        try Data("unrelated".utf8).write(to: unrelated)
        FocusBackgroundPhotoImport.cleanupAbandonedCopies()
        require(!manager.fileExists(atPath: orphan.path) && manager.fileExists(atPath: unrelated.path),
                "launch cleanup only removes reserved temporary copies")

        let legacy = folder.appendingPathComponent("zilvzhong_bg_" + UUID().uuidString + ".jpg")
        try manager.copyItem(at: original, to: legacy)
        let oldBytes = try Data(contentsOf: legacy)
        guard let loaded = await FocusBackgroundPhotoDecoder.shared.selectedPhoto(at: legacy),
              let smallPreview = await FocusBackgroundPhotoDecoder.shared.thumbnail(at: legacy) else {
            preconditionFailure("actual native old-photo downsample")
        }
        require(max(loaded.active.width, loaded.active.height) <= budget.maximumActivePixels,
                "old oversized saved background bounded only for display")
        require(max(smallPreview.image.width, smallPreview.image.height) <= budget.maximumThumbnailPixels,
                "old gallery loads only tiny preview")
        require(try Data(contentsOf: legacy) == oldBytes, "old saved file is not automatically overwritten")
        // The existing dark/light material follows the actually decoded
        // visible pixels, including standard black and white surfaces.
        let swatchContext = CGContext(data: nil, width: 16, height: 16, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        swatchContext.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
        swatchContext.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
        require(FocusBackgroundImageCodec.isDark(swatchContext.makeImage()!), "actual black thumbnail selects dark material")
        swatchContext.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        swatchContext.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
        require(!FocusBackgroundImageCodec.isDark(swatchContext.makeImage()!), "actual white thumbnail selects light material")
        let small = folder.appendingPathComponent("small.jpg")
        try makeJPEG(small, width: 120, height: 80, orientation: 1, withGPS: false)
        let tiny = FocusBackgroundImageCodec.decodeSelected(at: small)!
        require(tiny.active.width == 120 && tiny.active.height == 80, "source below target is not enlarged")
        let invalid = folder.appendingPathComponent("corrupt.jpg")
        try Data("not an image".utf8).write(to: invalid)
        require(FocusBackgroundImageCodec.decodeSelected(at: invalid) == nil, "invalid encoded image rejected")
        require(FocusBackgroundImageCodec.decodeSelected(at: folder) == nil, "directory is not a readable photo")
        let link = folder.appendingPathComponent("linked.jpg")
        try manager.createSymbolicLink(at: link, withDestinationURL: original)
        require(FocusBackgroundImageCodec.decodeSelected(at: link) == nil, "non-owned symbolic link must not be decoded")
        let cancelled = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await FocusBackgroundPhotoDecoder.shared.prepareImport(at: original) == nil
        }.value
        require(cancelled, "cancelled queued native work cannot yield an import")

        var gate = FocusBackgroundPhotoLoadGate()
        let id = "old-synthetic"
        let filename = legacy.lastPathComponent
        let first = gate.beginSelection(id: id, filename: filename)!
        let sameAgain = gate.beginSelection(id: id, filename: filename)!
        require(!gate.canAcceptSelection(first, currentFilename: filename) &&
                gate.canAcceptSelection(sameAgain, currentFilename: filename),
                "same asset selected twice still invalidates older generation")
        let other = gate.beginSelection(id: "new-synthetic", filename: "another.jpg")!
        require(!gate.canAcceptSelection(first, currentFilename: filename), "superseded selected-photo read ignored")
        require(gate.canAcceptSelection(other, currentFilename: "another.jpg"), "latest selected-photo read allowed")
        require(!gate.canAcceptSelection(other, currentFilename: "different.jpg"), "changed index filename rejected")
        gate.cancelSelection()
        require(!gate.canAcceptSelection(other, currentFilename: "another.jpg"), "cancelled selection ignored")
        let beforeDelete = gate.beginSelection(id: id, filename: filename)!
        require(gate.canAcceptThumbnail(id: id, filename: filename, currentFilename: filename),
                "live index accepts actual thumbnail")
        // A real file removal occurs, while a deliberately retained index
        // (the production retryable-index-failure case) still references it.
        require(FocusBackgroundFileStorage.removeOwnedImage(filename: filename, directory: folder),
                "actual physical deletion of owned synthetic photo")
        gate.markFileRemoved(id: id)
        require(!manager.fileExists(atPath: legacy.path), "physical deletion actually observed")
        require(!gate.canAcceptSelection(beforeDelete, currentFilename: filename),
                "deleted photo cannot return as active despite retained index")
        require(!gate.canAcceptThumbnail(id: id, filename: filename, currentFilename: filename),
                "deleted photo cannot return in gallery despite retained index")
        require(gate.beginSelection(id: id, filename: filename) == nil,
                "known-deleted ID is not re-read automatically")
        require(gate.canAcceptThumbnail(id: "unrelated", filename: "other.jpg", currentFilename: "other.jpg"),
                "deletion does not invalidate different user photo")
        require(manager.fileExists(atPath: original.path), "unrelated source still exists")
        require(!gate.canAcceptThumbnail(id: "gone", filename: "a.jpg", currentFilename: nil),
                "removed index rejects stale thumbnail")

        let refusedName = "zilvzhong_bg_" + UUID().uuidString + ".jpg"
        let refusedURL = folder.appendingPathComponent(refusedName)
        try manager.createDirectory(at: refusedURL, withIntermediateDirectories: false)
        let failedID = "failed-delete"
        require(!FocusBackgroundFileStorage.removeOwnedImage(filename: refusedName, directory: folder),
                "actual owned-name directory deletion refused")
        require(gate.canAcceptThumbnail(id: failedID, filename: refusedName, currentFilename: refusedName),
                "failed physical deletion does not falsely tombstone retained index")
        require(manager.fileExists(atPath: refusedURL.path), "failed deletion retains file-system entry")
        print("Host bounded background photos: \(count) actual ImageIO, pixel-format, orientation, metadata, file ownership and deletion-generation checks; no picker UI, simulator or user data.")
    }
}
