//
//  CGSizeExtensions.swift
//  FxBrightness
//
//  Created by Sebastian Krogull on 03.02.2026.
//  Copyright © 2026 Example Co. All rights reserved.
//

extension CGSize {
  func toTextureSize() -> TextureSize {
    return TextureSize(width: Int(width), height: Int(height))
  }

  static func + (lhs: CGSize, rhs: CGSize) -> CGSize {
    return CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
  }

  static func - (lhs: CGSize, rhs: CGSize) -> CGSize {
    return CGSize(width: lhs.width - rhs.width, height: lhs.height - rhs.height)
  }
}
