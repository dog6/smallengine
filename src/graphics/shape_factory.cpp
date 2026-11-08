#include "graphics/shape_factory.hpp"

using namespace sg::Graphics;
// using namespace sg::Core;

std::unique_ptr<sf::Drawable> ShapeFactory::MakeRectangle(sf::Vector2f size, sf::Color color)
{
    std::unique_ptr<sf::RectangleShape> rect = std::make_unique<sf::RectangleShape>(size);
    rect->setFillColor(color);
    rect->setOrigin(size*0.5f);
    rect->setPosition(size);
    return rect;
}

std::unique_ptr<sf::Drawable> ShapeFactory::MakeCircle(float radius, sf::Color color)
{
    std::unique_ptr<sf::CircleShape> circle = std::make_unique<sf::CircleShape>(radius);
    circle->setFillColor(color);
    sf::Vector2f size = circle.get()->getScale();
    circle->setOrigin(sf::Vector2f(radius, radius));
    circle->setPosition(size);
    return circle;
    
}

std::unique_ptr<sf::Drawable> sg::Graphics::ShapeFactory::MakeLine(
    sf::Vector2f start, sf::Vector2f end, float thickness, sf::Color color)
{
    sf::Vector2f delta = end - start;
    float length = delta.length() + thickness;

    auto line = std::make_unique<sf::RectangleShape>(sf::Vector2f(length, thickness));
    line->setFillColor(color);
    line->setOrigin({ length * 0.5f, thickness * 0.5f });
    line->setPosition((start + end) * 0.5f);

    if (delta.lengthSquared() > 0.0f) {
        line->setRotation(delta.angle());
    }
    return line;
}
