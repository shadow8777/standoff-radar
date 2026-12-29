//  radar_config.h — Standoff 2 radar: edit only this file.
#pragma once
#include <cstdint>

// Process name inside RemoteCall init_remote_call() (game app).
#define GAME_PROCESS_NAME "Standoff2"

// Dylib path pushed onto the game process via dlopen.
#define DYLIB_PATH "/var/mobile/Containers/Data/Application/RadarRadar/libgamedata.dylib"

// PC radar listener (pc/radar.py). Set to your PC IP on the same Wi-Fi.
#define PC_IP "192.168.1.50"
#define PC_PORT 7777

// Tick rate inside the game (Hz). 20 = good balance.
#define TICK_HZ 20

// Fallback: if a field is missing, these are tried in order.
#define HP_FIELD_CANDIDATES "_hp", "_health", "health", "Health", "_currentHp", "hp"
#define TEAM_FIELD_CANDIDATES "_team", "team", "Team", "playerTeam", "_teamId", "TeamId"
#define NAME_FIELD_CANDIDATES "_name", "name", "Name", "_playerName", "playerName", "nickname", "Nickname"