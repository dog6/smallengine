#pragma once

#include <cstdint>
#include <memory>
#include <string>
#include <type_traits>
#include <typeindex>
#include <vector>
#include "ecs/component.hpp"
#include <spdlog/spdlog.h>
#include "core/smath.hpp"

namespace sg::ECS::Components {
    class DrawableComponent;   // forward declarations: no extra includes needed
    class PhysicsComponent;
}

namespace sg::ECS {

    class Entity {

        public:
            explicit Entity(std::string name = "");
            ~Entity();

            // An entity owns its components. Do not copy it.
            Entity(const Entity&) = delete;
            Entity& operator=(const Entity&) = delete;

            const std::string& GetName() const { return name; }

            // Adds a component. Returns nullptr if the entity already has one of type T.
            template <typename T, typename... Args>
            T* AddComponent(Args&&... args)
            {
                if (HasComponent<T>()) return nullptr;
                auto c = std::make_unique<T>(std::forward<Args>(args)...);
                T* handle = c.get();
                components.emplace_back(std::type_index(typeid(T)), std::move(c));

                // Keep a direct pointer to the two components that the renderer uses.
                if constexpr (std::is_same_v<T, Components::DrawableComponent>)
                    drawableComponent = handle;
                else if constexpr (std::is_same_v<T, Components::PhysicsComponent>)
                    physicsComponent = handle;

                return handle;
            }

            // Returns nullptr if the entity has no component of type T.
            template <typename T>
            T* GetComponent() const
            {
                for (const auto& [type, c] : components) {
                    if (type == std::type_index(typeid(T))) return static_cast<T*>(c.get());
                }
                return nullptr;
            }

            Component* AddComponentByName(const std::string& type);
            Component* GetComponentByName(const std::string& type);

            template <typename T>
            bool HasComponent() const { return GetComponent<T>() != nullptr; }

            // Returns false if the entity has no component of type T.
            template <typename T>
            bool RemoveComponent()
            {
                for (auto it = components.begin(); it != components.end(); ++it) {
                    if (it->first == std::type_index(typeid(T))) {
                        // Clear the cached pointer before the component is deleted.
                        if constexpr (std::is_same_v<T, Components::DrawableComponent>)
                            drawableComponent = nullptr;
                        else if constexpr (std::is_same_v<T, Components::PhysicsComponent>)
                            physicsComponent = nullptr;

                        components.erase(it);  // the component is deleted
                        return true;
                    }
                }
                return false;
            }

            // Fast access for the renderer. Returns nullptr if the component is not present.
            Components::DrawableComponent* GetDrawableComponent() const { return drawableComponent; }
            Components::PhysicsComponent*  GetPhysicsComponent()  const { return physicsComponent; }

            void SetId(uint32_t id) { this->id = id; }
            uint32_t GetId() const { return id; }

            void SetPosition(sg::Core::vec2f pos);
            sg::Core::vec2f GetPosition();

            void Move(sg::Core::vec2f dir, float dist);

            void SetLinearVelocity(sg::Core::vec2f velocity);
            sg::Core::vec2f GetLinearVelocity();

            void Update();

        private:
            std::string name;
            uint32_t id = 0; // max of uint32_t is 4,294,967,295
            std::vector<std::pair<std::type_index, std::unique_ptr<sg::ECS::Component>>> components;

            // Cached pointers. The entity owns the components. Do not delete these.
            Components::DrawableComponent* drawableComponent = nullptr;
            Components::PhysicsComponent*  physicsComponent  = nullptr;
    };

} // namespace sg::ECS