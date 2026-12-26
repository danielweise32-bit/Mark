local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Director = require(ReplicatedStorage:WaitForChild("ThrowSequence"):WaitForChild("Director"))
Director.start()
