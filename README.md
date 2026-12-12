<img width="1672" height="941" alt="splashscreen" src="https://github.com/user-attachments/assets/126e9489-e37c-47df-8b57-cb862d489cce" />


# Sludge

a top-down arcade survival game made in **Lua** with **LÖVE 2D** where you play as a lilttle blob trying to collect shiny orbs, dodge absolute chaos, and not lose all five hearts.

---

## what the game is

you spawn in the middle of the map as a little orange blob. shiny colored orbs pop up around the map. grab enough of them to fill up the **orb-o-meter** and level up.

each level unlocks a new hazard and speeds everything up:
1. **bombs** — drop from the sky with a warning marker and go kaboom.
2. **fireballs** — fade in somewhere safe, then spit out 4 smaller fireballs like a spicy sprinkler.
3. **rockets** — lock onto your y-position with a warning line, then blast across the screen.
4. **tentacles** — rise up from the bottom of the map after a warning beep.
5. **potions** — spawn a spinning ring of bottles that orbit outward.
6. **lightning** — chains zaps across the top of the map from left to right (or right to left).
7. **spears** — poke out from the left or right edge of the map.

medkits also spawn once every minute so blob has a fighting chance while things get WILD.

---

## controls

* **W / A / S / D** — move blob around
* **Enter** — start game from the title screen

---

## how i made it (file by file)

* **`conf.lua`** — sets the window title to `"Sludge"`, sets the window icon to `assets/logo.png`, and locks the window size to `1280x720`.
* **`main.lua`** — the main game loop (`love.load`, `love.update`, `love.draw`, `love.keypressed`). handles WASD movement, walking animation frames, flipping the sideways blob sprite, flashing blob red when hit, and triggering the game-over screen (`youdied.png`) when hearts hit zero.
* **`variable_manager.lua`** — shared state box for level, hearts, orb counts, how many orbs each level needs (`25, 50, 100, 125...`), and which music track plays for each level bracket.
* **`map.lua`** — loads `map.png`, `map_overlay.png`, `map_hitbox.png`, and `blobhitbox.png`. checks walkable pixels so blob doesn't clip through walls, checks overlay transparency so orbs/medkits don't spawn inside trees, and handles custom hitbox checks (`blobTouchesCircle`, `blobTouchesBox`, `blobTouchesRows`).
* **`orbs.lua`** — spawns colored orbs (by converting `orb.png` to grayscale first and tinting it), caps max active orbs per level bracket so the map doesn't turn into orb soup, pulls nearby orbs in with a magnet effect, and plays `pop.mp3` on pickup.
* **`orb_bar.lua`** — draws the orb-o-meter title, uses `love.graphics.setScissor` to fill the progress bar left-to-right, and draws the 5 hearts next to it.
* **`level_display.lua`** — crops the level badges (`levelone.png` through `levelten.png` plus `crankedtoeleven.png`) with quads and pins the current badge to the top-right corner.
* **`title_screen.lua`** — draws the map background behind the tilting `splashscreen.png` and `press_enter.png`, and smoothly crossfades the music when starting the game or leveling up.
* **`medkit.lua`** — spawns a healing pickup every 60 seconds in a clear spot on the map and restores 1 heart up to the max of 5.
* **`events.lua`** — the big hazard controller. crops empty transparent space out of sprites with `findVisibleBounds`, builds row-by-row hitboxes for skinny shapes (spears, tentacles, lightning), schedules random unlocked events based on your level, and runs all the warning/attack timers.

---

## tutorials & resources i used to figure stuff out (THESE **SAVED MY LIFE**.)

* **Camera following & clamping to map bounds:**  
  [How to add a Game Camera that follows the player | Love2D Basics](https://www.youtube.com/watch?v=F3zKl70RJlk)
* **Sprite sheets, quads, and `dt` animation timers:**  
  [Sprite Sheet Animation In Love 2D](https://www.youtube.com/watch?v=VSyFJOvfyp8)
* **Sound effects & looping background music:**  
  [Sound Effects and Background Music in Love2D](https://www.youtube.com/watch?v=py0iF3mwy2E)
* **2D collision basics & map walls:**  
  [AABB Collision Detection Explained for 2D Games](https://www.youtube.com/watch?v=PxOw4lQOwDo)  
  [Adding Collisions and Walls (from Tiled) to your Love2D Game](https://www.youtube.com/watch?v=dZzAxYrUMRg)
* **Stopping fast movement from tunneling through thin walls (sub-stepping):**  
  [How to LÖVE - Chapter 23 - Resolving collision](https://sheepolution.com/learn/book/23)
* **Frame-rate-independent smooth orb magnet (`1 - math.exp(-k * dt)`):**  
  [My favourite animation trick: exponential smoothing](https://lisyarus.github.io/blog/posts/exponential-smoothing.html)
* **Reading pixel alpha/brightness for custom hitboxes:**  
  [LÖVE Wiki — ImageData:getPixel](https://love2d.org/wiki/ImageData:getPixel)

---

# credits

**code & game design**

made by me

**music**

"Destiny Day" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Pixelland" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Pookatori and Friends" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Space Fighter Loop" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Go Cart - Loop Mix" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Cyborg Ninja" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Ropocalypse 2" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Ossuary 1 - A Beginning" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

"Disco con Tutti" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/​

sound effects

All sound effects sourced from Pixabay.

images and sprites

Images and sprites sourced from Google Images and Wikimedia Commons (plus custom edits and sprites made in Aseprite for the game).

No generative AI was used to create this game.
Explosion animation from the the Pyromania stock explosion library. (https://www.youtube.com/watch?v=mASZzXSNfN4)
Orange Blob image used in the victory screen, death screen, app icon and itch.io cover image from https://officialinanimations.fandom.com/wiki/Orange_Blob
Grass texture from opengameart.org https://opengameart.org/content/30-grass-textures-tilable
SILKSCREEN font by Jason Aleksandr Kottke
