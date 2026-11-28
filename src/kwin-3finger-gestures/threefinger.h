#pragma once

#include <kwin/effect/effect.h>
#include <kwin/effect/effecthandler.h>
#include <kwin/effect/globals.h>
#include <kwin/input.h>

#include <memory>

namespace KWin
{

class ThreeFingerFilter;

class ThreeFingerEffect final : public Effect
{
    Q_OBJECT

public:
    ThreeFingerEffect();
    ~ThreeFingerEffect() override;

    static bool supported();
    static bool enabledByDefault();

    void handleTabBoxStart(bool forward);
    void handleTabBoxStep(bool forward);
    void handleTabBoxFinish(bool acceptSelection);
    void handleVerticalSwipe(bool swipeDown);

private:
    std::unique_ptr<ThreeFingerFilter> m_filter;
    bool m_tabBoxOpenedByUs = false;
    bool m_tabBoxCurrentlyOpen = false;
};

} // namespace KWin
