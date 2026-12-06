-- TK Theme: the ready-made looks (Presets page gallery, and the quick start at the first opening).
-- Data only; TK_Theme_Settings.lua applies them (ready.apply).
--
-- A ready-made look sets everything that makes the look: the look itself (Dark or Light), every
-- part (what it doesn't name goes to its default), the plates and their materials, the hardware's
-- metals, the colour setting, all colours as the look comes, and the style switches in
-- ready.PARAMS (Settings). It leaves what is yours alone: sizes, widths, what shows where, the
-- transport buttons' actions, toolbar text size, ruler font, item and MIDI editor choices.
--
-- Fields:
--   id        short and fixed (the card ids and the "now" mark go by it); never reuse one
--   name      as shown;  line: one line under the picture;  hint: a few sentences (quick start)
--   look      "TK Theme Dark" or "TK Theme Light"
--   mood      a colour setting: Standard, Warm, Cool, Neutral (or an inverted twin)
--   handle    "cap" or "dot": the mixer's fader handle without a plate
--   parts     part = variant; the rest goes to parts.default
--   params    the style switches; the rest of ready.PARAMS goes to its default
--   materials kind = { finish, gloss, contrast, corrosion, seed, fasten }: tcp, mcp, trans (the
--             plates; a plate with one becomes Material), rails, hw_knobs, hw_caps, hw_keys,
--             hw_brackets, hw_screws. A kind not named has none: Silver or Black as they come
--
-- With track LCDs on (display, full) the accent and the display go together, as on the Look
-- page: red-red, blue-blue, orange-amber, violet-violet, green-green, graphite-ice.
--
-- The pictures: dist/gallery/<id>.png, captured from REAPER with each look applied (made by the
-- gallery scripts, never by hand: a picture must show what Apply gives).
return {
    {
        id = "prd", name = "Red Devil", line = "Red and near black, the black plate",
        look = "TK Theme Dark", mood = "Standard", handle = "cap",
        hint = "Dark in red and near black: red accent and display, red track LCDs, the black transport plate with the Red Devil and a red anodized rate knob, classic handles with a red line.",
        parts = { accent = "red", display = "red", shade = "black", track_lcd = "display", time_font = "lcd",
                  meter = "colour", mcp_volthumb = "classic_accent", tcp_thumb = "classic_accent", mcp_pan = "classic_accent",
                  trans_knob = "classic", scrollbar = "dark" },
        params = { tkTransPlate = 1, tkPlateLogo = 1, tkRateKnob = 1, tkNameAccent = 1, customColorDepthParam = 0 },
        materials = { hw_knobs = { finish = "Anodized red", gloss = 0.55, contrast = 0.5, corrosion = 0 } },
    },
    {
        id = "pba", name = "Blue Angel", line = "Blue, the silver transport plate",
        look = "TK Theme Dark", mood = "Cool", handle = "cap",
        hint = "Dark in cool blue: blue accent and display, blue track LCDs, the silver transport plate with the Blue Angel, classic handles with a blue line and a light on the displays.",
        parts = { accent = "blue", display = "blue", shade = "standard", track_lcd = "display", time_font = "lcd",
                  display_light = "soft", meter = "led", mcp_volthumb = "classic_accent", tcp_thumb = "classic_accent",
                  mcp_pan = "classic_accent", trans_knob = "machined" },
        params = { tkTransPlate = 2, tkPlateLogo = 2, tkRateKnob = 1, tkNameAccent = 1, customColorDepthParam = 0 },
    },
    {
        id = "pbm", name = "Black Metal", line = "A black rack, walnut rails, red glass",
        look = "TK Theme Dark", mood = "Standard", handle = "cap",
        hint = "Dark as a black rack: black plates with walnut rails, red glass record arms, backlit keys, chicken head knobs, a knurled fader cap with a red line, red track LCDs and the meter lying in the plate.",
        parts = { accent = "red", display = "red", shade = "black", basic = "off", tcp_hw = "black", mcp_hw = "black",
                  track_lcd = "display", time_font = "lcd", meter = "led", meter_lying = "same",
                  tcp_recarm = "glass_red", mcp_recarm = "glass_red", tcp_keys = "backlit", mcp_keys = "backlit",
                  tcp_knob = "chicken", mcp_knob = "chicken", trans_knob = "chicken",
                  mcp_volthumb = "hw_knurled", mcp_pan = "hw", mcp_extmixbg = "filled", scrollbar = "dark" },
        params = { tkTcpPlate = 2, tkMcpPlate = 2, tkTransPlate = 1, tkPlateLogo = 3, tkWood = 1, tkMcpWood = 1,
                   tkRailRight = 1, tkMcHwKeys = 4, tkPlMeterIn = 1, tkPlMeterShort = 1, tkSelLed = 1,
                   tkTransScrews = 1, tkMasterScrews = 1, tkNameAccent = 1, customColorDepthParam = 0 },
    },
    {
        id = "pqs", name = "Quicksilver", line = "A silver rack, teak rails, lamps",
        look = "TK Theme Dark", mood = "Standard", handle = "cap",
        hint = "Dark as a silver rack: silver plates with teak rails, round keys, lamp record arms, chrome fader caps, round lamps as the lying meter, and blue track LCDs like the transport's display.",
        parts = { accent = "blue", display = "blue", shade = "standard", basic = "off", tcp_hw = "silver", mcp_hw = "silver",
                  track_lcd = "full", time_font = "lcd", meter = "segment", meter_lying = "lamps",
                  tcp_recarm = "lamp", mcp_recarm = "lamp", tcp_keys = "round", mcp_keys = "round",
                  tcp_knob = "classic", mcp_knob = "classic", trans_knob = "classic",
                  mcp_volthumb = "hw_chrome", mcp_pan = "hw" },
        params = { tkTcpPlate = 1, tkMcpPlate = 1, tkTransPlate = 2, tkPlateLogo = 4, tkWood = 2, tkMcpWood = 2,
                   tkRailRight = 1, tkMcHwKeys = 3, tkPlMeterIn = 1, tkPlMeterShort = 1, tkSelLit = 1,
                   tkTransScrews = 1, tkMasterScrews = 1, tkNameAccent = 1, customColorDepthParam = 0 },
    },
    {
        id = "pcr", name = "Copper rack", line = "Copper plates, brass hardware, warm",
        look = "TK Theme Dark", mood = "Warm", handle = "cap",
        hint = "Dark and warm: copper plates with walnut rails, brass knobs, keys, fader caps and screws, an amber display and amber track LCDs, lamp record arms and lamps as the lying meter.",
        parts = { accent = "orange", display = "amber", shade = "standard", basic = "off", tcp_hw = "silver", mcp_hw = "silver",
                  track_lcd = "display", time_font = "lcd", meter = "colour", meter_lying = "lamps",
                  tcp_recarm = "lamp", mcp_recarm = "lamp", tcp_keys = "metal", mcp_keys = "metal",
                  tcp_knob = "classic", mcp_knob = "classic", trans_knob = "classic",
                  mcp_volthumb = "hw_studio", mcp_pan = "hw", send_tint = "subtle" },
        params = { tkTcpPlate = 1, tkMcpPlate = 1, tkTransPlate = 2, tkPlateLogo = 0, tkWood = 1, tkMcpWood = 1,
                   tkRailRight = 1, tkMcHwKeys = 2, tkPlMeterIn = 1, tkPlMeterShort = 1, tkSelLed = 1,
                   tkTransScrews = 1, tkMasterScrews = 1, tkNameAccent = 1, tkPatina = 1, customColorDepthParam = 0 },
        materials = {
            tcp = { finish = "Copper", gloss = 0.45, contrast = 0.5, corrosion = 0 },
            mcp = { finish = "Copper", gloss = 0.45, contrast = 0.5, corrosion = 0 },
            trans = { finish = "Copper", gloss = 0.45, contrast = 0.5, corrosion = 0 },
            hw_knobs = { finish = "Brass", gloss = 0.5, contrast = 0.5, corrosion = 0 },
            hw_caps = { finish = "Brass", gloss = 0.5, contrast = 0.5, corrosion = 0 },
            hw_keys = { finish = "Brass", gloss = 0.5, contrast = 0.5, corrosion = 0 },
            hw_screws = { finish = "Brass", gloss = 0.5, contrast = 0.5, corrosion = 0 },
            hw_brackets = { finish = "Brass", gloss = 0.5, contrast = 0.5, corrosion = 0 },
        },
    },
    {
        id = "pil", name = "Ice lab", line = "Gunmetal, ice LCDs, machined titanium",
        look = "TK Theme Dark", mood = "Cool", handle = "cap",
        hint = "Dark and cool: gunmetal plates without rails, ice track LCDs like the transport's display, machined titanium knobs and chrome caps, white glass record arms and backlit keys.",
        parts = { accent = "graphite", display = "ice", shade = "black", basic = "off", tcp_hw = "silver", mcp_hw = "silver",
                  track_lcd = "full", time_font = "lcd", meter = "mono", meter_lying = "same",
                  tcp_recarm = "glass_white", mcp_recarm = "glass_white", tcp_keys = "backlit", mcp_keys = "backlit",
                  tcp_knob = "machined", mcp_knob = "machined", trans_knob = "machined",
                  mcp_volthumb = "hw_chrome", mcp_pan = "hw", mcp_extmixbg = "filled", scrollbar = "dark" },
        params = { tkTcpPlate = 1, tkMcpPlate = 1, tkTransPlate = 2, tkPlateLogo = 0, tkWood = 0, tkMcpWood = 0,
                   tkMcHwKeys = 4, tkPlMeterIn = 1, tkPlMeterShort = 0, tkSelLed = 1, tkLcdDim = 1,
                   tkTcpNoEars = 1, tkMcpNoEars = 1, tkNameAccent = 1, customColorDepthParam = 0 },
        materials = {
            tcp = { finish = "Gunmetal", gloss = 0.5, contrast = 0.45, corrosion = 0 },
            mcp = { finish = "Gunmetal", gloss = 0.5, contrast = 0.45, corrosion = 0 },
            trans = { finish = "Gunmetal", gloss = 0.5, contrast = 0.45, corrosion = 0 },
            hw_knobs = { finish = "Titanium", gloss = 0.6, contrast = 0.5, corrosion = 0 },
            hw_caps = { finish = "Titanium", gloss = 0.6, contrast = 0.5, corrosion = 0 },
            hw_keys = { finish = "Titanium", gloss = 0.6, contrast = 0.5, corrosion = 0 },
        },
    },
    {
        id = "plg", name = "Light glass", line = "Light, silver plates, dark glass",
        look = "TK Theme Light", mood = "Standard", handle = "cap",
        hint = "Light with silver plates and dark glass: blue track LCDs in dark windows, round keys, lamp record arms, round top fader caps and the silver transport plate.",
        parts = { accent = "blue", display = "blue", basic = "off", tcp_hw = "silver", mcp_hw = "silver",
                  light_glass = "dark", track_lcd = "display", time_font = "lcd", meter = "segment",
                  tcp_recarm = "lamp", mcp_recarm = "lamp", tcp_keys = "round", mcp_keys = "round",
                  tcp_knob = "classic", mcp_knob = "classic", trans_knob = "classic",
                  mcp_volthumb = "hw_round", mcp_pan = "hw" },
        params = { tkTcpPlate = 1, tkMcpPlate = 1, tkTransPlate = 2, tkPlateLogo = 0, tkWood = 0, tkMcpWood = 0,
                   tkMcHwKeys = 3, tkTcpNoEars = 1, tkMcpNoEars = 1, tkSelLit = 1, tkNameAccent = 1, customColorDepthParam = 0 },
    },
    {
        id = "pbd", name = "Basic Dark", line = "Flat and quiet, as in most DAWs",
        look = "TK Theme Dark", mood = "Neutral", handle = "dot",
        hint = "Dark, flat and quiet, as in most DAWs: Basic track panels and mixer, graphite accent, Neutral colours, Black darkness, a light track colour tint, dot handles and the layout keys.",
        parts = { accent = "graphite", display = "standard", shade = "black", meter = "segment", basic = "on",
                  tcp_hw = "basic", mcp_hw = "basic", tcp_thumb = "dot", mcp_pan = "dot" },
        params = { tkTcpBasic = 1, tkMcpBasic = 1, tkNumStyle = 0, tkMcpNumStyle = 0, tkTcpLayBtn = 1, tkMcpLayBtn = 1,
                   tkNameAccent = 0, customColorDepthParam = 30 },
    },
    {
        id = "pbl", name = "Basic Light", line = "Flat and light, graphite accent",
        look = "TK Theme Light", mood = "Neutral", handle = "dot",
        hint = "Light, flat and quiet, as in most DAWs: Basic track panels and mixer, graphite accent, Neutral colours, a light track colour tint, dot handles and the layout keys.",
        parts = { accent = "graphite", display = "standard", meter = "segment", basic = "on",
                  tcp_hw = "basic", mcp_hw = "basic", tcp_thumb = "dot", mcp_pan = "dot" },
        params = { tkTcpBasic = 1, tkMcpBasic = 1, tkNumStyle = 0, tkMcpNumStyle = 0, tkTcpLayBtn = 1, tkMcpLayBtn = 1,
                   tkNameAccent = 0, customColorDepthParam = 30 },
    },
}
