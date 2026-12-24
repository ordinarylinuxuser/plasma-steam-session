# session user flows

How a person moves through the session area's stories, in the shape [writing-docs.md](../workflow/writing-docs.md#flows) gives. Written in Step 1, beside the stories.

## Start, switch, and return

```mermaid
flowchart TD
  computerStarts[Computer starts] --> loginScreen[Login screen asks for the password]
  loginScreen -->|picks Steam| checksPass{Can it start?}
  loginScreen -->|picks Plasma| plasmaDesktop[Plasma]
  checksPass -->|yes| steamSession[Steam session]
  checksPass -->|no| showsReason[Shows why, and saves a log]
  showsReason --> loginScreen
  steamSession -->|Switch to Desktop| plasmaDesktop
  plasmaDesktop -->|Return to Gaming Mode| savesWork{Unsaved work?}
  savesWork -->|no, or saved| checksPass
  savesWork -->|cancels| plasmaDesktop
  plasmaDesktop -->|logs out| loginScreen
  steamSession -->|Restart| computerStarts
```

Starting is SES-01, with the screen settings of SES-04. Switch to Desktop is SES-02, the way back is SES-03, and the reason shown is SES-08. Only the two switches skip the password.

## Install, update, and remove

```mermaid
flowchart TD
  runsInstaller[Runs the installer] --> packagesThere{Packages there?}
  packagesThere -->|no| namesMissing[Lists them, and changes nothing]
  packagesThere -->|yes| backsUp[Backs up files it did not install]
  backsUp --> copiesFiles{All files in place?}
  copiesFiles -->|no| putsBack[Puts the old version back, and says why]
  copiesFiles -->|yes| checksSetup[Checks the setup]
  checksSetup --> readyToPlay[Ready]
  updatesArch[Arch or Steam updates] --> checksSetup
  readyToPlay -->|runs the uninstaller| removesFiles[Removes its files, and restores backups]
```

Installing and updating are SES-10, and keep the settings file of SES-04. The check is SES-09, and removing is SES-11.
