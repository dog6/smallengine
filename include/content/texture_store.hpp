#pragma once

#include <cstdint>
#include <memory>
#include <string>
#include <vector>
#include <SFML/Graphics/Texture.hpp>

namespace sg::Content {

    // Loads textures into heap memory. Each texture loads only once.
    // Other code gets access with an index.
    class TextureStore {
        public:
            static constexpr std::uint16_t INVALID_TEXTURE = 0xFFFF;

            // Loads a texture from a file. Returns the index, or INVALID_TEXTURE on error.
            static std::uint16_t LoadTextureFromFile(const std::string& filepath);

            // Returns the texture at the index, or nullptr if the index is not valid.
            static sf::Texture* GetTexture(std::uint16_t texture_index);

        private:
            inline static std::vector<std::unique_ptr<sf::Texture>> store;
    };

} // namespace sg::Content