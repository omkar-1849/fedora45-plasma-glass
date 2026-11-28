#pragma once

#include <Plasma/ContainmentActions>

#include <QList>
#include <QPoint>
#include <QPointer>
#include <QString>

class QAction;
class QEvent;
class QQuickView;
class QRegion;

/**
 * Custom Plasma::ContainmentActions plugin that replaces the default desktop
 * QMenu with a sleek macOS Tahoe-inspired Liquid Glass floating QML menu.
 */
class AppleMenuActions : public Plasma::ContainmentActions
{
    Q_OBJECT
    Q_PROPERTY(bool canPaste READ canPaste NOTIFY stateChanged)
    Q_PROPERTY(QString pasteLabel READ pasteLabel NOTIFY stateChanged)
    Q_PROPERTY(bool inEditMode READ inEditMode NOTIFY stateChanged)
    Q_PROPERTY(QString wallpaperName READ wallpaperName NOTIFY stateChanged)
    Q_PROPERTY(int openSeq READ openSeq NOTIFY menuOpened)

public:
    AppleMenuActions(QObject *parent, const QVariantList &args);
    ~AppleMenuActions() override;

    QList<QAction *> contextualActions() override;
    bool eventFilter(QObject *watched, QEvent *event) override;

    bool canPaste();
    QString pasteLabel() const;
    bool inEditMode();
    QString wallpaperName();
    int openSeq() const { return m_openSeq; }

    Q_INVOKABLE void triggerItem(const QString &actionId);
    Q_INVOKABLE bool createEntry(const QString &kind, const QString &rawName);
    Q_INVOKABLE void focusWindowForInput();
    Q_INVOKABLE void closeMenu();

Q_SIGNALS:
    void stateChanged();
    void menuOpened();

private:
    void ensureView();
    void showMenuAt(const QPoint &globalPos);
    void refreshDesktop();
    static QRegion roundedMaskRegion(int width, int height, int radius);

    QPointer<QQuickView> m_view;
    int m_openSeq = 0;
};
