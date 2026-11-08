#pragma once

#include <SFML/System/Clock.hpp>
#include <SFML/System/Time.hpp>

namespace sg::Core
{
    // Owns all time values of the game loop:
    //   - the real time of the last frame
    //   - a smoothed FPS value
    //   - the fixed time step for the simulation (accumulator method)
    //
    // Call BeginFrame() one time at the start of each frame.
    // Then call ConsumeFixedSteps() to find how many simulation steps to run.
    class GameTime
    {
    public:
        // Time step of one simulation step, in seconds.
        static constexpr float FIXED_DT = 1.0f / 60.0f;

        // A frame longer than this value (seconds) adds only this value to the accumulator.
        static constexpr float MAX_FRAME_TIME = 0.25f;

        // Upper limit of simulation steps for each frame.
        // This prevents a "death spiral" when a step takes longer than FIXED_DT.
        static constexpr int MAX_STEPS_PER_FRAME = 4;

        // Restart the clock and clear the accumulator.
        // Call this one time before the first frame (for example, in Game::Start),
        // so that the load time is not counted as a frame.
        void Reset();

        // Measure the real time of the last frame. Call one time for each frame.
        void BeginFrame();

        // Number of fixed steps to run in this frame (0 to MAX_STEPS_PER_FRAME).
        // If the cap stops the loop, the extra time is dropped.
        // The game then runs slower than real time. It does not freeze.
        int ConsumeFixedSteps();

        // Real time of the last frame.
        sf::Time FrameDelta() const { return m_frameDelta; }
        float DeltaSeconds() const { return m_frameDelta.asSeconds(); }

        // Smoothed frames per second.
        float Fps() const { return m_fps; }

        // Position between two simulation steps (0 to 1).
        // Use it later to draw smooth motion between two physics states.
        float Alpha() const { return m_accumulator / FIXED_DT; }

    private:
        sf::Clock m_clock;
        sf::Time m_frameDelta = sf::Time::Zero;
        float m_fps = 0.0f;
        float m_accumulator = 0.0f;
    };
}