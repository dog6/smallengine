#pragma once

#include <sol/sol.hpp>
#include "scripting/lua_bindings.hpp"
#include "graphics/scolor.hpp"

namespace sg::Scripting::Bindings {

    class ECSLuaBindings : public LuaBindings {
            void RegisterPhysicsComponent(sol::state& lua);
            void RegisterDrawableComponent(sol::state& lua);
            void RegisterEntity(sol::state& lua);
            void RegisterEntityFactory(sol::state& lua);
            void RegisterEntityManager(sol::state& lua);
        public:
            void Register(sol::state& lua) override;

    };

};