//
//  Untitled.swift
//  FxBrightness
//
//  Created by Sebastian Krogull on 03.02.2026.
//  Copyright © 2026 Example Co. All rights reserved.
//

struct TextureSize: Equatable, CustomStringConvertible {
  var width: Int
  var height: Int

  init(width: Int, height: Int) {
    self.width = width
    self.height = height
  }

  var description: String { return "(\(self.width)x\(self.height))" }

  func padded(by padding: Int) -> TextureSize {
    return TextureSize(
      width: self.width + 2 * padding,
      height: self.height + 2 * padding
    )
  }

  static func / (lhs: TextureSize, rhs: TextureSize) -> CGSize {
    return CGSize(
      width: Double(lhs.width) / Double(rhs.width),
      height: Double(lhs.height) / Double(rhs.height)
    )
  }

  static func / (lhs: TextureSize, rhs: CGSize) -> CGSize {
    return CGSize(
      width: Double(lhs.width) / rhs.width,
      height: Double(lhs.height) / rhs.height
    )
  }

  static func * (lhs: TextureSize, rhs: Double) -> TextureSize {
    return TextureSize(width: Int(Double(lhs.width) * rhs), height: Int(Double(lhs.height) * rhs))
  }

  static func / (lhs: TextureSize, rhs: Double) -> CGSize {
    return CGSize(width: Double(lhs.width) / rhs, height: Double(lhs.height) / rhs)
  }

  static func > (lhs: TextureSize, rhs: TextureSize) -> Bool {
    return lhs.width > rhs.width && lhs.height > rhs.height
  }

  static func < (lhs: TextureSize, rhs: TextureSize) -> Bool {
    return lhs.width < rhs.width && lhs.height < rhs.height
  }

  static func >= (lhs: TextureSize, rhs: TextureSize) -> Bool {
    return lhs.width >= rhs.width && lhs.height >= rhs.height
  }

  static func <= (lhs: TextureSize, rhs: TextureSize) -> Bool {
    return lhs.width <= rhs.width && lhs.height <= rhs.height
  }
}
