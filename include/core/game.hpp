#pragma once

#include "core/app_settings.hpp"
#include "core/game_time.hpp"
#include "physics/physics_manager.hpp"
#include "graphics/game_window.hpp"
#include "editor/editor_manager.hpp"
#include "input/input_manager.hpp"
#include "content/texture_store.hpp"

namespace sg {
    class Game {

        private:
            inline static Game* instance = nullptr;
            inline static Core::AppSettings settings;
            inline static PhysicsManager physics;
            inline static GameWindow* game_window;
            static sg::Core::uvec2 screen_resolution;
            inline static sg::Content::TextureStore texture_store;
            sg::Editor::EditorUIManager editorUIManager;
            sg::Core::GameTime m_time;
            sg::Input::InputManager m_input;
            float m_physicsStepMs = 0.0f;
            float m_drawStepMs = 0.0f;

            // Called every frame
            void Run(); // game loop

            // Called on first frame
            void Start();

            // Called after game initializes
            void Load();

            // Called each frame before render takes place
            void Update();

        void HandleInput();
        void UpdateSimulation();
        void PublishPerformanceStats();

        public:

            // Default constructors
            Game();
            ~Game() {}


            const static PhysicsManager& GetPhysics() { return Game::physics; }
            const static GameWindow& GetWindow() { return *Game::game_window; }
            static Game* GetInstance() { return Game::instance; }

            // Called first
            void Init();

    };

}