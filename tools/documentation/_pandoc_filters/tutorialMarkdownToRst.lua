-- Pandoc Lua filter for the tutorial pages of the MatNWB docs.
--
-- Input is the Markdown export of a tutorial live script, output is
-- reStructuredText for Sphinx. The filter handles what is specific to the
-- MatNWB docs and to the Markdown that MATLAB exports:
--
--   Images      An image becomes an image directive with the class
--               "tutorial-media", the path of the media folder of the
--               tutorial, and the width the image has in the live script.
--   Links       A link to another tutorial or to a page of the MatNWB docs
--               becomes a :doc: reference. Sphinx resolves a :doc: reference
--               within the build, so a reader of a versioned build stays in
--               that version, and the build warns if the page does not exist.
--   Code        A code block that is not MATLAB code (a displayed output) is
--               marked as plain text.
--   Bold code   Bold monospace text becomes monospace text. reStructuredText
--               cannot nest inline markup.
--   Headings    Identifiers are removed. Tutorials share heading texts, and
--               the labels pandoc writes for them would be duplicates.
--
-- Metadata (set with --metadata):
--   media_path    Path from the tutorial page to the media folder of the
--                 tutorial.
--   image_widths  Widths in pixels, as "name=width" pairs separated by
--                 commas, for example "image_0.png=576,figure_0.png=560".

local ONLINE_DOCS_ROOT = "https://matnwb.readthedocs.io/en/latest/"
-- Path from the folder of the tutorial pages (pages/tutorials) to the root
-- of the docs.
local RELATIVE_DOCS_ROOT = "../../"

local media_path = ""
local image_widths = {}

local function read_metadata(meta)
  media_path = pandoc.utils.stringify(meta.media_path or "")
  local width_pairs = pandoc.utils.stringify(meta.image_widths or "")
  for name, width in string.gmatch(width_pairs, "([^,=]+)=(%d+)") do
    image_widths[name] = width
  end
end

local function image_directive(image)
  local name = image.src:match("([^/]+)$")
  local lines = {
    ".. image:: " .. media_path .. "/" .. name,
    "   :class: tutorial-media",
  }
  if image_widths[name] then
    lines[#lines + 1] = "   :width: " .. image_widths[name] .. "px"
  end
  local alt_text = pandoc.utils.stringify(image.caption)
  if alt_text ~= "" then
    lines[#lines + 1] = "   :alt: " .. alt_text
  end
  return pandoc.Para({ pandoc.RawInline("rst", table.concat(lines, "\n")) })
end

-- An image directive is a block. The images of a paragraph or a list item
-- are moved below the text they appear in.
local function move_images_below_text(element)
  local text = {}
  local images = {}
  for _, inline in ipairs(element.content) do
    if inline.t == "Image" then
      images[#images + 1] = image_directive(inline)
    else
      text[#text + 1] = inline
    end
  end
  if #images == 0 then
    return nil
  end
  local has_text = pandoc.utils.stringify(text):find("%S") ~= nil
  if has_text then
    table.insert(images, 1, pandoc.Para(text))
  end
  return images
end

local function is_tutorial_link(url)
  local extension = url:match("%.(%w+)$")
  local is_relative_path = not url:find("://", 1, true)
  return is_relative_path
    and (extension == "mlx" or extension == "m" or extension == "rst")
end

local function doc_reference(label, document_name)
  -- Sphinx reads the text from the first unescaped "<" to the closing ">"
  -- as the target, so a "<" in the link text is escaped.
  local escaped_label = label:gsub("<", "\\<")
  return pandoc.RawInline("rst", ":doc:`" .. escaped_label .. " <" .. document_name .. ">`")
end

local function convert_link(link)
  -- The link text loses its formatting. A live script can split a bold
  -- word over two runs, which leaves "*" characters inside the word.
  local label = pandoc.utils.stringify(link.content):gsub("%*", "")
  local url = link.target

  if is_tutorial_link(url) then
    local tutorial_name = url:match("([^/]+)%.%w+$")
    return doc_reference(label, tutorial_name)
  end

  local is_docs_page = url:sub(1, #ONLINE_DOCS_ROOT) == ONLINE_DOCS_ROOT
    and url:find(".html", 1, true) ~= nil
  if is_docs_page then
    local page_path = url:sub(#ONLINE_DOCS_ROOT + 1)
    if page_path:find("#", 1, true) then
      -- A :doc: reference cannot point to a section of a page.
      link.target = RELATIVE_DOCS_ROOT .. page_path
      return link
    end
    local document_name = "/" .. page_path:gsub("%.html$", "")
    return doc_reference(label, document_name)
  end

  return nil
end

local function unwrap_bold_code(strong)
  for _, inline in ipairs(strong.content) do
    if inline.t == "Code" then
      return strong.content
    end
  end
  return nil
end

local function mark_output_as_text(code_block)
  if code_block.classes[1] ~= "matlab" then
    code_block.classes = { "text" }
  end
  return code_block
end

local function remove_identifier(header)
  header.identifier = ""
  return header
end

return {
  { Meta = read_metadata },
  {
    Para = move_images_below_text,
    Plain = move_images_below_text,
    Link = convert_link,
    Strong = unwrap_bold_code,
    CodeBlock = mark_output_as_text,
    Header = remove_identifier,
  },
}
