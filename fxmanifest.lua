fx_version 'cerulean'
game 'gta5'

name 'Hex-Billboards'
author 'JustJason-Dev'
description 'Admin-only world-space image and animated GIF billboards with freeform placement and persistent storage.'
version '1.0.0'

shared_script 'config.lua'
client_script 'client.lua'
server_script 'server.lua'

ui_page 'html/admin.html'

files {
    'html/index.html',
    'html/admin.html'
}
