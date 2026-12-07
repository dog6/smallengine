#include "ecs/components/drawable_component.hpp"
#include "ecs/components/physics_component.hpp"
#include <SFML/Graphics/Drawable.hpp>
#include "ecs/entity.hpp"
#include "core/smath.hpp"
#include <spdlog/spdlog.h>

using namespace sg::ECS::Components;
using namespace sg::Core;

DrawableComponent::DrawableComponent(std::unique_ptr<sf::Drawable> d) : drawable(std::move(d)) {
    transformable = dynamic_cast<sf::Transformable*>(drawable.get());
}


void DrawableComponent::SetTexture(sf::Texture& tex)
{
    if (auto* shape = dynamic_cast<sf::Shape*>(drawable.get())) {
        shape->setTexture(&tex);
    } else if (auto* sprite = dynamic_cast<sf::Sprite*>(drawable.get())) {
        sprite->setTexture(tex);
    } else {
        spdlog::error("Cannot set texture: drawable type does not support textures");
        return;
    }

    texture = &tex;
}

sf::Texture* sg::ECS::Components::DrawableComponent::GetTexture() { return this->texture; }



// drawable_component.cpp
void DrawableComponent::UpdateCullRadius()
{
    if (auto* shape = dynamic_cast<sf::Shape*>(drawable.get())) {
        const sf::FloatRect b = shape->getLocalBounds();
        const sf::Vector2f s = shape->getScale();
        cullRadius = 0.5f * std::hypot(b.size.x * s.x, b.size.y * s.y);
    }
}

void DrawableComponent::Update(Entity &owner)
{
    if (transformable == nullptr) return;

    auto* phys = owner.GetComponent<PhysicsComponent>();
    if (phys == nullptr) return;

    b2BodyId id = phys->GetBody().GetBodyId();
    if (!b2Body_IsValid(id)) return;

    b2Vec2 p = b2Body_GetPosition(id);
    b2Rot  r = b2Body_GetRotation(id);
    transformable->setPosition(metersToPixels(p));
    // transformable->setRotation(sf::radians(b2Rot_GetAngle(r)));
    transformable->setRotation(sf::radians(b2Rot_GetAngle(b2Body_GetRotation(id))));
}