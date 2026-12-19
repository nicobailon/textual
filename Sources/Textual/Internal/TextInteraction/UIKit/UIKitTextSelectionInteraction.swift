#if TEXTUAL_ENABLE_TEXT_SELECTION && canImport(UIKit)
  import SwiftUI

  // MARK: - Overview
  //
  // `UIKitTextSelectionInteraction` presents the platform-specific text selection overlay for iOS.
  //
  // The modifier receives a `TextSelectionModel` from `TextSelectionInteraction` and overlays
  // `UIKitTextInteractionOverlay`, which wraps a `UIView` that handles selection gestures and
  // integrates with system edit actions (copy/share). SwiftUI continues to render the text while
  // UIKit manages the selection interaction.

  typealias PlatformTextSelectionInteraction = UIKitTextSelectionInteraction

  struct UIKitTextSelectionInteraction: ViewModifier {
    private let model: TextSelectionModel
    private let isHovering: Binding<Bool>?

    init(
      model: TextSelectionModel, isArea: Bool = false, isActive: Bool = true, isHovering: Binding<Bool>? = nil,
      click: (@MainActor (CGPoint) -> Bool)? = nil
    ) {
      self.model = model
      self.isHovering = isHovering
    }

    func body(content: Content) -> some View {
      let overlaid = content.overlayPreferenceValue(OverflowFrameKey.self) { frames in
        UIKitTextInteractionOverlay(model: model, overflowFrames: frames)
      }
      if let isHovering {
        overlaid.onHover { isHovering.wrappedValue = $0 }
      } else {
        overlaid
      }
    }
  }
#endif
