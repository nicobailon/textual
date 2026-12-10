import SwiftUI

// MARK: - Overview
//
// TextFragment renders attributed content as SwiftUI.Text with support for inline
// attachments, links, and selection. It uses a TextBuilder to construct and cache
// Text values, minimizing rebuilds during resize by keying on attachment sizes.
//
// Attachments are represented as placeholder images tagged with AttachmentAttribute. The
// actual attachment views are rendered in an overlay using the resolved Text.Layout
// geometry. Three modifiers are applied at the fragment level:
//
// - TextSelectionBackground renders selection highlights on macOS
// - AttachmentOverlay draws attachments at their run locations with selection-aware dimming
// - TextLinkInteraction handles tap gestures on links
//
// These overlays use backgroundPreferenceValue and overlayPreferenceValue to access
// Text.Layout and render in fragment-local coordinates. Fragment-level overlays enable
// coordinate space isolation and keep scrollable regions interactive.
//
// An ancestor view must define a named coordinate space (.textContainer) for the text
// container. TextFragment uses onGeometryChange to observe the container size and rebuild
// Text when attachment sizes need to change.
//
// TextFragment is used by InlineText and StructuredText (via BlockContent) to render
// attributed content with inline attachments, links, and selection.

struct TextFragment<Content: AttributedStringProtocol>: View {
  @Environment(\.textEnvironment) private var textEnvironment
  #if TEXTUAL_ENABLE_TEXT_SELECTION
    @Environment(\.publishesTextLayout) private var publishesTextLayout
  #else
    private let publishesTextLayout = true
  #endif
  @State private var textBuilder = Memo<Content, TextBuilder>()

  private let content: Content

  init(_ content: Content) {
    self.content = content
  }

  var body: some View {
    let attachments = content.attachments()
    // Only a fragment holding text that is still fading in draws through the renderer; the branch flips as marks come
    // and go, and recreates just the Text, which holds no state.
    Group {
      if let fade = content.fadeIns {
        text.customAttribute(TextFragmentAttribute()).modifier(FadeIn(newest: fade.newest, gap: fade.gap))
      } else {
        text.customAttribute(TextFragmentAttribute())
      }
    }
    // An attachment draws at its run's place in the layout, so its text always publishes one.
    .modifier(TextLayoutHiding(hides: publishesTextLayout == false && attachments.isEmpty))
    .onGeometryChange(for: CGSize?.self, of: \.textContainerSize) { size in
      guard let size, let textBuilder = textBuilder.value else { return }
      textBuilder.sizeChanged(size, environment: textEnvironment)
    }
    .modifier(TextSelectionBackground())
    .modifier(AttachmentOverlay(attachments: attachments))
    .modifier(TextLinkInteraction())
  }

  private var text: Text {
    textBuilder.value(for: content) { TextBuilder($0, environment: textEnvironment) }.text
  }
}

struct TextFragmentAttribute: TextAttribute {
}

// A writer replaces the text's own value without reading it, so SwiftUI never lays the text out for it. Swapping it in
// recreates only the Text, which holds no state.
private struct TextLayoutHiding: ViewModifier {
  let hides: Bool

  func body(content: Content) -> some View {
    if hides { content.preference(key: Text.LayoutKey.self, value: []) } else { content }
  }
}

extension Text.Layout {
  var isTextFragment: Bool {
    first?.first?[TextFragmentAttribute.self] != nil
  }
}

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
  static var textContainer: NamedCoordinateSpace {
    .named("textContainer")
  }
}

extension GeometryProxy {
  fileprivate var textContainerSize: CGSize? {
    bounds(of: .textContainer)?.size
  }
}
