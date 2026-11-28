#include "threefinger.h"

#include <kwin/input_event.h>
#include <kwin/workspace.h>

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>

#include <chrono>
#include <cmath>

namespace KWin
{

namespace TabBox
{
// Forward-declared in workspace.h; non-virtual methods exported in libkwin.so.6.
class TabBox
{
public:
    bool toggleMode(TabBoxMode mode);
    void nextPrev(bool next);
    void accept(bool closeTabBox = true);
    void close(bool abort = false);
};
} // namespace TabBox

class ThreeFingerFilter final : public InputEventFilter
{
public:
    explicit ThreeFingerFilter(ThreeFingerEffect *effect)
        : InputEventFilter(InputFilterOrder::ScreenEdge)
        , m_effect(effect)
    {
    }

    bool swipeGestureBegin(PointerSwipeGestureBeginEvent *event) override
    {
        if (!event || event->fingerCount != 3) {
            reset();
            return false;
        }
        reset();
        m_tracking = true;
        return true;
    }

    bool swipeGestureUpdate(PointerSwipeGestureUpdateEvent *event) override
    {
        if (!m_tracking || !event) {
            return false;
        }

        m_accX += event->delta.x();
        m_accY += event->delta.y();

        if (m_mode == Mode::Undecided) {
            constexpr qreal kLockThreshold = 14.0;
            if (std::abs(m_accX) < kLockThreshold && std::abs(m_accY) < kLockThreshold) {
                return true;
            }
            if (std::abs(m_accX) >= std::abs(m_accY)) {
                m_mode = Mode::Horizontal;
                const bool forward = (m_accX >= 0.0);
                m_lastStepDir = forward ? 1 : -1;
                m_anchorX = m_accX;
                m_effect->handleTabBoxStart(forward);
            } else {
                m_mode = Mode::Vertical;
            }
        } else if (m_mode == Mode::Horizontal) {
            constexpr qreal kStepWidth = 54.0;
            constexpr qreal kReverseExtra = 20.0;

            const qreal deltaFromAnchor = m_accX - m_anchorX;
            const qreal rightThresh = (m_lastStepDir < 0) ? (kStepWidth + kReverseExtra) : kStepWidth;
            const qreal leftThresh = (m_lastStepDir > 0) ? (kStepWidth + kReverseExtra) : kStepWidth;

            if (deltaFromAnchor >= rightThresh) {
                m_effect->handleTabBoxStep(true);
                m_anchorX += rightThresh;
                m_lastStepDir = 1;
            } else if (deltaFromAnchor <= -leftThresh) {
                m_effect->handleTabBoxStep(false);
                m_anchorX -= leftThresh;
                m_lastStepDir = -1;
            }
        } else if (m_mode == Mode::Vertical && !m_verticalTriggered) {
            constexpr qreal kVerticalThreshold = 26.0;
            if (m_accY >= kVerticalThreshold) {
                m_verticalTriggered = true;
                m_effect->handleVerticalSwipe(true);
            } else if (m_accY <= -kVerticalThreshold) {
                m_verticalTriggered = true;
                m_effect->handleVerticalSwipe(false);
            }
        }

        return true;
    }

    bool swipeGestureEnd(PointerSwipeGestureEndEvent *) override
    {
        if (!m_tracking) {
            return false;
        }
        const bool finishTabBox = (m_mode == Mode::Horizontal);
        reset();
        if (finishTabBox) {
            m_effect->handleTabBoxFinish(true);
        }
        return true;
    }

    bool swipeGestureCancelled(PointerSwipeGestureCancelEvent *) override
    {
        if (!m_tracking) {
            return false;
        }
        const bool finishTabBox = (m_mode == Mode::Horizontal);
        reset();
        if (finishTabBox) {
            m_effect->handleTabBoxFinish(false);
        }
        return true;
    }

private:
    enum class Mode {
        Undecided,
        Horizontal,
        Vertical,
    };

    void reset()
    {
        m_tracking = false;
        m_mode = Mode::Undecided;
        m_accX = 0.0;
        m_accY = 0.0;
        m_anchorX = 0.0;
        m_lastStepDir = 0;
        m_verticalTriggered = false;
    }

    ThreeFingerEffect *m_effect;
    bool m_tracking = false;
    Mode m_mode = Mode::Undecided;
    qreal m_accX = 0.0;
    qreal m_accY = 0.0;
    qreal m_anchorX = 0.0;
    int m_lastStepDir = 0;
    bool m_verticalTriggered = false;
};

ThreeFingerEffect::ThreeFingerEffect()
    : m_filter(std::make_unique<ThreeFingerFilter>(this))
{
    connect(effects, &EffectsHandler::tabBoxAdded, this, [this](int) {
        m_tabBoxCurrentlyOpen = true;
    });
    connect(effects, &EffectsHandler::tabBoxClosed, this, [this]() {
        m_tabBoxCurrentlyOpen = false;
        m_tabBoxOpenedByUs = false;
    });

    if (input()) {
        input()->installInputEventFilter(m_filter.get());
    }
}

ThreeFingerEffect::~ThreeFingerEffect()
{
    if (input() && m_filter) {
        input()->uninstallInputEventFilter(m_filter.get());
    }
}

bool ThreeFingerEffect::supported()
{
    return true;
}

bool ThreeFingerEffect::enabledByDefault()
{
    return true;
}

void ThreeFingerEffect::handleTabBoxStart(bool forward)
{
    auto *ws = Workspace::self();
    if (!ws || !ws->tabbox()) {
        return;
    }
    auto *tb = ws->tabbox();
    if (!m_tabBoxCurrentlyOpen) {
        if (tb->toggleMode(TabBoxWindowsMode)) {
            m_tabBoxOpenedByUs = true;
            tb->nextPrev(forward);
        }
    } else {
        m_tabBoxOpenedByUs = true;
        tb->nextPrev(forward);
    }
}

void ThreeFingerEffect::handleTabBoxStep(bool forward)
{
    if (!m_tabBoxOpenedByUs) {
        return;
    }
    auto *ws = Workspace::self();
    if (ws && ws->tabbox()) {
        ws->tabbox()->nextPrev(forward);
    }
}

void ThreeFingerEffect::handleTabBoxFinish(bool acceptSelection)
{
    if (!m_tabBoxOpenedByUs) {
        return;
    }
    m_tabBoxOpenedByUs = false;
    auto *ws = Workspace::self();
    if (!ws || !ws->tabbox()) {
        return;
    }
    if (acceptSelection) {
        ws->tabbox()->accept(true);
    } else {
        ws->tabbox()->close(true);
    }
}

void ThreeFingerEffect::handleVerticalSwipe(bool swipeDown)
{
    auto *ws = Workspace::self();
    if (!ws) {
        return;
    }
    if (swipeDown) {
        ws->setShowingDesktop(!ws->showingDesktop(), true);
    } else {
        if (ws->showingDesktop()) {
            ws->setShowingDesktop(false, true);
        } else {
            QDBusMessage msg = QDBusMessage::createMethodCall(
                QStringLiteral("org.kde.kglobalaccel"),
                QStringLiteral("/component/kwin"),
                QStringLiteral("org.kde.kglobalaccel.Component"),
                QStringLiteral("invokeShortcut"));
            msg << QStringLiteral("Overview");
            QDBusConnection::sessionBus().asyncCall(msg);
        }
    }
}

class ThreeFingerFactory final : public EffectPluginFactory
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID EffectPluginFactory_iid FILE "metadata.json")
    Q_INTERFACES(KPluginFactory)

public:
    explicit ThreeFingerFactory() = default;
    ~ThreeFingerFactory() override = default;

    bool isSupported() const override
    {
        return ThreeFingerEffect::supported();
    }
    bool enabledByDefault() const override
    {
        return ThreeFingerEffect::enabledByDefault();
    }
    Effect *createEffect() const override
    {
        return new ThreeFingerEffect();
    }
};

} // namespace KWin

#include "threefinger.moc"
