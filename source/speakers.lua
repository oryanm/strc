local MUSIC = { 'music1.wav', 'music2.wav', 'music3.wav' }
local MUSIC_VOLUME, EFFECT_VOLUME = 0.9, 0.5
local PITCH_RANGE = 0.06

speakers = {}
speakers.tracks = {}
speakers.effects = {}

function speakers:load()
	for i, audioFile in ipairs(MUSIC) do
		self.tracks[i] = love.audio.newSource(AUDIO_RESOURCES_PATH .. audioFile, 'stream')
		self.tracks[i]:setVolume(MUSIC_VOLUME)
	end
	self:playNextTrack()
end

function speakers:update()
	if not self.track:isPlaying() then self:playNextTrack() end
end

function speakers:playNextTrack()
	self.track = self.tracks[love.math.random(#self.tracks)]
	self.track:play()
end

function speakers:pauseMusic()
	self.track:pause()
end

function speakers:resumeMusic()
	self.track:play()
end

function speakers:playSoundEffect(audioFile, pitch)
	local effect = self:findIdleEffect(audioFile)
	effect:setPitch((pitch or 1) * (1 + PITCH_RANGE * (2 * love.math.random() - 1)))
	effect:play()
end

-- a source plays one sound at a time, so the same effect needs another one while the first is still busy
function speakers:findIdleEffect(audioFile)
	local effects = self.effects[audioFile]
	if not effects then
		effects = { love.audio.newSource(AUDIO_RESOURCES_PATH .. audioFile, 'static') }
		effects[1]:setVolume(EFFECT_VOLUME)
		self.effects[audioFile] = effects
	end

	for _, effect in ipairs(effects) do
		if not effect:isPlaying() then return effect end
	end
	effects[#effects + 1] = effects[1]:clone()
	return effects[#effects]
end

function speakers:jumpSound()
	self:playSoundEffect('jump.wav')
end

function speakers:deathSound()
	self:playSoundEffect('death.wav')
end

function speakers:explosionSound()
	self:playSoundEffect('death.wav', 0.5)
end

function speakers:hitSound()
	self:playSoundEffect('hit.wav')
end
