#include "closegenie.h"

#include <KConfigGroup>
#include <KSharedConfig>

#include <algorithm>
#include <cmath>
#include <numbers>

namespace KWin
{

namespace
{
constexpr int kGridSubdivisions = 32;
constexpr std::chrono::milliseconds kDefaultDuration{300};
} // namespace

CloseGenieEffect::CloseGenieEffect()
{
    setVertexSnappingMode(RenderGeometry::VertexSnappingMode::None);

    connect(effects, &EffectsHandler::windowClosed, this, &CloseGenieEffect::slotWindowClosed);
    connect(effects, &EffectsHandler::windowDeleted, this, &CloseGenieEffect::slotWindowDeleted);
    connect(effects, &EffectsHandler::windowDataChanged, this, &CloseGenieEffect::slotWindowDataChanged);

    reconfigure(ReconfigureAll);
}

CloseGenieEffect::~CloseGenieEffect()
{
    if (!m_animations.isEmpty()) {
        effects->makeOpenGLContextCurrent();
        const auto windows = m_animations.keys();
        for (EffectWindow *w : windows) {
            releaseWindow(w);
        }
    }
}

bool CloseGenieEffect::supported()
{
    return OffscreenEffect::supported() && effects->animationsSupported();
}

bool CloseGenieEffect::enabledByDefault()
{
    return true;
}

void CloseGenieEffect::reconfigure(ReconfigureFlags)
{
    const KSharedConfig::Ptr kwinrc = KSharedConfig::openConfig(QStringLiteral("kwinrc"));
    const KConfigGroup cfg(kwinrc, QStringLiteral("Effect-closegenie"));
    m_duration = animationTime(cfg, QStringLiteral("Duration"), kDefaultDuration);
}

int CloseGenieEffect::requestedEffectChainPosition() const
{
    return 55;
}

bool CloseGenieEffect::isActive() const
{
    return !m_animations.isEmpty();
}

bool CloseGenieEffect::shouldAnimate(EffectWindow *w) const
{
    if (!w || !effects || effects->hasActiveFullScreenEffect()
        || effects->sessionState() != SessionState::Normal) {
        return false;
    }
    if (!w->isVisible() || w->skipsCloseAnimation() || !w->isManaged()) {
        return false;
    }
    if (w->isDesktop() || w->isDock() || w->isPopupWindow() || w->isOutline()
        || w->isLockScreen() || w->isSplash() || w->isTooltip()
        || w->isNotification() || w->isCriticalNotification()
        || w->isOnScreenDisplay() || w->isInputMethod()) {
        return false;
    }

    const QString cls = w->windowClass();
    if (cls == QLatin1String("ksmserver ksmserver")
        || cls == QLatin1String("ksmserver-logout-greeter ksmserver-logout-greeter")
        || cls == QLatin1String("ksplashqml ksplashqml")) {
        return false;
    }
    if (cls == QLatin1String("spectacle org.kde.spectacle")
        && w->tag() == QLatin1String("region-editor")) {
        return false;
    }
    if ((cls == QLatin1String("plasmashell plasmashell")
         || cls == QLatin1String("plasmashell org.kde.plasmashell"))
        && !w->hasDecoration()) {
        return false;
    }

    if (!(w->hasDecoration() || w->isNormalWindow() || w->isDialog())) {
        return false;
    }

    return true;
}

QPointF CloseGenieEffect::computeLocalTarget(EffectWindow *w) const
{
    const RectF geom = w->frameGeometry();
    const qreal width = std::max<qreal>(1.0, geom.width());
    const qreal height = std::max<qreal>(1.0, geom.height());

    const QPointF cursor = cursorPos();
    const qreal cx = cursor.x();
    const qreal cy = cursor.y();

    const bool withinHorizFrame = (cx >= geom.left() - 16.0 && cx <= geom.right() + 16.0);
    const bool inTopHeader = (cy >= geom.top() - 16.0 && cy <= geom.top() + std::min<qreal>(80.0, height * 0.45));
    const bool nearRightCorner = (cx >= geom.right() - 160.0);
    const bool nearLeftCorner = (cx <= geom.left() + 160.0);

    // Use exact clicked point when cursor clicked in the header close-button area.
    if (withinHorizFrame && inTopHeader && (nearRightCorner || nearLeftCorner)) {
        return QPointF(
            std::clamp(cx - geom.left(), 8.0, std::max<qreal>(8.0, width - 8.0)),
            std::clamp(cy - geom.top(), 8.0, std::max<qreal>(8.0, height - 8.0))
        );
    }

    // Fallback (keyboard shortcuts like Alt+F4 / Ctrl+Q): top-right close button.
    const qreal fallbackX = std::max<qreal>(8.0, width - std::min<qreal>(22.0, width * 0.25));
    const qreal fallbackY = std::min<qreal>(20.0, height * 0.5);
    return QPointF(fallbackX, fallbackY);
}

void CloseGenieEffect::slotWindowClosed(EffectWindow *w)
{
    if (m_duration.count() <= 0 || !shouldAnimate(w)) {
        return;
    }

    if (m_animations.contains(w)) {
        releaseWindow(w);
    }

    w->setData(WindowClosedGrabRole, QVariant::fromValue(static_cast<void *>(this)));

    CloseAnim anim;
    anim.deletedRef = EffectWindowDeletedRef(w);
    anim.timeline = TimeLine(m_duration, TimeLine::Forward);
    anim.timeline.setEasingCurve(QEasingCurve::Linear);
    anim.frame = w->frameGeometry();
    anim.localTarget = computeLocalTarget(w);

    m_animations.insert(w, std::move(anim));
    redirect(w);
    effects->addRepaintFull();
}

void CloseGenieEffect::slotWindowDeleted(EffectWindow *w)
{
    m_animations.remove(w);
}

void CloseGenieEffect::slotWindowDataChanged(EffectWindow *w, int role)
{
    if (role != WindowClosedGrabRole || !m_animations.contains(w)) {
        return;
    }
    const QVariant grab = w->data(WindowClosedGrabRole);
    if (grab.isValid() && grab.value<void *>() != static_cast<void *>(this)) {
        releaseWindow(w);
    }
}

void CloseGenieEffect::releaseWindow(EffectWindow *w)
{
    unredirect(w);
    const QVariant grab = w->data(WindowClosedGrabRole);
    if (grab.isValid() && grab.value<void *>() == static_cast<void *>(this)) {
        w->setData(WindowClosedGrabRole, QVariant());
    }
    m_animations.remove(w);
}

void CloseGenieEffect::prePaintScreen(ScreenPrePaintData &data)
{
    if (!m_animations.isEmpty()) {
        data.mask |= PAINT_SCREEN_WITH_TRANSFORMED_WINDOWS;
    }
    OffscreenEffect::prePaintScreen(data);
}

void CloseGenieEffect::prePaintWindow(RenderView *view, EffectWindow *w, WindowPrePaintData &data)
{
    auto it = m_animations.find(w);
    if (it != m_animations.end()) {
        it->timeline.advance(view);
        data.setTransformed();
        data.setTranslucent();
    }
    OffscreenEffect::prePaintWindow(view, w, data);
}

void CloseGenieEffect::apply(EffectWindow *window, int, WindowPaintData &data, WindowQuadList &quads)
{
    const auto it = m_animations.constFind(window);
    if (it == m_animations.constEnd()) {
        return;
    }

    const double t = std::clamp(it->timeline.progress(), 0.0, 1.0);
    const double height = std::max(1.0, it->frame.height());
    const double tx = it->localTarget.x();
    const double ty = it->localTarget.y();

    const double maxSpan = std::max({std::abs(0.0 - ty), std::abs(height - ty), 1.0});

    // Vertical collapse pulls the window smoothly into the close button row.
    const double yPull = 0.5 - 0.5 * std::cos(std::numbers::pi * std::pow(t, 1.45));
    const double yScale = 1.0 - yPull;

    // Fade opacity only during the final quarter so the funnel stays vivid into the X.
    if (t > 0.72) {
        const double f = std::clamp((t - 0.72) / 0.28, 0.0, 1.0);
        const double smoothF = f * f * (3.0 - 2.0 * f);
        data.multiplyOpacity(1.0 - smoothF);
    }

    // Horizontal funnel pinch leads near the close button and trails at the far edge.
    constexpr double kLag = 0.48;
    quads = quads.makeRegularGrid(kGridSubdivisions, kGridSubdivisions);

    for (WindowQuad &quad : quads) {
        for (int i = 0; i < 4; ++i) {
            WindowVertex &v = quad[i];
            const double origX = v.x();
            const double origY = v.y();

            const double s = std::clamp(std::abs(origY - ty) / maxSpan, 0.0, 1.0);
            const double localT = std::clamp(t * (1.0 + kLag) - s * kLag, 0.0, 1.0);
            const double fX = 0.5 - 0.5 * std::cos(std::numbers::pi * std::pow(localT, 0.90));

            const double newX = origX + (tx - origX) * fX;
            const double newY = ty + (origY - ty) * yScale;
            v.move(newX, newY);
        }
    }
}

void CloseGenieEffect::postPaintScreen()
{
    OffscreenEffect::postPaintScreen();

    if (m_animations.isEmpty()) {
        return;
    }

    QList<EffectWindow *> finished;
    for (auto it = m_animations.cbegin(); it != m_animations.cend(); ++it) {
        if (it->timeline.done()) {
            finished.append(it.key());
        }
    }

    for (EffectWindow *w : finished) {
        releaseWindow(w);
    }

    effects->addRepaintFull();
}

class CloseGenieFactory final : public EffectPluginFactory
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID EffectPluginFactory_iid FILE "metadata.json")
    Q_INTERFACES(KPluginFactory)

public:
    explicit CloseGenieFactory() = default;
    ~CloseGenieFactory() override = default;

    bool isSupported() const override
    {
        return CloseGenieEffect::supported();
    }
    bool enabledByDefault() const override
    {
        return CloseGenieEffect::enabledByDefault();
    }
    Effect *createEffect() const override
    {
        return new CloseGenieEffect();
    }
};

} // namespace KWin

#include "closegenie.moc"
