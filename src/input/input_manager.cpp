#include "input/input_manager.hpp"

#include "input/keyboard.hpp"
#include "input/mouse.hpp"

namespace sg::Input
{
    void InputManager::BeginFrame()
    {
        m_closeRequested = false;

        Keyboard::BeginFrame();
        Mouse::BeginFrame();
    }

    void InputManager::PollEvents(sf::Window& window)
    {
        while (const std::optional event = window.pollEvent())
        {
            if (m_hook)
            {
                m_hook(*event);
            }

            if (event->is<sf::Event::Closed>())
            {
                m_closeRequested = true;
            }
            else if (const auto* e = event->getIf<sf::Event::KeyPressed>())
            {
                Keyboard::OnPressed(e->code);
            }
            else if (const auto* e = event->getIf<sf::Event::KeyReleased>())
            {
                Keyboard::OnReleased(e->code);
            }
            else if (const auto* e = event->getIf<sf::Event::MouseButtonPressed>())
            {
                Mouse::OnPressed(e->button);
            }
            else if (const auto* e = event->getIf<sf::Event::MouseButtonReleased>())
            {
                Mouse::OnReleased(e->button);
            }
            else if (event->is<sf::Event::FocusLost>())
            {
                Keyboard::ResetEventState();
                Mouse::ResetEventState();
            }
        }
    }
}