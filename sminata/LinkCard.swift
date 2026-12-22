//

import ImageIO
import LinkPresentation
import SwiftUI
import UniformTypeIdentifiers

/// 웹 페이지의 제목과 썸네일. 앱을 켜 둔 동안만 메모리에 두고 저장하지 않는다.
private final class LinkPreview {
    private static let cache = NSCache<NSURL, LinkPreview>()

    let title: String?
    let image: CGImage?

    private init(title: String?, image: CGImage?) {
        self.title = title
        self.image = image
    }

    static func cached(for url: URL) -> LinkPreview? {
        cache.object(forKey: url as NSURL)
    }

    /// 받지 못하면 `nil`을 돌려주고, 화면을 다시 열 때 다시 받는다.
    static func load(_ url: URL) async -> LinkPreview? {
        if let preview = cached(for: url) { return preview }
        guard let metadata = try? await LPMetadataProvider().startFetchingMetadata(for: url) else { return nil }
        let preview = LinkPreview(title: metadata.title, image: await thumbnail(from: metadata.imageProvider))
        cache.setObject(preview, forKey: url as NSURL)
        return preview
    }

    private static func thumbnail(from provider: NSItemProvider?) async -> CGImage? {
        guard let provider else { return nil }
        let data = await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(for: .image) { data, _ in continuation.resume(returning: data) }
        }
        guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 480,
        ] as CFDictionary)
    }
}

/// 누르면 주소를 여는 카드.
struct LinkCard: View {
    var title = ""
    let url: URL

    var body: some View {
        Link(destination: url) {
            LinkCardContent(title: title, url: url)
        }
        .buttonStyle(.plain)
    }
}

/// 카드의 모양. 직접 적은 제목이 있으면 받은 제목 대신 보여 준다. 제목과 썸네일을 받기 전이나 받지 못했을 때는 호스트만 보여 준다.
struct LinkCardContent: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let url: URL
    @State private var preview: LinkPreview?

    init(title: String, url: URL) {
        self.title = title
        self.url = url
        _preview = State(initialValue: LinkPreview.cached(for: url))
    }

    var body: some View {
        let isLarge = dynamicTypeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.medium))
            : AnyLayout(HStackLayout(spacing: Spacing.medium))
        layout {
            thumbnail
            VStack(alignment: .leading, spacing: Spacing.small) {
                if let title = title.isEmpty ? preview?.title : title {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineLimit(isLarge ? nil : 2)
                }
                Text(url.host() ?? url.absoluteString)
                    .font(.caption)
                    .foregroundStyle(.tint)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.medium)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: Radius.medium))
        .contentShape(.rect)
        .task(id: url) { preview = await LinkPreview.load(url) }
    }

    /// 받는 동안에도 자리를 잡아 두어 카드의 높이가 바뀌지 않게 한다.
    private var thumbnail: some View {
        Rectangle()
            .fill(.fill.secondary)
            .overlay {
                if let image = preview?.image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "link")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: 96, height: 54)
            .clipShape(RoundedRectangle(cornerRadius: Radius.small))
    }
}
