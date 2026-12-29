require('world')
local tests, numbers = require('tests'), require('numbers')

function love.load(args)
	io.stdout:setvbuf('no')
	if numbers[args[1]] then
		numbers[args[1]](args[2], args[3], args[4])
		return love.event.quit()
	end

	local ran, failed = 0, 0
	for _, test in ipairs(tests) do
		if test.name:find(args[1] or '', 1, true) then
			math.randomseed(1)
			ran = ran + 1
			local passed, message = xpcall(test.run, function(err)
				return type(err) == 'string' and (err:find('tests.lua') and err or debug.traceback(err)) or tostring(err)
			end)
			if not passed then failed = failed + 1 end
			print((passed and 'ok      ' or 'FAILED  ') .. test.name .. (passed and '' or '\n        ' .. message))
		end
	end
	print(string.format('%d of %d passed', ran - failed, ran))
	love.event.quit(failed == 0 and ran > 0 and 0 or 1)
end

function love.update() end
function love.draw() end
