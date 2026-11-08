#include "content/entity_factory.hpp"
#include "core/smath.hpp"
#include <spdlog/spdlog.h>

using namespace sg::Content;
using namespace sg::Core;
using namespace sg::Graphics;

std::unique_ptr<Entity> sg::Content::EntityFactory::CreateCircleEntity(
    std::string name, b2WorldId worldId, vec2f pos, float radius, 
    sf::Color col, bool isStatic, bool useMeterScale)
{
    // spdlog::info("Creating Circle entity '{}'", name);
    std::unique_ptr<Entity> ent = std::make_unique<Entity>(name);

    b2Circle circle{};
    circle.center = {0.0f, 0.0f};

    b2Vec2 physics_pos;
    if (useMeterScale) {
        physics_pos = pos.toBox2D();
        circle.radius = radius / PIXELS_PER_METER;
    } else {
        physics_pos = vec2f::pixelsToMeters(pos).toBox2D();
        circle.radius = radius;
    }

    // Create and add PhysicsComponent
    ent->AddComponent<PhysicsComponent>(isStatic, physics_pos, worldId, circle);

    // Create and add DrawableComponent
    auto shape = ShapeFactory::MakeCircle(radius, col);
    ent->AddComponent<DrawableComponent>(std::move(shape));

    return ent;
}

std::unique_ptr<Entity> sg::Content::EntityFactory::CreateRectEntity(
    std::string name, b2WorldId worldId, vec2f pos, vec2f size, 
    sf::Color col, bool isStatic, bool useMeterScale) 
{
    // spdlog::info("Creating Rectangle entity '{}'", name);
    std::unique_ptr<Entity> ent = std::make_unique<Entity>(name);

    b2Vec2 physics_pos;
    b2Polygon box_polygon;
    vec2f drawable_size;

    if (useMeterScale) {
        physics_pos = pos.toBox2D();
        box_polygon = b2MakeBox(size.x * 0.5f, size.y * 0.5f);
        drawable_size = vec2f::metersToPixels(size);
    } else {
        physics_pos = vec2f::pixelsToMeters(pos).toBox2D();
        vec2f size_meters = vec2f::pixelsToMeters(size);
        box_polygon = b2MakeBox(size_meters.x * 0.5f, size_meters.y * 0.5f);
        drawable_size = size;
    }

    // Create and add PhysicsComponent
    ent->AddComponent<PhysicsComponent>(isStatic, physics_pos, worldId, box_polygon);

    // Create and add DrawableComponent
    auto rect = ShapeFactory::MakeRectangle(drawable_size.toSFML(), col);
    ent->AddComponent<DrawableComponent>(std::move(rect));

    return ent;
}

std::unique_ptr<Entity> sg::Content::EntityFactory::CreateLineEntity(
    std::string name, b2WorldId worldId, vec2f startPos, vec2f endPos,
    float thickness, sf::Color col, bool isStatic, bool useMeterScale)
{
    auto ent = std::make_unique<Entity>(name);

    if (useMeterScale) {
        startPos = vec2f::metersToPixels(startPos);
        endPos = vec2f::metersToPixels(endPos);
        thickness *= PIXELS_PER_METER;
    }

    float dx = endPos.x - startPos.x;
    float dy = endPos.y - startPos.y;
    float length = std::sqrt(dx * dx + dy * dy);
    vec2f unit = length > 0.001f ? vec2f(dx / length, dy / length) : vec2f(1.0f, 0.0f);

    vec2f mid((startPos.x + endPos.x) * 0.5f, (startPos.y + endPos.y) * 0.5f);
    b2Vec2 physics_pos = vec2f::pixelsToMeters(mid).toBox2D();

    float angle = std::atan2(dy, dx);

    float half = length * 0.5f / PIXELS_PER_METER;
    b2Capsule capsule{};
    capsule.center1 = { -half, 0.0f };
    capsule.center2 = {  half, 0.0f };
    capsule.radius = thickness * 0.5f / PIXELS_PER_METER;

    ent->AddComponent<PhysicsComponent>(isStatic, physics_pos, worldId, capsule, angle);

    auto line = ShapeFactory::MakeLine(startPos.toSFML(), endPos.toSFML(), thickness, col);
    ent->AddComponent<DrawableComponent>(std::move(line));

    return ent;
}

std::unique_ptr<Entity> sg::Content::EntityFactory::CreateLineEntity(
    std::string name, b2WorldId worldId, vec2f startPos, vec2f dir, float dist,
    float thickness, sf::Color col, bool isStatic, bool useMeterScale)
{
    float len = std::sqrt(dir.x * dir.x + dir.y * dir.y);
    if (len > 0.0f) {
        dir = dir / len;
    }
    vec2f endPos(startPos.x + dir.x * dist, startPos.y + dir.y * dist);
    return CreateLineEntity(std::move(name), worldId, startPos, endPos, thickness,
                            col, isStatic, useMeterScale);
}