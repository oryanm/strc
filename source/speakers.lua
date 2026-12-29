require('lib.TEsound')

speakers = {}
speakers.sound = TEsound
-- the sound effects that played already. music is too long to keep
speakers.loaded = {}
-- how much higher or lower the same sound effect gets each time, so that it doesn't sound like a machine
speakers.pitchRange = 0.06

function speakers:load()
	self:playMusic()
	self.sound.volume('sfx', 0.5)
	self.sound.volume('music', 0.9)
end

function speakers:play(audioFile, tags, volume, pitch, func)
	return self.sound.play(speakers.prefixPath(audioFile), tags, volume, pitch, func)
end

function speakers:playLooping(audioFile, tags, n, volume, pitch)
	return self.sound.playLooping(speakers.prefixPath(audioFile), tags, n, volume, pitch)
end

function speakers:playSoundEffect(audioFile, tags, volume, pitch, func)
	-- a random number of its own, so that sounds don't change what happens in the game
	pitch = (pitch or 1) * (1 + self.pitchRange * (2 * love.math.random() - 1))
	return self.sound.play(self:loadEffect(audioFile), 'sfx', volume, pitch, func)
end

-- TEsound would open a file again for every shot
function speakers:loadEffect(audioFile)
	self.loaded[audioFile] = self.loaded[audioFile] or love.sound.newSoundData(speakers.prefixPath(audioFile))
	return self.loaded[audioFile]
end

function speakers:jumpSound()
	return self:playSoundEffect('jump.wav')
end

function speakers:deathSound()
	return self:playSoundEffect('death.wav')
end

function speakers:explosionSound()
	return self:playSoundEffect('death.wav', nil, 1, 0.5)
end

function speakers:hitSound()
	return self:playSoundEffect('hit.wav')
end

function speakers:playMusic()
	return self:playLooping({ 'music1.wav', 'music2.wav', 'music3.wav' }, 'music')
end

function speakers:silence()
	self.sound.stop('music', false)
	self.sound.stop('sfx', false)
end

function speakers.prefixPath(audioFile)
	if type(audioFile) == 'string' then
		audioFile = AUDIO_RESOURCES_PATH .. audioFile
	elseif type(audioFile) == 'table' then
		for i = 1, #audioFile do
			audioFile[i] = AUDIO_RESOURCES_PATH .. audioFile[i]
		end
	end

	return audioFile
end