#include "graphics/renderer.hpp"
#include "ecs/components/drawable_component.hpp"
#include "ecs/components/physics_component.hpp"
#include "core/smath.hpp"
#include <spdlog/spdlog.h>
#include <cmath>               // std::abs
#include <box2d/box2d.h>       // b2Body_GetPosition and related

#include <SFML/Graphics.hpp>

using namespace sg::Graphics;
using namespace sg::Core;
// Renderer will need to implement some kind of sf::View

void Renderer::RenderEntities(sf::RenderWindow& window, const std::vector<std::unique_ptr<sg::ECS::Entity>>& ents)
{
    // View values. Calculate one time for each frame.
    const sf::View& view = window.getView();
    const sf::Vector2f c = view.getCenter();
    const sf::Vector2f h = view.getSize() * 0.5f;

    for (const auto& e : ents) {
        if (!e) continue;

        auto* dc = e->GetDrawableComponent();            // cached pointer
        if (!dc) continue;

        sf::Drawable* d = dc->GetDrawable();
        if (!d) continue;

        if (auto* pc = e->GetPhysicsComponent()) {
            if (auto* tf = dc->GetTransformable()) {
                const b2BodyId bid = pc->GetBody().GetBodyId();
                const sf::Vector2f pos = metersToPixels(b2Body_GetPosition(bid));

                // Cull with the radius of the entity.
                const float r = dc->GetCullRadius();
                if (std::abs(pos.x - c.x) > h.x + r ||
                    std::abs(pos.y - c.y) > h.y + r)
                    continue;

                tf->setPosition(pos);
                tf->setRotation(sf::radians(b2Rot_GetAngle(b2Body_GetRotation(bid))));
            }
        }

        window.draw(*d);
    }
}

void Renderer::Display()
{
    if (window) window->display();
}

float Renderer::GetLastFrameTime() const { return m_lastFrameTime; }

Renderer::Renderer(sf::RenderWindow *window) { this->window = window; }

void Renderer::Render(sf::RenderWindow *window, const std::vector<std::unique_ptr<sg::ECS::Entity>> &ents)
{
    
    if (window == nullptr) {
        spdlog::error("Cannot draw to null window");
        return;
    }

    renderClock.restart();

    // Clear last frame
    window->clear(clearBufferColor);

    // Render Entities
    if (ents.size() > 0) RenderEntities(*window, ents);

    m_lastFrameTime = renderClock.getElapsedTime().asSeconds() * 1000.0f;
    
    // Display window is called outside via Display() method

}