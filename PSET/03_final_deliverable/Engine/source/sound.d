/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module sound;

// Adapted from BuildingGameEngines/dlang/10_audio/sdl3/sdl_audio_example/source/audio.d
// Adapted for SDL3 using https://examples.libsdl.org/SDL3/audio/03-load-wav/
import sdl_abstraction;
import bindbc.sdl;
import std.stdio;
import std.string;

struct Sound {
    /// Load the sound file .wav into memory from the specified filepath.
    this(string filepath) {
  		mFilepath = filepath;   
	   if(SDL_LoadWAV(filepath.toStringz,&m_audioSpec, &m_waveStart, &m_waveLength) == false) {
            writeln("sound loading error: ",SDL_GetError());
        } else {
            writeln("Sound file loaded:",filepath);
        }
        
        mStream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &m_audioSpec, null, null);
        SDL_PutAudioStreamData(mStream, m_waveStart, m_waveLength);
    }

    /// Destructor. Free memory where the .wav file was loaded
    ~this() {
        SDL_free(m_waveStart);
        // SDL_CloseAudioDevice(m_device);
    }

    /// Plays the sound file after it's been loaded into memory.
    void PlaySound() {
        SDL_ResumeAudioStreamDevice(mStream);

        /* Some code (in C) to loop the music, if so desired 
           This would need to get put in an update loop somewhere */

        // if (SDL_GetAudioStreamQueued(stream) < (int)wav_data_len) {
        /* feed more data to the stream. It will queue at the end, and trickle out as the hardware needs more data. */
        // SDL_PutAudioStreamData(stream, wav_data, wav_data_len);
    }

    /// Filepath for the .wav file for this sound
    string 		  mFilepath;
    SDL_AudioSpec m_audioSpec;
    /// Pointer to the start of the .wav data after it is loaded into memory
    ubyte*        m_waveStart;
    /// Length of the .wav data after it is loaded into memory
    uint          m_waveLength;
    SDL_AudioStream* mStream;
}
