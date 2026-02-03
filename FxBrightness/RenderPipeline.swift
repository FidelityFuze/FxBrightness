//
//  RenderPipeline.swift
//  FxBrightness
//
//  Created by Sebastian Krogull on 03.02.2026.
//  Copyright © 2026 Example Co. All rights reserved.
//

import MetalFX
import MetalKit
import MetalPerformanceShaders

class RenderPipeline {
  private let tileScale: Double = 1.08
  private let ignoreTileScale: Bool = false
  private let renderPassDescriptor = MTLRenderPassDescriptor()
  private let renderTime: CMTime
  private let sourceImages: [FxImageTile]
  private let queue = DispatchQueue(label: String(describing: RenderPipeline.self), qos: .userInteractive)
  private let destinationImage: FxImageTile
  private let pixelFormat: MTLPixelFormat
  private let device: MTLDevice
  private let commandQueue: MTLCommandQueue
  private let commandBuffer: MTLCommandBuffer
  private let pipelineState: MTLRenderPipelineState
  private let multiply: MPSImageMultiply
  
  private var textures: [String: MTLTexture] = [:]
  
  required init?(sourceImages: [FxImageTile], destinationImage: FxImageTile, renderTime: CMTime) {
    self.renderTime = renderTime
    self.sourceImages = sourceImages
    self.destinationImage = destinationImage
    self.pixelFormat = FxMTLDeviceCache.FxMTLPixelFormat(for: destinationImage)

    guard let commandQueue = FxMTLDeviceCache.deviceCache.commandQueue(with: destinationImage.deviceRegistryID, pixelFormat: self.pixelFormat)
    else { return nil }
    self.commandQueue = commandQueue

    guard let commandBuffer = commandQueue.makeCommandBuffer() else { return nil }
    self.commandBuffer = commandBuffer

    guard let device = FxMTLDeviceCache.deviceCache.device(with: destinationImage.deviceRegistryID) else { return nil }
    self.device = device
    
    guard let pipelineState = FxMTLDeviceCache.deviceCache.pipelineState(with: destinationImage.deviceRegistryID, pixelFormat: pixelFormat) else { return nil }
    self.pipelineState = pipelineState
    
    self.multiply = MPSImageMultiply(device: device)
  }
  
  func renderDestinationImage(brightness: Double) throws {
    self.commandBuffer.label = "CommandBuffer"
    self.commandBuffer.enqueue()
    
    guard let sourceTexture = sourceImages[0].metalTexture(for: device) else {
      return;
    }

    guard let outputTexture = destinationImage.metalTexture(for: device) else {
      return
    }

    let sourceTile = getSourceTile(identifier: "Tile", inputTexture: sourceTexture)
    let tileScale: Double = ignoreTileScale ? 1.0 : self.tileScale
    let resultTexture = try getTexture(for: "Result", self.destinationImage.tileSize * tileScale)

    /* ========================================== */
    /*   THIS IS WHERE THE IMAGE IS MANIPULATED   */
    /* ========================================== */
    var usedBrightness = Float(brightness)
    let kernel = MPSImageConvolution(
        device: device,
        kernelWidth: 1,
        kernelHeight: 1,
        weights: &usedBrightness
    )

    kernel.encode(
        commandBuffer: commandBuffer,
        sourceTexture: sourceTile,
        destinationTexture: resultTexture
    )
    
    /* ========================================== */
    /*       END OF IMAGE MANIPULATION            */
    /* ========================================== */

    let outputWidth = Double(resultTexture.width)
    let outputHeight = Double(resultTexture.height)
    let vertices = [
      // Top Right
      Vertex2D(
        position: vector_float2(Float(outputWidth / 2.0 * tileScale), Float(-outputHeight / 2.0 * tileScale)),
        textureCoordinate: vector_float2(1.0, 1.0)
      ),
      // Top Left
      Vertex2D(
        position: vector_float2(Float(-outputWidth / 2.0 * tileScale), Float(-outputHeight / 2.0 * tileScale)),
        textureCoordinate: vector_float2(0.0, 1.0)
      ),
      // Bottom Right
      Vertex2D(
        position: vector_float2(Float(outputWidth / 2.0 * tileScale), Float(outputHeight / 2.0 * tileScale)),
        textureCoordinate: vector_float2(1.0, 0.0)
      ),
      // Bottom Left
      Vertex2D(
        position: vector_float2(Float(-outputWidth / 2.0 * tileScale), Float(outputHeight / 2.0 * tileScale)),
        textureCoordinate: vector_float2(0.0, 0.0)
      ),
    ]

    self.createRenderPass(inputTexture: resultTexture, outputTexture: outputTexture, viewportSize: destinationImage.tileSize, vertices)
    self.commitBuffer()
  }
  
  func getSourceTile(identifier: String, inputTexture: MTLTexture, ignoreTileScale: Bool = false) -> MTLTexture {
    let tileScale: Double = self.ignoreTileScale ? 1.0 : self.tileScale
    guard let outputTexture = try? getTexture(for: identifier, destinationImage.tileSize * tileScale)
    else {
      return inputTexture
    }

    let outputWidth = Double(outputTexture.width)
    let outputHeight = Double(outputTexture.height)
    let outputSize = TextureSize(width: Int(outputWidth), height: Int(outputHeight))

    let scale: CGSize = destinationImage.imageSize / outputSize
    let tileOffset = CGSize(
      width: Int(destinationImage.tilePixelBounds.left - destinationImage.imagePixelBounds.left),
      height: Int(destinationImage.tilePixelBounds.bottom - destinationImage.imagePixelBounds.bottom)
    )

    let offset = tileOffset - self.destinationImage.imageSize / 2.0 + self.destinationImage.tileSize / 2.0
    let vertices: [Vertex2D] = [
      // Top Right
      Vertex2D(
        position: vector_float2(
          Float((outputWidth / 2.0 * scale.width + offset.width) / tileScale),
          Float((-outputHeight / 2.0 * scale.height + offset.height) / tileScale)
        ),
        textureCoordinate: vector_float2(1.0, 1.0)
      ),
      // Top Left
      Vertex2D(
        position: vector_float2(
          Float((-outputWidth / 2.0 * scale.width + offset.width) / tileScale),
          Float((-outputHeight / 2.0 * scale.height + offset.height) / tileScale)
        ),
        textureCoordinate: vector_float2(0.0, 1.0)
      ),
      // Bottom Right
      Vertex2D(
        position: vector_float2(
          Float((outputWidth / 2.0 * scale.width + offset.width) / tileScale),
          Float((outputHeight / 2.0 * scale.height + offset.height) / tileScale)
        ),
        textureCoordinate: vector_float2(1.0, 0.0)
      ),
      // Bottom Left
      Vertex2D(
        position: vector_float2(
          Float((-outputWidth / 2.0 * scale.width + offset.width) / tileScale),
          Float((outputHeight / 2.0 * scale.height + offset.height) / tileScale)
        ),
        textureCoordinate: vector_float2(0.0, 0.0)
      ),
    ]

    self.createRenderPass(inputTexture: inputTexture, outputTexture: outputTexture, viewportSize: outputSize, vertices)
    return outputTexture
  }
  
  func createRenderPass(inputTexture: MTLTexture, outputTexture: MTLTexture, viewportSize: TextureSize, _ vertices: [Vertex2D]) {
    guard let colorAttachment = renderPassDescriptor.colorAttachments[0] else {
      return
    }
    
    colorAttachment.texture = outputTexture
    colorAttachment.clearColor = MTLClearColor(red: 1.0, green: 0.5, blue: 0.0, alpha: 1.0)
    colorAttachment.loadAction = .clear

    guard let commandEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
      return
    }

    let viewport = MTLViewport(originX: 0, originY: 0, width: Double(viewportSize.width), height: Double(viewportSize.height), znear: -1.0, zfar: 1.0)
    commandEncoder.setViewport(viewport)
    commandEncoder.setRenderPipelineState(self.pipelineState)

    let vertexBufferLength = MemoryLayout<Vertex2D>.stride * vertices.count
    let vertexBuffer = self.device.makeBuffer(bytes: vertices, length: vertexBufferLength, options: .storageModeShared)
    commandEncoder.setVertexBuffer(vertexBuffer, offset: 0, index: Int(BVI_Vertices.rawValue))

    var viewportSizeUInt = simd_uint2(UInt32(viewportSize.width), UInt32(viewportSize.height))
    let viewportBuffer = self.device.makeBuffer(bytes: &viewportSizeUInt, length: MemoryLayout.size(ofValue: viewportSizeUInt), options: .storageModeShared)
    commandEncoder.setVertexBuffer(viewportBuffer, offset: 0, index: Int(BVI_ViewportSize.rawValue))

    commandEncoder.setFragmentTexture(inputTexture, index: Int(BTI_InputImage.rawValue))

    var fragmentBrightness: Float = 1.0
    let fragmentBuffer = self.device.makeBuffer(bytes: &fragmentBrightness, length: MemoryLayout.size(ofValue: fragmentBrightness), options: .storageModeShared)
    commandEncoder.setFragmentBuffer(fragmentBuffer, offset: 0, index: Int(BFI_Brightness.rawValue))

    commandEncoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: vertices.count)
    commandEncoder.endEncoding()
  }
  
  func getTexture(for cacheKey: String, _ size: TextureSize, _ pixelFormat: MTLPixelFormat? = nil) throws -> MTLTexture {
    return try self.queue.sync {
      guard let texture = textures[cacheKey] else {
        return try self.makeTexture(for: cacheKey, size, pixelFormat)
      }

      return texture
    }
  }

  private func makeTexture(for cacheKey: String, _ size: TextureSize, _ pixelFormat: MTLPixelFormat?) throws -> MTLTexture {
    let descriptor = MTLTextureDescriptor()
    descriptor.width = size.width
    descriptor.height = size.height
    descriptor.pixelFormat = pixelFormat ?? self.pixelFormat
    descriptor.storageMode = .private
    descriptor.usage = [.shaderRead, .shaderWrite, .renderTarget]

    guard let texture = device.makeTexture(descriptor: descriptor) else {
      throw FxBrightnessError.failedToAllocateTexture
    }

    self.textures[cacheKey] = texture
    return texture
  }
  
  private func commitBuffer() {
    // Commit and wait
    self.commandBuffer.commit()
    self.commandBuffer.waitUntilCompleted()

    // Return command queue to cache
    FxMTLDeviceCache.deviceCache.returnCommandQueueToCache(commandQueue: self.commandQueue)
  }
}
