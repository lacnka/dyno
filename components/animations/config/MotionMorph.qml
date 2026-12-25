
import QtQuick

QtObject {
    // Native Qt SpringAnimation physics.
    property real spring: 4.9
    property real damping: 0.23
    property real compactDamping: 0.23
    property real mass: 0.53

    // Maximum overshoot when returning to compact Idle.
    property real compactOvershootLimit: 0.015
    // Normalized progress uses a 0..1 range.
    property real epsilon: 0.005

    // Pixel tolerance for surface geometry matching.
    property real geometryEpsilon: 0.25

    // How far the gentle-spring preset overshoots.
    property real bounceIntensity: 0.12
}
