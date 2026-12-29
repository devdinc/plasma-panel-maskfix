#include <QQmlEngineExtensionPlugin>
#include <QtQml/QtQml>
#include "masksetter.h"

class MaskSetterPlugin : public QQmlEngineExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlEngineExtensionInterface_iid)
public:
    explicit MaskSetterPlugin(QObject *parent = nullptr) : QQmlEngineExtensionPlugin(parent) {
        qmlRegisterType<MaskSetter>("kz.toxesfoxes.masksetter", 1, 0, "MaskSetter");
    }
};
#include "plugin.moc"
