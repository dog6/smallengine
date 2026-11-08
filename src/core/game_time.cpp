#include "core/game_time.hpp"

#include <algorithm>

namespace sg::Core
{
    void GameTime::Reset()
    {
        m_clock.restart();
        m_frameDelta = sf::Time::Zero;
        m_accumulator = 0.0f;
    }

    void GameTime::BeginFrame()
    {
        m_frameDelta = m_clock.restart();
        const float seconds = m_frameDelta.asSeconds();

        if (seconds > 0.0f)
        {
            const float instantFps = 1.0f / seconds;

            // Smooth the FPS value so that it does not jump around.
            m_fps = (m_fps == 0.0f)
                ? instantFps
                : m_fps * 0.9f + instantFps * 0.1f;
        }

        m_accumulator += std::min(seconds, MAX_FRAME_TIME);
    }

    int GameTime::ConsumeFixedSteps()
    {
        int steps = 0;

        while (m_accumulator >= FIXED_DT && steps < MAX_STEPS_PER_FRAME)
        {
            m_accumulator -= FIXED_DT;
            ++steps;
        }

        // The cap stopped the loop. Drop the extra time.
        if (m_accumulator >= FIXED_DT)
        {
            m_accumulator = 0.0f;
        }

        return steps;
    }
}