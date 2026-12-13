// Official names of Left 4 Dead 2's maps, for messages people read ("No Mercy 1: The Apartments")
// instead of file names (c8m1_apartment). Shared by our plugins: #include <lef_mapnames>
// (tools/lefbuild.py finds plugins/include/ by itself).
#if defined _lef_mapnames_included
	#endinput
#endif
#define _lef_mapnames_included

static const char g_sLefMaps[][][] =
{
	{"c1m1_hotel",            "Dead Center 1: Hotel"},
	{"c1m2_streets",          "Dead Center 2: Streets"},
	{"c1m3_mall",             "Dead Center 3: Mall"},
	{"c1m4_atrium",           "Dead Center 4: Atrium"},
	{"c2m1_highway",          "Dark Carnival 1: Highway"},
	{"c2m2_fairgrounds",      "Dark Carnival 2: Fairground"},
	{"c2m3_coaster",          "Dark Carnival 3: Coaster"},
	{"c2m4_barns",            "Dark Carnival 4: Barns"},
	{"c2m5_concert",          "Dark Carnival 5: Concert"},
	{"c3m1_plankcountry",     "Swamp Fever 1: Plank Country"},
	{"c3m2_swamp",            "Swamp Fever 2: Swamp"},
	{"c3m3_shantytown",       "Swamp Fever 3: Shanty Town"},
	{"c3m4_plantation",       "Swamp Fever 4: Plantation"},
	{"c4m1_milltown_a",       "Hard Rain 1: Milltown"},
	{"c4m2_sugarmill_a",      "Hard Rain 2: Sugar Mill"},
	{"c4m3_sugarmill_b",      "Hard Rain 3: Mill Escape"},
	{"c4m4_milltown_b",       "Hard Rain 4: Return to Town"},
	{"c4m5_milltown_escape",  "Hard Rain 5: Town Escape"},
	{"c5m1_waterfront",       "The Parish 1: Waterfront"},
	{"c5m2_park",             "The Parish 2: Park"},
	{"c5m3_cemetery",         "The Parish 3: Cemetery"},
	{"c5m4_quarter",          "The Parish 4: Quarter"},
	{"c5m5_bridge",           "The Parish 5: Bridge"},
	{"c6m1_riverbank",        "The Passing 1: Riverbank"},
	{"c6m2_bedlam",           "The Passing 2: Underground"},
	{"c6m3_port",             "The Passing 3: Port"},
	{"c7m1_docks",            "The Sacrifice 1: Docks"},
	{"c7m2_barge",            "The Sacrifice 2: Barge"},
	{"c7m3_port",             "The Sacrifice 3: Port"},
	{"c8m1_apartment",        "No Mercy 1: Apartments"},
	{"c8m2_subway",           "No Mercy 2: Subway"},
	{"c8m3_sewers",           "No Mercy 3: Sewer"},
	{"c8m4_interior",         "No Mercy 4: Hospital"},
	{"c8m5_rooftop",          "No Mercy 5: Rooftop"},
	{"c9m1_alleys",           "Crash Course 1: Alleys"},
	{"c9m2_lots",             "Crash Course 2: Truck Depot"},
	{"c10m1_caves",           "Death Toll 1: Turnpike"},
	{"c10m2_drainage",        "Death Toll 2: Drains"},
	{"c10m3_ranchhouse",      "Death Toll 3: Church"},
	{"c10m4_mainstreet",      "Death Toll 4: Town"},
	{"c10m5_houseboat",       "Death Toll 5: Boathouse"},
	{"c11m1_greenhouse",      "Dead Air 1: Greenhouse"},
	{"c11m2_offices",         "Dead Air 2: Crane"},
	{"c11m3_garage",          "Dead Air 3: Construction Site"},
	{"c11m4_terminal",        "Dead Air 4: Terminal"},
	{"c11m5_runway",          "Dead Air 5: Runway"},
	{"c12m1_hilltop",         "Blood Harvest 1: Woods"},
	{"c12m2_traintunnel",     "Blood Harvest 2: Tunnel"},
	{"c12m3_bridge",          "Blood Harvest 3: Bridge"},
	{"c12m4_barn",            "Blood Harvest 4: Train Station"},
	{"c12m5_cornfield",       "Blood Harvest 5: Farmhouse"},
	{"c13m1_alpinecreek",     "Cold Stream 1: Alpine Creek"},
	{"c13m2_southpinestream", "Cold Stream 2: South Pine Stream"},
	{"c13m3_memorialbridge",  "Cold Stream 3: Memorial Bridge"},
	{"c13m4_cutthroatcreek",  "Cold Stream 4: Cut-throat Creek"},
	{"c14m1_junkyard",        "The Last Stand 1: Junkyard"},
	{"c14m2_lighthouse",      "The Last Stand 2: Lighthouse"}
};

// Writes "No Mercy 1: Apartments" for c8m1_apartment; for a custom map, the file name itself.
// Returns true when the map is an official one.
stock bool LefMapName(const char[] map, char[] out, int maxlength)
{
	for (int i = 0; i < sizeof(g_sLefMaps); i++)
	{
		if (StrEqual(map, g_sLefMaps[i][0], false))
		{
			strcopy(out, maxlength, g_sLefMaps[i][1]);
			return true;
		}
	}
	strcopy(out, maxlength, map);
	return false;
}

// The same for the map being played.
stock bool LefCurrentMapName(char[] out, int maxlength)
{
	char map[64];
	GetCurrentMap(map, sizeof(map));
	return LefMapName(map, out, maxlength);
}
