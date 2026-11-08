#pragma once

#include <SFML/Window/Event.hpp>
#include <SFML/Window/Window.hpp>

#include <functional>

namespace sg::Input
{
    // Reads the window events one time for each frame.
    // It sends the key and mouse events to the Keyboard and Mouse classes.
    // It does not close the window. Ask CloseRequested() and decide in the caller.
    class InputManager
    {
    public:
        // A function that receives every raw event before the game uses it.
        // Use it for ImGui: ImGui::SFML::ProcessEvent(window, event).
        using EventHook = std::function<void(const sf::Event&)>;

        void SetEventHook(EventHook hook) { m_hook = std::move(hook); }

        // Call at the start of each frame, before PollEvents.
        // It clears the per-frame state of the keyboard and the mouse.
        void BeginFrame();

        // Read all events that wait in the window.
        void PollEvents(sf::Window& window);

        // True after a "Closed" event, until the next BeginFrame.
        bool CloseRequested() const { return m_closeRequested; }

    private:
        EventHook m_hook;
        bool m_closeRequested = false;
    };
}