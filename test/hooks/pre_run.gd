extends GutHookScript

# Feature 016: the game keeps the player's settings in user://settings.cfg,
# and this project's tests share that user:// folder. Point the settings at a
# file of the test run's own, emptied first, so every run starts from the
# defaults whatever the player has picked.

const TEST_SETTINGS := "user://test_run_settings.cfg"


func run():
	GameSettings.file_path = TEST_SETTINGS
	if FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(TEST_SETTINGS)
