#include "physics/physicsbody.hpp"

#include <spdlog/spdlog.h>

using namespace sg::Physics;

void PhysicsBody::CreateBody(bool isStatic, b2Vec2 position, b2WorldId world, float angle)
{
    b2BodyDef bodyDef = b2DefaultBodyDef();
    bodyDef.type = isStatic ? b2_staticBody : b2_dynamicBody;
    bodyDef.position = position;
    bodyDef.rotation = b2MakeRot(angle);
    bodyDef.sleepThreshold = 0.2f;
    bodyId = b2CreateBody(world, &bodyDef);
}

PhysicsBody::PhysicsBody(bool isStatic, b2Vec2 position, b2WorldId world, const b2Circle& circle)
{
    CreateBody(isStatic, position, world);
    b2ShapeDef shapeDef = b2DefaultShapeDef();
    b2CreateCircleShape(bodyId, &shapeDef, &circle);
}


PhysicsBody::PhysicsBody(bool isStatic, b2Vec2 position, b2WorldId world,
                         const b2Capsule& capsule, float angle)
{
    CreateBody(isStatic, position, world, angle);
    b2ShapeDef shapeDef = b2DefaultShapeDef();
    b2CreateCapsuleShape(bodyId, &shapeDef, &capsule);
}

PhysicsBody::PhysicsBody(bool isStatic, b2Vec2 position, b2WorldId world, const b2Polygon& polygon)
{
    CreateBody(isStatic, position, world);
    b2ShapeDef shapeDef = b2DefaultShapeDef();
    b2CreatePolygonShape(bodyId, &shapeDef, &polygon);
}
