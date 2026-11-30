//
//  SphereProjection.swift
//  engel
//
//  Fibonacci-lattice sphere distribution + Y/X axis rotation + perspective projection.
//  Used by ConstellationView to place entry nodes on a 3D-ish globe rendered in SwiftUI Canvas.

import Foundation

struct SpherePoint {
    var x: Double
    var y: Double
    var z: Double
}

enum SphereProjection {

    // MARK: - Fibonacci lattice

    /// Distributes `count` points approximately evenly on a unit sphere.
    static func fibonacciSphere(count: Int) -> [SpherePoint] {
        guard count > 0 else { return [] }
        let goldenAngle = Double.pi * (3.0 - sqrt(5.0))
        return (0..<count).map { i in
            let y = 1.0 - (Double(i) / Double(max(count - 1, 1))) * 2.0
            let radius = sqrt(1.0 - y * y)
            let theta = goldenAngle * Double(i)
            return SpherePoint(x: cos(theta) * radius, y: y, z: sin(theta) * radius)
        }
    }

    // MARK: - Rotation

    /// Rotate around Y axis.
    static func rotateY(_ p: SpherePoint, angle: Double) -> SpherePoint {
        let cosA = cos(angle)
        let sinA = sin(angle)
        return SpherePoint(
            x: p.x * cosA + p.z * sinA,
            y: p.y,
            z: -p.x * sinA + p.z * cosA
        )
    }

    /// Rotate around X axis.
    static func rotateX(_ p: SpherePoint, angle: Double) -> SpherePoint {
        let cosA = cos(angle)
        let sinA = sin(angle)
        return SpherePoint(
            x: p.x,
            y: p.y * cosA - p.z * sinA,
            z: p.y * sinA + p.z * cosA
        )
    }

    // MARK: - Projection

    /// Project a unit-sphere point to 2D screen coordinates within a given size.
    /// Returns (CGPoint, depthScale) where depthScale ∈ ~[0.67, 1.0] for front-to-back.
    static func project(_ p: SpherePoint, in size: CGSize, sphereRadius: Double) -> (CGPoint, Double) {
        let depthScale = 0.78 + (p.z + 1.0) * 0.11
        let screenX = size.width / 2.0 + p.x * sphereRadius * depthScale
        let screenY = size.height / 2.0 + p.y * sphereRadius * depthScale
        return (CGPoint(x: screenX, y: screenY), depthScale)
    }
}
