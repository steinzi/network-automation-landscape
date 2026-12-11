-- Card IDs include the section and differ across Landscape2 versions. Use the
-- product name in each field-guide link to resolve it against this build.
local catalog_file = assert(io.open(os.getenv("LANDSCAPE_BASE_JSON"), "r"))
local catalog = pandoc.json.decode(catalog_file:read("*a"))
catalog_file:close()

local card_ids = {}
for _, card in ipairs(catalog.items) do
  card_ids[card.name] = card.id
end

local prefix = "https://steinzi.com/network-automation-landscape/?item="
function Link(link)
  if link.target:sub(1, #prefix) == prefix then
    local name = pandoc.utils.stringify(link.content)
    local id = assert(card_ids[name], "Field guide links to an unknown card: " .. name)
    link.target = prefix .. id
    return link
  end
end
