#pragma once

#include <memory>
#include <vector>

#include <SFML/Graphics/RenderWindow.hpp>
#include <SFML/Graphics/Color.hpp>
#include <SFML/System/Clock.hpp>

#include "ecs/entity.hpp"

// Renders entities to the sf::RenderWindow (Game::gameWindow)

namespace sg::Graphics {

    class Renderer {
        public:
            sf::Color clearBufferColor = sf::Color::Black;

            explicit Renderer(sf::RenderWindow* window);

            void Render(sf::RenderWindow* window,
                        const std::vector<std::unique_ptr<sg::ECS::Entity>>& ents);
            void Display();
            float GetLastFrameTime() const;   // milliseconds

        private:
            void RenderEntities(sf::RenderWindow& window,
                                const std::vector<std::unique_ptr<sg::ECS::Entity>>& ents);

            sf::RenderWindow* window = nullptr;
            float m_lastFrameTime = 0.0f;     // time to render the last frame (ms)
            sf::Clock renderClock;
    };

} // namespace sg::Graphics