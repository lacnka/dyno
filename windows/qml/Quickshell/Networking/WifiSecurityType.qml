pragma Singleton
import QtQuick
QtObject {
    enum Value { Open, StaticWep, DynamicWep, Leap, WpaPsk, WpaEap, Wpa2Psk, Wpa2Eap, Sae, Wpa3SuiteB192, Owe }
    function toString(v) { return String(v) }
}
