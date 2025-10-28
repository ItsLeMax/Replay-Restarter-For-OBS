-- Imports
local obs = obslua
local ffi = require("ffi")
local winmm = ffi.load("Winmm")

ffi.cdef[[
    bool PlaySound(const char *pszSound, void *hmod, uint32_t fdwSound);
]]

-- Stored settings with default values
local is_enabled = true
local time_until_clear = 1.50
local audio_file_disable = script_path() .. "sound_disabled.wav"
local audio_file_enable = script_path() .. "sound_enabled.wav"

function script_description()
    return
    "<style>"..
        "h3, th {"..
            "color: #4655d5;"..
        "}"..

        "p {"..
            "color: #ededed;"..
            "font-size: 12px;"..
        "}"..

        "hr {"..
            "background-color: white;"..
            "margin-top: 24px;"..
        "}"..
    "</style>"..

    "<h3>Replay Restarter For OBS</h3>"..
    "<p>Restarts the replay buffer when saving a clip to prevent clip overlapping and plays audio</p>"..

    "<b>Recommended timing based on own testing</b>"..
    "<p>OBS requires a delay of at least half a second between each toggle where nothing is recorded.</p>"..

    "<p><i>The values below may depend on your computers hardware- and or software.</i></p>"..

    "<p>If your computer is or will be stressed out or your hardware is not good enough, then you should "..
    "consider higher timings like the default one. Feel free to choose smaller ones otherwise. "..
    "It is recommended to test this in your use case to be sure.</p>"..

    "<p></p>"..

    "<table>"..
        "<tr>"..
            "<th>| Default</th>"..
            "<th>| Fast</th>"..
            "<th>| Risky</th>"..
        "</tr>"..
        "<tr>"..
            "<td>| 1.50s</td>"..
            "<td>| 1.00s</td>"..
            "<td>| 0.50s</td>"..
        "</tr>"..
    "</table>"..

    "<hr>"
end

function script_properties()
    -- Every settings element inside the script settings
    local props = obs.obs_properties_create()
    
    -- Replay buffer related settings
    obs.obs_properties_add_bool(props, "enable_script", "Enable script functionality")
    obs.obs_properties_add_float(props, "interval_seconds", "Seconds until clear", .5, 30, .25)
    obs.obs_properties_add_button(props, "restart_button", "Simulate Replay save", function() restart_replay_buffer() end)
    
    -- Settings of the playable audio
    obs.obs_properties_add_path(props, "audio_file_disable", "Audio to play on save", obs.OBS_PATH_FILE, "Audio files (*.wav)", script_path())
    obs.obs_properties_add_path(props, "audio_file_enable", "Audio to play when re-enabling", obs.OBS_PATH_FILE, "Audio files (*.wav)", script_path())

    return props
end

function script_defaults(settings)
    -- Set default values for the settings
    obs.obs_data_set_default_bool(settings, "enable_script", is_enabled)

    obs.obs_data_set_default_double(settings, "interval_seconds", time_until_clear)

    obs.obs_data_set_default_string(settings, "audio_file_disable", audio_file_disable)
    obs.obs_data_set_default_string(settings, "audio_file_enable", audio_file_enable)
end

function script_load(settings)
    obs.obs_frontend_add_event_callback(function(event)
        -- Register replay save event
        if event == obs.OBS_FRONTEND_EVENT_REPLAY_BUFFER_SAVED then
            restart_replay_buffer()
        end
    end)
end

function script_update(settings)
    -- Update values on each changed setting
    is_enabled = obs.obs_data_get_bool(settings, "enable_script")
    time_until_clear = obs.obs_data_get_double(settings, "interval_seconds")
    audio_file_enable = obs.obs_data_get_string(settings, "audio_file_enable")
    audio_file_disable = obs.obs_data_get_string(settings, "audio_file_disable")
end

function restart_replay_buffer()
    -- Option to toggle the entire script
    if not is_enabled then
        return
    end

    if not obs.obs_frontend_replay_buffer_active() then
        -- Test button will only work with active buffer
        obs.script_log(obs.LOG_WARNING, "Replay Buffer has to be active for simulation")
    else
        obs.script_log(obs.LOG_INFO, string.format("Restarting Replay Buffer (Duration: %.2f sec)", time_until_clear))
        
        -- Restart and sound logic
        play_audio(audio_file_disable)
        obs.obs_frontend_replay_buffer_stop()

        obs.timer_add(function()
            obs.obs_frontend_replay_buffer_start()
            obs.script_log(obs.LOG_INFO, "Replay Buffer restarted successfully")
            obs.remove_current_callback()

            play_audio(audio_file_enable)
        end, time_until_clear * 1000)
    end
end

function play_audio(audio_file)
    winmm.PlaySound(audio_file, nil, 0x00020000)
end