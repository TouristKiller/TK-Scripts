#pragma once

struct reaper_plugin_info_t;

// registers TK_GetCpuLoad; the audio hook itself starts with the first call
bool tkcpu_register(reaper_plugin_info_t* rec);
void tkcpu_unregister(reaper_plugin_info_t* rec);
