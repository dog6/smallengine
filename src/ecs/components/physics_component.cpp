#include "ecs/components/physics_component.hpp"
#include "box2d/box2d.h"

using namespace sg::ECS::Components;
using namespace sg::Physics;

PhysicsComponent::PhysicsComponent(std::unique_ptr<PhysicsBody> b)
    : body(std::move(b)) {}

void PhysicsComponent::Update()
{
}

void PhysicsComponent::SetPosition(sg::Core::vec2f pos)
{
    const b2BodyId bid = GetBody().GetBodyId();

    // Pixels in. Box2D needs meters.
    const b2Vec2 meters = {
        pos.x / PIXELS_PER_METER,
        pos.y / PIXELS_PER_METER
    };

    b2Body_SetTransform(bid, meters, b2Body_GetRotation(bid));
}

sg::Core::vec2f PhysicsComponent::GetPosition()
{
    const b2BodyId bid = GetBody().GetBodyId();
    const b2Vec2 position = b2Body_GetPosition(bid);

    // Box2D gives meters. This function returns pixels.
    return {
        position.x * PIXELS_PER_METER,
        position.y * PIXELS_PER_METER
    };
}