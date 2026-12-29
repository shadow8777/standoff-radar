//  RadarConfig.h
//  Edit these for YOUR game. Everything else is generic.
//
//  How to find them: dump the game binary, find the entity list /
//  player struct in a disassembler (Ghidra / Hopper), or scan memory
//  with the debug scanner in RadarReader.m (SCAN_MODE = 1).

#ifndef RadarConfig_h
#define RadarConfig_h

#define GAME_PROCESS_NAME   "CallOfDuty"   // process name (not bundle id)
#define GAME_BASE_OFFSET    0x100000000ULL // image base, or 0 = use RemoteCall trojan mem lookup
#define ENTITY_LIST_OFFSET  0x12345678ULL  // base + this = pointer to entity array
#define ENTITY_STRIDE       0x100          // bytes per entity struct
#define MAX_ENTITIES        64
#define POS_OFFSET          0x20           // entity + this = {float x,y,z}
#define HP_OFFSET           0x30           // entity + this = float hp
#define TEAM_OFFSET         0x34           // entity + this = int32 team
#define LOCAL_POS_OFFSET    0x40           // entity 0 = local player
#define LOCAL_YAW_OFFSET    0x48           // entity 0 + this = float yaw

#define PC_IP   "192.168.1.50"   // your PC's IP on the same Wi-Fi / USB tether
#define PC_PORT 7777

#define TICK_HZ 20

#endif