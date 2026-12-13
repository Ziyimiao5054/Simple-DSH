# This phone's engine

DSH runs right on this phone (this phone's engine). Chats, workspaces and plugins belong to this phone.

## This phone's engine

<!-- nav: commonSettings,hubSettingsEngine -->
`Settings › Local engine` · [Open](dshgo://open/engine)

- **Start**, **Stop**, **Restart**: stopping asks first; both stopping and restarting interrupt active chats.
- If the engine fails to start, the page shows the cause and ways to fix it, such as retrying, **Start in Safe mode** or viewing logs.
- **Start when DSH Go opens**: on by default. As long as DSH is installed on this phone, opening the app starts it, even while you use a remote host. Turn it off if you don't need that.
- **Automatic Safe mode**: on by default. After two failed starts in a row, starts without plugins.
- **Start in Safe mode**: enter Safe mode by hand. Once fixed, tap **Return to normal mode**. Entering and leaving both restart the engine.
- **Logs**: the engine's live output.
- **Background running** and **Diagnostics**: see [FAQ](11-faq.md).

## Updates and installed tools

Normal engine updates replace only app-managed engine components without rebuilding your Linux system: apt tools (such as gh), default global npm packages, Python/pip packages, settings and workspaces stay. Bundled DSH, Node, pnpm and bridge directories are app-managed — do not install custom software there. After a major Node update, third-party native extensions may need rebuilding.

Upgrades verify architecture, Ubuntu version and Python before adopting an existing runtime. If compatibility cannot be confirmed, the manifest is invalid or leftover processes are running, the update stops and explains why without wiping the environment. Retry an interrupted upgrade instead of deleting recovery directories manually.

Before a base-system change, take a full external backup while the engine is stopped (diagnostics bundles and exported chat logs are not environment backups). On a compatibility warning, keep the environment intact rather than resetting or uninstalling the app.

## Workspace index recovery

<!-- nav: commonSettings,hubSettingsEngine,workspaceRecoveryEnable -->
`Settings › Local engine › Use a recovery workspace index`

If the local workspace index becomes damaged, switch to an isolated recovery index to rescue chats: enabling it restarts the local engine and rebuilds the list from existing folders without deleting the original index, chats, plugins or credentials (old custom names, order and archive state are not carried over, and empty folders may not appear). Tap **Use the original index again** anytime to switch back.

## Ubuntu directory sharing (Android)

<!-- nav: commonSettings,hubSettingsEngine,fileSharingWorkspaceTitle -->
`Settings › Local engine › Share workspace directory`

<!-- nav: commonSettings,hubSettingsEngine,fileSharingRootMaintenanceTitle -->
`Settings › Local engine › Ubuntu rootfs (maintenance mode)`

<!-- nav: commonSettings,hubSettingsEngine,fileSharingOpenFilesTitle -->
`Settings › Local engine › Open in file manager`

Shown on Android once the local runtime is unpacked. Exposes directories to external SAF file managers (such as MT Manager or Material Files); these folders do not appear over USB (MTP).

- **Share workspace directory**: lets SAF file managers read and write `/root/workspace` concurrently while the engine runs; turning it off revokes external bookmarks immediately.
- **Ubuntu rootfs (maintenance mode)**: high-risk repair switch. Stops and locks the engine so external file managers can repair system libraries or configs inside the full rootfs; turn it off when done to resume engine starts.
- **Open in file manager**: launches the system file browser, or shows manual mount instructions on ROMs without a native entry.

## Reset the runtime

<!-- nav: commonSettings,hubSettingsEngine,phoneEngineReset -->
`Settings › Local engine › Reset runtime`

Deletes data on this phone and reinstalls the runtime, to fix a runtime that won't start. In the dialog:

- **Keep interface settings and skills**: on by default.
- **Keep installed plugins and settings**: off by default.

With the defaults, chats, workspaces, plugins and settings are deleted, including custom model providers; the DeepSeek key saved in the app is filled back in. Anything else in the home folder (`/root`) goes too, including files in your workspaces, `AGENTS.md` and data that plugins store themselves, such as memories. The dialog spells out what will go; tap **Delete and reset** and the app reinstalls the runtime. A reset can't be undone, so export chats you need first with `/export` or **Export chat log** in All features.

## Uninstall the runtime

<!-- nav: commonSettings,hubSettingsEngine,localEnvUninstall -->
`Settings › Local engine › Uninstall runtime`

Frees up storage. Chats, workspaces, plugins, settings, interface settings and skills on this phone are all deleted, and nothing is reinstalled. To use this phone's engine again, tap **Install runtime** on the same page. If you only need a break, stop the engine and turn off **Start when DSH Go opens**.

