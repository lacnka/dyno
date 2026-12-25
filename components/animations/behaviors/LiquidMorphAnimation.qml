import QtQuick

SpringAnimation {

    required property var motion

    property bool compacting: false

    spring: motion.morph.spring

    damping: compacting ? motion.morph.compactDamping : motion.morph.damping

    mass: motion.morph.mass
    epsilon: motion.morph.epsilon
}