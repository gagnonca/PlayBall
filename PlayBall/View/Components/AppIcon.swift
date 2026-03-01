//
//  AppIcon.swift
//  PlayBall
//

import SwiftUI

/// Shorthand SF Symbol references. Use as `Image(.save)`, `Image(.dismiss)`, etc.
enum AppIcon {
    case add
    case remove
    case save
    case dismiss
    case reorder
    case chevronRight
}

extension Image {
    init(_ icon: AppIcon) {
        switch icon {
        case .add:          self.init(systemName: "plus.circle.fill")
        case .remove:       self.init(systemName: "minus.circle.fill")
        case .save:         self.init(systemName: "checkmark")
        case .dismiss:      self.init(systemName: "xmark")
        case .reorder:      self.init(systemName: "line.3.horizontal")
        case .chevronRight: self.init(systemName: "chevron.right")
        }
    }
}
