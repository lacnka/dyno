"""Quickshell.Wayland's WlrLayershell: attached properties, which a QML file cannot make."""
from PySide6.QtCore import Property, QObject, Signal
from PySide6.QtGui import QWindow
from PySide6.QtQml import QmlAnonymous, QmlAttached, QmlElement, QmlUncreatable

QML_IMPORT_NAME = "Quickshell.Wayland"
QML_IMPORT_MAJOR_VERSION = 1
native = None


@QmlAnonymous
class LayershellAttached(QObject):
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._window = parent if isinstance(parent, QWindow) else None
        self._layer, self._focus, self._namespace = 2, 0, ""

    def _tell(self):
        self.changed.emit()
        if self._window is not None and native is not None:
            native.layer_changed(self._window, self._layer, self._focus)

    def _get_layer(self):
        return self._layer

    def _set_layer(self, value):
        self._layer = value
        self._tell()

    def _get_focus(self):
        return self._focus

    def _set_focus(self, value):
        self._focus = value
        self._tell()

    def _get_namespace(self):
        return self._namespace

    def _set_namespace(self, value):
        self._namespace = value
        self.changed.emit()

    layer = Property(int, _get_layer, _set_layer, notify=changed)
    keyboardFocus = Property(int, _get_focus, _set_focus, notify=changed)
    namespace = Property(str, _get_namespace, _set_namespace, notify=changed)


@QmlElement
@QmlUncreatable("WlrLayershell only has attached properties.")
@QmlAttached(LayershellAttached)
class WlrLayershell(QObject):
    @staticmethod
    def qmlAttachedProperties(self, owner):
        return LayershellAttached(owner)
