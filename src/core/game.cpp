#include "core/game.hpp"

#include <spdlog/spdlog.h>
#include "ecs/entity.hpp"
#include "ecs/components/drawable_component.hpp"
#include "ecs/components/physics_component.hpp"
#include <box2d/box2d.h>
#include "physics/box2dworld.hpp"
#include "core/logger.hpp"
#include "ecs/entity_manager.hpp"
#include "graphics/shape_factory.hpp"
#include "content/entity_factory.hpp"
#include "scripting/lua_manager.hpp"
#include "scripting/lua_toml.hpp"
#include "core/smath.hpp"

#include "input/mouse.hpp"
#include "input/keyboard.hpp"


#include <imgui.h>
#include <imgui-sfml.h>
#include <chrono>

using namespace sg;
using namespace sg::Core;
using namespace sg::Physics;
using namespace sg::Input;
using namespace sg::ECS;
using namespace sg::ECS::Components;
using namespace sg::Graphics;
using namespace sg::Content;
using namespace sg::Scripting;

// #define DELTA_TIME 1.0f/60.0f

Game::Game()
{
    Game::instance = this;
}

void Game::Run()
{

    spdlog::info("Starting game loop..");
    long long unsigned int frameNumber = 0;
    
    // Main application loop
    while (this->game_window->window.isOpen()) {

        if (frameNumber == 0) this->Start();

        this->Update(); // Update game

        // Get draw time
        this->m_drawStepMs = this->game_window->renderer->GetLastFrameTime();

        // Render entities
        game_window->Render(EntityManager::entman);
        
        // Draw editor windows after the game scene.
        editorUIManager.Draw();
        ImGui::SFML::Render(game_window->window);
        
        // Render finished frame
        game_window->renderer->Display();

        frameNumber++;
    }

}

// Read 'settings.toml', calls Load()
void Game::Init()
{
    // Setup file & console logging w/ spdlog
    Logger::SetupDefaultSinks(); 
    spdlog::info("Initializing game..");

    // Read settings
    AppSettings::ReadSettings();
    ProgInfo* pi = AppSettings::GetProgInfo();
    spdlog::info("Printing settings..\nVersion: {}\nStarted on: {}\nAuthor: {}\n", pi->version, pi->started_on, pi->author);

    // Create list to store entitites
    EntityManager::entman = std::vector<std::unique_ptr<sg::ECS::Entity>>();

    spdlog::info("Game finished initializing!");

    this->Load();
}

// Creates gameWindow, calls Run()
void Game::Load() {
    spdlog::info("Game loading..");

    // Create window
    WindowSettings* ws = this->settings.GetWindowSettings();
    Game::game_window = new GameWindow(ws);
    if (!ImGui::SFML::Init(game_window->window))
    {
        spdlog::error("Failed to initialize ImGui-SFML");
        return;
    }

    // Hook input manager up to window
    m_input.SetEventHook([this](const sf::Event& event) {
        ImGui::SFML::ProcessEvent(game_window->window, event);
    });

    // Load multiple lua scripts specified inside a .TOML file
    LuaManager::LoadFromTOML("D:/Projects/CPP/smallgame/res/scripts/configs/demo1.toml");
    
    // Clear render buffer
    game_window->renderer->clearBufferColor = sf::Color(32,32,32);

    spdlog::info("Game finished loading!");

    this->Run();

}

void Game::HandleInput()
{
    m_input.BeginFrame();
    m_input.PollEvents(game_window->window);
 
    if (m_input.CloseRequested())
    {
        game_window->window.close();
    }
}

void Game::UpdateSimulation()
{
    EntityManager::Update();
 
    const int steps = m_time.ConsumeFixedSteps();
    float physicsMs = 0.0f;
 
    for (int i = 0; i < steps; ++i)
    {
        LuaManager::Update(sg::Core::GameTime::FIXED_DT);
 
        const auto start = std::chrono::steady_clock::now();

        
        PhysicsManager::Update(sg::Core::GameTime::FIXED_DT);
        const auto end = std::chrono::steady_clock::now();
 
        physicsMs += std::chrono::duration<float, std::milli>(end - start).count();
    }
 
    // Average time of one step. Keep the old value on frames with no step.
    if (steps > 0) m_physicsStepMs = physicsMs / steps;
}
 
void Game::PublishPerformanceStats()
{
    sg::Editor::PerformanceStats stats{};
    stats.fps = m_time.Fps();
    stats.entityCount = EntityManager::entman.size();
    stats.physicsStepMs = m_physicsStepMs;
    stats.drawStepMs = m_drawStepMs;
    editorUIManager.SetPerformanceStats(stats);
}

// Called every frame before renderer is called
void Game::Update()
{
    m_time.BeginFrame();
 
    HandleInput();
    UpdateSimulation();
    PublishPerformanceStats();
 
    // ImGui receives the real frame time, not the fixed simulation time step.
    ImGui::SFML::Update(game_window->window, m_time.FrameDelta());
}

// Called on first game loop
void Game::Start()
{
    m_time.Reset();   // do not count the load time as a frame
    spdlog::info("Started game loop!");
}
