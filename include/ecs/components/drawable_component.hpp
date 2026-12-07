#pragma once

#include <memory>
#include "ecs/component.hpp"
#include <SFML/Graphics.hpp>

namespace sg::ECS::Components {

    class DrawableComponent : public Component {
    public:
        void  UpdateCullRadius();       
        float cullRadius = std::numeric_limits<float>::infinity();   // infinity = never cull
        explicit DrawableComponent(std::unique_ptr<sf::Drawable> d);
        float GetCullRadius() const { return cullRadius; }

        sf::Drawable* GetDrawable() { return drawable.get(); }
        sf::Transformable* GetTransformable() { return transformable; }
        
        void SetTexture(sf::Texture& tex);
        sf::Texture* GetTexture();

        void Update(Entity& owner) override;

    private:
        std::unique_ptr<sf::Drawable> drawable;
        sf::Transformable* transformable = nullptr;  // non-owning, can be null
        sf::Texture* texture = nullptr; // non-owning; textures are optional
    };

}