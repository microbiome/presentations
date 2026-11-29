-- Gives every section slide ("# Title" with nothing under it) the polished divider look of the Oulu course deck:
-- a full-colour background cycling through the brand colours, so decks need no styling of their own.
-- A "# Title" slide that has content (text, lists, figures) stays an ordinary slide.
local colours = { "#1a81c2", "#87b13f", "#704214" }

local function has_content(blocks, i)
  local nxt = blocks[i + 1]
  while nxt and nxt.t == "Div" and nxt.classes:includes("notes") do
    i = i + 1
    nxt = blocks[i + 1]
  end
  return nxt ~= nil and nxt.t ~= "Header"
end

function Pandoc(doc)
  local n = 0
  local blocks = doc.blocks
  for i, b in ipairs(blocks) do
    if b.t == "Header" and b.level == 1 and not b.attributes["background-color"]
       and not b.classes:includes("title-hero") and not has_content(blocks, i) then
      b.classes:insert("section-divider")
      b.attributes["background-color"] = colours[(n % #colours) + 1]
      n = n + 1
    end
  end
  return doc
end
