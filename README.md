# Hex-Billboards

**Custom images and animated GIFs, anywhere in your FiveM world.**

![Version](https://img.shields.io/badge/version-1.0.0-blueviolet) ![Platform](https://img.shields.io/badge/platform-FiveM-orange) ![Framework](https://img.shields.io/badge/framework-Standalone-success)

Created by [JustJason-Dev](https://github.com/JustJason-Dev).

Hex-Billboards lets administrators place custom-sized media directly in the world using two tiny corner markers and a live preview. Create advertisements, menus, artwork, event signage and animated decorations without custom props or a database.

## Features

- Freeform two-corner placement with live image and GIF previews.
- Automatic surface snapping, optional floating placement and upright orientation by default.
- Manual yaw, pitch, roll and precision positioning across all three world axes.
- Named billboards with individual rendering distances.
- Admin management interface with live player distances, nearest-first sorting and confirmed deletion.
- Server-side ACE permission checks for all management commands.
- Persistent JSON storage and multiplayer synchronization.
- Shared DUI textures, cached geometry, distance-based streaming and idle-aware rendering.

## Installation

1. Extract the `hex-billboards` folder into your server resources directory.
2. Add the following to `server.cfg`:

   ```cfg
   add_ace group.admin hexbillboards.admin allow
   add_ace group.god hexbillboards.admin allow
   ensure hex-billboards
   ```

3. Start or restart the resource. Ensure your administrators inherit one of the authorized ACE groups.

No framework, SQL database or custom models are required. Regular players can see billboards but cannot create or manage them.

## Commands

| Command | Description |
| --- | --- |
| `/hexbillboards` | Open the creation interface. |
| `/hexbillboardsadmin` | Open the management interface. |
| `/hexbillboardslist` | List billboard IDs in F8. |
| `/hexbillboardsdelete ID` | Remove a billboard by ID. |

All four commands require `hexbillboards.admin` by default.

## Creating a billboard

1. Open `/hexbillboards` and enter a name, direct HTTPS media URL and rendering distance.
2. Start placement. Aim the first orb at the top-left corner and press **E**.
3. Aim the second orb at the bottom-right corner. The media previews live as you resize the rectangle. Press **E** again.
4. Move the entire billboard into its final position using the movement controls below.
5. Press **E** to save. The preview guides disappear and the billboard is synchronized to players.

### Corner placement controls

| Key | Action |
| --- | --- |
| Mouse aim | Position active orb |
| Mouse wheel | Adjust free-placement depth |
| E | Confirm corner |
| G | Toggle surface snapping |
| Left / Right | Adjust roll |
| Up / Down | Adjust depth offset |
| Shift + arrows | Fine adjustment |
| Z | Toggle guides |
| Backspace | Return a step or cancel |

### Final positioning controls

| Key | Action |
| --- | --- |
| Left / Right | Move west / east (world X) |
| Up / Down | Move north / south (world Y) |
| Page Up / Page Down | Raise / lower (world Z) |
| A / D | Rotate left / right (yaw) |
| W / S | Tilt forward / backward (pitch) |
| Q / R | Roll clockwise / counterclockwise |
| Shift + adjustment | Precision movement or rotation |
| Q / Backspace | Return to corner adjustment |
| E | Save billboard |

## Administration and storage

The admin interface lists billboard names, IDs, media URLs, distance from your character and configured rendering distance. Any authorized administrator can remove any billboard. Names are required for new displays (maximum 120 UTF-8 bytes); older unnamed displays use their ID as a fallback.

Billboards are saved automatically to `boards.json` in the resource directory and loaded on restart. **Back up and preserve this file when upgrading.** A fresh installation does not require a pre-existing data file.

## Configuration

Edit `config.lua` to customize the resource.

| Setting | Default | Purpose |
| --- | --- | --- |
| `Permission` | `hexbillboards.admin` | Required ACE permission |
| `Distance` | 100 m | Default viewing distance |
| `MinDistance` / `MaxDistance` | 5 / 500 m | Allowed viewing range |
| Billboard dimensions | No configured maximum | Minimum side length: 0.05 m |
| `MaxBoards` | 200 | Maximum saved billboards |
| `MaxActive` | 12 | Nearby active billboard limit |
| `RestrictDomains` | `false` | Enable optional host allowlist |
| `Domains` | See config | Approved hosts when restricted |
| `MoveSpeed` | 0.8 m/s | Final positioning speed |
| `PrecisionMoveSpeed` | 0.08 m/s | Shift movement speed |
| `RotateSpeed` | 45 degrees/s | Final rotation speed |
| `PrecisionRotateSpeed` | 4.5 degrees/s | Shift rotation speed |
| `BaseRenderBias` | 0.035 m | Minimum render-only depth offset |
| `RenderBiasPerMeter` | 0.0015 | Distance-based depth correction |
| `MaxRenderBias` | 0.45 m | Maximum render-only depth offset |

## Media and performance

Use direct HTTPS image or GIF links from trusted hosts, including FiveManage. The optional domain allowlist is disabled by default. URL validation does not guarantee remote media availability. Remote hosts receive requests from clients.

Media stretches to fit the selected rectangle. Source transparency is preserved, and GIF playback is client-local rather than frame-synchronized across players. Identical URLs share a reference-counted 1024 × 1024 DUI texture on each client. Geometry is cached, unused DUI instances are released, and rendering sleeps when inactive. Actual CPU/GPU usage depends on media and nearby displays.

## Troubleshooting

| Issue | Suggested check |
| --- | --- |
| Access denied | Verify the player's ACE inheritance and configured permission. |
| Image does not load | Verify the URL is a public, direct HTTPS media link and check optional host restrictions. |
| Billboard flickers against a wall | Adjust the depth bias settings or move the display slightly away from the surface. |
| Billboard appears detached | Reduce depth bias settings carefully. |
| Billboard is not visible at distance | Check its viewing range, active billboard limit and world geometry. |
| Billboards missing after an update | Restore the backed-up `boards.json` file. |

Surface snapping uses world raycasts up to 80 meters; if no surface is hit, the orb falls back to free-placement depth. Rendering remains subject to FiveM engine limits and geometry occlusion. Test performance and persistence in your own server environment.

---

**Hex-Billboards · v1.0.0** — Developed by [JustJason-Dev](https://github.com/JustJason-Dev).

Large billboards can be placed by moving your character between corner selections. Rendering distance is measured to the nearest point on the billboard surface; admin distances still use its center. Game world coordinate and rendering limits still apply.
