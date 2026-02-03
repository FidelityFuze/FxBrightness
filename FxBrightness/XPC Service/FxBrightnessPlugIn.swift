//
//  FxBrightnessPlugIn.swift
//  PlugIn
//
//  Created by Apple on 8/28/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

@objc(FxBrightnessPlugIn) class FxBrightnessPlugIn : NSObject, FxTileableEffect {
    
    let _apiManager : PROAPIAccessing!
    

    
    required init?(apiManager: PROAPIAccessing) {
        _apiManager = apiManager
    }
    
    func addParameters() throws {
        let paramAPI = _apiManager!.api(for: FxParameterCreationAPI_v5.self) as! FxParameterCreationAPI_v5
        
        paramAPI.addFloatSlider(withName: "Brightness", parameterID: 1, defaultValue: 1.0, parameterMin: 0.0, parameterMax: 100.0, sliderMin: 0.0, sliderMax: 5.0, delta: 0.1, parameterFlags: FxParameterFlags(kFxParameterFlag_DEFAULT))
    }
    
    func properties(_ properties: AutoreleasingUnsafeMutablePointer<NSDictionary>?) throws {
        let swiftProps = [
          kFxPropertyKey_MayRemapTime: NSNumber(booleanLiteral: false),
          kFxPropertyKey_PixelTransformSupport: NSNumber(value: kFxPixelTransform_ScaleTranslate),
          kFxPropertyKey_VariesWhenParamsAreStatic: NSNumber(booleanLiteral: false),
          kFxPropertyKey_NeedsFullBuffer: NSNumber(booleanLiteral: true),
        ]
        let props = NSDictionary(dictionary: swiftProps)
        properties?.pointee = props
    }
    
    func pluginState(_ pluginState: AutoreleasingUnsafeMutablePointer<NSData>?, at renderTime: CMTime, quality qualityLevel: UInt) throws {
        let paramAPI = _apiManager!.api(for: FxParameterRetrievalAPI_v6.self) as! FxParameterRetrievalAPI_v6
        
        var brightness : Double = 1.0
        paramAPI.getFloatValue(&brightness, fromParameter: 1, at: renderTime)
        
        pluginState?.pointee = NSData.init(bytes: &brightness, length: MemoryLayout.size(ofValue: brightness))
    }
    
    func destinationImageRect(_ destinationImageRect: UnsafeMutablePointer<FxRect>, sourceImages: [FxImageTile], destinationImage: FxImageTile, pluginState: Data?, at renderTime: CMTime) throws {
        destinationImageRect.pointee = sourceImages[0].imagePixelBounds
    }
    
    func sourceTileRect(_ sourceTileRect: UnsafeMutablePointer<FxRect>, sourceImageIndex: UInt, sourceImages: [FxImageTile], destinationTileRect: FxRect, destinationImage: FxImageTile, pluginState: Data?, at renderTime: CMTime) throws {
        sourceTileRect.pointee = destinationTileRect;
    }
    
  func renderDestinationImage(_ destinationImage: FxImageTile, sourceImages: [FxImageTile], pluginState: Data?, at renderTime: CMTime) throws {
    let brightness = pluginState?.withUnsafeBytes{(ptr: UnsafeRawBufferPointer) in
      return ptr.bindMemory(to: Double.self).baseAddress?.pointee
    }
    
    guard let renderer = RenderPipeline(sourceImages: sourceImages, destinationImage: destinationImage, renderTime: renderTime) else {
      return
    }
    
    try renderer.renderDestinationImage(brightness: brightness!)
  }
}
