# ui/services

The services of the platform. A renderer calls a service and gets one interface on each platform. A service hides the difference between a desktop, a phone, and the web.

## Files

| File | Item | What it holds |
|---|---|---|
| `photos.tcl` | 39 | The photo source of each platform: a file dialog on a desktop, the picker of a phone, and the file picker of the web. |
| `tilt.tcl` | 23 | The tilt source: the motion sensors of a phone, or the pointer on a desktop. |
| `feedback.tcl` | 41 | Haptics, the notification, and the toast. |
| `links.tcl` | 41 | The help link through `launch`. |

## Rules

- A service has one interface on each platform. The platform code stays behind it.
- A renderer calls a service. A service does not call a renderer.
- A capability enters `ztcl.project` only with its feature: `sensors` with tilt, `device` with haptics, `notify` with the notification, and `launch` with the help link.
- A test uses a fake source where the host has no sensor, no haptic, and no notification.
- A photo stays in the data folder of the app. The repository has no photo of a user.