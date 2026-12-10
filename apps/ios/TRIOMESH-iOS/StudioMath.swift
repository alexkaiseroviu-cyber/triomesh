import Foundation
import simd

/// Column-major 4x4 matrix helpers for the Metal viewport.
/// All matrices are right-handed with a 0..1 Metal depth range.
enum StudioMath {
    static func perspectiveProjection(fovYRadians fov: Float,
                                      aspect: Float,
                                      nearZ: Float,
                                      farZ: Float) -> simd_float4x4 {
        let yScale = 1.0 / tan(fov * 0.5)
        let xScale = yScale / aspect
        let zScale = farZ / (nearZ - farZ)
        let zOffset = nearZ * farZ / (nearZ - farZ)
        return simd_float4x4(
            SIMD4<Float>(xScale, 0, 0, 0),
            SIMD4<Float>(0, yScale, 0, 0),
            SIMD4<Float>(0, 0, zScale, -1),
            SIMD4<Float>(0, 0, zOffset, 0)
        )
    }

    static func lookAt(eye: SIMD3<Float>, center: SIMD3<Float>, up: SIMD3<Float>) -> simd_float4x4 {
        let forward = simd_normalize(center - eye)
        let right = simd_normalize(simd_cross(forward, up))
        let adjustedUp = simd_cross(right, forward)
        return simd_float4x4(
            SIMD4<Float>(right.x, adjustedUp.x, -forward.x, 0),
            SIMD4<Float>(right.y, adjustedUp.y, -forward.y, 0),
            SIMD4<Float>(right.z, adjustedUp.z, -forward.z, 0),
            SIMD4<Float>(-simd_dot(right, eye), -simd_dot(adjustedUp, eye), simd_dot(forward, eye), 1)
        )
    }

    static func translationMatrix(_ offset: SIMD3<Float>) -> simd_float4x4 {
        simd_float4x4(
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(offset.x, offset.y, offset.z, 1)
        )
    }

    static func scaleMatrix(_ scale: SIMD3<Float>) -> simd_float4x4 {
        simd_float4x4(
            SIMD4<Float>(scale.x, 0, 0, 0),
            SIMD4<Float>(0, scale.y, 0, 0),
            SIMD4<Float>(0, 0, scale.z, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }

    static func rotationXMatrix(_ radians: Float) -> simd_float4x4 {
        let c = cos(radians)
        let s = sin(radians)
        return simd_float4x4(
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, c, s, 0),
            SIMD4<Float>(0, -s, c, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }

    static func rotationYMatrix(_ radians: Float) -> simd_float4x4 {
        let c = cos(radians)
        let s = sin(radians)
        return simd_float4x4(
            SIMD4<Float>(c, 0, -s, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(s, 0, c, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }

    static func rotationZMatrix(_ radians: Float) -> simd_float4x4 {
        let c = cos(radians)
        let s = sin(radians)
        return simd_float4x4(
            SIMD4<Float>(c, s, 0, 0),
            SIMD4<Float>(-s, c, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }

    /// Model matrix: translate, then rotate (Z * Y * X order), then scale the engine-space mesh.
    static func modelMatrix(position: SIMD3<Float>,
                            rotationDegrees: SIMD3<Float>,
                            scale: SIMD3<Float>) -> simd_float4x4 {
        let rotation = rotationZMatrix(rotationDegrees.z * .pi / 180)
            * rotationYMatrix(rotationDegrees.y * .pi / 180)
            * rotationXMatrix(rotationDegrees.x * .pi / 180)
        return translationMatrix(position) * rotation * scaleMatrix(scale)
    }

    static func orbitEye(azimuth: Float, elevation: Float, distance: Float, target: SIMD3<Float>) -> SIMD3<Float> {
        let direction = SIMD3<Float>(
            sin(azimuth) * cos(elevation),
            sin(elevation),
            cos(azimuth) * cos(elevation)
        )
        return target + direction * distance
    }
}

/// Thread-safe orbit camera shared between gesture handling on the main thread
/// and the render loop.
final class StudioCamera {
    private let lock = NSLock()
    private var azimuth: Float = 0.6
    private var elevation: Float = 0.35
    private var distance: Float = 9.5
    private let target = SIMD3<Float>(0, 0.2, 0)

    private let minimumElevation: Float = -1.35
    private let maximumElevation: Float = 1.35
    private let minimumDistance: Float = 2.5
    private let maximumDistance: Float = 60

    func orbit(dxPixels: Float, dyPixels: Float) {
        lock.lock()
        defer { lock.unlock() }
        azimuth -= dxPixels * 0.008
        elevation = min(maximumElevation, max(minimumElevation, elevation + dyPixels * 0.008))
    }

    func zoom(byScale scale: Float) {
        guard scale.isFinite, scale > 0 else { return }
        lock.lock()
        defer { lock.unlock() }
        distance = min(maximumDistance, max(minimumDistance, distance / scale))
    }

    func reset() {
        lock.lock()
        defer { lock.unlock() }
        azimuth = 0.6
        elevation = 0.35
        distance = 9.5
    }

    func state() -> (eye: SIMD3<Float>, viewMatrix: simd_float4x4) {
        lock.lock()
        defer { lock.unlock() }
        let eye = StudioMath.orbitEye(azimuth: azimuth, elevation: elevation, distance: distance, target: target)
        return (eye, StudioMath.lookAt(eye: eye, center: target, up: SIMD3<Float>(0, 1, 0)))
    }
}
