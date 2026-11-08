#include "ecs/entity_manager.hpp"
#include <spdlog/spdlog.h>
#include "core/smath.hpp"
#include <algorithm>

using namespace sg::ECS;

Entity* EntityManager::MakeEntity(std::string name)
{
    spdlog::info("Making entity {}", name);
    return AddEntity(std::make_unique<Entity>(name)).get();
}

std::size_t EntityManager::RemoveEntity(int index)
{
    if (index < 0 || index >= static_cast<int>(entman.size())) {
        spdlog::warn("RemoveEntity: index {} is not valid", index);
        return entman.size();
    }

    spdlog::info("Removing entity at index {}", index);

    if (updating) {
        pending_remove.push_back(entman[index].get());
    } else {
        entman.erase(entman.begin() + index);
    }
    return entman.size();
}

std::unique_ptr<Entity>& EntityManager::AddEntity(std::unique_ptr<Entity> ent)
{
    static std::unique_ptr<Entity> none;

    if (!ent) {
        spdlog::error("AddEntity: the entity is null");
        return none;
    }

    ent->SetId(++next_id);
    auto& list = updating ? pending : entman;
    return list.emplace_back(std::move(ent));
}

Entity* EntityManager::GetEntity(int entity_id)
{
    auto it = std::find_if(entman.begin(), entman.end(),
        [entity_id](const std::unique_ptr<Entity>& ent) {
            return ent->GetId() == entity_id;
        });

    return it != entman.end() ? it->get() : nullptr;
}

bool EntityManager::HasEntity(int entity_id)
{
    return GetEntity(entity_id) != nullptr;
}

void EntityManager::FlushPending()
{
    if (!pending_remove.empty()) {
        auto is_removed = [](const std::unique_ptr<Entity>& e) {
            return std::find(pending_remove.begin(), pending_remove.end(), e.get())
                   != pending_remove.end();
        };
        entman.erase(std::remove_if(entman.begin(), entman.end(), is_removed), entman.end());
        pending_remove.clear();
    }

    for (auto& e : pending) {
        entman.emplace_back(std::move(e));
    }
    pending.clear();
}

void EntityManager::Update()
{
    updating = true;
    for (auto& e : entman) {
        e->Update();
    }
    updating = false;

    FlushPending();
}