Config = { Permission = 'hexbillboards.admin', Distance = 100.0, MinDistance = 5.0, MaxDistance = 500.0, MaxBoards = 200, MaxActive = 12, RestrictDomains = false, Domains = {'r2.fivemanage.com','i.imgur.com','media.giphy.com','images.unsplash.com','cdn.discordapp.com','media.discordapp.net'} }

-- Render-only depth bias in meters. Helps prevent wall flicker at distance.
Config.BaseRenderBias = 0.035
Config.RenderBiasPerMeter = 0.0015
Config.MaxRenderBias = 0.45

-- Shared validation for both the creation UI and server save event.
function Config.ValidateMediaUrl(url)
 if type(url) ~= 'string' or #url > 2048 or url:find('[%c%s]') or url:find('\\', 1, true) then return false end
 local host = url:match('^https://([%w%.%-]+)/.+')
 if not host or not host:find('.', 1, true) or host:find('..', 1, true) then return false end
 if not Config.RestrictDomains then return true end
 for _, domain in ipairs(Config.Domains) do
  if host:lower() == domain:lower() then return true end
 end
 return false
end

-- Final positioning speeds in meters per second.
Config.MoveSpeed = 0.8
Config.PrecisionMoveSpeed = 0.08

-- Final rotation speeds in degrees per second.
Config.RotateSpeed = 45.0
Config.PrecisionRotateSpeed = 4.5
