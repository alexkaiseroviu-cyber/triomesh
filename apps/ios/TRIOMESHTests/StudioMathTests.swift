import XCTest
import simd
@testable import TRIOMESH

final class StudioMathTests: XCTestCase {
    func testPerspectiveMapsNearAndFarPlanesToDepthRange() {
        let near: Float = 0.05
        let far: Float = 500
        let projection = StudioMath.perspectiveProjection(
            fovYRadians: 42 * Float.pi / 180,
            aspect: 1.6,
            nearZ: near,
            farZ: far
        )

        func depth(of point: SIMD3<Float>) -> Float {
            let clip = projection * SIMD4<Float>(point.x, point.y, point.z, 1)
            return clip.z / clip.w
        }

        XCTAssertEqual(depth(of: SIMD3(0, 0, -near)), 0, accuracy: 0.0001)
        XCTAssertEqual(depth(of: SIMD3(0, 0, -far)), 1, accuracy: 0.0001)
        XCTAssertLessThan(depth(of: SIMD3(0, 0, -10)), depth(of: SIMD3(0, 0, -100)))
    }

    func testLookAtProducesOrthonormalBasisLookingAtTarget() {
        let eye = SIMD3<Float>(3, 2, 5)
        let center = SIMD3<Float>(0, 0.2, 0)
        let view = StudioMath.lookAt(eye: eye, center: center, up: SIMD3<Float>(0, 1, 0))

        let centerInView = view * SIMD4<Float>(center.x, center.y, center.z, 1)
        XCTAssertEqual(centerInView.x, 0, accuracy: 0.0001)
        XCTAssertEqual(centerInView.y, 0, accuracy: 0.0001)
        XCTAssertLessThan(centerInView.z, 0)

        let xAxis = SIMD4<Float>(view.columns.0.x, view.columns.0.y, view.columns.0.z, 0)
        let yAxis = SIMD4<Float>(view.columns.1.x, view.columns.1.y, view.columns.1.z, 0)
        let zAxis = SIMD4<Float>(view.columns.2.x, view.columns.2.y, view.columns.2.z, 0)
        XCTAssertEqual(simd_length(xAxis), 1, accuracy: 0.0001)
        XCTAssertEqual(simd_length(yAxis), 1, accuracy: 0.0001)
        XCTAssertEqual(simd_length(zAxis), 1, accuracy: 0.0001)
        XCTAssertLessThan(abs(simd_dot(xAxis, yAxis)), 0.0001)
        XCTAssertLessThan(abs(simd_dot(yAxis, zAxis)), 0.0001)
    }

    func testModelMatrixComposesTranslationRotationScale() {
        let model = StudioMath.modelMatrix(
            position: SIMD3(2, -1, 3),
            rotationDegrees: SIMD3(0, 90, 0),
            scale: SIMD3(2, 2, 2)
        )

        let origin = model * SIMD4<Float>(0, 0, 0, 1)
        XCTAssertEqual(origin.x, 2, accuracy: 0.0001)
        XCTAssertEqual(origin.y, -1, accuracy: 0.0001)
        XCTAssertEqual(origin.z, 3, accuracy: 0.0001)

        let localX = model * SIMD4<Float>(1, 0, 0, 1)
        XCTAssertEqual(localX.x - origin.x, 0, accuracy: 0.0001)
        XCTAssertEqual(localX.y - origin.y, 0, accuracy: 0.0001)
        XCTAssertEqual(localX.z - origin.z, -2, accuracy: 0.0001)
    }

    func testOrbitEyeStaysAtCameraDistance() {
        let target = SIMD3<Float>(0, 0.2, 0)
        let eye = StudioMath.orbitEye(azimuth: 0.6, elevation: 0.35, distance: 9.5, target: target)
        XCTAssertEqual(simd_distance(eye, target), 9.5, accuracy: 0.0001)
    }

    func testCameraStateIsConsistentAfterOrbitZoomAndReset() {
        let camera = StudioCamera()
        let initial = camera.state()
        XCTAssertEqual(simd_distance(initial.eye, SIMD3<Float>(0, 0.2, 0)), 9.5, accuracy: 0.001)

        camera.orbit(dxPixels: 100, dyPixels: 50)
        camera.zoom(byScale: 2)
        let moved = camera.state()
        XCTAssertEqual(simd_distance(moved.eye, SIMD3<Float>(0, 0.2, 0)), 4.75, accuracy: 0.001)

        camera.reset()
        let reset = camera.state()
        XCTAssertEqual(simd_distance(reset.eye, initial.eye), 0, accuracy: 0.0001)
    }

    func testCameraIgnoresInvalidZoom() {
        let camera = StudioCamera()
        camera.zoom(byScale: 0)
        camera.zoom(byScale: .nan)
        let state = camera.state()
        XCTAssertEqual(simd_distance(state.eye, SIMD3<Float>(0, 0.2, 0)), 9.5, accuracy: 0.001)
    }
}
