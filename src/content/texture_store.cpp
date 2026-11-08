#include "content/texture_store.hpp"
#include <spdlog/spdlog.h>
#include <filesystem>

namespace sg::Content {

    std::uint16_t TextureStore::LoadTextureFromFile(const std::string& filepath)
    {
        if (filepath.empty()) {
            spdlog::warn("Texture #{} filepath is empty", store.size());
            return INVALID_TEXTURE;
        }

        if (!std::filesystem::exists(filepath)) {
            spdlog::error("Texture file '{}' does not exist", filepath);
            return INVALID_TEXTURE;
        }

        if (store.size() >= INVALID_TEXTURE) {
            spdlog::error("TextureStore is full, cannot load '{}'", filepath);
            return INVALID_TEXTURE;
        }

        auto new_texture = std::make_unique<sf::Texture>();
        if (!new_texture->loadFromFile(filepath)) {
            spdlog::error("Failed to load texture from file: {}", filepath);
            return INVALID_TEXTURE;
        }

        store.emplace_back(std::move(new_texture));
        return static_cast<std::uint16_t>(store.size() - 1);
    }

    sf::Texture* TextureStore::GetTexture(std::uint16_t texture_index)
    {
        if (texture_index >= store.size()) {
            spdlog::error("Invalid texture index '{}' for TextureStore", texture_index);
            return nullptr;
        }
        return store[texture_index].get();
    }

} // namespace sg::Content