#pragma once

#include <kwin/effect/effecthandler.h>
#include <kwin/effect/effectwindow.h>
#include <kwin/effect/offscreeneffect.h>
#include <kwin/effect/timeline.h>

#include <QHash>
#include <QPointF>

namespace KWin
{

class CloseGenieEffect final : public OffscreenEffect
{
    Q_OBJECT

public:
    CloseGenieEffect();
    ~CloseGenieEffect() override;

    static bool supported();
    static bool enabledByDefault();

    void reconfigure(ReconfigureFlags flags) override;
    void prePaintScreen(ScreenPrePaintData &data) override;
    void prePaintWindow(RenderView *view, EffectWindow *w, WindowPrePaintData &data) override;
    void postPaintScreen() override;
    bool isActive() const override;
    int requestedEffectChainPosition() const override;

protected:
    void apply(EffectWindow *window, int mask, WindowPaintData &data, WindowQuadList &quads) override;

private Q_SLOTS:
    void slotWindowClosed(KWin::EffectWindow *w);
    void slotWindowDeleted(KWin::EffectWindow *w);
    void slotWindowDataChanged(KWin::EffectWindow *w, int role);

private:
    struct CloseAnim
    {
        EffectWindowDeletedRef deletedRef;
        TimeLine timeline;
        RectF frame;
        QPointF localTarget;
    };

    bool shouldAnimate(EffectWindow *w) const;
    QPointF computeLocalTarget(EffectWindow *w) const;
    void releaseWindow(EffectWindow *w);

    QHash<EffectWindow *, CloseAnim> m_animations;
    std::chrono::milliseconds m_duration{300};
};

} // namespace KWin
