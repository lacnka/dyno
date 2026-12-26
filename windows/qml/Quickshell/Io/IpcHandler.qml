import QtQuick
QtObject {
    id: root
    property string target: ""
    property bool enabled: true
    function call(name, args) { return typeof root[name] === "function" ? root[name](...args) : undefined }
    Component.onCompleted: Native.registerIpc(root.target, root)
}
