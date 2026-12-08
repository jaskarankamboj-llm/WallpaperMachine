import AppKit
import SwiftUI

/// macOS 15 SwiftUI modifiers with a macOS 14 stand-in, so the panel runs on Sonoma.

/// The pointer shapes the panel asks for. `PointerStyle` itself needs macOS 15.
enum PanelPointer {
  case grabIdle, grabActive, columnResize
  /// A corner handle: `.topLeading`, `.topTrailing`, `.bottomLeading` or `.bottomTrailing`.
  case frameResize(UnitPoint)

  @available(macOS 15.0, *)
  var style: PointerStyle {
    switch self {
    case .grabIdle: .grabIdle
    case .grabActive: .grabActive
    case .columnResize: .columnResize
    case .frameResize(.topLeading): .frameResize(position: .topLeading)
    case .frameResize(.topTrailing): .frameResize(position: .topTrailing)
    case .frameResize(.bottomLeading): .frameResize(position: .bottomLeading)
    case .frameResize: .frameResize(position: .bottomTrailing)
    }
  }

  /// The nearest AppKit cursor on macOS 14, which has no diagonal resize cursor.
  var cursor: NSCursor {
    switch self {
    case .grabIdle: .openHand
    case .grabActive: .closedHand
    case .columnResize: .resizeLeftRight
    case .frameResize: .crosshair
    }
  }
}

extension View {
  @ViewBuilder
  func panelPointer(_ pointer: PanelPointer?) -> some View {
    if #available(macOS 15.0, *) {
      pointerStyle(pointer?.style)
    } else {
      onHover { inside in
        if inside, let pointer { pointer.cursor.push() } else if !inside, pointer != nil { NSCursor.pop() }
      }
    }
  }

  /// Reports whether the view is on screen. macOS 14 falls back to appear/disappear, which a lazy
  /// grid calls for cells near the visible area too.
  @ViewBuilder
  func onScrollVisibilityChangeCompat(threshold: Double, _ action: @escaping (Bool) -> Void) -> some View {
    if #available(macOS 15.0, *) {
      onScrollVisibilityChange(threshold: threshold, action)
    } else {
      onAppear { action(true) }
    }
  }

  /// Whether the person is dragging or flinging the scroll view. Never reported on macOS 14.
  @ViewBuilder
  func onUserScrollingChange(_ action: @escaping (Bool) -> Void) -> some View {
    if #available(macOS 15.0, *) {
      onScrollPhaseChange { _, phase in action(phase == .interacting || phase == .decelerating) }
    } else {
      self
    }
  }

  @ViewBuilder
  func toolbarVisibilityCompat(_ visibility: Visibility) -> some View {
    if #available(macOS 15.0, *) {
      toolbarVisibility(visibility, for: .automatic)
    } else {
      toolbar(visibility, for: .automatic)
    }
  }

  /// Hides the window title from the title bar. macOS 14 leaves it drawn.
  @ViewBuilder
  func toolbarRemovingTitleCompat() -> some View {
    if #available(macOS 15.0, *) {
      toolbar(removing: .title)
    } else {
      self
    }
  }
}

/// `Group(subviews:)` for macOS 14: hands the content's rows to `transform` with an `isLast` flag.
struct SubviewRows<Content: View, Row: View>: View {
  let content: Content
  let transform: (AnyView, Bool) -> Row

  init(_ content: Content, @ViewBuilder transform: @escaping (_ row: AnyView, _ isLast: Bool) -> Row) {
    self.content = content
    self.transform = transform
  }

  var body: some View {
    if #available(macOS 15.0, *) {
      Group(subviews: content) { rows in
        ForEach(rows) { row in transform(AnyView(row), row.id == rows.last?.id) }
      }
    } else {
      _VariadicView.Tree(Layout(transform: transform)) { content }
    }
  }

  private struct Layout: _VariadicView_MultiViewRoot {
    let transform: (AnyView, Bool) -> Row

    func body(children: _VariadicView.Children) -> some View {
      ForEach(children) { child in transform(AnyView(child), child.id == children.last?.id) }
    }
  }
}
