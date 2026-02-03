//
//  FxImageTileExtensions.swift
//  FxBrightness
//
//  Created by Sebastian Krogull on 03.02.2026.
//  Copyright © 2026 Example Co. All rights reserved.
//

extension FxImageTile {
  var imageSize: TextureSize {
    return TextureSize(
      width: Int(imagePixelBounds.right - imagePixelBounds.left),
      height: Int(imagePixelBounds.top - imagePixelBounds.bottom)
    )
  }

  var tileSize: TextureSize {
    return TextureSize(
      width: Int(tilePixelBounds.right - tilePixelBounds.left),
      height: Int(tilePixelBounds.top - tilePixelBounds.bottom)
    )
  }
}
