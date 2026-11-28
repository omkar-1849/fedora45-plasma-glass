#include "applemenuactions.h"

#include <Plasma/Containment>
#include <Plasma/Corona>

#include <KConfigGroup>
#include <KSharedConfig>
#include <KWindowEffects>

#include <QAction>
#include <QClipboard>
#include <QCursor>
#include <QDBusInterface>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QMimeData>
#include <QMouseEvent>
#include <QProcess>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickView>
#include <QRect>
#include <QRegion>
#include <QRegularExpression>
#include <QScreen>
#include <QStandardPaths>
#include <QTimer>
#include <QUrl>

#include <algorithm>
#include <cmath>

namespace {

constexpr int kMenuCornerRadius = 22;

QString desktopDir()
{
    QString dir = QStandardPaths::writableLocation(QStandardPaths::DesktopLocation);
    if (dir.isEmpty()) {
        dir = QDir::homePath() + QStringLiteral("/Desktop");
    }
    return dir;
}

QString sanitizeChildName(const QString &rawName)
{
    QString name = rawName.trimmed();
    name.replace(QLatin1Char('/'), QLatin1Char('_'));
    name.replace(QLatin1Char('\\'), QLatin1Char('_'));
    while (name == QStringLiteral(".") || name == QStringLiteral("..")) {
        return {};
    }
    return name;
}

QString uniqueChildPath(const QString &dirPath, const QString &name, bool treatAsFile)
{
    const QFileInfo fi(name);
    QString base = name;
    QString ext;
    if (treatAsFile) {
        const QString completeBase = fi.completeBaseName();
        const QString suffix = fi.suffix();
        if (!completeBase.isEmpty() && !suffix.isEmpty()) {
            base = completeBase;
            ext = QStringLiteral(".") + suffix;
        }
    }

    QString candidate = dirPath + QLatin1Char('/') + name;
    int idx = 2;
    while (QFileInfo::exists(candidate)) {
        candidate = dirPath + QLatin1Char('/') + base + QStringLiteral(" (")
            + QString::number(idx++) + QStringLiteral(")") + ext;
    }
    return candidate;
}

QString formatTitleCase(const QString &rawSlug)
{
    QString clean = rawSlug;
    clean.replace(QRegularExpression(QStringLiteral("[-_]+")), QStringLiteral(" "));
    clean = clean.simplified();
    if (clean.isEmpty()) {
        return {};
    }
    QStringList words = clean.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    for (QString &word : words) {
        if (!word.isEmpty()) {
            word[0] = word[0].toUpper();
        }
    }
    return words.join(QLatin1Char(' '));
}

} // namespace

AppleMenuActions::AppleMenuActions(QObject *parent, const QVariantList &args)
    : Plasma::ContainmentActions(parent, args)
{
}

AppleMenuActions::~AppleMenuActions()
{
    if (m_view) {
        m_view->deleteLater();
    }
}

QList<QAction *> AppleMenuActions::contextualActions()
{
    const QPoint pos = QCursor::pos();
    QTimer::singleShot(0, this, [this, pos]() {
        showMenuAt(pos);
    });
    // Prevent ContainmentItem from spawning the stock QMenu alongside ours.
    return {};
}

bool AppleMenuActions::canPaste()
{
    if (auto *c = containment()) {
        if (QAction *a = c->internalAction(QStringLiteral("paste"))) {
            return a->isEnabled();
        }
    }
    const QMimeData *mime = QGuiApplication::clipboard()->mimeData();
    return mime && (mime->hasUrls() || mime->hasText());
}

QString AppleMenuActions::pasteLabel() const
{
    const QMimeData *mime = QGuiApplication::clipboard()->mimeData();
    if (!mime) {
        return {};
    }
    if (mime->hasUrls()) {
        const int count = mime->urls().size();
        if (count == 1) {
            return QStringLiteral("1 File");
        }
        if (count > 1) {
            return QStringLiteral("%1 Files").arg(count);
        }
    }
    if (mime->hasText() && !mime->text().trimmed().isEmpty()) {
        return QStringLiteral("Text");
    }
    return {};
}

bool AppleMenuActions::inEditMode()
{
    if (auto *c = containment()) {
        if (const auto *corona = c->corona()) {
            return corona->isEditMode();
        }
    }
    return false;
}

QString AppleMenuActions::wallpaperName()
{
    const auto cfg = KSharedConfig::openConfig(QStringLiteral("plasma-org.kde.plasma.desktop-appletsrc"));
    QString rawImage;

    if (auto *c = containment()) {
        const KConfigGroup contGroup = cfg->group(QStringLiteral("Containments"))
                                           .group(QString::number(c->id()));
        rawImage = contGroup.group(QStringLiteral("Wallpaper"))
                       .group(QStringLiteral("org.kde.image"))
                       .group(QStringLiteral("General"))
                       .readEntry(QStringLiteral("Image"), QString());
    }

    if (rawImage.isEmpty()) {
        const KConfigGroup fallback = cfg->group(QStringLiteral("Containments"))
                                          .group(QStringLiteral("1"))
                                          .group(QStringLiteral("Wallpaper"))
                                          .group(QStringLiteral("org.kde.image"))
                                          .group(QStringLiteral("General"));
        rawImage = fallback.readEntry(QStringLiteral("Image"), QString());
    }

    if (rawImage.isEmpty()) {
        return {};
    }

    const QUrl url = QUrl::fromUserInput(rawImage);
    const QString path = url.isLocalFile() ? url.toLocalFile() : rawImage;
    const QFileInfo fi(path);
    const QString pretty = formatTitleCase(fi.completeBaseName());
    if (pretty.size() > 16) {
        return pretty.left(15) + QStringLiteral("…");
    }
    return pretty;
}

void AppleMenuActions::ensureView()
{
    if (m_view) {
        return;
    }

    m_view = new QQuickView();
    m_view->setFlags(Qt::Popup | Qt::FramelessWindowHint | Qt::NoDropShadowWindowHint);
    m_view->setColor(Qt::transparent);
    m_view->setResizeMode(QQuickView::SizeViewToRootObject);
    m_view->rootContext()->setContextProperty(QStringLiteral("menuBridge"), this);
    m_view->setSource(QUrl(QStringLiteral("qrc:/applemenu/MenuPopup.qml")));
    m_view->installEventFilter(this);

    connect(m_view, &QWindow::activeChanged, this, [this]() {
        if (m_view && m_view->isVisible() && !m_view->isActive()) {
            m_view->hide();
        }
    });
}

bool AppleMenuActions::eventFilter(QObject *watched, QEvent *event)
{
    if (watched == m_view.data() && m_view && m_view->isVisible()) {
        if (event->type() == QEvent::MouseButtonPress) {
            const auto *me = static_cast<const QMouseEvent *>(event);
            if (!QRect(QPoint(0, 0), m_view->size()).contains(me->position().toPoint())) {
                m_view->hide();
                return true;
            }
        } else if (event->type() == QEvent::WindowDeactivate || event->type() == QEvent::FocusOut) {
            m_view->hide();
        }
    }
    return Plasma::ContainmentActions::eventFilter(watched, event);
}

QRegion AppleMenuActions::roundedMaskRegion(int width, int height, int radius)
{
    QRegion region;
    for (int y = 0; y < height; ++y) {
        int inset = 0;
        if (y < radius) {
            const double dy = radius - (y + 0.5);
            inset = static_cast<int>(std::ceil(radius - std::sqrt(std::max(0.0, radius * radius - dy * dy))));
        } else if (y >= height - radius) {
            const double dy = (y + 0.5) - (height - radius);
            inset = static_cast<int>(std::ceil(radius - std::sqrt(std::max(0.0, radius * radius - dy * dy))));
        }
        const int rowWidth = width - 2 * inset;
        if (rowWidth > 0) {
            region += QRect(inset, y, rowWidth, 1);
        }
    }
    return region;
}

void AppleMenuActions::showMenuAt(const QPoint &globalPos)
{
    ensureView();
    if (!m_view || !m_view->rootObject()) {
        return;
    }

    if (m_view->isVisible()) {
        m_view->hide();
    }

    ++m_openSeq;
    Q_EMIT stateChanged();
    Q_EMIT menuOpened();

    QScreen *screen = QGuiApplication::screenAt(globalPos);
    if (!screen) {
        screen = QGuiApplication::primaryScreen();
    }

    QWindow *desktopWindow = nullptr;
    for (QWindow *w : QGuiApplication::topLevelWindows()) {
        if (w != m_view.data() && w->isVisible() && w->type() == Qt::Window
            && screen && w->geometry() == screen->geometry()) {
            desktopWindow = w;
            break;
        }
    }
    if (!desktopWindow) {
        QWindow *fw = QGuiApplication::focusWindow();
        if (fw && fw != m_view.data()) {
            desktopWindow = fw;
        }
    }
    if (desktopWindow && desktopWindow != m_view.data()) {
        m_view->setTransientParent(desktopWindow);
    }

    const int width = static_cast<int>(std::ceil(m_view->rootObject()->width()));
    const int height = static_cast<int>(std::ceil(m_view->rootObject()->height()));
    m_view->resize(width, height);

    const QRect avail = screen ? screen->availableGeometry() : QRect(0, 0, 1920, 1080);

    int x = globalPos.x();
    int y = globalPos.y();
    if (x + width > avail.right() - 14) {
        x = std::max(avail.left() + 14, globalPos.x() - width);
    }
    if (y + height > avail.bottom() - 14) {
        y = std::max(avail.top() + 14, globalPos.y() - height);
    }
    x = std::max(avail.left() + 14, x);
    y = std::max(avail.top() + 14, y);

    m_view->setPosition(x, y);

    if (!m_view->handle()) {
        m_view->create();
    }

    const QRegion mask = roundedMaskRegion(width, height, kMenuCornerRadius);
    KWindowEffects::enableBlurBehind(m_view, true, mask);
    KWindowEffects::enableBackgroundContrast(m_view, true, 1.18, 0.86, 1.24, mask);

    m_view->show();
    m_view->requestActivate();
}

void AppleMenuActions::focusWindowForInput()
{
    if (m_view && m_view->isVisible()) {
        m_view->requestActivate();
    }
}

void AppleMenuActions::closeMenu()
{
    if (m_view) {
        m_view->hide();
    }
}

void AppleMenuActions::refreshDesktop()
{
    if (auto *c = containment()) {
        if (QAction *a = c->internalAction(QStringLiteral("refresh"))) {
            a->trigger();
            return;
        }
    }
    QFile::setPermissions(desktopDir(), QFile::permissions(desktopDir()));
}

bool AppleMenuActions::createEntry(const QString &kind, const QString &rawName)
{
    const QString name = sanitizeChildName(rawName);
    if (name.isEmpty()) {
        return false;
    }

    bool ok = false;
    if (kind == QStringLiteral("folder")) {
        ok = QDir().mkpath(uniqueChildPath(desktopDir(), name, false));
    } else if (kind == QStringLiteral("file")) {
        QFile f(uniqueChildPath(desktopDir(), name, true));
        if (f.open(QIODevice::WriteOnly)) {
            f.close();
            ok = true;
        }
    }

    if (ok) {
        closeMenu();
        QTimer::singleShot(40, this, [this]() {
            refreshDesktop();
        });
    }
    return ok;
}

void AppleMenuActions::triggerItem(const QString &actionId)
{
    closeMenu();

    if (actionId == QStringLiteral("paste")) {
        if (auto *c = containment()) {
            if (QAction *a = c->internalAction(QStringLiteral("paste")); a && a->isEnabled()) {
                a->trigger();
                return;
            }
        }
        const QMimeData *mime = QGuiApplication::clipboard()->mimeData();
        if (!mime) {
            return;
        }
        if (mime->hasUrls()) {
            for (const QUrl &url : mime->urls()) {
                if (url.isLocalFile()) {
                    const QString src = url.toLocalFile();
                    const QFileInfo fi(src);
                    if (fi.isFile()) {
                        QFile::copy(src, uniqueChildPath(desktopDir(), fi.fileName(), true));
                    }
                }
            }
        } else if (mime->hasText()) {
            const QString fname = QStringLiteral("Note_%1.txt")
                .arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd_HHmmss")));
            QFile f(uniqueChildPath(desktopDir(), fname, true));
            if (f.open(QIODevice::WriteOnly | QIODevice::Text)) {
                f.write(mime->text().toUtf8());
            }
        }
        return;
    }

    if (actionId == QStringLiteral("terminal")) {
        QProcess::startDetached(QStringLiteral("konsole"), {QStringLiteral("--workdir"), desktopDir()});
        return;
    }

    if (actionId == QStringLiteral("krunner")) {
        QDBusInterface(QStringLiteral("org.kde.krunner"),
                       QStringLiteral("/App"),
                       QStringLiteral("org.kde.krunner.App")).asyncCall(QStringLiteral("display"));
        return;
    }

    if (actionId == QStringLiteral("screenshot")) {
        // Delay slightly so the menu disappears cleanly before Spectacle captures the desktop.
        QTimer::singleShot(220, this, []() {
            QProcess::startDetached(QStringLiteral("spectacle"), {QStringLiteral("-r")});
        });
        return;
    }

    if (actionId == QStringLiteral("refresh")) {
        refreshDesktop();
        return;
    }

    if (actionId == QStringLiteral("wallpaper")) {
        if (auto *c = containment()) {
            if (QAction *a = c->internalAction(QStringLiteral("configure"))) {
                a->trigger();
                return;
            }
        }
        QProcess::startDetached(QStringLiteral("kcmshell6"), {QStringLiteral("kcm_wallpaper")});
        return;
    }

    if (actionId == QStringLiteral("displays")) {
        QProcess::startDetached(QStringLiteral("kcmshell6"), {QStringLiteral("kcm_kscreen")});
        return;
    }

    if (actionId == QStringLiteral("editMode")) {
        if (auto *c = containment()) {
            if (auto *corona = c->corona()) {
                if (QAction *a = corona->action(QStringLiteral("edit mode"))) {
                    a->trigger();
                    return;
                }
                corona->setEditMode(!corona->isEditMode());
            }
        }
        return;
    }

    if (actionId == QStringLiteral("lock")) {
        QDBusInterface(QStringLiteral("org.freedesktop.ScreenSaver"),
                       QStringLiteral("/ScreenSaver"),
                       QStringLiteral("org.freedesktop.ScreenSaver")).asyncCall(QStringLiteral("Lock"));
        return;
    }
}

K_PLUGIN_CLASS_WITH_JSON(AppleMenuActions, "applemenu.json")

#include "applemenuactions.moc"
