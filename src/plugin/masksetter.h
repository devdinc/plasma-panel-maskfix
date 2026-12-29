#pragma once

#include <QObject>
#include <QPointer>
#include <QQuickItem>
#include <QQuickWindow>
#include <QRegion>
#include <QVariantList>

/*
 * Selective input mask for KDE Plasma 6 panels.
 *
 * Plasma's PanelView::updateMask() gives transparent panels a full-panel input
 * region, so clicks on empty areas are swallowed instead of reaching windows
 * underneath. This helper computes a QRegion covering only actual widgets:
 *   - AppletContainer items that are smaller than the panel in both dimensions
 *     (normal Plasma widget containers; excludes full-panel background wrappers)
 *   - Task_QMLTYPE_* items (individual task icons created by Panel Colorizer's
 *     widget islands / TaskList, whose parent AppletContainer spans the panel)
 *
 * It is intentionally heuristic and depends on Plasma 6 / Panel Colorizer QML
 * item names; see README for details and limitations.
 */
class MaskSetter : public QObject {
    Q_OBJECT
    Q_PROPERTY(QQuickItem *target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(QVariantList rects READ rects WRITE setRects NOTIFY rectsChanged)

public:
    explicit MaskSetter(QObject *parent = nullptr) : QObject(parent) {}

    QQuickItem *target() const { return m_target.data(); }
    QVariantList rects() const { return m_rects; }

    void setTarget(QQuickItem *item)
    {
        if (m_target == item)
            return;
        m_target = item;
        Q_EMIT targetChanged();
        apply();
    }

    void setRects(const QVariantList &rects)
    {
        if (m_rects == rects)
            return;
        m_rects = rects;
        QRegion r;
        for (const QVariant &v : rects) {
            const QVariantMap m = v.toMap();
            r |= QRect(m.value("x").toInt(), m.value("y").toInt(),
                       m.value("w").toInt(), m.value("h").toInt());
        }
        m_region = r;
        Q_EMIT rectsChanged();
        apply();
    }

    Q_INVOKABLE QVariantList computeMask(QQuickItem *rootItem)
    {
        QVariantList out;
        if (!rootItem)
            return out;

        const int pw = int(rootItem->width());
        const int ph = int(rootItem->height());

        QList<QQuickItem *> stack;
        stack.append(rootItem);
        while (!stack.isEmpty()) {
            QQuickItem *it = stack.takeLast();
            stack.append(it->childItems());
            if (!it->isVisible() || it->width() <= 0 || it->height() <= 0)
                continue;

            const QString cls = it->metaObject()->className();
            const bool isTask = cls.startsWith("Task_QMLTYPE_");
            const bool isSmallContainer = cls.startsWith("AppletContainer_")
                && int(it->width()) < pw - 2 && int(it->height()) < ph - 2;
            if (!isTask && !isSmallContainer)
                continue;

            const QPointF p = it->mapToItem(nullptr, QPointF(0, 0));
            const QRect r(int(p.x()) - 2, int(p.y()) - 2,
                          int(it->width()) + 4, int(it->height()) + 4);
            out.append(QVariantMap{{"x", r.x()}, {"y", r.y()},
                                   {"w", r.width()}, {"h", r.height()}});
        }
        return out;
    }

    Q_INVOKABLE void apply()
    {
        QQuickWindow *w = m_target ? m_target->window() : nullptr;
        if (!w)
            return;
        w->setMask(m_region);
    }

    Q_INVOKABLE void clear()
    {
        m_region = QRegion();
        m_rects.clear();
        apply();
    }

signals:
    void targetChanged();
    void rectsChanged();

private:
    QPointer<QQuickItem> m_target;
    QVariantList m_rects;
    QRegion m_region;
};
