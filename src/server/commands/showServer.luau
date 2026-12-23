--!strict
local Show = require(script.Parent.Parent.Show)

return function(context: any): string
	if Show.startFinale(context:GetStore("Show").launches) then
		return "The finale starts after the countdown."
	end
	return "The finale is already running."
end
